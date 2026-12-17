#!/usr/bin/python
"""Manage VS Code's per-profile customization migration preferences."""

DOCUMENTATION = r"""
module: vscode
short_description: Ignore a VS Code customization migration group
description:
  - Adds one group to the profile's ignored migrations and marks the preference as machine-local.
options:
  path: {description: Existing VS Code profile storage database., type: path, required: true}
  ignore_migration: {description: Migration group key to ignore., type: str, required: true}
"""

import json
import sqlite3
from contextlib import closing
from pathlib import Path

from ansible.module_utils.basic import AnsibleModule

IGNORED = "chat.customizationMigration.ignoredGroups"
TARGETS = "__$__targetStorageMarker"
MACHINE = 1


def read_object(db, key):
    row = db.execute("SELECT value FROM ItemTable WHERE key = ?", (key,)).fetchone()
    value = json.loads(row[0]) if row else {}
    if not isinstance(value, dict):
        raise ValueError(f"expected an object for {key}")
    return value


def ignore_migration(path, group, check):
    # Never create a profile or replace the database. VS Code may be using it.
    mode = "ro" if check else "rw"
    with closing(sqlite3.connect(f"{path.as_uri()}?mode={mode}", uri=True)) as db, db:
        db.execute("BEGIN" if check else "BEGIN IMMEDIATE")
        ignored = read_object(db, IGNORED)
        targets = read_object(db, TARGETS)
        groups = ignored.setdefault("groupKeys", [])
        if not isinstance(groups, list):
            raise ValueError("expected a list of ignored migration groups")

        updates = {}
        if group not in groups:
            groups.append(group)
            updates[IGNORED] = ignored
        if targets.get(IGNORED) != MACHINE:
            targets[IGNORED] = MACHINE
            updates[TARGETS] = targets
        if updates and not check:
            db.executemany(
                "INSERT OR REPLACE INTO ItemTable (key, value) VALUES (?, ?)",
                [(key, json.dumps(value)) for key, value in updates.items()],
            )
        return bool(updates)


def main():
    module = AnsibleModule(
        argument_spec=dict(
            path=dict(type="path", required=True),
            ignore_migration=dict(type="str", required=True),
        ),
        supports_check_mode=True,
    )
    path = Path(module.params["path"])
    try:
        changed = ignore_migration(path, module.params["ignore_migration"], module.check_mode)
    except (sqlite3.Error, TypeError, ValueError) as error:
        module.fail_json(msg=f"Cannot update VS Code migration preferences in {path}: {error}")
    module.exit_json(changed=changed)


if __name__ == "__main__":
    main()
