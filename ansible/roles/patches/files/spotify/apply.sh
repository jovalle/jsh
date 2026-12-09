#!/usr/bin/env bash
# Use Spotifi's main branch to patch Spotify.
set -euo pipefail
# shellcheck source=scripts/lib/common.sh
. "${JSH_ROOT:?}/scripts/lib/common.sh" "$@"

repo=${1:?Spotifi repository is required}
checkout=${XDG_CACHE_HOME:-${HOME}/.cache}/jsh/spotifi/main
export GIT_TERMINAL_PROMPT=0 GIT_OPTIONAL_LOCKS=0

clone() (
  stage=$(mktemp -d "${checkout%/*}/.clone.XXXXXXXX")
  trap 'if [[ -d ${stage} ]]; then rm -r -- "${stage}"; fi' EXIT
  git clone --quiet --single-branch --branch main -- "${repo}" "${stage}"
  if [[ ! -f ${stage}/bin/spotifi ]]; then
    printf '%s\n' "Spotifi main has no bin/spotifi launcher" >&2
    return 1
  fi
  mv -- "${stage}" "${checkout}"
)

if [[ ! -e ${checkout} && ! -L ${checkout} ]]; then
  jsh::internet "Spotifi checkout" || exit 0
  if [[ ${JSH_DRY_RUN} == 1 ]]; then
    jsh::added "Spotifi checkout" "Spotifi checkout is missing. Spotify patch status is unknown"
    exit 0
  fi
fi

lockfile=${checkout%/*}/lock
if [[ ${JSH_DRY_RUN} != 1 || -f ${lockfile} ]]; then
  lock=flock
  if [[ ${JSH_PLATFORM} == darwin ]]; then
    lock=lockf
  fi
  jsh::need "${lock}"
  if [[ ${JSH_DRY_RUN} == 1 ]]; then
    exec 9<"${lockfile}"
  else
    mkdir -p -- "${checkout%/*}"
    exec 9>>"${lockfile}"
  fi
  "${lock}" 9
fi

if [[ ! -e ${checkout} && ! -L ${checkout} ]]; then
  jsh::internet "Spotifi checkout" || exit 0
  jsh::task "Cloning Spotifi" clone
  jsh::added "Spotifi checkout"
elif [[ -L ${checkout} || ! -d ${checkout}/.git ]] ||
  ! actual=$(git -C "${checkout}" rev-parse --verify HEAD) ||
  ! branch=$(git -C "${checkout}" symbolic-ref --quiet --short HEAD) ||
  ! origin=$(git -C "${checkout}" config --local --get remote.origin.url) ||
  ! changes=$(git -C "${checkout}" status --porcelain --untracked-files=all) ||
  [[ ${branch} != main || ${origin} != "${repo}" || -n ${changes} ]] ||
  ! git -C "${checkout}" merge-base --is-ancestor "${actual}" refs/remotes/origin/main; then
  jsh::fail "Spotifi checkout at ${checkout} is invalid or has local changes"
  exit 1
elif [[ ${JSH_DRY_RUN} != 1 && ${JSH_MIRRORS_ONLY} != 1 ]]; then
  jsh::task "Updating Spotifi" git -C "${checkout}" pull --quiet --ff-only \
    --no-rebase --no-autostash --no-recurse-submodules origin main
  updated=$(git -C "${checkout}" rev-parse --verify HEAD)
  if [[ ${updated} != "${actual}" ]]; then
    jsh::changed "Spotifi checkout updated"
  fi
fi

if [[ ! -f ${checkout}/bin/spotifi ]]; then
  jsh::fail "Spotifi checkout is missing its launcher"
  exit 1
fi

args=(python3 -B "${checkout}/bin/spotifi" configure --managed)
if [[ ${JSH_MIRRORS_ONLY} == 1 ]]; then
  args+=(--offline)
fi

spotifi() {
  "${args[@]}" >"${JSH_TMP}/spotifi"
}

if [[ ${JSH_DRY_RUN} == 1 ]]; then
  args+=(--dry-run)
  if ! spotifi </dev/null; then
    jsh::fail "Spotifi could not inspect Spotify"
    exit 1
  fi
else
  jsh::task "Configuring Spotify with Spotifi" spotifi
fi

status=$(<"${JSH_TMP}/spotifi")
case ${status} in
  current) jsh::ok "Spotify patches are current" ;;
  drift) jsh::changed "Spotify patches applied" "Spotify patches are pending" ;;
  changed) jsh::changed "Spotify patches applied" ;;
  changed-restart)
    jsh::changed "Spotify patches applied"
    jsh::notice "restart Spotify to load its patches"
    ;;
  missing-spotify) jsh::skipped "Spotifi: Spotify is not installed" ;;
  missing-spicetify) jsh::skipped "Spotifi: Spicetify is not installed" ;;
  missing-offline-assets) jsh::skipped "Spotifi: pinned Marketplace files are not available offline" ;;
  missing-prefs) jsh::notice 'open Spotify and sign in, then run `make configure patches`' ;;
  needs-write-access) jsh::notice 'grant your user write access to the Spotify app files, then run `make configure patches`' ;;
  *)
    jsh::fail "Spotifi returned an unexpected status (${status})"
    exit 1
    ;;
esac
