#!/usr/bin/env bash
# Configure the private Obsidian notes vault and its Git plugin.
set -euo pipefail
# shellcheck source=ansible/helpers/apps.sh
. "${JSH_ROOT:?}/ansible/helpers/apps.sh" "$@"

config=$(app::local obsidian setup.json)
[[ -n ${config} ]] || jsh::skip 'Obsidian vault: no local setup.json'
config_values=$(app::jsonc "${config}" | jq -er '
  if (.parent | type == "string" and test("^(/|~/)[^\\n\\r]+$")) and
     ([.parent_repo, .repo] | all(type == "string" and test("^https://[a-zA-Z0-9.:-]+/[a-zA-Z0-9._/-]+$"))) and
     (.branch | type == "string" and length > 0 and (startswith("-") | not)) then
    .parent, .parent_repo, .repo, .branch
  else error("expected parent, two HTTPS repository URLs without credentials, and branch") end')
{
  IFS= read -r parent
  IFS= read -r parent_repo
  IFS= read -r repo
  IFS= read -r branch
} <<<"${config_values}"
case ${parent} in \~/*) parent=${HOME}/${parent#\~/} ;; esac
git check-ref-format --branch "${branch}" >/dev/null
export GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/usr/bin/false GCM_INTERACTIVE=Never

obsidian::checkout() {
  local add=(submodule add)
  if [[ ! -e ${parent} && ! -L ${parent} ]]; then
    jsh::internet 'Obsidian parent checkout' || return 2
    if [[ ${JSH_DRY_RUN} == 1 ]]; then
      jsh::added 'Obsidian parent repository cloned' 'Obsidian parent checkout is missing'
    else
      jsh::task 'Cloning the Obsidian parent repository' \
        git clone --no-recurse-submodules -- "${parent_repo}" "${parent}" || return 1
      jsh::added 'Obsidian parent repository cloned'
    fi
  fi
  if [[ -d ${parent} ]]; then
    parent=$(cd -- "${parent}" && pwd -P) || return 1
    local root origin registered
    root=$(git -C "${parent}" rev-parse --show-toplevel 2>/dev/null || :)
    origin=$(git -C "${parent}" config --local --get remote.origin.url 2>/dev/null || :)
    if [[ ${root} != "${parent}" || ${origin%.git} != "${parent_repo%.git}" ]]; then
      jsh::fail 'Obsidian parent path is not the configured Git checkout'
      return 1
    fi
    registered=$(git -C "${parent}" ls-files --stage -- notes) || return 1
    if [[ ${registered} == '160000 '* && ${registered} != *$'\n'* ]]; then
      local submodule_url
      submodule_url=$(git -C "${parent}" config -f .gitmodules --get submodule.notes.url || :)
      if [[ ${submodule_url%.git} != "${repo%.git}" ]]; then
        jsh::fail 'The notes submodule points to a different repository'
        return 1
      fi
      if [[ -e ${parent}/notes/.git ]]; then
        obsidian::tracking || return 1
        jsh::ok 'Obsidian notes submodule is present'
        return
      fi
      jsh::internet 'Obsidian notes submodule' || return 2
      if [[ ${JSH_DRY_RUN} != 1 ]]; then
        jsh::task 'Initializing the Obsidian notes submodule' \
          git -C "${parent}" submodule update --init -- notes || return 1
        obsidian::tracking || return 1
      fi
      jsh::added 'Obsidian notes submodule initialized' 'Obsidian notes submodule is uninitialized'
      return
    fi
    if [[ -n ${registered} || -e ${parent}/notes || -L ${parent}/notes ]]; then
      jsh::fail 'The parent checkout already has a different notes path'
      return 1
    fi
    if ! git -C "${parent}" diff --quiet -- .gitmodules; then
      jsh::fail 'Obsidian submodule add would stage existing .gitmodules edits'
      return 1
    fi
    local module
    module=$(git -C "${parent}" rev-parse --path-format=absolute --git-path modules/notes) || return 1
    if [[ -e ${module} || -L ${module} ]]; then
      # Git keeps this repository after git rm. Its configured worktree is missing.
      local retained=(git --git-dir="${module}" --work-tree="${parent}/notes")
      local head
      if [[ -L ${module} ]] || ! origin=$("${retained[@]}" config --local --get remote.origin.url) ||
        [[ ${origin%.git} != "${repo%.git}" || $("${retained[@]}" branch --show-current) != "${branch}" ]] ||
        ! head=$("${retained[@]}" rev-parse --verify HEAD) ||
        [[ ${head} != "$("${retained[@]}" rev-parse --verify "refs/remotes/origin/${branch}")" ]] ||
        ! "${retained[@]}" diff --cached --quiet HEAD ||
        git -C "${parent}" check-ignore -q notes; then
        jsh::fail 'Cannot safely reuse the retained Obsidian notes repository'
        return 1
      fi
      add+=(--force)
    fi
  elif [[ -e ${parent} || -L ${parent} ]]; then
    jsh::fail 'The Obsidian parent path is not a directory'
    return 1
  fi
  jsh::internet 'Obsidian notes submodule' || return 2
  if [[ ${JSH_DRY_RUN} != 1 ]]; then
    jsh::task 'Adding the Obsidian notes submodule' \
      git -C "${parent}" "${add[@]}" --branch "${branch}" -- "${repo}" notes || return 1
    obsidian::tracking || return 1
  fi
  jsh::added 'Obsidian notes submodule added' 'Obsidian notes submodule is missing'
}

obsidian::tracking() {
  local checkout=${parent}/notes origin current upstream
  origin=$(git -C "${checkout}" config --local --get remote.origin.url 2>/dev/null || :)
  if [[ $(git -C "${checkout}" rev-parse --show-toplevel) != "${checkout}" ||
    ${origin%.git} != "${repo%.git}" ]]; then
    jsh::fail 'Obsidian notes checkout points to a different repository'
    return 1
  fi
  current=$(git -C "${checkout}" branch --show-current) || return 1
  # A normal submodule update detaches HEAD. Reattach when the remote already has that commit.
  if [[ -z ${current} ]] &&
    git -C "${checkout}" merge-base --is-ancestor HEAD "refs/remotes/origin/${branch}"; then
    jsh::run git -C "${checkout}" switch --quiet "${branch}" || return 1
    jsh::changed "Obsidian notes switched to ${branch}" "Obsidian notes are on a detached HEAD"
    [[ ${JSH_DRY_RUN} != 1 ]] || return 0
    current=${branch}
  fi
  upstream=$(git -C "${checkout}" rev-parse --abbrev-ref '@{upstream}' 2>/dev/null || :)
  if [[ ${upstream} != "origin/${branch}" || ${current} != "${branch}" ]]; then
    jsh::fail "Obsidian notes must be on ${branch} and track origin/${branch}"
    return 1
  fi
}

obsidian::ignore() {
  local checkout=${parent}/notes exclude desired
  if [[ -n $(git -C "${checkout}" ls-files -- notes/.obsidian notes/.trash) ]]; then
    jsh::fail 'Obsidian settings or trash are already tracked in the notes repository'
    return 1
  fi
  if ! git -C "${checkout}" diff --cached --quiet -- . ':(exclude)notes'; then
    jsh::fail 'The notes checkout has staged changes outside the vault'
    return 1
  fi
  if git -C "${checkout}" check-ignore --quiet -- notes/.obsidian/plugins/obsidian-git/data.json &&
    git -C "${checkout}" check-ignore --quiet -- notes/.trash/check &&
    git -C "${checkout}" check-ignore --quiet -- notes/.DS_Store; then
    jsh::ok 'Obsidian settings, trash, and .DS_Store are ignored'
    return
  fi
  exclude=$(git -C "${checkout}" rev-parse --path-format=absolute --git-path info/exclude)
  desired=${APP_TMP}/exclude
  if [[ -f ${exclude} ]]; then cat "${exclude}" >"${desired}"; fi
  printf '\n/notes/.obsidian/\n/notes/.trash/\n/notes/**/.DS_Store\n' >>"${desired}"
  jsh::file "${desired}" "${exclude}"
  if [[ ${JSH_DRY_RUN} != 1 ]] &&
    ! git -C "${checkout}" check-ignore --quiet -- notes/.obsidian/plugins/obsidian-git/data.json; then
    jsh::fail 'Notes ignore rules override the local Obsidian settings exclusion'
    return 1
  fi
}

obsidian::plugin() {
  local target=$1 asset digest
  local release=https://github.com/Vinzent03/obsidian-git/releases/download/2.44.0
  local assets=()
  while read -r asset digest; do
    if [[ -f ${target}/${asset} && $(jsh::sha256 "${target}/${asset}") == "${digest}" ]]; then
      jsh::ok "Obsidian Git ${asset} is current"
      continue
    fi
    jsh::internet 'Obsidian Git plugin download' || return 2
    if [[ ${JSH_DRY_RUN} == 1 ]]; then
      jsh::added "Obsidian Git ${asset} installed" "Obsidian Git ${asset} needs installation"
      continue
    fi
    app::download "${release}/${asset}" "${APP_TMP}/${asset}" "${digest}" || return 1
    assets+=("${asset}")
  done <<'EOF'
manifest.json 5e00a9693bb8d5b8d4f8f16f86192fdff82cb79f862db34615e59d1fe2bcb069
main.js 9551342c59faeae3b9b991227e5cbcf6c3e3bc8ddb8f6576fb54c9603af57d74
styles.css 0cfd2d250ce97b289bc57cd58debceef4aaa8dd69a71ac9a6d6bf9b05362e81d
EOF
  for asset in ${assets[@]+"${assets[@]}"}; do
    jsh::file "${APP_TMP}/${asset}" "${target}/${asset}" 644 || return 1
  done
}

obsidian::enable() {
  local target=$1 staged=${APP_TMP}/plugins.json
  if [[ -f ${target} ]]; then
    jq -e 'if type != "array" then error("expected a plugin list")
      elif index("obsidian-git") then . else . + ["obsidian-git"] end' "${target}" >"${staged}" || return
    if jq -e 'index("obsidian-git") != null' "${target}" >/dev/null; then
      jsh::ok 'Obsidian Git is enabled in the notes vault'
      return
    fi
  else
    printf '["obsidian-git"]\n' >"${staged}"
  fi
  jsh::file "${staged}" "${target}"
}

obsidian::register() {
  local vault=$1 registry="${HOME}/Library/Application Support/obsidian/obsidian.json" id
  local current=${APP_TMP}/registry.json
  if [[ -f ${registry} ]]; then
    app::jsonc "${registry}" >"${current}"
  else
    printf '{}\n' >"${current}"
  fi
  if jq -e --arg path "${vault}" 'any(.vaults[]?; .path == $path)' "${current}" >/dev/null; then
    jsh::ok 'Obsidian notes vault is registered'
    return
  fi
  printf '%s' "${vault}" >"${APP_TMP}/path"
  id=$(jsh::sha256 "${APP_TMP}/path")
  jq -e --arg path "${vault}" --arg id "${id:0:16}" '
    (.vaults //= {}) | if .vaults[$id] then error("vault ID already exists") else
      .vaults[$id] = {path: $path, ts: (now * 1000 | floor), open: (.vaults | length == 0)} end
  ' "${current}" >"${APP_TMP}/vaults.json"
  jsh::file "${APP_TMP}/vaults.json" "${registry}"
}

status=0
obsidian::checkout || status=$?
if ((status == 2)); then exit 0; elif ((status)); then exit "${status}"; fi
vault=${parent}/notes/notes
preferences=${vault}/.obsidian
plugin=${preferences}/plugins/obsidian-git
for path in "${vault}" "${preferences}" "${preferences}/plugins" "${plugin}"; do
  if [[ -L ${path} ]]; then
    jsh::fail "Obsidian vault setup refuses a symbolic link: ${path}"
    exit 1
  fi
done
if [[ -e ${parent}/notes/.git ]]; then obsidian::ignore; fi
obsidian::plugin "${plugin}" || status=$?
if ((status == 2)); then exit 0; elif ((status)); then exit "${status}"; fi
source_dir=${BASH_SOURCE[0]%/*}
settings=${source_dir}/settings.json
git_binary=${plugin}/git.sh
# Obsidian Git migrates gitPath into device storage and removes it from data.json.
if [[ ! -x ${git_binary} ]]; then
  jq --arg path "${git_binary}" '.gitPath = $path' "${settings}" >"${APP_TMP}/settings.json"
  settings=${APP_TMP}/settings.json
fi
app::json "${settings}" "${plugin}/data.json"
jsh::file "${source_dir}/git.sh" "${git_binary}" 755
obsidian::enable "${preferences}/community-plugins.json"
obsidian::register "${vault}"
