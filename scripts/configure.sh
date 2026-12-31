#!/usr/bin/env bash
# Configure apps, agents, and system settings through the Ansible setup roles.

set -euo pipefail

export JSH_SESSION_START=$SECONDS

jsh::usage() {
  if [[ ${JSH_BOOTSTRAP:-0} == 1 ]]; then
    printf '%s\n' 'Usage: jsh update [--dry-run] [--no-sudo] [ROLE ...]' \
      '' 'Refresh shell plugins, links, packages, and settings while keeping apps open.' \
      'Choose roles to limit configuration. Package updates still cover the system.' \
      'Use --dry-run to preview or --no-sudo to skip privileged work.'
    return
  fi
  printf '%s\n' 'Usage: scripts/configure.sh [ROLE ...]' \
    '       scripts/configure.sh [--dry-run] [--update] [--no-sudo] [--list] [ROLE ...]' \
    '' 'With no roles, every setup role runs when the user has admin rights' \
    '(sudo/root on Linux, the admin group on macOS); otherwise only roles that' \
    'run without admin access are selected. Named roles run only those.' \
    'Use --no-sudo to limit configuration to unprivileged roles.' \
    '' 'Use --update to update software; Homebrew updates all installed packages and' \
    'removes deprecated or disabled packages. Configuration remains idempotent.'
}

help=0
list=0
roles=()
for argument in "$@"; do
  case ${argument} in
    --help | -h) help=1 ;;
    --list) list=1 ;;
    --dry-run) export JSH_DRY_RUN=1 ;;
    --no-sudo) export JSH_NO_SUDO=1 ;;
    --update) export JSH_UPDATE=1 ;;
    -*)
      printf '✕ jsh: unknown option or role: %s\n' "${argument}" >&2
      exit 2
      ;;
    *) roles+=("${argument}") ;;
  esac
done

JSH_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
export JSH_ROOT

# common.sh parses the arguments it sees; this script has already read its own.
set --
export JSH_OUTPUT=plain
# shellcheck source=scripts/lib/common.sh
. "${JSH_ROOT}/scripts/lib/common.sh"
jsh::roles >/dev/null || exit 2
if ((list)); then
  jsh::roles
  exit 0
fi
if ((help)); then
  jsh::usage
  printf '\nRoles:\n'
  while IFS=$'\t' read -r name purpose; do
    printf '  %-12s %s\n' "${name}" "${purpose}"
  done < <(jsh::roles table)
  exit 0
fi
for role in ${roles[@]+"${roles[@]}"}; do
  jsh::is_role "${role}" || {
    printf '✕ jsh: unknown option or role: %s\n' "${role}" >&2
    printf '    Run make list roles to see the available roles.\n' >&2
    exit 2
  }
done
[[ ${JSH_BOOTSTRAP:-0} == 1 || -L ${HOME}/.jsh || -d ${HOME}/.jsh ]] || {
  printf 'jsh: run %s/install.sh first\n' "${JSH_ROOT}" >&2
  exit 1
}
export JSH_PACKAGE_STATE=${JSH_TMP}/packages
export JSH_REPORT=${JSH_TMP}/report
mkdir -p "${JSH_REPORT}"
: >"${JSH_REPORT}/events"
: >"${JSH_REPORT}/failures"
: >"${JSH_REPORT}/notices"
_JSH_SESSION_OWNER=plain

action=Configure
[[ ${JSH_UPDATE:-0} != 1 ]] || action=Update
[[ ${JSH_DRY_RUN} != 1 ]] || action=Preview
jsh_banner "${action}"

# Updates include system packages even when the named roles only manage user files.
needs_admin=0
if [[ ${JSH_UPDATE:-0} == 1 || ${#roles[@]} == 0 ]]; then
  needs_admin=1
else
  supported=$(jsh::roles here)
  for role in "${roles[@]}"; do
    if [[ $'\n'${supported}$'\n' == *$'\n'"${role}"$'\n'* ]] && ! jsh::user_role "${role}"; then
      needs_admin=1
      break
    fi
  done
fi
if ((needs_admin && EUID != 0)) && [[ ${JSH_NO_SUDO:-0} != 1 && ${JSH_DRY_RUN} != 1 &&
  -t 0 && -t 1 && -t 2 && -z ${CI:-} ]]; then
  printf '\n'
  if jsh::authorize; then
    jsh::ok "Administrator access granted"
  else
    case $? in 130) exit 130 ;; 143) exit 143 ;; esac
    export JSH_NO_SUDO=1
    jsh::notice "Administrator access unavailable. Retry this command to apply system changes"
  fi
fi
exec </dev/null
if [[ ${JSH_NO_SUDO:-0} == 1 ]]; then
  export HOMEBREW_NO_SUDO=1
fi
jsh::session_open || :

# The launcher validates all options here before either half of an update starts.
if [[ ${JSH_BOOTSTRAP:-0} == 1 ]]; then
  unset JSH_BOOTSTRAP
  JSH_BREW_DEFER=1 JSH_INSTALL_CHILD=1 jsh::run_phase "Shell setup" bash "${JSH_ROOT}/install.sh" --update || exit $?
fi

# Without named roles, select every setup role when the user has admin access.
skip_workstation=0
if [[ ${JSH_NO_SUDO:-0} == 1 ]]; then
  if ((${#roles[@]} == 0)); then
    skip_workstation=1
    while IFS= read -r role; do roles+=("${role}"); done < <(jsh::roles user)
  else
    selected=()
    for role in "${roles[@]}"; do
      if jsh::user_role "${role}"; then
        selected+=("${role}")
      else
        jsh::skipped "${role} without administrator access"
      fi
    done
    roles=(${selected[@]+"${selected[@]}"})
  fi
elif ((${#roles[@]} == 0)); then
  workstation=0
  if [[ ${JSH_PLATFORM} == darwin ]]; then
    [[ ${EUID} != 0 && " $(id -Gn) " == *" admin "* ]] && workstation=1
  elif jsh::admin; then
    workstation=1
  elif [[ " $(id -Gn) " == *' sudo '* || " $(id -Gn) " == *' wheel '* ]]; then
    jsh::notice 'For system settings, run `sudo -v` and then `make configure`'
  fi
  if ((workstation)); then
    while IFS= read -r role; do roles+=("${role}"); done < <(jsh::roles)
  else
    skip_workstation=1
    while IFS= read -r role; do roles+=("${role}"); done < <(jsh::roles user)
  fi
fi
[[ ${JSH_UPDATE:-0} != 1 ]] || export JSH_BREW_DEFER=1

status=0
if ((skip_workstation)); then
  jsh::group configure "Apps, agents, and system settings"
  jsh::skipped "system roles that require administrator access"
fi
if [[ ${JSH_UPDATE:-0} == 1 ]]; then
  jsh::group maintenance "Software updates"
  JSH_BREW_DEFER=0 jsh::packages maintenance || status=1
fi
# Every selected setup role runs in one playbook; the callback owns headers and platform skips.
if ((${#roles[@]})); then
  jsh::run_phase "Host configuration" jsh::playbook "${roles[@]}" || status=1
fi
unset JSH_BREW_DEFER
jsh::session_close "${status}"
exit "${status}"
