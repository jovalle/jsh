"""Summarizes every Git repository below a directory, one line each, for `git status` outside one.

Usage: repos.py COLOR [-R] [-l] [--sort KEY] [--reverse] [DIR]. JSH_GIT_BIN names the real git.
With -l, each repository with changes also lists its files the way status.py condenses them.
Without DIR, a directory holding no repositories falls back to $GIT_BASE (default ~/Projects).
Rows use the prompt's git symbols and colors, and shrink to fit the terminal like the prompt does.

Usage: repos.py --branch COLOR [OPTIONS]. Without OPTIONS, prints one line per repository directly
below the current directory: its branch and upstream distance, or for a detached HEAD a tag there,
a branch there, or the commit. In a jkp stack, the refs stack.yaml pins or bases it on win ties.
With OPTIONS, lists each repository's `git branch --list OPTIONS`; it never creates or deletes one.
Inside a work tree without OPTIONS, prints its `git branch` naming a detached HEAD that way.
"""

import argparse
import concurrent.futures
import os
import re
import shutil
import subprocess
import sys
import time
import unicodedata
from pathlib import Path
from typing import Any

SKIP = {"node_modules"}
SGR = re.compile(r"\033\[[0-9;]*m")
SORTS = {
    "changed": "activity",
    "commit": "commit",
    "name": "project",
    "branch": "branch",
    "changes": "changes",
}
SECTIONS = (
    "Changes to be committed:",
    "Changes not staged for commit:",
    "Unmerged paths:",
    "Untracked files:",
)
GAP = "  "
INDENT = "  "
NAME_MIN = 6
BRANCH_MAX = 24
REF_MAX = 40
DEFAULT_BRANCHES = ("main", "master")

# Same as dotfiles/.zshrc, without the prompt's "git:" and "tag:" labels.
ICONS = {
    "nerdfont-v3": {
        "branch": "\uf126 ",
        "tag": "\uf02b ",
        "commit": "\uf417 ",
        "ahead": "⇡",
        "behind": "⇣",
    },
    "unicode": {"branch": "", "tag": "tag ", "commit": "@", "ahead": "⇡", "behind": "⇣"},
    "ascii": {"branch": "", "tag": "tag ", "commit": "@", "ahead": "^", "behind": "v"},
}
COLORS = {
    "directory": "1;38;2;0;191;255",
    "clean": "38;2;95;255;0",
    "modified": "38;2;255;215;0",
    "untracked": "38;2;0;215;255",
    "tag": "38;2;215;135;255",
    "error": "38;2;255;59;48",
}
# How `git branch` paints each kind of HEAD: (icon, color).
HEADS = {
    "branch": ("branch", "clean"),
    "detached": ("branch", "untracked"),
    "tag": ("tag", "tag"),
    "commit": ("commit", "modified"),
    "error": ("", "error"),
}
# Status columns: key, heading, compact heading, color.
MARKS = (
    ("behind", "Behind", "Bhd", "clean"),
    ("ahead", "Ahead", "Ahd", "clean"),
    ("stash", "Stash", "Stsh", "clean"),
    ("conflicted", "Conflicts", "Conf", "error"),
    ("staged", "Staged", "Stg", "modified"),
    ("unstaged", "Modified", "Mod", "modified"),
    ("untracked", "New", "New", "untracked"),
)


def find(root, recursive):
    """Returns repositories directly below root, or at any depth when recursive, sorted."""
    found, seen = [], set()

    def walk(directory):
        try:
            stat = directory.stat()
            entries = sorted(os.scandir(directory), key=lambda entry: entry.name.lower())
        except OSError:
            return
        if (stat.st_dev, stat.st_ino) in seen:
            return
        seen.add((stat.st_dev, stat.st_ino))
        for entry in entries:
            try:
                if not entry.is_dir():
                    continue
                is_repo = (Path(entry.path) / ".git").exists()
            except OSError:
                continue
            path = Path(entry.path)
            if is_repo:
                found.append(path)
            elif recursive and not entry.name.startswith(".") and entry.name not in SKIP:
                walk(path)

    walk(root)
    return found


def git_output(git, repo, *args):
    return subprocess.run(
        [git, "-C", str(repo), *args], capture_output=True, text=True, errors="surrogateescape"
    )


def parse(text) -> dict[str, Any]:
    """Parse NUL-separated porcelain v2, retaining one path per changed entry."""
    info: dict[str, Any] = dict.fromkeys((key for key, *_ in MARKS), 0)
    info.update(branch="", state="", kind="branch", paths=[], commit=0, changed=0)
    oid = ""
    records = iter(text.split("\0"))
    for line in records:
        words = line.split(" ", 3)
        if line.startswith("# branch.oid "):
            oid = words[2]
        elif line.startswith("# branch.head "):
            info["branch"] = line.split(" ", 2)[2]
        elif line.startswith("# branch.ab "):
            info["ahead"], info["behind"] = int(words[2]), -int(words[3])
        elif line.startswith("# stash "):
            info["stash"] = int(words[2])
        elif words[0] in ("1", "2"):
            info["staged"] += words[1][0] != "."
            info["unstaged"] += words[1][1] != "."
        elif words[0] in ("u", "?"):
            info["conflicted" if words[0] == "u" else "untracked"] += 1
        fields = {"1": 8, "2": 9, "u": 10, "?": 1}.get(words[0])
        if fields:
            info["paths"].append(line.split(" ", fields)[-1])
        if words[0] == "2":
            next(records, None)  # Original path of a rename/copy.
    info["changes"] = len(info["paths"])
    if not info["branch"] or info["branch"] == "(detached)":
        info.update(branch=oid[:7], kind="commit")
    return info


def read_first(path):
    try:
        return path.read_text(encoding="utf-8").strip()
    except OSError:
        return ""


def operation(gitdir):
    """Returns the prompt's label for a rebase, am, merge, cherry-pick, revert, or bisect."""
    label, step = "", ("", "")
    if (gitdir / "rebase-merge").is_dir():
        label = "REBASE"
        step = (gitdir / "rebase-merge/msgnum", gitdir / "rebase-merge/end")
    elif (gitdir / "rebase-apply").is_dir():
        label = "AM" if (gitdir / "rebase-apply/applying").exists() else "REBASE"
        step = (gitdir / "rebase-apply/next", gitdir / "rebase-apply/last")
    else:
        for name, text in (
            ("MERGE_HEAD", "MERGE"),
            ("CHERRY_PICK_HEAD", "CHERRY-PICK"),
            ("REVERT_HEAD", "REVERT"),
            ("BISECT_LOG", "BISECT"),
        ):
            if (gitdir / name).is_file():
                return text
        return ""
    current, total = (read_first(path) for path in step)
    return f"{label} {current}/{total}" if current.isdigit() and total.isdigit() else label


def latest_edit(git, repo, paths):
    """Expand collapsed untracked directories without counting ignored files."""
    if any(path.endswith("/") for path in paths):
        others = git_output(git, repo, "ls-files", "--others", "--exclude-standard", "-z")
        paths = [p for p in paths if not p.endswith("/")] + others.stdout.split("\0")[:-1]
    latest = 0
    for path in paths:
        try:
            latest = max(latest, (repo / path).lstat().st_mtime)
        except OSError:
            continue  # Deleted or no longer accessible.
    return latest


def summarize(git, repo, wanted=()):
    """Returns a dict describing repo's HEAD, upstream distance, changes, state, and stashes.

    A detached HEAD is named as resolve() names it, preferring the refs in wanted.
    """
    result = git_output(
        git,
        repo,
        "status",
        "--porcelain=v2",
        "-z",
        "--branch",
        "--show-stash",
        "--untracked-files=normal",
        "--ignore-submodules=dirty",
    )
    if result.returncode != 0:
        lines = result.stderr.strip().splitlines()
        info = parse("")
        info.update(branch="", error=lines[0] if lines else "git status failed")
        return info
    info = parse(result.stdout)
    stamp = git_output(git, repo, "log", "-1", "--format=%ct").stdout.strip()
    info["commit"] = int(stamp) if stamp.isdigit() else 0
    info["changed"] = max(info["commit"], latest_edit(git, repo, info.pop("paths")))
    if info["kind"] == "commit":
        kind, ref, _ = resolve(git, repo, list(wanted))
        if kind != "error":
            info.update(kind=kind, branch=ref)
    gitdir = git_output(git, repo, "rev-parse", "--absolute-git-dir").stdout.strip()
    if gitdir:
        info["state"] = operation(Path(gitdir))
    return info


def details(git, repo, color, width):
    """Returns repo's changed files as lines condensed by status.py, without branch notes."""
    result = git_output(
        git,
        repo,
        "-c",
        "advice.statusHints=false",
        "-c",
        "status.relativePaths=false",
        "-c",
        "color.status=never",
        "status",
        "--untracked-files=normal",
        "--ignore-submodules=dirty",
    )
    lines = [
        line for line in result.stdout.splitlines() if line in SECTIONS or line.startswith("\t")
    ]
    if not lines:
        return []
    condensed = subprocess.run(
        [sys.executable, str(Path(__file__).with_name("status.py")), str(color).lower()],
        input="\n".join(lines) + "\n",
        capture_output=True,
        text=True,
        check=False,
        env={**os.environ, "COLUMNS": str(max(width, 20))},
    )
    return condensed.stdout.splitlines()


def age(stamp, now):
    if not stamp:
        return "-"
    seconds = max(0, int(now - stamp))
    for days, unit in ((365, "y"), (30, "mo"), (7, "w"), (1, "d")):
        if seconds >= days * 86400:
            return f"{seconds // (days * 86400)}{unit}"
    if seconds >= 3600:
        return f"{seconds // 3600}h"
    return f"{seconds // 60}m" if seconds >= 60 else "now"


def tilde(path):
    home = str(Path.home())
    text = str(path)
    return "~" + text[len(home) :] if text == home or text.startswith(home + "/") else text


def abbreviate(value, size):
    """Shortens value to size like the prompt: …/leaf, or …tail when the leaf is too long."""
    if size <= 0 or visible(value) <= size:
        return value
    leaf = value.rstrip("/").rpartition("/")[2]
    if visible(leaf) + 2 <= size:
        return "…/" + leaf
    return "…" + prefix(value[::-1], size - 1)[::-1]


def prefix(text, size):
    for i, char in enumerate(text):
        size -= char_width(char)
        if size < 0:
            return text[:i]
    return text


def clip(text, size):
    """Cuts painted text to size visible characters, ending in … when anything was cut."""
    if visible(text) <= size:
        return text
    plain = SGR.sub("", text)
    return prefix(plain, size - 1) + "…" if size > 1 else ""


def char_width(char):
    if unicodedata.category(char) in ("Mn", "Me", "Cf"):
        return 0
    return 2 if unicodedata.east_asian_width(char) in ("W", "F") else 1


def visible(text):
    return sum(map(char_width, SGR.sub("", text)))


def pad(text, width, right=False):
    spaces = " " * (width - visible(text))
    return spaces + text if right else text + spaces


def mode():
    """Returns the prompt's symbol set: JSH_PROMPT_MODE, or ascii outside a UTF-8 locale."""
    chosen = os.environ.get("JSH_PROMPT_MODE", "nerdfont-v3")
    chosen = chosen if chosen in ICONS else "nerdfont-v3"
    locale = os.environ.get("LC_ALL") or os.environ.get("LC_CTYPE") or os.environ.get("LANG")
    if not re.search(r"utf-?8", (locale or "C").lower()):
        chosen = "ascii"
    return ICONS[chosen]


class Table:
    """Lays out one row per repository, fitting the terminal like the prompt does."""

    def __init__(self, rows, paint, icons, timestamp):
        self.rows, self.paint, self.icons = rows, paint, icons
        self.columns = [
            (timestamp, timestamp.title(), "Age" if timestamp == "changed" else "Commit", "")
        ]
        if any(info["state"] for _, info in rows):
            self.columns.append(("state", "Operation", "Op", "error"))
        self.columns.extend(m for m in MARKS if any(info[m[0]] for _, info in rows))
        now = time.time()
        self.cells = []
        for _, info in rows:
            cells = [age(info[timestamp], now)]
            for key, _, _, color in self.columns[1:]:
                cells.append(paint(COLORS[color], str(info[key] or "")))
            self.cells.append(cells)

    def mark(self, info):
        """Returns (icon, SGR code) for the kind of HEAD in info, as `git branch` paints it."""
        icon, color = HEADS[info.get("kind", "branch")]
        return self.icons.get(icon, ""), COLORS[color]

    def lines(self, width):
        """Measure headers and values together, then use the same stops for every row."""
        name_size = max(len("Project"), *(visible(name) for name, _ in self.rows))
        icon_size = max(visible(self.mark(info)[0]) for _, info in self.rows)
        longest = max(visible(info["branch"]) for _, info in self.rows)
        branch_size = max(len("Branch"), min(BRANCH_MAX, longest) + icon_size)
        for label, gap in ((1, GAP), (2, GAP), (2, " ")):
            titles = [column[label] for column in self.columns]
            widths = [max(map(visible, values)) for values in zip(titles, *self.cells)]
            room = width - len(INDENT) - sum(widths) - len(gap) * (len(widths) + 1)
            if room >= name_size + branch_size:
                break
        if room < len("ProjectBranch"):
            yield from self.stacked(width)
            return
        show_icons = room >= name_size + branch_size
        name_size = min(name_size, room - len("Branch"))
        branch_size = min(branch_size, room - name_size)

        def line(name, branch, cells):
            parts = [pad(name, name_size), pad(branch, branch_size)]
            parts.extend(pad(cell, size, right=True) for cell, size in zip(cells, widths))
            return INDENT + gap.join(parts).rstrip()

        header = line("Project", "Branch", titles)
        rule = "-" if self.icons == ICONS["ascii"] else "─"
        yield [
            self.paint("1", header),
            self.paint("2", INDENT + rule * (visible(header) - len(INDENT))),
        ]
        for (name, info), cells in zip(self.rows, self.cells):
            project = self.paint(COLORS["directory"], abbreviate(name, name_size))
            if info.get("error"):
                error = self.paint(COLORS["error"], reason(info["error"]))
                yield [clip(INDENT + pad(project, name_size) + gap + error, width)]
                continue
            icon, color = self.mark(info)
            ref = (icon if show_icons or info["kind"] != "branch" else "") + info["branch"]
            row = [line(project, self.paint(color, clip(ref, branch_size)), cells)]
            if visible(ref) > branch_size:
                row.append(clip(INDENT * 2 + self.paint(color, ref), width))
            yield row

    def stacked(self, width):
        """Use labeled values when even the compact headings would wrap."""
        yield []
        for (name, info), cells in zip(self.rows, self.cells):
            icon, color = self.mark(info)
            row = [self.paint(COLORS["directory"], name)]
            if info.get("error"):
                row.append(INDENT + reason(info["error"]))
            else:
                row.append(INDENT + self.paint(color, icon + info["branch"]))
                row.extend(
                    INDENT + col[1] + ": " + value
                    for col, value in zip(self.columns, cells)
                    if value
                )
            yield [clip(text, width) for text in row]


def reason(error):
    """Returns git's error without its fatal: prefix or the parent-directory boilerplate."""
    error = re.sub(r"^(fatal|error): ", "", error)
    return re.sub(r" \(or any of the parent directories\).*$", "", error)


def arguments(args):
    parser = argparse.ArgumentParser(prog="git status", allow_abbrev=False)
    parser.add_argument("-R", "--recursive", action="store_true")
    parser.add_argument("-l", "--long", action="store_true")
    parser.add_argument("--sort", choices=SORTS, default="changed")
    parser.add_argument("--reverse", action="store_true")
    parser.add_argument("target", nargs="?", metavar="DIR")
    return parser.parse_args(args)


def locate(target, recursive, note):
    """Returns (root, repositories), falling back to $GIT_BASE when target is not given."""
    root = Path(target or os.getcwd()).expanduser().resolve()
    repos = find(root, recursive)
    if not repos and target is None:
        base = Path(os.environ.get("GIT_BASE") or Path.home() / "Projects").expanduser()
        if base.is_dir() and base.resolve() != root:
            note(f"No repositories in {tilde(root)}; showing {tilde(base)}")
            root = base.resolve()
            repos = find(root, recursive)
    return root, repos


def main(argv):
    color = argv[:1] == ["true"]
    options = arguments(argv[1:])
    target = options.target

    def paint(code, text):
        return f"\033[{code}m{text}\033[0m" if color and code and text else text

    def note(text):
        print(paint("2", text))

    if target and not Path(target).expanduser().is_dir():
        print(f"git status: not a directory: {target}", file=sys.stderr)
        return 1
    root, repos = locate(target, options.recursive, note)
    if not repos:
        note(f"No repositories in {tilde(root)}")
        return 0
    report(root, repos, paint, options.sort, options.reverse, color if options.long else None)
    return 0


def report(root, repos, paint, sort, reverse, long=None):
    """Prints the header, then a row per repository: its HEAD, changes, or why git failed.

    long, when not None, is the color flag for the file lists printed under each changed row.
    """
    git = os.environ.get("JSH_GIT_BIN", "git")
    width = shutil.get_terminal_size().columns or 80
    indent = INDENT * 2
    pins, keys = stack(root)

    def inspect(repo):
        info = summarize(git, repo, wanted_refs(repo, pins, keys))
        skip = long is None or not info["changes"]
        files = [] if skip else details(git, repo, long, width - len(indent))
        return str(repo.relative_to(root)), info, files

    def order(item):
        name, info, _ = item
        value = name if sort == "name" else info[sort]
        return value.casefold() if isinstance(value, str) else value

    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        results = sorted(pool.map(inspect, repos), key=order, reverse=reverse)
    dirty = sum(bool(info["changes"]) for _, info, _ in results)
    errors = sum("error" in info for _, info, _ in results)
    summary = ["1 repo" if len(repos) == 1 else f"{len(repos)} repos"]
    summary.extend([f"{dirty} dirty", f"{len(repos) - dirty - errors} clean"])
    if errors:
        summary.append(f"{errors} failed")
    summary += [f"{key} {keys[key]}" for key in ("branch", "base") if keys.get(key)]
    if sort in ("changed", "commit"):
        summary.append("newest first" if reverse else "oldest first")
    else:
        summary.append(f"by {SORTS[sort]}" + (" reversed" if reverse else ""))
    counts = f" ({', '.join(summary)})"
    title = abbreviate(tilde(root), max(8, width - len(counts)))
    print(clip(paint(COLORS["directory"], title) + paint("2", counts), width))
    timestamp = "commit" if sort == "commit" else "changed"
    table = Table([(name, info) for name, info, _ in results], paint, mode(), timestamp)
    rows = table.lines(width)
    print("\n".join(next(rows)))
    for row, (_, _, lines) in zip(rows, results):
        print("\n".join(row + [indent + line for line in lines]))


def scalar(text):
    """Returns a plain YAML scalar without its trailing comment, blanks, or quotes, as jkp does."""
    text = re.sub(r"\s#.*", "", text).strip()
    if len(text) > 1 and text[0] == text[-1] and text[0] in "\"'":
        text = text[1:-1]
    return text


def stack(root):
    """Returns (pins, keys) from root's jkp stack.yaml, or its legacy key=value .jkp.

    pins maps each pinned repository to its REF; keys holds the stack's flat keys, such as
    branch and base. Both are empty outside a stack.
    """
    keys: dict[str, str] = {}
    entries: list[str] = []
    if (root / "stack.yaml").is_file():
        listing = False
        for line in read_first(root / "stack.yaml").splitlines():
            if re.fullmatch(r"\s*(#.*)?", line):
                continue
            item = re.fullmatch(r"\s*-\s+(.*)", line)
            if item:
                entries += [scalar(item[1])] if listing else []
                continue
            pair = re.fullmatch(r"([a-z]+):(.*)", line)
            if not pair:
                continue
            keys[pair[1]] = value = scalar(pair[2])
            listing = pair[1] == "repos"
            if listing and value.startswith("[") and value.endswith("]"):
                entries += [scalar(entry) for entry in value[1:-1].split(",") if scalar(entry)]
    elif (root / ".jkp").is_file():
        for line in read_first(root / ".jkp").splitlines():
            key, _, value = line.partition("=")
            keys[key] = value
        entries = keys.get("repos", "").split()
    pins = dict(entry.split("@", 1) for entry in entries if "@" in entry)
    return pins, keys


def pick(names, wanted):
    """Returns the first of wanted found in names, else the first name."""
    return next((name for name in wanted if name in names), names[0])


def resolve(git, repo, wanted):
    """Returns (kind, ref, note) for repo's HEAD; kind is a HEADS key.

    A branch notes its upstream distance as "ahead N, behind N" or "gone". A detached HEAD names
    a tag there, else a branch there, else its commit and the nearest tag below it.
    """
    branch = git_output(git, repo, "symbolic-ref", "--quiet", "--short", "HEAD")
    if branch.returncode == 0:
        name = branch.stdout.strip()
        track = git_output(
            git, repo, "for-each-ref", "--format=%(upstream:track,nobracket)", f"refs/heads/{name}"
        )
        return "branch", name, track.stdout.strip()
    oid = git_output(git, repo, "rev-parse", "--short", "HEAD")
    if oid.returncode != 0:
        lines = oid.stderr.strip().splitlines()
        return "error", "", reason(lines[-1]) if lines else "no commit"
    refs = git_output(
        git,
        repo,
        "for-each-ref",
        "--points-at=HEAD",
        "--sort=-version:refname",
        "--format=%(refname)",
        "refs/tags",
        "refs/heads",
        "refs/remotes",
    ).stdout.split()
    tags = [ref.removeprefix("refs/tags/") for ref in refs if ref.startswith("refs/tags/")]
    if tags:
        more = f"+{len(tags) - 1} more" if len(tags) > 1 else ""
        return "tag", pick(tags, wanted), more
    names = [ref.removeprefix("refs/heads/") for ref in refs if ref.startswith("refs/heads/")]
    names += [
        ref.removeprefix("refs/remotes/")
        for ref in refs
        if ref.startswith("refs/remotes/") and not ref.endswith("/HEAD")
    ]
    if names:
        return "detached", pick(names, wanted + [f"origin/{name}" for name in wanted]), "detached"
    described = git_output(git, repo, "describe", "--tags").stdout.strip()
    nearest = re.fullmatch(r"(.+)-(\d+)-g[0-9a-f]+", described)
    note = f"{nearest[2]} past {nearest[1]}" if nearest else "detached"
    return "commit", oid.stdout.strip(), note


def annotate(kind, note, icons):
    """Returns (text, SGR code) for the note after a HEAD from resolve()."""
    if kind == "branch" and note and note != "gone":
        ahead, behind = (re.search(rf"{word} (\d+)", note) for word in ("ahead", "behind"))
        text = icons["behind"] + behind[1] if behind else ""
        text += icons["ahead"] + ahead[1] if ahead else ""
        return text, COLORS["clean"]
    return ("upstream gone" if note == "gone" else note), (
        COLORS["error"] if kind == "error" else "2"
    )


def wanted_refs(repo, pins, keys):
    """Returns the refs worth naming at repo's HEAD: its stack pin, the stack's branch and base,
    then the usual default branches."""
    wanted = [pins[repo.name]] if repo.name in pins else []
    return wanted + [keys[key] for key in ("branch", "base") if keys.get(key)] + [*DEFAULT_BRANCHES]


def heads(root, repos, paint, icons, width):
    """Prints a header, then one line per repository: its name, HEAD, and a note."""
    git = os.environ.get("JSH_GIT_BIN", "git")
    pins, keys = stack(root)

    def inspect(repo):
        return resolve(git, repo, wanted_refs(repo, pins, keys))

    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        found = list(pool.map(inspect, repos))
    summary = ["1 repo" if len(repos) == 1 else f"{len(repos)} repos"]
    summary += [f"{key} {keys[key]}" for key in ("branch", "base") if keys.get(key)]
    print(paint(COLORS["directory"], tilde(root)) + paint("2", f" ({', '.join(summary)})"))
    names = [str(repo.relative_to(root)) for repo in repos]
    refs = [icons.get(HEADS[kind][0], "") + ref if ref else "" for kind, ref, _ in found]
    ref_size = min(max(map(len, refs)), REF_MAX)
    name_size = max(map(len, names))
    name_size = max(NAME_MIN, min(name_size, width - len(INDENT + GAP * 2) - ref_size - 1))
    failed = False
    for name, ref, (kind, _, note) in zip(names, refs, found):
        failed = failed or kind == "error"
        ref = ref if len(ref) <= ref_size else ref[: ref_size - 1] + "…"
        parts = [paint(COLORS["directory"], abbreviate(name, name_size).ljust(name_size))]
        parts.append(paint(COLORS[HEADS[kind][1]], ref) + " " * (ref_size - len(ref)))
        note, tone = annotate(kind, note, icons)
        line = INDENT + GAP.join(parts)
        room = width - visible(line) - len(GAP)
        if note and room > 1:
            note = note if len(note) <= room else note[: room - 1] + "…"
            line += GAP + paint(tone, note)
        print(clip(line.rstrip(), width))
    return 1 if failed else 0


def current(git, top, color, paint, icons):
    """Prints `git branch` for the repository at top, naming a detached HEAD's tag or branch."""
    pins, keys = stack(top.parent)
    kind, ref, note = resolve(git, top, wanted_refs(top, pins, keys))
    listing = git_output(git, top, "branch", "--color=always" if color else "--no-color")
    sys.stderr.write(listing.stderr)
    for line in listing.stdout.splitlines():
        plain = SGR.sub("", line)
        if kind not in ("branch", "error") and re.fullmatch(
            r"\* \((HEAD detached (at|from) .+|no branch)\)", plain
        ):
            text, tone = annotate(kind, note, icons)
            line = "* " + paint(COLORS[HEADS[kind][1]], icons.get(HEADS[kind][0], "") + ref)
            line += GAP + paint(tone, text) if text else ""
        print(line)
    return listing.returncode


def branches(argv):
    """Prints each repository's HEAD, or with options its `git branch` listing; returns the code.

    Inside a work tree, prints that repository's `git branch` with its detached HEAD named.
    """
    color = argv[:1] == ["true"]
    args = argv[1:]
    git = os.environ.get("JSH_GIT_BIN", "git")

    def paint(code, text):
        return f"\033[{code}m{text}\033[0m" if color and code and text else text

    top = git_output(git, Path.cwd(), "rev-parse", "--show-toplevel").stdout.strip()
    if top and not args:
        return current(git, Path(top), color, paint, mode())
    if git_output(git, Path.cwd(), "rev-parse", "--git-dir").returncode == 0:
        os.execv(git, [git, "branch", *args])
    root = Path.cwd().resolve()
    repos = find(root, False)
    if not repos:
        print("fatal: not a git repository, and no repositories below it", file=sys.stderr)
        return 128
    if not args:
        width = shutil.get_terminal_size().columns or 80
        return heads(root, repos, paint, mode(), width)
    mode_args = [] if "--show-current" in args else ["--list"]
    if not any(arg == "--no-color" or arg.startswith("--color") for arg in args):
        mode_args.append("--color=always" if color else "--no-color")

    def listing(repo):
        return git_output(git, repo, "branch", *mode_args, *args)

    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        results = list(pool.map(listing, repos))
    if any(result.returncode == 129 for result in results):
        print("git branch: outside a repository, only listing options work", file=sys.stderr)
        return 129
    code = 0
    for repo, result in zip(repos, results):
        if not result.stdout.strip() and not result.stderr.strip():
            continue
        print(paint(COLORS["directory"], str(repo.relative_to(root))))
        for line in result.stdout.splitlines():
            print(INDENT + line)
        for line in result.stderr.strip().splitlines():
            print(INDENT + paint(COLORS["error"], line))
        code = code or result.returncode
    return code


if __name__ == "__main__":
    if sys.argv[1:2] == ["--branch"]:
        sys.exit(branches(sys.argv[2:]))
    sys.exit(main(sys.argv[1:]))
