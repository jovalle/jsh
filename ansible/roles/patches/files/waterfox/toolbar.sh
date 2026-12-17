#!/usr/bin/env bash
# Keep policy-pinned Waterfox extensions in toolbar order.
set -euo pipefail
selected=${1:?}
shift
# shellcheck source=scripts/lib/common.sh
. "${JSH_ROOT:?}/scripts/lib/common.sh" "$@"
APP_TMP=$(jsh::temp)
cat >"${APP_TMP}/desired.json"
# default_area only places unseen widgets. Reconcile existing placements in policy order.
toolbar() {
  local layout
  layout=$(grep -m1 '^user_pref("browser.uiCustomization.state", ' "${selected}/prefs.js" 2>/dev/null) || return 1
  layout=$(jq -Rr --slurpfile policy "${APP_TMP}/desired.json" '
    def widgets($area): [$policy[0].ExtensionSettings // {} | to_entries[]
      | select(.value.default_area == $area)
      | (.key | ascii_downcase | gsub("[^a-z0-9_-]"; "_")) + "-browser-action"];
    widgets("navbar") as $pinned
    | widgets("menupanel") as $menu
    | capture("^user_pref\\(\"browser\\.uiCustomization\\.state\", (?<value>.*)\\);$").value | fromjson | fromjson
    | .placements |= map_values(. - $pinned - $menu)
    | .placements["nav-bar"] += $pinned
    | .placements["unified-extensions-area"] += $menu
    | "user_pref(\"browser.uiCustomization.state\", \(tojson | tojson));"' <<<"${layout}") || return 1
  layout=${layout} awk 'index($0, "user_pref(\"browser.uiCustomization.state\", ") == 1 { $0 = ENVIRON["layout"] } { print }' \
    "${selected}/prefs.js" >"${APP_TMP}/prefs.js"
  ! cmp -s "${APP_TMP}/prefs.js" "${selected}/prefs.js"
}

toolbar || exit 0
if [[ ${JSH_TOOLBAR_PROBE:-0} == 1 ]]; then
  printf "pending\n"
elif [[ ${JSH_KEEP_APPS:-0} == 1 ]] && pgrep -u "$(id -u)" -x "waterfox|waterfox-bin|Waterfox" >/dev/null; then
  jsh::notice "quit Waterfox, then run \`jsh update\` to pin its toolbar extensions"
else
  jsh::file "${APP_TMP}/prefs.js" "${selected}/prefs.js"
fi
