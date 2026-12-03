#!/usr/bin/env bash
##
# Wave 2 — compare flat inventory answers to live -f for resolver-visible paths.
#
set -eo pipefail
set +u
cd "$(dirname "$0")/../../.."
EXP_DIR=data/exp/hook-cache
OUT_DIR="$EXP_DIR/wave2"
mkdir -p "$OUT_DIR"

. asc/bootstrap.sh

escape_inv() {
  # Escape \ \n \r \t for flat inventory records (spaces stay literal).
  local s=$1
  s=${s//\\/\\\\}
  s=${s//$'\n'/\\n}
  s=${s//$'\r'/\\r}
  s=${s//$'\t'/\\t}
  printf '%s' "$s"
}

build_inventory() {
  local out="$1"
  local path rel
  : > "$out"
  # Resolver-visible: all regular files + dirs under project (incl. gitignored),
  # excluding .git objects. Encode unusual names.
  while IFS= read -r -d '' path; do
    rel="${path#./}"
    if [[ -d "$path" && ! -L "$path" ]]; then
      printf '%s/\n' "$(escape_inv "$rel")" >> "$out"
    elif [[ -f "$path" || ( -L "$path" && -f "$path" ) ]]; then
      # Symlink-to-file: live -f is true; include as file record.
      printf '%s\n' "$(escape_inv "$rel")" >> "$out"
    elif [[ -L "$path" ]]; then
      # Dangling or symlink-to-dir: not a regular-file hit for -f.
      # Record dirs with trailing / when the link target is a directory.
      if [[ -d "$path" ]]; then
        printf '%s/\n' "$(escape_inv "$rel")" >> "$out"
      fi
      # dangling: omit (negative for -f)
    fi
  done < <(find . \( -path './.git' -o -path './.git/*' -o -path './data/exp' -o -path './data/exp/*' \) -prune -o -print0 2>/dev/null)
  LC_ALL=C sort -u -o "$out" "$out"
}

decode_inv() {
  local s=$1
  # naive decode of \\ \n \r \t
  printf '%s' "$s" | python3 -c 'import sys; s=sys.stdin.read(); print(s.encode("utf-8").decode("unicode_escape"), end="")' 2>/dev/null || printf '%s' "$s"
}

load_inventory_set() {
  local file="$1"
  unset ASC_HOOK_EXP_INV
  declare -gA ASC_HOOK_EXP_INV=()
  local line decoded
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" ]] && continue
    # Store encoded key as-is for membership of encoded lookups; also store
    # decoded form for path comparison. Use encoded line as the canonical key
    # matching what build wrote.
    ASC_HOOK_EXP_INV["$line"]=1
  done < "$file"
}

inv_is_regular_file() {
  # Return 0 if inventory says path is a regular file (no trailing /).
  local p="$1"
  local enc
  enc=$(escape_inv "$p")
  if [[ -n "${ASC_HOOK_EXP_INV[$enc]+x}" ]]; then
    return 0
  fi
  return 1
}

inv_knows_path() {
  # True if path appears as file OR directory record.
  local p="$1"
  local enc direnc
  enc=$(escape_inv "$p")
  direnc="${enc}/"
  [[ -n "${ASC_HOOK_EXP_INV[$enc]+x}" || -n "${ASC_HOOK_EXP_INV[$direnc]+x}" ]]
}

# Collect candidate / opt-inc / override paths from a cold post_init batch by
# instrumenting via dry debug + walking lookup paths with a helper hook dump.
collect_resolver_paths() {
  local out="$1"
  : > "$out"

  # Use -d on each post_init call to dump lookup paths, then also derive
  # opt-inc and override counterparts for any that exist or are probed.
  rm -f data/asc/cache/hook/*.sh

  dump_one() {
    local tmp
    tmp=$(mktemp)
    # Debug prints lookup paths to stdout
    hook -w -d "$@" > "$tmp" 2>&1 || true
    # Paths are lines under "lookup paths :" that look like relative paths
    awk '
      /lookup paths/ {p=1; next}
      p && /^[[:space:]]*$/ {p=0}
      p && /^asc\// {print}
      p && /^scripts\// {print}
    ' "$tmp" >> "$out"
    rm -f "$tmp"
  }

  dump_one -s 'instance' -p 'pre' -a 'start' -v 'STACK_VERSION STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
  dump_one -s 'instance' -a 'start' -v 'STACK_VERSION STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
  dump_one -s 'instance' -p 'post' -a 'start' -v 'STACK_VERSION STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
  dump_one -s 'instance' -p 'pre' -a 'stop' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
  dump_one -s 'instance' -a 'stop' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
  dump_one -s 'instance' -p 'post' -a 'stop' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
  dump_one -s 'instance' -p 'stage2' -a 'setup' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
  dump_one -s 'instance' -p 'post' -a 'setup' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

  local subjects="$ASC_APPS"
  [[ -z "$subjects" ]] && subjects='app'
  local action
  for action in fs_ownership_get fs_ownership_pre_set fs_ownership_set fs_ownership_post_set \
                fs_perms_get fs_perms_pre_set fs_perms_set fs_perms_post_set; do
    dump_one -s "$subjects instance" -a "$action" -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
  done

  # Expand opt-inc + override candidates for every unique hook path
  local path base dir subject act candidate override
  local tmp_expanded
  tmp_expanded=$(mktemp)
  LC_ALL=C sort -u "$out" -o "$out"
  while IFS= read -r path; do
    [[ -z "$path" ]] && continue
    echo "$path" >> "$tmp_expanded"
    override="${path/asc/scripts/asc/override}"
    echo "$override" >> "$tmp_expanded"

    base="${path##*/}"
    case "$base" in
      *.hook.sh)
        dir="${path%/*}"
        [[ "$dir" == "$path" ]] && dir='.'
        base="${base%.hook.sh}"
        act="${base%%.*}"
        subject="${dir##*/}"
        for candidate in "${dir}/${subject}.opt-inc.sh" "${dir}/${act}.opt-inc.sh"; do
          echo "$candidate" >> "$tmp_expanded"
          override="${candidate/asc/scripts/asc/override}"
          echo "$override" >> "$tmp_expanded"
        done
        ;;
    esac
  done < "$out"
  LC_ALL=C sort -u "$tmp_expanded" -o "$out"
  rm -f "$tmp_expanded"
}

compare_paths() {
  local paths_file="$1"
  local report="$2"
  local path live inv_file inv_dir match mismatch fallback_needed
  match=0
  mismatch=0
  local live_yes=0 live_no=0 inv_yes=0 inv_no=0
  : > "$report"
  echo "path|live_-f|inv_file|agree" >> "$report"

  while IFS= read -r path; do
    [[ -z "$path" ]] && continue
    if [[ -f "$path" ]]; then live=yes; live_yes=$((live_yes+1)); else live=no; live_no=$((live_no+1)); fi
    if inv_is_regular_file "$path"; then inv_file=yes; inv_yes=$((inv_yes+1)); else inv_file=no; inv_no=$((inv_no+1)); fi
    if [[ "$live" == "$inv_file" ]]; then
      agree=yes
      match=$((match+1))
    else
      agree=NO
      mismatch=$((mismatch+1))
      echo "$path|$live|$inv_file|$agree" >> "$report.mismatches"
    fi
    echo "$path|$live|$inv_file|$agree" >> "$report"
  done < "$paths_file"

  {
    echo "compared_paths=$(wc -l < "$paths_file")"
    echo "agree=$match"
    echo "disagree=$mismatch"
    echo "live_yes=$live_yes"
    echo "live_no=$live_no"
    echo "inv_yes=$inv_yes"
    echo "inv_no=$inv_no"
  } | tee "$OUT_DIR/compare_summary.txt"
}

echo "=== Wave 2: build inventory ==="
t0=$(date +%s%N)
build_inventory "$OUT_DIR/inventory.flat.txt"
t1=$(date +%s%N)
echo "inventory_lines=$(wc -l < "$OUT_DIR/inventory.flat.txt")"
echo "build_ms=$(python3 -c "print(f'{($t1-$t0)/1e6:.3f}')")"

echo "=== Wave 2: load inventory set ==="
t0=$(date +%s%N)
load_inventory_set "$OUT_DIR/inventory.flat.txt"
t1=$(date +%s%N)
echo "load_ms=$(python3 -c "print(f'{($t1-$t0)/1e6:.3f}')")"
echo "set_size=${#ASC_HOOK_EXP_INV[@]}"

echo "=== Wave 2: collect resolver paths (post_init) ==="
collect_resolver_paths "$OUT_DIR/resolver_paths.txt"
echo "resolver_paths=$(wc -l < "$OUT_DIR/resolver_paths.txt")"

echo "=== Wave 2: compare inventory vs live -f ==="
: > "$OUT_DIR/compare_report.txt.mismatches"
compare_paths "$OUT_DIR/resolver_paths.txt" "$OUT_DIR/compare_report.txt"
if [[ -s "$OUT_DIR/compare_report.txt.mismatches" ]]; then
  echo "MISMATCHES:"
  cat "$OUT_DIR/compare_report.txt.mismatches"
else
  echo "No mismatches on post_init resolver paths."
fi

echo "=== Wave 2: special cases fixture ==="
SPECIAL="$OUT_DIR/special"
rm -rf "$SPECIAL"
mkdir -p "$SPECIAL/sub" "scripts/asc/override/instance" 2>/dev/null || true

# Unusual filenames
touch "$SPECIAL/file with spaces.hook.sh"
touch "$SPECIAL/file"$'\t'"tab.hook.sh"
# backslash in name is awkward on linux; use a file with literal backslash if possible
touch "$SPECIAL/has\\slash.hook.sh" 2>/dev/null || touch "$SPECIAL/has_slash.hook.sh"

# Symlinks
echo '#!/usr/bin/env bash' > "$SPECIAL/real_file.hook.sh"
ln -s real_file.hook.sh "$SPECIAL/link_to_file.hook.sh"
ln -s sub "$SPECIAL/link_to_dir"
ln -s missing_target "$SPECIAL/dangling.hook.sh"
mkdir -p "$SPECIAL/sub"
touch "$SPECIAL/sub/through_link.hook.sh"

# Git-ignored override
mkdir -p scripts/asc/override/instance
echo '# override fixture' > scripts/asc/override/instance/fs_ownership_set.hook.sh
# ensure gitignore would ignore overrides typically - check
grep -n override .gitignore | head -5 || true

# Rebuild inventory including special + override
build_inventory "$OUT_DIR/inventory_special.flat.txt"
load_inventory_set "$OUT_DIR/inventory_special.flat.txt"

special_paths=(
  "$SPECIAL/file with spaces.hook.sh"
  "$SPECIAL/link_to_file.hook.sh"
  "$SPECIAL/dangling.hook.sh"
  "$SPECIAL/link_to_dir"
  "$SPECIAL/sub/through_link.hook.sh"
  "$SPECIAL/link_to_dir/through_link.hook.sh"
  "scripts/asc/override/instance/fs_ownership_set.hook.sh"
  "asc/instance/fs_ownership_set.hook.sh"
  "asc/instance/does_not_exist.hook.sh"
)

{
  echo "path|live_-f|inv_file|agree|notes"
  for path in "${special_paths[@]}"; do
    if [[ -f "$path" ]]; then live=yes; else live=no; fi
    if inv_is_regular_file "$path"; then inv_file=yes; else inv_file=no; fi
    if [[ "$live" == "$inv_file" ]]; then agree=yes; else agree=NO; fi
    notes=''
    [[ -L "$path" ]] && notes+="symlink "
    echo "$path|$live|$inv_file|$agree|$notes"
  done
} | tee "$OUT_DIR/special_compare.txt"

echo "=== Wave 2: invalidation (add + remove) ==="
# Snapshot inventory, then add a file and remove another without rebuilding
load_inventory_set "$OUT_DIR/inventory_special.flat.txt"
ADD_PATH="$SPECIAL/added_after_enum.hook.sh"
REM_PATH="$SPECIAL/real_file.hook.sh"
touch "$ADD_PATH"
rm -f "$REM_PATH"
# Also remove the symlink target effect
{
  echo "case|path|live_-f|inv_file|expected_fallback"
  # Addition: live yes, inv no → must fallback
  if [[ -f "$ADD_PATH" ]]; then live=yes; else live=no; fi
  if inv_is_regular_file "$ADD_PATH"; then inv_file=yes; else inv_file=no; fi
  echo "addition|$ADD_PATH|$live|$inv_file|yes"
  # Removal: live no, inv yes → must fallback
  if [[ -f "$REM_PATH" ]]; then live=yes; else live=no; fi
  if inv_is_regular_file "$REM_PATH"; then inv_file=yes; else inv_file=no; fi
  echo "removal|$REM_PATH|$live|$inv_file|yes"
} | tee "$OUT_DIR/invalidation.txt"

echo "=== Wave 2: missing / malformed inventory ==="
unset ASC_HOOK_EXP_INV
declare -gA ASC_HOOK_EXP_INV=()
# empty → every answer uncertain → fallback
echo "empty_inventory_size=${#ASC_HOOK_EXP_INV[@]}"
# malformed lines should not falsely satisfy -f
ASC_HOOK_EXP_INV['not a real/path.hook.sh/']=1  # dir record
ASC_HOOK_EXP_INV['broken\\record']=1
if inv_is_regular_file "asc/instance/fs_ownership_set.hook.sh"; then
  echo "malformed_false_positive=YES"
else
  echo "malformed_false_positive=no"
fi

# Restore special removals for later waves
echo '#!/usr/bin/env bash' > "$SPECIAL/real_file.hook.sh"
rm -f "$ADD_PATH"

echo "=== Wave 2 done ==="
ls -la "$OUT_DIR"
