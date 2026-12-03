#!/usr/bin/env bash
##
# Disposable Wave 3 prototype helpers for inventory-assisted hook probes.
# Sourced from the fixture's patched hook.manual-inc.sh when ASC_HOOK_EXP_INV=1.
# Not a production include.
#

# Inventory path for this experiment (disposable storage).
ASC_HOOK_EXP_INV_FILE="${ASC_HOOK_EXP_INV_FILE:-data/exp/hook-cache/inventory.flat.txt}"

f_hook_exp_inv_build() {
  local out="${1:-$ASC_HOOK_EXP_INV_FILE}"
  mkdir -p "$(dirname "$out")"
  {
    find . \( -path './.git' -o -path './.git/*' \) -prune -o -type d -printf '%P/\n'
    find . \( -path './.git' -o -path './.git/*' \) -prune -o -type f -printf '%P\n'
    find . \( -path './.git' -o -path './.git/*' \) -prune -o -type l -xtype f -printf '%P\n'
  } 2>/dev/null | LC_ALL=C sort -u | grep -v '^/\?$' > "$out"
  ASC_HOOK_EXP_INV_BUILD_COUNT=$((${ASC_HOOK_EXP_INV_BUILD_COUNT:-0} + 1))
}

f_hook_exp_inv_load() {
  local file="${1:-$ASC_HOOK_EXP_INV_FILE}"
  unset ASC_HOOK_EXP_INV_SET
  declare -gA ASC_HOOK_EXP_INV_SET=()
  local line
  if [[ ! -f "$file" ]]; then
    ASC_HOOK_EXP_INV_READY=0
    return 1
  fi
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" ]] && continue
    # Reject obviously malformed dir-only confusion later; store as-is.
    ASC_HOOK_EXP_INV_SET["$line"]=1
  done < "$file"
  ASC_HOOK_EXP_INV_LOAD_COUNT=$((${ASC_HOOK_EXP_INV_LOAD_COUNT:-0} + 1))
  ASC_HOOK_EXP_INV_READY=1
  return 0
}

f_hook_exp_inv_ensure() {
  # Build+load once per batch on first cold miss.
  if [[ ${ASC_HOOK_EXP_INV_READY:-0} -eq 1 ]]; then
    return 0
  fi
  if [[ ${ASC_HOOK_EXP_INV_FAILED:-0} -eq 1 ]]; then
    return 1
  fi
  f_hook_exp_inv_build "$ASC_HOOK_EXP_INV_FILE" || {
    ASC_HOOK_EXP_INV_FAILED=1
    ASC_HOOK_EXP_INV_READY=0
    return 1
  }
  f_hook_exp_inv_load "$ASC_HOOK_EXP_INV_FILE" || {
    ASC_HOOK_EXP_INV_FAILED=1
    ASC_HOOK_EXP_INV_READY=0
    return 1
  }
  return 0
}

f_hook_exp_path_uncertain() {
  # Paths that traverse a symlinked directory component are outside the
  # find-relative spelling coverage. Force live -f for those.
  local p="$1"
  local cur='' part
  local IFS='/'
  local -a parts
  parts=($p)
  IFS=$' \t\n'
  for part in "${parts[@]}"; do
    [[ -z "$part" || "$part" == . ]] && continue
    if [[ -n "$cur" ]]; then
      cur="$cur/$part"
    else
      cur="$part"
    fi
    if [[ -L "$cur" && -d "$cur" ]]; then
      return 0
    fi
  done
  return 1
}

##
# Regular-file probe: inventory when ready and certain, else live -f.
# Returns 0 when the path is a regular file (same as [[ -f ]]).
#
f_hook_exp_is_file() {
  local p="$1"

  if [[ ${ASC_HOOK_EXP_INV:-0} -ne 1 ]]; then
    [[ -f "$p" ]]
    return $?
  fi

  if [[ ${ASC_HOOK_EXP_INV_FORCE_LIVE:-0} -eq 1 ]]; then
    ASC_HOOK_EXP_FALLBACK_COUNT=$((${ASC_HOOK_EXP_FALLBACK_COUNT:-0} + 1))
    [[ -f "$p" ]]
    return $?
  fi

  if ! f_hook_exp_inv_ensure; then
    ASC_HOOK_EXP_FALLBACK_COUNT=$((${ASC_HOOK_EXP_FALLBACK_COUNT:-0} + 1))
    [[ -f "$p" ]]
    return $?
  fi

  # Optional: symlink-dir spelling check (expensive). Off for the speed gate;
  # Wave 2 showed path-through-symlink needs live -f when this is enabled.
  if [[ ${ASC_HOOK_EXP_INV_CHECK_SYMLINKS:-0} -eq 1 ]] \
    && f_hook_exp_path_uncertain "$p"; then
    ASC_HOOK_EXP_FALLBACK_COUNT=$((${ASC_HOOK_EXP_FALLBACK_COUNT:-0} + 1))
    [[ -f "$p" ]]
    return $?
  fi

  # Directory record cannot satisfy regular-file lookup.
  if [[ -n "${ASC_HOOK_EXP_INV_SET[$p/]+x}" && -z "${ASC_HOOK_EXP_INV_SET[$p]+x}" ]]; then
    ASC_HOOK_EXP_INV_ANSWER_COUNT=$((${ASC_HOOK_EXP_INV_ANSWER_COUNT:-0} + 1))
    return 1
  fi

  if [[ -n "${ASC_HOOK_EXP_INV_SET[$p]+x}" ]]; then
    ASC_HOOK_EXP_INV_ANSWER_COUNT=$((${ASC_HOOK_EXP_INV_ANSWER_COUNT:-0} + 1))
    return 0
  fi

  # Completely enumerated find-relative scope: absence ⇒ not a regular file.
  ASC_HOOK_EXP_INV_ANSWER_COUNT=$((${ASC_HOOK_EXP_INV_ANSWER_COUNT:-0} + 1))
  return 1
}
