<p align="center">
  <img src="assets/terminal.png" alt="jsh" width="500">
</p>

<p align="center">Life in the shell automated</p>

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/jovalle/jsh/main/install.sh | bash
```

## Syncthing

The `syncthing` role keeps Git metadata local to each device. Normal jsh
configuration and updates run it without admin rights. To apply just this role,
run `scripts/configure.sh syncthing` on each device with Syncthing running.
Use `scripts/configure.sh --dry-run syncthing` to preview the changes.

Setup puts `.git` before other patterns in each folder's local `.stignore`
and in Syncthing's new folder defaults. It preserves existing rules and requests
a rescan of each changed, active folder. A paused folder picks up the rule when
it resumes. If Syncthing is stopped, rerun setup after starting it to update
the defaults.

The rule covers repositories at any depth, including worktree and submodule
`.git` files. Working files such as `.gitignore` still sync under your existing
rules. Keep an independent clone on each machine and use Git to exchange commits.
