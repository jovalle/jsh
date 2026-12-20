#!/usr/bin/env bash
# Route one GitHub owner's Git traffic through a dedicated SSH key.
set -euo pipefail

owner=$1
key=$2
shift 2

# Git appends the destination and one remote command after its SSH options.
# Match the actual request so a fork and its upstream can use different keys.
shopt -s nocasematch
request="^git-(upload-pack|receive-pack|upload-archive|lfs-authenticate) '/?([^/]+)/"
if (($# >= 2)); then
  destination=${*: -2:1}
  command=${!#}
  case ${destination} in
    git@github.com | github.com | git@ssh.github.com | ssh.github.com)
      if [[ ${command} =~ ${request} && ${BASH_REMATCH[2]} == "${owner}" ]]; then
        exec ssh -F /dev/null -o StrictHostKeyChecking=yes -o IdentitiesOnly=yes -i "${key}" -l git "$@"
      fi
      ;;
  esac
fi
exec ssh "$@"
