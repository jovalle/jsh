#!/usr/bin/env bash
# Package-manager handlers for scripts/packages.sh: Homebrew, App Store, apt, and dnf.
# shellcheck disable=SC2154 # JSH_PLATFORM and JSH_DRY_RUN come from common.sh, which callers source first.
# shellcheck disable=SC2312 # Substitutions here are checked by the caller's `|| return` or fail closed.

export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_INSTALL_UPGRADE=1
export HOMEBREW_NO_ENV_HINTS=1 SUDO_ASKPASS=/usr/bin/false GIT_TERMINAL_PROMPT=0
[[ ${JSH_KEEP_APPS:-0} != 1 ]] || export HOMEBREW_NO_UPGRADE_QUIT_CASKS=1

# An upgraded cask app that is still open keeps running the previous version.
jsh::brew_running() {
  local name=$1 app
  while IFS= read -r app; do
    [[ -n ${app} ]] || continue
    # shellcheck disable=SC2009 # pgrep has no fixed-string match; app names can hold regex characters.
    if ps -axo comm= | grep -F -- "/${app}/Contents/MacOS/" >/dev/null; then
      jsh::notice "restart ${app%.app} to use the updated version"
    fi
  done < <(brew info --json=v2 --cask "${name}" 2>/dev/null |
    jq -r '.casks[].artifacts[] | .app? // empty | (map(objects | .target) + map(strings))[0] | split("/") | last')
}

# Usage: jsh::brew_caveats NAME... Report caveats from the last task's Homebrew output, one
# notice per paragraph, skipping the shell-completion and Emacs paths most packages print.
# Indented lines under a lead-in ending in ":" (commands, URLs, settings) become code spans.
jsh::brew_caveats() {
  local caveat
  while IFS= read -r caveat; do
    [[ -z ${caveat} ]] || jsh::notice "${caveat}"
  done < <(jsh::task_text <"${JSH_TASK_LOG:?}" | awk -v names="$*" '
    function mentions(text, name, rest, at, before, after) {
      rest = text
      while ((at = index(rest, name)) > 0) {
        before = (at > 1) ? substr(rest, at - 1, 1) : ""
        after = substr(rest, at + length(name), 1)
        if (before !~ /[[:alnum:]@._+\/-]/ && after !~ /[[:alnum:]@_+\/-]/) return 1
        rest = substr(rest, at + 1)
      }
      return 0
    }
    # mise describes shell activation in prose alongside backtick-quoted examples.
    function activation(text, result, word) {
      while (match(text, /`[^`]+`|[^[:space:]]+/)) {
        word = substr(text, RSTART, RLENGTH)
        result = result substr(text, 1, RSTART - 1)
        result = result (word ~ /^(fish|bash|zsh|mise)$/ ? "`" word "`" : word)
        text = substr(text, RSTART + RLENGTH)
      }
      return result text
    }
    function flush(line) {
      line = para
      para = ""; lead = 0; values = 0
      if (line == "") return
      if (!mentions(line, pkg)) line = pkg ": " line
      if (pkg == "mise") line = activation(line)
      if (!(line in seen)) { seen[line] = 1; out[++total] = line }
    }
    BEGIN {
      count = split(names, list, " ")
      for (i = 1; i <= count; i++) { sub(/.*\//, "", list[i]); known[list[i]] = 1 }
      single = (count == 1) ? list[1] : ""
    }
    $0 == "==> Caveats" { flush(); section = 1; pkg = single; paths = 0; next }
    section && /^(==> |Warning: |Error: )/ {
      flush()
      title = substr($0, 5)
      if ($0 ~ /^==> / && (title in known)) { pkg = title; paths = 0 }
      else section = 0
      next
    }
    !section || pkg == "" { next }
    / ha(s|ve) been installed to:$/ { flush(); paths = 1; next }
    paths && /^[ \t]/ { next }
    { paths = 0 }
    /^[ \t]*$/ { flush(); next }
    lead && /^[ \t]/ {
      gsub(/^[ \t]+|[ \t]+$/, "")
      para = para " " ($0 ~ /`/ ? $0 : "`" $0 "`")
      values = 1
      next
    }
    {
      if (values) flush()
      gsub(/^[ \t]+|[ \t]+$/, "")
      para = (para == "" ? "" : para " ") $0
      lead = ($0 ~ /:$/)
    }
    END { flush(); for (i = 1; i <= total; i++) print out[i] }')
}

jsh::package_listed() {
  local listing=$1 expected=$2 mode=${3:-} item
  while IFS= read -r item; do
    [[ -n ${item} ]] || continue
    if [[ ${item} == "${expected}" ]]; then return 0; fi
    if [[ ${mode} == native && ${item%%:*} == "${expected}" ]]; then return 0; fi
  done <<<"${listing}"
  return 1
}

jsh::refresh() {
  local manager=$1 directory=${JSH_PACKAGE_STATE:-${JSH_TMP}}/refresh
  shift
  [[ ! -f ${directory}/${manager} ]] || return 0
  jsh::task "$@" || return
  mkdir -p -- "${directory}"
  : >"${directory}/${manager}"
}

# Homebrew refuses to lock or write its trust store in a group-writable directory.
jsh::brew_trust_directory() {
  local directory mode
  if [[ -n ${XDG_CONFIG_HOME:-} ]]; then
    directory=${XDG_CONFIG_HOME}/homebrew
  else
    directory=${HOME}/.homebrew
  fi
  [[ -d ${directory} && ! -L ${directory} && -O ${directory} ]] || return 0
  if [[ ${JSH_PLATFORM} == darwin ]]; then
    mode=$(stat -f '%Lp' "${directory}") || return
  else
    mode=$(stat -c '%a' "${directory}") || return
  fi
  if (( (8#${mode} & 8#022) != 0 )); then
    case ${directory} in -*) directory=./${directory} ;; *) ;; esac
    jsh::run chmod go-w "${directory}" || return
    jsh::changed "${directory} is not group-writable" "${directory} is group-writable"
  fi
}

jsh::brew_update() {
  local kind=$1 flag=$2 listing metadata name dependents item keep count restart_syncthing status=0
  local directory=${JSH_PACKAGE_STATE:-${JSH_TMP}}/brew
  local privileged='' retry
  local -a outdated=() retired=() needed=() failed=() pending=()
  [[ ! -f ${directory}/${kind} ]] || return 0
  jsh::refresh brew "Checking Homebrew updates" brew update --quiet || return
  jsh::need jq || return
  jsh::status "Inspecting installed Homebrew ${kind}"
  metadata=$(brew info --json=v2 --installed) || return
  if [[ ${kind} == casks ]]; then
    listing=$(brew outdated --cask --greedy-auto-updates --quiet) || return
    # Homebrew can uninstall the old version before a privileged installer fails.
    privileged=$(jq -r '
      .casks[] | select(any(.artifacts[]? | objects;
        has("pkg") or has("keyboard_layout")
        or any(.installer, .uninstall | .. | objects; .sudo == true or has("pkgutil"))))
      | .token' <<<"${metadata}") || return
    metadata=$(jq -r ".casks[] | select(.deprecated or .disabled) | .token" <<<"${metadata}") || return
  else
    listing=$(brew outdated --formula --quiet) || return
    metadata=$(jq -r ".formulae[] | select(.deprecated or .disabled) | .full_name" <<<"${metadata}") || return
  fi
  while IFS= read -r name; do
    [[ -n ${name} ]] || continue
    retired+=("${name}")
    if [[ ${JSH_DRY_RUN} != 1 && -n ${privileged} ]] &&
      jsh::package_listed "${privileged}" "${name##*/}" && ! jsh::admin; then
      jsh::notice "Removing ${name} requires administrator access. Run \`sudo -v\` and then \`jsh update\`"
      continue
    fi
    if [[ ${kind} == formulae ]]; then
      dependents=$(brew uses --installed "${name}") || return
      if [[ -n ${dependents} ]]; then
        needed=()
        while IFS= read -r item; do
          [[ -z ${item} ]] || needed+=("${item##*/}")
        done <<<"${dependents}"
        keep=
        count=0
        for item in "${needed[@]}"; do
          ((count < 3)) || break
          if [[ -n ${keep} ]]; then keep+=", "; fi
          keep+=${item}
          ((count += 1))
        done
        if ((${#needed[@]} > 3)); then keep+=", +$((${#needed[@]} - 3))"; fi
        jsh::info "Keeping ${name}: needed by ${keep}"
        continue
      fi
    fi
    if jsh::task "Removing deprecated Homebrew package: ${name}" brew uninstall "${flag}" "${name}"; then
      jsh::removed "${name} removed" "${name} is deprecated"
    else
      status=1
    fi
  done <<<"${metadata}"
  while IFS= read -r name; do
    [[ -n ${name} ]] || continue
    [[ ${kind}:${name} != casks:sublime-text ]] || continue
    local skip=0 retired_name
    for retired_name in ${retired[@]+"${retired[@]}"}; do
      [[ ${retired_name} != "${name}" && ${retired_name##*/} != "${name}" ]] || skip=1
    done
    ((skip)) || outdated+=("${name}")
  done <<<"${listing}"
  for name in ${outdated[@]+"${outdated[@]}"}; do
    if [[ ${JSH_DRY_RUN} != 1 && -n ${privileged} ]] &&
      jsh::package_listed "${privileged}" "${name##*/}" && ! jsh::admin; then
      pending+=("${name}")
      continue
    fi
    restart_syncthing=0
    # Replacing the formula does not reload an already-running daemon.
    if [[ ${kind} == formulae && ${name##*/} == syncthing && ${JSH_DRY_RUN} != 1 ]] &&
      brew services info syncthing --json 2>/dev/null |
      jq -e 'any(.[]; .running == true and .registered == true)' >/dev/null; then
      restart_syncthing=1
    fi
    if jsh::task "Homebrew upgrade for ${name}" brew upgrade --no-ask "${flag}" "${name}"; then
      jsh::changed "${name} upgraded" "${name} is outdated"
      if [[ ${JSH_DRY_RUN} != 1 ]]; then
        jsh::brew_caveats "${name}"
        [[ ${kind} != casks || ${JSH_KEEP_APPS:-0} != 1 ]] || jsh::brew_running "${name}"
      fi
      if ((restart_syncthing)); then
        jsh::task "Restarting Syncthing after upgrade" brew services restart syncthing || status=1
      fi
    else
      # Authorization may expire while Homebrew downloads the installer.
      if [[ ${kind} == casks ]] && grep -Eq '^sudo: (a password is required|no password was provided)' "${JSH_TASK_LOG}"; then
        pending+=("${name}")
      else
        failed+=("${name}")
      fi
      status=1
    fi
  done
  if ((${#pending[@]})); then
    printf -v retry ' %q' "${pending[@]}"
    jsh::notice "Homebrew needs administrator access. Run \`sudo -v\` and then \`brew upgrade ${flag}${retry}\`"
  fi
  if ((${#failed[@]})); then
    printf -v retry ' %q' "${failed[@]}"
    jsh::notice "Retry with \`brew upgrade ${flag}${retry}\`"
  fi
  if ((status == 0 && ${#pending[@]} == 0)); then
    if ((${#retired[@]} + ${#outdated[@]} == 0)); then
      jsh::ok "Homebrew ${kind} are up to date"
    fi
    mkdir -p -- "${directory}"
    : >"${directory}/${kind}"
  fi
  return "${status}"
}

jsh::brew() {
  local kind=$1 name listing flag=--formula status=0 object directory
  local -a missing=()
  shift
  [[ ${JSH_UPDATE:-0} != 1 || ${JSH_BREW_DEFER:-0} != 1 || ${kind} == taps ]] || return 0
  if [[ ${JSH_UPDATE:-0} == 1 && ${kind} != taps ]]; then
    directory=${JSH_PACKAGE_STATE:-${JSH_TMP}}/brew
    [[ ! -f ${directory}/${kind} ]] || return 0
  fi
  case ${kind} in
    formulae) object="Homebrew formulae" ;;
    casks) object="Homebrew casks" ;;
    taps) object="Homebrew taps" ;;
    *) object="Homebrew ${kind}" ;;
  esac
  if [[ ${kind} == casks && ${JSH_PLATFORM} != darwin ]]; then
    jsh::skipped "Homebrew casks: macOS only"
    return 0
  fi
  jsh::internet "${object}" || return 0
  jsh::step check "${object}"
  [[ ${kind} != casks ]] || flag=--cask
  if ! command -v brew >/dev/null 2>&1; then
    [[ ${JSH_PLATFORM} != darwin ]] || {
      jsh::fail "Install Homebrew first: https://brew.sh"
      return 1
    }
    jsh::notice "Homebrew is unavailable; shared Homebrew tools were skipped"
    return 0
  fi
  jsh::brew_trust_directory || return
  if [[ ${kind} == taps ]]; then
    listing=$(brew tap) || return
    for name in "$@"; do
      if jsh::package_listed "${listing}" "${name}"; then
        jsh::ok "${name} is tapped"
      else
        jsh::task "Tapping ${name}" brew tap "${name}" || return
        jsh::added "${name} tapped" "${name} is not tapped"
      fi
    done
    return 0
  fi
  if [[ ${JSH_UPDATE:-0} == 1 ]]; then
    jsh::brew_update "${kind}" "${flag}"
    return
  fi
  listing=$(brew list "${flag}" -1) || return
  for name in "$@"; do
    if jsh::package_listed "${listing}" "${name##*/}" ||
      [[ ${kind}:${name} == casks:sublime-text && -d "/Applications/Sublime Text.app" ]]; then
      jsh::ok "${name} is installed"
    elif [[ ${kind} == casks ]] && brew list --cask --versions "${name}" >/dev/null 2>&1; then
      jsh::ok "${name} is installed"
    elif [[ ${kind} != casks ]] && brew list --versions "${name}" >/dev/null 2>&1; then
      jsh::ok "${name} is installed"
    else
      missing+=("${name}")
    fi
  done
  ((${#missing[@]})) || return 0
  if ! jsh::task --retryable "Homebrew install: ${missing[*]}" brew install "${flag}" "${missing[@]}"; then
    for name in "${missing[@]}"; do
      if jsh::task "Homebrew install: ${name}" brew install "${flag}" "${name}"; then
        jsh::added "${name} installed" "${name} is not installed"
        [[ ${JSH_DRY_RUN} == 1 ]] || jsh::brew_caveats "${name}"
      else
        status=1
      fi
    done
    return "${status}"
  fi
  for name in "${missing[@]}"; do
    jsh::added "${name} installed" "${name} is not installed"
  done
  [[ ${JSH_DRY_RUN} == 1 ]] || jsh::brew_caveats "${missing[@]}"
}

# App Store apps such as Xcode; mas drops root for the download and needs a signed-in Apple Account.
jsh::mas() {
  local listing id name status=0
  [[ ${JSH_UPDATE:-0} == 1 && ${JSH_PLATFORM} == darwin ]] || return 0
  if [[ ${JSH_NO_SUDO:-0} == 1 ]]; then
    jsh::skipped "App Store updates without administrator access"
    return 0
  fi
  jsh::internet "App Store apps" || return 0
  jsh::step check "App Store apps"
  if ! command -v mas >/dev/null 2>&1; then
    jsh::skipped "App Store apps: mas is unavailable"
    return 0
  fi
  jsh::need jq || return
  listing=$(mas outdated --json | jq -r "[.adamID, .name] | @tsv") || return
  if [[ -z ${listing} ]]; then
    jsh::ok "App Store apps are up to date"
    return 0
  fi
  if [[ ${JSH_DRY_RUN} != 1 ]] && ! jsh::admin; then
    jsh::notice 'For App Store updates, run `sudo -v` and then `jsh update`'
    return 0
  fi
  while IFS=$'\t' read -r id name; do
    [[ ${id} =~ ^[0-9]+$ ]] || continue
    if jsh::task "App Store update: ${name}" jsh::root mas update "${id}"; then
      jsh::changed "${name} upgraded" "${name} is outdated"
    else
      status=1
    fi
  done <<<"${listing}"
  return "${status}"
}

jsh::native() {
  local manager=$1 name listing="" installed="" installed_rows="" item state root=1 status=0 is_outdated
  local -a missing=() upgrades=()
  shift
  if [[ ${JSH_NO_SUDO:-0} == 1 ]]; then
    jsh::skipped "${manager} packages without administrator access"
    return 0
  fi
  jsh::step check "${manager} packages"
  if [[ ${manager} == apt ]]; then
    installed_rows=$(dpkg-query -W '-f=${binary:Package}\t${db:Status-Status}\n' 2>/dev/null || true)
    while IFS=$'\t' read -r item state; do
      [[ ${state} != installed ]] || installed+=${installed:+$'\n'}${item}
    done <<<"${installed_rows}"
  else
    installed=$(rpm -qa --qf "%{NAME}\n") || return
  fi
  if [[ ${JSH_DRY_RUN} != 1 ]] && ! jsh::admin; then
    if [[ ${JSH_UPDATE:-0} == 1 ]]; then
      for name in "$@"; do
        if jsh::package_listed "${installed}" "${name}" native; then
          jsh::ok "${name} is installed"
        else
          jsh::drift "${name} is not installed"
        fi
      done
      jsh::notice "For ${manager} updates, run \`sudo -v\` and then \`jsh update\`"
      return 0
    fi
    root=0
  fi
  if [[ ${JSH_UPDATE:-0} == 1 ]]; then
    if [[ ${manager} == apt ]]; then
      jsh::refresh apt "Checking apt updates" jsh::root env DEBIAN_FRONTEND=noninteractive apt-get update || return
      listing=$(apt list --upgradable 2>/dev/null) || return
    else
      jsh::refresh dnf "Refreshing dnf" jsh::root dnf makecache -y || return
      listing=$(dnf --cacheonly check-update -q) || status=$?
      [[ ${status} == 0 || ${status} == 100 ]] || return "${status}"
      status=0
    fi
  fi
  for name in "$@"; do
    if ! jsh::package_listed "${installed}" "${name}" native; then
      if [[ ${JSH_UPDATE:-0} == 1 ]]; then
        jsh::drift "${name} is not installed"
      else
        missing+=("${name}")
      fi
      continue
    fi
    if [[ ${JSH_UPDATE:-0} != 1 ]]; then
      jsh::ok "${name} is installed"
      continue
    fi
    is_outdated=0
    while IFS= read -r item; do
      if [[ ${manager} == apt ]]; then
        item=${item%%/*}
      else
        item=${item%%[[:space:]]*}
        item=${item%.*}
      fi
      [[ ${item} != "${name}" ]] || is_outdated=1
    done <<<"${listing}"
    if ((is_outdated)); then upgrades+=("${name}"); else jsh::ok "${name} is installed"; fi
  done
  if ((${#missing[@]})); then
    if ((root == 0)); then
      for name in "${missing[@]}"; do jsh::drift "${name} is not installed"; done
      jsh::notice "Install with sudo: \`${manager} install ${missing[*]}\`"
      return 1
    fi
    if [[ ${manager} == apt ]]; then
      jsh::refresh apt "Refreshing apt" jsh::root env DEBIAN_FRONTEND=noninteractive apt-get update || return
      jsh::task "Installing apt packages: ${missing[*]}" jsh::root env DEBIAN_FRONTEND=noninteractive apt-get install --no-upgrade -y -- "${missing[@]}" || return
    else
      jsh::task "Running dnf install: ${missing[*]}" jsh::root dnf install -y -- "${missing[@]}" || return
    fi
    for name in "${missing[@]}"; do
      jsh::added "${name} installed" "${name} is not installed"
    done
  fi
  ((${#upgrades[@]})) || return 0
  if [[ ${manager} == apt ]]; then
    jsh::task "Updating apt packages: ${upgrades[*]}" jsh::root env DEBIAN_FRONTEND=noninteractive apt-get install --only-upgrade -y -- "${upgrades[@]}" || return
  else
    jsh::task "Running dnf upgrade: ${upgrades[*]}" jsh::root dnf upgrade -y -- "${upgrades[@]}" || return
  fi
  for name in "${upgrades[@]}"; do
    jsh::changed "${name} upgraded" "${name} is outdated"
  done
}
