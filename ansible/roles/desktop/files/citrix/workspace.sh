#!/usr/bin/env bash
# Open Citrix on XFCE Workspace 2 or toggle between workspaces 1 and 2.
set -euo pipefail

# X11 numbers workspaces from zero.
enter() {
  local attempt
  if [[ $(xprop -root -notype _NET_CURRENT_DESKTOP) == '_NET_CURRENT_DESKTOP = 1' ]]; then
    return 0
  fi
  wnckprop --workspace=1 --activate || return 1
  # Wait for XFCE before starting the client or restoring its window.
  for ((attempt = 0; attempt < 20; attempt++)); do
    [[ $(xprop -root -notype _NET_CURRENT_DESKTOP) == '_NET_CURRENT_DESKTOP = 1' ]] && return 0
    sleep 0.05
  done
  return 1
}

restore() {
  local id properties
  while read -r id; do
    [[ ${id} =~ ^[0-9]+$ ]] || continue
    properties=$(xprop -id "${id}" -notype _NET_WM_DESKTOP _NET_WM_WINDOW_TYPE 2>/dev/null) || continue
    [[ ${properties} == *'_NET_WM_DESKTOP = 1'$'\n'* ]] || continue
    [[ ${properties} == *'_NET_WM_WINDOW_TYPE_NORMAL'* ]] || continue
    wnckprop --window="${id}" --unminimize --activate
    return 0
  done < <(wnckprop --class=Wfica --list 2>/dev/null | cut -d: -f1)
}

case ${1-} in
  toggle)
    if [[ $(xprop -root -notype _NET_CURRENT_DESKTOP) == '_NET_CURRENT_DESKTOP = 1' ]]; then
      exec wnckprop --workspace=0 --activate
    fi
    enter && restore
    ;;
  open)
    [[ $# == 2 ]] || exit 2
    # Launch normally even if the workspace is unavailable.
    enter || true
    exec /opt/Citrix/ICAClient/wfica.sh "$2"
    ;;
  *) exit 2 ;;
esac
