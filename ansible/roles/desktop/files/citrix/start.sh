#!/usr/bin/env bash
# Reserve Ctrl+Alt+Super+Home only on the stock US XFCE X11 layout.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
[[ ${XDG_SESSION_TYPE:-x11} == x11 && -n ${DISPLAY:-} ]] || exit 0
[[ -x ./listen ]] || exit 1
exec 9>"${XDG_RUNTIME_DIR:?}/citrix-workspace.lock"
/usr/bin/flock -n 9 || exit 0

# Keep custom mappings and other layouts intact.
current=$(xkbcomp -w 0 -xkb "$DISPLAY" -)
target=$(xkbcomp -w 0 -xkb us.xkb -)
if [[ $current != "$target" ]]; then
  standard=$(setxkbmap -rules evdev -model pc105 -layout us -option '' -print | xkbcomp -w 0 -xkb - -)
  [[ $current == "$standard" ]] || exit 0
  if ! xkbcomp -w 0 us.xkb "$DISPLAY" || [[ $(xkbcomp -w 0 -xkb "$DISPLAY" -) != "$target" ]]; then
    setxkbmap -rules evdev -model pc105 -layout us -option ''
    exit 1
  fi
fi
exec ./listen "$PWD/workspace.sh"
