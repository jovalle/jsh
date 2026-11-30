#!/usr/bin/env bash
# List native packages that own desktop application entries.
set -euo pipefail
# shellcheck source=scripts/lib/common.sh
. "${JSH_ROOT:?}/scripts/lib/common.sh" "$@"

case ${1:-} in
  apt)
    dpkg-query -S '/usr/share/applications/*.desktop' 2>/dev/null |
      awk -F ': /' '{gsub(/:[^, ]+/, "", $1); gsub(", ", "\n", $1); print $1}' | sort -u
    ;;
  dnf)
    shopt -s nullglob
    for entry in /usr/share/applications/*.desktop; do
      if owner=$(rpm -qf --qf '%{NAME}\n' "${entry}" 2>/dev/null); then
        printf '%s\n' "${owner}"
      fi
    done | sort -u
    ;;
  *) jsh::fail 'Expected apt or dnf'; exit 2 ;;
esac
