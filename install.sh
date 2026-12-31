#!/usr/bin/env bash
# Bootstrap jsh: core packages, shell plugins, dotfiles, and commands. Configure with make configure.

set -euo pipefail

if [[ ${JSH_INSTALL_CHILD:-0} != 1 ]]; then
  export JSH_SESSION_START=$SECONDS JSH_OUTPUT=plain
fi

jsh::usage() {
  printf '%s\n' 'Usage: ./install.sh [--dry-run] [--update]' \
    '' 'Install core packages and shell plugins, then link dotfiles and the jsh launcher.' \
    'Migrate legacy Git profiles only when no profile file or override is present.' \
    'Apps, agents, and system settings are configured separately with make configure.' \
    '' 'Use --update to update core packages and shell plugins.'
}

# Read every option first.
help=0
for argument in "$@"; do
  case ${argument} in
    --help | -h) help=1 ;;
    --dry-run) export JSH_DRY_RUN=1 ;;
    --update) export JSH_UPDATE=1 ;;
    -*)
      printf 'jsh: unknown option or role: %s\n' "${argument}" >&2
      exit 2
      ;;
    *)
      printf 'jsh: install.sh takes no roles; run make configure %s\n' "${argument}" >&2
      exit 2
      ;;
  esac
done

# Piped bootstrap has no source file; clone first, then use the checked-out installer.
source_path=${BASH_SOURCE[0]:-}
if [[ -z ${source_path} || ! -f ${source_path} || ! -d $(dirname -- "${source_path}")/scripts ]]; then
  target=${JSH_HOME:-${HOME}/.jsh}
  if ((help)); then
    jsh::usage
    exit 0
  fi
  [[ ! -e ${target} && ! -L ${target} ]] || {
    printf 'jsh: %s already exists; run its install.sh\n' "${target}" >&2
    exit 1
  }
  command -v git >/dev/null 2>&1 || {
    printf 'jsh: install Git first\n' >&2
    exit 1
  }
  [[ ${JSH_MIRRORS_ONLY:-0} != 1 ]] || {
    printf 'jsh: GitHub is not an internal mirror; clone jsh from one into %s and run its install.sh\n' \
      "${target}" >&2
    exit 1
  }
  if [[ ${JSH_DRY_RUN:-0} == 1 ]]; then
    printf '+ would clone  %s\n\nPreview complete\nNo settings changed\n' "${target}"
    exit 0
  fi
  export GIT_TERMINAL_PROMPT=0
  git clone --quiet -- https://github.com/jovalle/jsh.git "${target}"
  printf '+ checkout  %s\n' "${target}"
  exec bash "${target}/install.sh" "$@"
fi
# Setup never reads input.
exec </dev/null
JSH_ROOT=$(cd -- "$(dirname -- "${source_path}")" && pwd -P)
export JSH_ROOT
unset source_path

# common.sh parses the arguments it sees; install.sh has already read its own.
set --
# shellcheck source=scripts/lib/common.sh
. "${JSH_ROOT}/scripts/lib/common.sh"
if ((help)); then
  jsh::usage
  exit 0
fi
if [[ ${JSH_INSTALL_CHILD:-0} != 1 ]]; then
  export JSH_PACKAGE_STATE=${JSH_TMP}/packages
  export JSH_REPORT=${JSH_TMP}/report
  mkdir -p "${JSH_REPORT}"
  _JSH_SESSION_OWNER=plain
  action=Install
  [[ ${JSH_UPDATE:-0} != 1 ]] || action=Update
  [[ ${JSH_DRY_RUN} != 1 ]] || action=Preview
  jsh_banner "${action}"
fi

jsh::group core "Bootstrap packages and the checkout link"
jsh::step detect platform
case ${JSH_PLATFORM} in
  darwin) jsh::info "Detected macOS" ;;
  debian) jsh::info "Detected Debian-family Linux" ;;
  rhel) jsh::info "Detected RHEL-family Linux" ;;
  *) jsh::info "Detected Linux" ;;
esac
[[ -z ${JSH_DESKTOP} || ${JSH_DESKTOP} == darwin ]] || jsh::info "Detected desktop: ${JSH_DESKTOP}"

# Remember the old checkout before relinking so its profiles remain discoverable.
previous_checkout=${JSH_ROOT}
if [[ ! ${HOME}/.jsh -ef ${JSH_ROOT} ]]; then
  if [[ -d ${HOME}/.jsh ]]; then
    previous_checkout=$(cd -- "${HOME}/.jsh" && pwd -P)
  fi
  jsh::link "${JSH_ROOT}" "${HOME}/.jsh"
fi

# Base prerequisites come first so every script has jq, curl, and a supported shell.
if jsh::packages core; then :; else
  status=$?
  jsh::session_close "${status}"
  exit "${status}"
fi

# Both bin/git and the privacy hooks prefer checkout-local profiles over XDG.
migrate_git_profiles() {
  local target=${XDG_CONFIG_HOME:-${HOME}/.config}/jsh/git.json legacy staged
  [[ -z ${JSH_GIT_PROFILES+x} ]] || return 0
  [[ ! -e ${JSH_ROOT}/local/git.json && ! -L ${JSH_ROOT}/local/git.json ]] || return 0
  [[ ! -e ${target} && ! -L ${target} ]] || return 0

  for legacy in "${previous_checkout}/local/git.json" "${JSH_ROOT}/conf/git.json" \
    "${previous_checkout}/conf/git.json" "${HOME}/.jsh-bak/conf/git.json"; do
    [[ -f ${legacy} ]] || continue
    jsh::step check "Git profiles"
    if [[ -L ${legacy} || ! -O ${legacy} || ! -r ${legacy} ]]; then
      jsh::notice "Review legacy Git profiles before migrating ${legacy}"
      return
    fi
    if [[ ${JSH_DRY_RUN} == 1 ]] && ! command -v jq >/dev/null 2>&1; then
      jsh::drift "Git profiles would be checked after installing jq"
      return
    fi
    jsh::need jq || return
    # Only migrate the legacy metadata schema. Never log JSON or parser diagnostics.
    if ! jq -se 'length == 1 and (.[0] | keys == ["profiles"]) and
      (.[0].profiles | type == "object" and length > 0 and all(.[];
        type == "object" and length > 0 and (keys - ["name","email","user","ssh_key"] == [])
        and all(.[]; type == "string")))' "${legacy}" >/dev/null 2>&1; then
      jsh::notice "Review invalid or unsupported Git profiles in ${legacy}"
      return
    fi
    jsh::parents "${target}" || return
    if [[ ${JSH_DRY_RUN} != 1 ]]; then
      # Link the private copy into place only if the destination is still absent.
      (
        mkdir -p -- "${target%/*}"
        staged=$(mktemp "${target%/*}/.jsh.XXXXXXXX")
        trap 'rm -f -- "${staged}"' EXIT
        cat -- "${legacy}" >"${staged}"
        ln -- "${staged}" "${target}"
      )
    fi
    jsh::added "Git profiles migrated to ${target}" "Git profiles missing at ${target}"
    return
  done
}
migrate_git_profiles

if [[ ${JSH_INSTALL_CHILD:-0} != 1 ]]; then
  jsh::session_open || :
fi

jsh::group shell "Shell plugins and runtime"
if jsh::run_phase shell bash "${JSH_ROOT}/scripts/shell.sh"; then :; else
  shell_status=$?
  jsh::session_close "${shell_status}"
  exit "${shell_status}"
fi

# Link files individually so unmanaged sibling settings remain intact.
jsh::group links "Dotfiles and commands"
jsh::step link dotfiles
while IFS= read -r -d "" source; do
  relative=${source#"${JSH_ROOT}/dotfiles/"}
  case ${relative} in
    .agents/skills/* | .config/jsh/git.json) continue ;;
    .config/xfce4/*) [[ ${JSH_DESKTOP} == xfce ]] || continue ;;
    .local/share/icons/*) [[ ${JSH_PLATFORM} != darwin ]] || continue ;;
    .config/ghostty/linux.conf) [[ ${JSH_PLATFORM} != darwin ]] || continue ;;
  esac
  jsh::link "${source}" "${HOME}/${relative}"
done < <(find "${JSH_ROOT}/dotfiles" -type f -print0)
jsh::step link commands
[[ ! -x ${JSH_ROOT}/bin/jsh ]] || jsh::link "${JSH_ROOT}/bin/jsh" "${HOME}/.local/bin/jsh"
for source in "${JSH_ROOT}"/bin/*; do
  [[ ${source##*/} != jsh ]] || continue
  destination=${HOME}/.local/bin/${source##*/}
  if [[ -L ${destination} && $(readlink "${destination}") == "${source}" ]]; then
    jsh::run rm -- "${destination}"
    jsh::removed "${destination} unlinked" "${destination} links to a jsh command"
  fi
done

[[ ${JSH_INSTALL_CHILD:-0} != 1 ]] || exit 0
jsh::info 'Run "make configure" to set up apps, agents, and system settings'

jsh::session_close 0
if [[ ${JSH_DRY_RUN} != 1 ]]; then
  if [[ -n ${JSH_RUNTIME_DIR:-} ]]; then
    jsh::info 'Run "jsh reload" to refresh the current runtime'
  else
    jsh::info 'Open a new terminal, or run "jsh reload" in a shell already using jsh'
  fi
fi
