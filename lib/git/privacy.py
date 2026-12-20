"""Check Git objects for a private profile without logging matching values or paths."""

import json
import os
from pathlib import Path
import re
import subprocess
import sys


def git(*args):
    return subprocess.check_output(
        ["git", "--no-replace-objects", *args], stdin=subprocess.DEVNULL, stderr=subprocess.DEVNULL
    )


def private_user(profile):
    path = Path.home() / ".jsh/local/git.json"
    if "JSH_GIT_PROFILES" in os.environ:
        path = Path(os.environ["JSH_GIT_PROFILES"])
    elif not path.exists():
        path = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "jsh/git.json"
    user = json.loads(path.read_text())["profiles"][profile]["user"]
    if not isinstance(user, str) or not re.fullmatch(r"[a-zA-Z0-9-]+", user):
        raise ValueError
    return user.lower().encode()


def owns_remote(user, url):
    # Only an exact owner on GitHub can receive its own identity.
    return (
        re.fullmatch(
            rb"(?:git@github\.com:|ssh://git@github\.com/|https://github\.com/)"
            + re.escape(user)
            + rb"/[a-z0-9_.-]+/?",
            url.lower(),
        )
        is not None
    )


def check(user, data):
    if user in data.lower():
        sys.exit("Blocked by Git privacy check. Remove private account details before sharing.")


def inspect_objects(user, objects):
    # Read raw blobs, trees (including filenames), tags and commit metadata. Keep
    # enough overlap to detect a match split across two chunks of a large object.
    if not objects:
        return
    with subprocess.Popen(
        ["git", "--no-replace-objects", "cat-file", "--batch"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
    ) as reader:
        for oid in objects:
            reader.stdin.write(oid + b"\n")
            reader.stdin.flush()
            _, _, size = reader.stdout.readline().split()
            remaining = int(size)
            tail = b""
            while remaining:
                chunk = reader.stdout.read(min(remaining, 65536))
                if not chunk:
                    raise ValueError
                check(user, tail + chunk)
                tail = chunk[-len(user) :]
                remaining -= len(chunk)
            if reader.stdout.read(1) != b"\n":
                raise ValueError
        reader.stdin.close()
        if reader.wait():
            raise ValueError


def check_push(user, destination):
    if owns_remote(user, os.fsencode(destination)):
        return
    for line in sys.stdin.buffer:
        source, tip, target, previous = line.split()
        if not tip.strip(b"0"):
            continue  # Always allow removal of a ref.
        check(user, source + b"\n" + target)
        revisions = [tip]
        if previous.strip(b"0"):
            try:
                git("cat-file", "-e", previous)
            except subprocess.CalledProcessError:
                pass  # No local base for this push. Inspect the full history.
            else:
                revisions.append(b"^" + previous)
        objects = git("rev-list", "--objects", "--no-object-names", *revisions)
        inspect_objects(user, objects.splitlines())


def check_commit(user, hook, args):
    try:
        origin = git("remote", "get-url", "--push", "origin").strip()
    except subprocess.CalledProcessError:
        origin = b""
    if owns_remote(user, origin):
        return
    if hook == "commit-msg":
        check(user, Path(args[0]).read_bytes())
        return
    check(user, git("var", "GIT_AUTHOR_IDENT"))
    check(user, git("var", "GIT_COMMITTER_IDENT"))
    check(user, git("branch", "--show-current"))
    staged = git(
        "diff",
        "--cached",
        "--raw",
        "--no-abbrev",
        "-z",
        "--no-renames",
        "--no-ext-diff",
        "--diff-filter=d",
    ).split(b"\0")
    objects = set()
    for info, name in zip(staged[::2], staged[1::2]):
        check(user, name)
        _, mode, _, oid, _ = info.split()
        if mode != b"160000":  # A submodule commit belongs to another repository.
            objects.add(oid)
    inspect_objects(user, objects)


if __name__ == "__main__":
    try:
        identity = private_user(sys.argv[1])
        if sys.argv[2] == "pre-push":
            check_push(identity, sys.argv[4])
        else:
            check_commit(identity, sys.argv[2], sys.argv[3:])
    except (OSError, ValueError, KeyError, IndexError, TypeError, subprocess.SubprocessError):
        sys.exit("Git privacy check could not run. Check the local profile and repository.")
