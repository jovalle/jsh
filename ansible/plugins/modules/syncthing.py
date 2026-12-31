#!/usr/bin/python
"""Keep Git metadata local on this Syncthing device."""

DOCUMENTATION = r"""
module: syncthing
short_description: Exclude Git metadata from Syncthing
description:
  - Preserve existing ignore rules in configured folders and in the new folder defaults.
options:
  jsync: {description: Path to jsh's Syncthing client., type: path, required: true}
"""

import os
from pathlib import Path
import runpy
import tempfile
from urllib.parse import urlencode
import xml.etree.ElementTree as ET

from ansible.module_utils.basic import AnsibleModule


def protect_git(lines, newline=""):
    # First match wins, even for negations in included files. Keep #escape at the top.
    start = 0
    for i, line in enumerate(lines):
        text = line.strip()
        if text.startswith("#escape="):
            start = i + 1
        elif text and not text.startswith("//"):
            if text == ".git":
                return lines
            break
    rules = [line for line in lines if line.strip() != ".git"]
    if newline and start and not rules[start - 1].endswith(("\n", "\r")):
        rules[start - 1] += newline
    rules.insert(start, ".git" + newline)
    return rules


def protect_folder(module, root):
    path = root / ".stignore"
    if path.is_symlink() or (path.exists() and not path.is_file()):
        raise ValueError(f"Refusing to replace {path}")
    original = path.read_bytes() if path.exists() else None
    text = (original or b"").decode("utf-8")
    newline = "\r\n" if "\r\n" in text else "\n"
    updated = "".join(protect_git(text.splitlines(keepends=True), newline)).encode()
    if updated == original:
        return False
    if not module.check_mode:
        with tempfile.NamedTemporaryFile(
            dir=root, prefix=".syncthing.", suffix=".tmp", delete=False
        ) as tmp:
            module.add_cleanup_file(tmp.name)
            tmp.write(updated)
        if path.is_symlink() or (path.read_bytes() if path.exists() else None) != original:
            raise ValueError(f"{path} changed during setup")
        if original is None:
            os.link(tmp.name, path)
        else:
            module.atomic_move(tmp.name, str(path))
    return True


def protect_defaults(client, check):
    endpoint = "config/defaults/ignores"
    defaults = client.request(endpoint)
    lines = defaults["lines"]
    if lines is None:
        lines = []
    if not isinstance(lines, list) or not all(isinstance(line, str) for line in lines):
        raise ValueError("Invalid default Syncthing ignore rules")
    updated = protect_git(lines)
    if updated == lines:
        return False
    if not check:
        if client.request(endpoint) != defaults:
            raise ValueError("Syncthing defaults changed during setup")
        client.request(endpoint, "PUT", {"lines": updated})
    return True


def rescan(client, ident):
    # A targeted scan leaves other repositories in the device index.
    query = "?" + urlencode({"folder": ident})
    try:
        client.request("db/scan" + query, "POST")
    except RuntimeError as exc:
        # Large folders keep scanning after the local API request times out.
        if isinstance(exc.__cause__, TimeoutError):
            state = client.request("db/status" + query).get("state")
            if state in ("scan-waiting", "scanning"):
                return
        raise


def main():
    module = AnsibleModule(
        argument_spec=dict(jsync=dict(type="path", required=True)), supports_check_mode=True
    )
    binary = module.get_bin_path("syncthing")
    if not binary:
        module.exit_json(changed=False, skipped=True, msg="Syncthing is not installed")
    _, paths, _ = module.run_command([binary, "paths"], check_rc=True)
    config = next(
        (Path(s.strip()) for s in paths.splitlines() if s.strip().endswith("/config.xml")), None
    )
    if not config or not config.is_file():
        module.exit_json(changed=False, skipped=True, msg="Syncthing has not been configured")

    changed = False
    notices = []
    scans = []
    try:
        # A paused folder or stopped daemon still needs protection before its next scan.
        for folder in ET.parse(config).findall("folder"):
            root = Path(folder.attrib["path"]).expanduser()
            marker = folder.findtext("markerName") or ".stfolder"
            if not root.is_absolute() or not (root / marker).exists():
                notices.append(f"Restore the Syncthing folder at {root} and rerun setup")
                continue
            if protect_folder(module, root):
                changed = True
                if not module.check_mode and folder.findtext("paused") != "true":
                    scans.append(folder.attrib["id"])

        # Use the existing local client so Syncthing owns writes to its configuration.
        connect = runpy.run_path(module.params["jsync"])["connect"]
        try:
            client = connect(config)
        except ValueError as exc:
            notices.append(f"Cannot check new folder defaults ({exc}). Enable the API and rerun setup")
        else:
            try:
                if protect_defaults(client, module.check_mode):
                    changed = True
            except RuntimeError as exc:
                notices.append(f"Cannot update new folder defaults ({exc}). Check Syncthing and rerun setup")
            for ident in scans:
                try:
                    rescan(client, ident)
                except RuntimeError as exc:
                    notices.append(f"Check the Syncthing scan for {ident} ({exc})")
    except (OSError, ET.ParseError, KeyError, RuntimeError, TypeError, ValueError) as exc:
        module.fail_json(msg=f"Cannot configure Syncthing ignores: {exc}", changed=changed)
    module.exit_json(changed=changed, notices=notices)


if __name__ == "__main__":
    main()
