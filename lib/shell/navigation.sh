#!/usr/bin/env bash
# Project navigation and the existing path|visits|hour database, shared by Bash and Zsh.
# shellcheck disable=SC2154 # JSH, GIT_BASE and output helpers come from the interactive rc.

_j_abspath() (
  local -a quiet=()
  # Internal path resolution must not restart Zsh's directory-tracking hooks.
  [[ -z ${ZSH_VERSION:-} ]] || quiet=(-q)
  CDPATH='' builtin cd "${quiet[@]}" -P -- "$1" && pwd -P
)

# Jump between projects and stacks by frecency; `projects` summarizes their repos.

if [[ -z ${J_DATA:-} ]]; then
  J_DATA=${XDG_STATE_HOME:-${HOME}/.local/state}/jsh/j.db
  [[ ! -f ${JSH}/local/j.db || -f ${J_DATA} ]] || J_DATA=${JSH}/local/j.db
fi
J_EXCLUDE=${J_EXCLUDE:-${HOME}}
J_PATHS=${J_PATHS-${GIT_BASE:-${HOME}/Projects}}
J_STACKS=${J_STACKS:-${HOME}/Stacks}
_J_DECAY=0.99
_J_MIN_SCORE=0.01
_J_PREV_DIR=${_J_PREV_DIR:-}
_J_CODE_CMD=${_J_CODE_CMD:-}

_j_lowercase() {
  printf '%s' "$1" | LC_ALL=C command tr '[:upper:]' '[:lower:]'
}

_j_find_code() {
  [[ -n ${_J_CODE_CMD} ]] && {
    printf '%s' "${_J_CODE_CMD}"
    return 0
  }

  local candidate
  for candidate in /opt/homebrew/bin/code /usr/local/bin/code /usr/bin/code; do
    if [[ -x ${candidate} ]]; then
      _J_CODE_CMD=${candidate}
      printf '%s' "${candidate}"
      return 0
    fi
  done

  if has code; then
    _J_CODE_CMD=$(command -v code)
    printf '%s' "${_J_CODE_CMD}"
    return 0
  fi

  return 1
}

_j_open_code_path() {
  local target=${1:-.} code_command
  code_command=$(_j_find_code)
  if [[ -n ${code_command} ]]; then
    command "${code_command}" "${target}"
  elif [[ ${OSTYPE:-} == darwin* ]]; then
    command open -a 'Visual Studio Code' "${target}"
  else
    jsh::fail 'VS Code command not found.'
    return 1
  fi
}

_j_ensure_dir() {
  local data_dir=${J_DATA%/*}
  [[ ${data_dir} != "${J_DATA}" ]] || data_dir=.
  [[ -d ${data_dir} ]] || command mkdir -p -- "${data_dir}"
}

# Project and stack roots, their children, and each stack's children.
_j_get_projects() {
  local root candidate
  local -a roots=()
  local rest=${J_PATHS}:
  while [[ -n ${rest} ]]; do
    roots+=("${rest%%:*}")
    rest=${rest#*:}
  done
  [[ -z ${ZSH_VERSION:-} ]] || setopt localoptions nonomatch
  [[ ! -d ${J_STACKS} ]] || roots+=("${J_STACKS}")
  for root in "${roots[@]}"; do
    root=${root/#\~/${HOME}}
    [[ -d ${root} ]] || continue
    _j_abspath "${root}"
    for candidate in "${root}"/*; do
      [[ ! -d ${candidate} ]] || _j_abspath "${candidate}"
    done
  done
  for candidate in "${J_STACKS}"/*/*; do
    [[ ! -d ${candidate} ]] || _j_abspath "${candidate}"
  done
}

_j_lock_acquire() {
  local lock_dir=${J_DATA}.lock
  local -i tries=0
  while ! command mkdir "${lock_dir}" 2>/dev/null; do
    ((++tries < 100)) || return 1
    command sleep 0.01
  done
}

_j_lock_release() {
  command rmdir "${J_DATA}.lock" 2>/dev/null || true
}

_j_now() {
  # Fractional hours keep existing integer-hour records readable.
  local seconds=${EPOCHSECONDS:-$(command date +%s)}
  printf '%d.%06d' "$((seconds / 3600))" "$((seconds % 3600 * 1000000 / 3600))"
}

_j_add() {
  local entry_path=$1 exclude exclusions now temp_file
  local -i result=0

  [[ -d ${entry_path} ]] || return 1
  [[ ${entry_path} != *'|'* && ${entry_path} != *$'\n'* ]] || return 1
  entry_path=$(_j_abspath "${entry_path}") || return
  exclusions=${J_EXCLUDE}:
  while [[ -n ${exclusions} ]]; do
    exclude=${exclusions%%:*}
    exclusions=${exclusions#*:}
    if [[ -d ${exclude} ]]; then
      exclude=$(_j_abspath "${exclude}")
    fi
    [[ -n ${exclude} && ${entry_path} == "${exclude}" ]] && return 0
  done

  ((${#entry_path} >= 4)) || return 0
  [[ ${entry_path} != *'|'* && ${entry_path} != *$'\n'* ]] || return 1
  _j_ensure_dir || return 1
  _j_lock_acquire || return 0

  now=$(_j_now)
  temp_file=$(mktemp "${J_DATA}.tmp.XXXXXX") || {
    _j_lock_release
    return 1
  }

  if [[ -f ${J_DATA} ]]; then
    JSH_ENTRY_PATH=${entry_path} command -p awk -F'|' -v now="${now}" '
      BEGIN { path = ENVIRON["JSH_ENTRY_PATH"]; found = 0; OFS = "|" }
      $1 == path { print path, $2 + 1, now; found = 1; next }
      { print }
      END { if (!found) print path, 1, now }
    ' "${J_DATA}" >"${temp_file}" && command mv -f -- "${temp_file}" "${J_DATA}" || result=$?
  else
    printf '%s|1|%s\n' "${entry_path}" "${now}" >"${temp_file}" &&
      command mv -f -- "${temp_file}" "${J_DATA}" || result=$?
  fi

  command rm -f -- "${temp_file}" 2>/dev/null || true
  _j_lock_release
  return ${result}
}

_j_remove() {
  local entry_path=$1 temp_file
  local -i count_before count_after
  [[ ! -d ${entry_path} ]] || entry_path=$(_j_abspath "${entry_path}")
  [[ -f ${J_DATA} ]] || return 1
  _j_lock_acquire || return 1

  count_before=$(command wc -l <"${J_DATA}")
  temp_file=$(mktemp "${J_DATA}.tmp.XXXXXX") || {
    _j_lock_release
    return 1
  }
  if ! JSH_ENTRY_PATH=${entry_path} command -p awk -F'|' 'BEGIN { path = ENVIRON["JSH_ENTRY_PATH"] } $1 != path' "${J_DATA}" >"${temp_file}" ||
    ! command mv -f -- "${temp_file}" "${J_DATA}"; then
    command rm -f -- "${temp_file}" 2>/dev/null || true
    _j_lock_release
    return 1
  fi
  _j_lock_release

  count_after=$(command wc -l <"${J_DATA}")
  ((count_after < count_before))
}

_j_clean() {
  [[ -f ${J_DATA} ]] || {
    jsh::info 'Database is empty'
    return 0
  }
  _j_lock_acquire || return 1

  local entry_path count last_access temp_file
  local -i removed=0 total=0
  temp_file=$(mktemp "${J_DATA}.tmp.XXXXXX") || {
    _j_lock_release
    return 1
  }

  while IFS='|' read -r entry_path count last_access; do
    [[ -n ${entry_path} ]] || continue
    ((++total))
    if [[ -d ${entry_path} ]]; then
      printf '%s|%s|%s\n' "${entry_path}" "${count}" "${last_access}"
    else
      ((++removed))
    fi
  done <"${J_DATA}" >"${temp_file}"

  if ! command mv -f -- "${temp_file}" "${J_DATA}"; then
    command rm -f -- "${temp_file}" 2>/dev/null || true
    _j_lock_release
    return 1
  fi
  _j_lock_release

  if ((removed)); then
    jsh::removed "Removed ${removed} non-existent directories, kept $((total - removed))"
  else
    jsh::ok "Database is clean: ${total} directories"
  fi
}

# Keep explicit choices separate from visits. Replace the previous choice for
# this query and prune week-old entries under the same lock as the visit log.
_j_remember() {
  local key=$1 target=$2 file=${J_DATA}.choices temp now
  [[ -n ${key} && ${key}${target} != *'|'* && ${key}${target} != *$'\n'* ]] || return 0
  _j_ensure_dir && _j_lock_acquire || return 1
  now=$(_j_now)
  temp=$(mktemp "${file}.tmp.XXXXXX") || {
    _j_lock_release
    return 1
  }
  if {
    [[ ! -f ${file} ]] || command cat -- "${file}"
  } | JSH_KEY=${key} JSH_TARGET=${target} LC_ALL=C command -p awk -F'|' -v now="${now}" '
    $3 != ENVIRON["JSH_KEY"] && now - $2 < 168 { print }
    END { printf "%s|%s|%s|choice\n", ENVIRON["JSH_TARGET"], now, ENVIRON["JSH_KEY"] }
  ' >"${temp}" && command mv -f -- "${temp}" "${file}"; then
    _j_lock_release
  else
    command rm -f -- "${temp}"
    _j_lock_release
    return 1
  fi
}

# Emit rank|score|path. Search and the picker share one ordering; --db is history only.
_j_query() {
  local mode=$1 key=$2 rank score candidate
  shift 2
  {
    if [[ -n ${key} && -f ${J_DATA}.choices ]]; then
      command cat -- "${J_DATA}.choices"
    fi
    [[ ! -f ${J_DATA} ]] || command cat -- "${J_DATA}"
    if [[ ${mode} != db ]]; then
      _j_get_projects
    fi
  } | JSH_KEY=${key} JSH_TERMS="$(printf '%s\n' "$@")" LC_ALL=C command -p awk -F'|' \
    -v now="$(_j_now)" -v decay="${_J_DECAY}" -v min="${_J_MIN_SCORE}" '
    BEGIN {
      n = split(tolower(ENVIRON["JSH_TERMS"]), terms, "\n")
      if (n && length(terms[n]) > 1) sub(/^\./, "", terms[n])
    }
    function quality(path,    name, i, pos) {
      if (!n) return 1
      for (i = 1; i <= n; i++) if (!index(path, terms[i])) return 0
      name = path
      sub(/^.*\//, "", name)
      sub(/^\./, "", name)
      pos = index(name, terms[n])
      if (pos == 1 && length(name) == length(terms[n])) return 4
      if (pos == 1) return 3
      if (pos) return 2
      return 1
    }
    NF == 4 && $4 == "choice" && $3 == ENVIRON["JSH_KEY"] {
      age = now > $2 ? now - $2 : 0
      if (age < 168) bonus[$1] = 16 * (0.5 ^ (age / 24))
      next
    }
    NF == 1 || NF == 3 {
      if (seen[$1]) next
      rank = quality(tolower($1))
      if (!rank) next
      score = 0
      if (NF == 3) {
        hours = now > $3 ? now - $3 : 0
        # Diminishing returns keep lifetime visit counts from dominating recency.
        score = (1 + log($2 > 0 ? $2 : 1)) * (decay ^ hours)
        if (score < min && !bonus[$1]) next
      }
      score += bonus[$1]
      seen[$1] = 1
      printf "%d|%s|%s\n", rank, (score ? sprintf("%.8f", score) : "0"), $1
    }
  ' | LC_ALL=C command -p sort -t'|' -k1,1nr -k2,2nr -k3,3 |
    while IFS='|' read -r rank score candidate; do
      [[ -d ${candidate} ]] || continue
      printf '%s|%s|%s\n' "${rank}" "${score}" "${candidate}"
    done
}

_j_display_path() {
  local display=$1
  if [[ ${display} == "${HOME}" ]]; then
    printf '%s' '~'
  elif [[ ${display} == "${HOME}"/* ]]; then
    printf '%s' "~${display#${HOME}}"
  else
    printf '%s' "${display}"
  fi
}

_j_list() {
  local line score entry_path
  local -a entries
  while IFS= read -r line; do
    [[ -n ${line} ]] && entries+=("${line#*|}")
  done < <(_j_query db '')

  if ((! ${#entries[@]})); then
    jsh::info 'No directories tracked yet.'
    return 0
  fi

  printf '%-8s  %s\n' SCORE PATH
  for line in "${entries[@]}"; do
    score=${line%%|*}
    entry_path=${line#*|}
    LC_ALL=C printf '%-8.4f  %s\n' "${score}" "$(_j_display_path "${entry_path}")"
  done
}

# Usage: _j_choose PATH... Prints the chosen path.
_j_choose() {
  local entry selected
  local -a displays
  for entry in "$@"; do
    displays+=("$(_j_display_path "${entry}")")
  done
  selected=$(jsh::choose Directory "${displays[@]}") || return 1
  [[ -n ${selected} ]] || return 1
  printf '%s' "${selected/#\~/${HOME}}"
}

_j_select() {
  local mode=$1 open_code=$2 verbose=$3 rank score candidate best='' best_rank='' best_score=''
  local runner='' key='' selected automatic=false picked=false
  local -a paths=()
  shift 3
  if (($#)); then
    key=$(
      IFS=$'\t'
      _j_lowercase "$*"
    )
  fi
  while IFS='|' read -r rank score candidate; do
    if [[ -z ${best} ]]; then
      best=${candidate}
      best_rank=${rank}
      best_score=${score}
    fi
    [[ ${mode} == pick || ${rank} == "${best_rank}" ]] || break
    ((${#paths[@]} != 1)) || runner=${score}
    paths+=("${candidate}")
  done < <(_j_query "${mode}" "${key}" "$@")

  if [[ -z ${best} ]]; then
    if [[ ${mode} == pick ]]; then
      jsh::notice 'No directories found.' >&2
      return 1
    fi
    if (($# != 1)) || ! selected=$(_j_resolve_path "$1"); then
      jsh::fail "No matching directory: $*" >&2
      return 1
    fi
  elif [[ ${mode} == pick ]]; then
    picked=true
  elif [[ -z ${runner} ]]; then
    selected=${best}
  elif LC_ALL=C command -p awk -v first="${best_score}" -v second="${runner}" \
    'BEGIN { exit !(first > 0 && first >= 1.5 * second) }'; then
    selected=${best}
    automatic=true
  else
    picked=true
  fi
  if [[ ${picked} == true ]]; then
    selected=$(_j_choose "${paths[@]}") || return 1
  fi
  [[ ${verbose} != true ]] || jsh::info "Selected $(_j_display_path "${selected}")"
  _j_go "${open_code}" "${selected}" "${automatic}" || return
  if [[ ${picked} == true ]]; then
    _j_remember "${key}" "${selected}" || jsh::notice 'Could not save directory choice.'
  fi
}

_j_resolve_path() {
  local query=$1 candidate
  for candidate in "${query}" "${PWD}/${query}" "${HOME}/${query}"; do
    if [[ -d ${candidate} ]]; then
      printf '%s' "$(_j_abspath "${candidate}")"
      return 0
    fi
  done
  if [[ ${query} != .* && -d ${HOME}/.${query} ]]; then
    candidate=${HOME}/.${query}
    printf '%s' "$(_j_abspath "${candidate}")"
    return 0
  fi
  return 1
}

# Prints: commit-epoch branch upstream ahead behind staged modified untracked conflicts
_j_git_state() {
  local line branch='-' upstream='-' epoch
  local ab ahead_field behind_field
  local -i ahead=0 behind=0 staged=0 modified=0 untracked=0 conflicts=0
  while IFS= read -r line; do
    case ${line} in
      '# branch.head '*) branch=${line#\# branch.head } ;;
      '# branch.upstream '*) upstream=${line#\# branch.upstream } ;;
      '# branch.ab '*)
        ab=${line#\# branch.ab }
        read -r ahead_field behind_field <<<"${ab}"
        ahead=${ahead_field#+}
        behind=${behind_field#-}
        ;;
      [12]' '*)
        [[ ${line:2:1} == . ]] || ((++staged))
        [[ ${line:3:1} == . ]] || ((++modified))
        ;;
      'u '*) ((++conflicts)) ;;
      '? '*) ((++untracked)) ;;
    esac
  done < <(command git -C "$1" --no-optional-locks status --porcelain=v2 --branch 2>/dev/null)
  epoch=$(command git -C "$1" log -1 --format=%ct 2>/dev/null)
  printf '%s\n' "${epoch:-0} ${branch} ${upstream} ${ahead} ${behind} ${staged} ${modified} ${untracked} ${conflicts}"
}

_j_age() {
  local -i seconds=$((${EPOCHSECONDS:-$(command date +%s)} - $1))
  if (($1 == 0)); then
    printf '%s' '-'
  elif ((seconds < 3600)); then
    printf '%s' "$((seconds / 60))m"
  elif ((seconds < 86400)); then
    printf '%s' "$((seconds / 3600))h"
  elif ((seconds < 1209600)); then
    printf '%s' "$((seconds / 86400))d"
  elif ((seconds < 5184000)); then
    printf '%s' "$((seconds / 604800))w"
  elif ((seconds < 31536000)); then
    printf '%s' "$((seconds / 2592000))mo"
  else
    printf '%s' "$((seconds / 31536000))y"
  fi
}

# Usage: _j_status_rows DIR... Prints one aligned row per repo, most recent commit first.
_j_status_rows() {
  local dir row sync changes mark epoch name branch upstream ahead behind staged modified untracked conflicts age
  local -a rows=()
  local -i name_width=0 branch_width=0 sync_width=0 change_width=0
  for dir in "$@"; do
    name=${dir##*/}
    if [[ ! -e ${dir}/.git ]]; then
      rows+=("0|${name}|-|missing|-|missing")
      continue
    fi
    read -r epoch branch upstream ahead behind staged modified untracked conflicts < <(_j_git_state "${dir}")
    sync=''
    ((ahead)) && sync+="↑${ahead} "
    ((behind)) && sync+="↓${behind} "
    changes=''
    ((staged)) && changes+="+${staged} "
    ((modified)) && changes+="~${modified} "
    ((untracked)) && changes+="?${untracked} "
    ((conflicts)) && changes+="!${conflicts} "
    mark=ok
    [[ -z ${sync}${changes} ]] || mark=warn
    [[ -n ${sync} ]] || { [[ ${upstream} == - ]] && sync=local || sync=synced; }
    changes=${changes% }
    rows+=("${epoch}|${name}|${branch}|${sync% }|${changes:-clean}|${mark}")
  done
  for row in "${rows[@]}"; do
    IFS='|' read -r epoch name branch sync changes mark <<<"${row}"
    ((${#name} <= name_width)) || name_width=${#name}
    ((${#branch} <= branch_width)) || branch_width=${#branch}
    ((${#sync} <= sync_width)) || sync_width=${#sync}
    ((${#changes} <= change_width)) || change_width=${#changes}
  done
  while IFS='|' read -r epoch name branch sync changes mark; do
    [[ -n ${name} ]] || continue
    case ${mark} in
      ok) mark=$(jsh::paint 1 32 '✓') ;;
      warn) mark=$(jsh::paint 1 33 '!') ;;
      *) mark=$(jsh::paint 1 31 '✗') ;;
    esac
    age=$(_j_age "${epoch}")
    printf '%s %-*s  %-*s  %-*s  %-*s  %s\n' "${mark}" "${name_width}" "${name}" \
      "${branch_width}" "${branch}" "${sync_width}" "${sync}" \
      "${change_width}" "${changes}" "${age}"
  done < <(printf '%s\n' "${rows[@]}" | command -p sort -t'|' -k1,1nr)
}

# Summarizes every repo under J_PATHS and in each stack.
_j_status() {
  local root dir
  local -a dirs=() roots=()
  local rest=${J_PATHS}:
  while [[ -n ${rest} ]]; do
    roots+=("${rest%%:*}")
    rest=${rest#*:}
  done
  [[ -z ${ZSH_VERSION:-} ]] || setopt localoptions nonomatch
  for root in "${J_STACKS}"/*; do [[ ! -d ${root} ]] || roots+=("${root}"); done
  printf '%s\n' "$(jsh::paint 1 1 Projects)"
  for root in "${roots[@]}"; do
    root=${root/#\~/${HOME}}
    for dir in "${root}"/*; do
      [[ ! -e ${dir}/.git ]] || dirs+=("${dir}")
    done
  done

  if ((! ${#dirs[@]})); then
    jsh::info 'No repositories found.'
    return 0
  fi
  _j_status_rows "${dirs[@]}"
}

projects() {
  jsh::color_init
  _j_status
}

_j_help() {
  cat <<'EOF'
Usage:
  j                   Choose a project or stack interactively
  j pick [query ...]  Choose a directory interactively
  j [query ...]       Jump to the best matching directory
  j -                 Jump to the previous directory
  j -c [query ...]    Open the match in VS Code
  j -v [query ...]    Show search details
  j -a, --add         Add the current directory
  j --remove          Remove the current directory
  j --db              Show tracked directories and scores
  j --clean           Remove missing directories

The last term favors exact directory names, then prefixes, substrings and
finally parent paths. Earlier terms filter the full path. Within a tier,
the leader needs 1.5 times the next score or j asks you to choose. Choices
for that query lose half their weight daily and expire after a week.
Use j pick to change a preference. Choices are stored in $J_DATA.choices.

`projects` summarizes the Git repositories in J_PATHS and every stack.

Environment:
  J_DATA              Database path (default: $XDG_STATE_HOME/jsh/j.db)
  J_EXCLUDE           Colon-separated paths excluded from tracking
  J_PATHS             Colon-separated project roots (default: $GIT_BASE)
  J_STACKS            Stack root; its children and their children are jump targets
                      (default: ~/Stacks)
  J_NO_HOOK           Disable automatic directory tracking
EOF
}

_j_go() {
  local previous=${PWD}
  if [[ $1 == true ]]; then
    _j_open_code_path "$2"
  elif [[ ${PWD} -ef $2 ]]; then
    return 0
  else
    # An automatic tie-break is not a new vote. Zsh tracks during cd;
    # Bash checks for a changed directory at the next prompt.
    if [[ ${3:-} == true ]]; then
      # shellcheck disable=SC2034 # Read by the Zsh chpwd hook.
      local J_NO_HOOK=1
    fi
    builtin cd -- "$2" || return
    if [[ ${3:-} == true && -n ${BASH_VERSION:-} ]]; then _JSH_BASH_PWD=${PWD}; fi
    _J_PREV_DIR=${previous}
  fi
}

j() {
  local open_code=false verbose=false mode=jump

  jsh::color_init
  if ((! $#)) || [[ $1 == pick ]]; then
    ((! $#)) || shift
    _j_select pick false false "$@"
    return
  fi

  while (($#)); do
    case $1 in
      -v | --verbose)
        verbose=true
        shift
        ;;
      -c | --code)
        open_code=true
        shift
        ;;
      -a | --add)
        _j_add "${PWD}" || return
        jsh::added "Directory added: $(_j_display_path "${PWD}")"
        return 0
        ;;
      --remove)
        if _j_remove "${PWD}"; then
          jsh::removed "Directory removed: $(_j_display_path "${PWD}")"
        else
          jsh::notice "Not in database: $(_j_display_path "${PWD}")"
          return 1
        fi
        return 0
        ;;
      --db)
        _j_list
        return
        ;;
      --clean)
        _j_clean
        return
        ;;
      -h | --help)
        _j_help
        return 0
        ;;
      -)
        if [[ -n ${_J_PREV_DIR} && -d ${_J_PREV_DIR} ]]; then
          _j_go "${open_code}" "${_J_PREV_DIR}"
        else
          jsh::notice 'No previous directory'
          return 1
        fi
        return
        ;;
      -*)
        jsh::fail "Unknown option: $1"
        return 1
        ;;
      *) break ;;
    esac
  done

  if [[ $# == 1 && $1 == . ]]; then
    _j_go "${open_code}" "${PWD}"
    return
  fi

  if (($# == 1)) && [[ $1 == */* || $1 == .* ]] && [[ -d $1 ]]; then
    _j_go "${open_code}" "$(_j_abspath "$1")"
    return
  fi

  (($#)) || mode=pick
  [[ ${verbose} != true ]] || jsh::info "Searching projects and history: ${J_DATA}"
  _j_select "${mode}" "${open_code}" "${verbose}" "$@"
}

alias p='j'
