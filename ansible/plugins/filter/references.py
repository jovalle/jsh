"""Check local skill adapters against the vendor checkout without running their examples."""

import re
from pathlib import Path

from ansible.errors import AnsibleError
from ansible.parsing.utils.yaml import from_yaml

VENDOR = "${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"


def guides(text, name):
    """Read inline paths and literal, double-quoted assignments in the bundled entries."""
    text = text.replace(VENDOR, "$skills")
    for path in re.findall(r"`\$skills/([\w./-]+/SKILL\.md)`", text):
        yield name, Path(path)

    aliases = {"skills": Path()}
    for var, base, tail in re.findall(r'^(\w+)="\$(\w+)/([\w./-]+)"$', text, re.M):
        if base not in aliases:
            continue
        path = aliases[base] / tail
        aliases[var] = path
        if var in ("root", "site"):
            yield name, path / "SKILL.md"
        elif path.name == "SKILL.md":
            # The architecture adapter also reads a sibling skill for its vocabulary.
            yield (name if var == "guide" else path.parent.name), path


def guide_issue(path, expected):
    if not path.is_file():
        return "missing guide"
    try:
        parts = re.split(r"^---[ \t]*$", path.read_text(encoding="utf-8"), maxsplit=2, flags=re.M)
        fields = from_yaml(parts[1], show_content=False) if len(parts) == 3 and not parts[0] else None
    except (OSError, UnicodeError, AnsibleError):
        return "unreadable guide or invalid frontmatter"
    description = fields.get("description") if isinstance(fields, dict) else None
    if not isinstance(description, str) or not description.strip():
        return "missing frontmatter description"
    if fields.get("name") != expected:
        return f"expected name {expected}"
    return None


def skill_reference_issues(entries, vendor, resources, preview=False):
    root = Path(vendor).resolve()
    issues = []
    for entry in entries:
        name = Path(entry["dest"]).name
        local = Path(entry["src"]) / "SKILL.md"
        if not local.is_file():
            continue  # The installed skill check reports missing entries.
        try:
            text = local.read_text(encoding="utf-8")
        except (OSError, UnicodeError):
            issues.append(f"{name} cannot read local SKILL.md")
            continue
        if "JSH_VENDOR" not in text and name not in resources:
            continue
        refs = list(guides(text, name)) if VENDOR in text else []
        if not refs:
            issues.append(f"{name} has no recognized upstream guide")
        for expected, relative in refs:
            guide = root / relative
            if relative.is_absolute() or ".." in relative.parts or not guide.resolve().is_relative_to(root):
                issues.append(f"{name} references a guide outside the vendor directory")
                continue
            if preview and not (root / relative.parts[0]).exists():
                continue  # Check mode cannot inspect a clone that does not exist yet.
            issue = guide_issue(guide, expected)
            if issue:
                issues.append(f"{name} upstream {relative}: {issue}")
                continue
            if expected != name:
                continue
            for resource in resources.get(name, []):
                target = guide.parent / resource
                if not target.resolve().is_relative_to(root):
                    issues.append(f"{name} references a resource outside the vendor directory")
                elif not (target.is_dir() if resource.endswith("/") else target.is_file()):
                    issues.append(f"{name} missing upstream resource {relative.parent}/{resource}")
    return issues


class FilterModule:
    def filters(self):
        return {"skill_reference_issues": skill_reference_issues}
