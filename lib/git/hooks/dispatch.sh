#!/bin/sh
# Apply global checks before handing off to repository hooks.

hook=${0##*/}
case ${hook} in
  pre-commit | pre-merge-commit | commit-msg | pre-push)
    if profile=$(git config --global --get jsh.privateProfile); then
      checker=$(dirname "$0")/../privacy.py
      if [ "${hook}" = pre-push ]; then
        # Preserve the complete list of ref updates for downstream hooks.
        refs=$(mktemp) || exit
        trap 'rm -f -- "$refs"' EXIT
        cat >"$refs" || exit
        python3 "$checker" "$profile" "$hook" "$@" <"$refs" || exit 1
        exec <"$refs"
        rm -f -- "$refs"
      else
        python3 "$checker" "$profile" "$hook" "$@" || exit 1
      fi
    fi
    ;;
esac
case ${hook} in
  pre-commit | pre-merge-commit)
    # Count renames as a deletion and an addition so moving drafts out stays possible.
    if ! git diff --cached --quiet --no-ext-diff --no-renames --diff-filter=d -- \
      ':(top,glob)**/docs/superpowers/**' ':(top,glob)**/.planning/**'; then
      printf '%s\n' 'Commit blocked: keep docs/superpowers/ and .planning/ drafts outside the repository. Deletions are allowed.' >&2
      exit 1
    fi
    ;;
esac
if [ "${hook}" = commit-msg ] && grep -iqE '^[[:space:]]*co-authored-by[[:space:]]*:' "$1"; then
  printf '%s\n' 'Commit rejected: remove the Co-authored-by trailer.' >&2
  exit 1
fi
# Tracked .githooks are code from the clone, so they run only after `git config jsh.hooks true`.
# core.hooksPath replaces .git/hooks, so also hand off to what pre-commit or git-lfs installed there.
tracked=''
installed=''
if top=$(git rev-parse --show-toplevel 2>/dev/null) && [ -x "${top}/.githooks/${hook}" ] &&
  [ "$(git config --bool jsh.hooks)" = true ]; then
  tracked=${top}/.githooks/${hook}
fi
if common=$(git rev-parse --git-common-dir 2>/dev/null) && [ -x "${common}/hooks/${hook}" ]; then
  installed=${common}/hooks/${hook}
fi
if [ -n "${tracked}" ] && [ -n "${installed}" ]; then
  # Both hooks need the same input: pre-push and post-rewrite read refs from stdin.
  input=$(mktemp) || exit
  cat >"${input}"
  "${tracked}" "$@" <"${input}" && "${installed}" "$@" <"${input}"
  status=$?
  rm -f -- "${input}"
  exit "${status}"
fi
[ -z "${tracked}" ] || exec "${tracked}" "$@"
[ -z "${installed}" ] || exec "${installed}" "$@"
