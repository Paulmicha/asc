#!/usr/bin/env bash
##
# Wave 1 measurements for active-tree hook-cache experiment.
# Run from fixture root after init. Discovery state must stay fixed.
#
set -eo pipefail
set +u
cd "$(dirname "$0")/../../.."
EXP_DIR=data/exp/hook-cache
OUT_DIR="$EXP_DIR/wave1"
mkdir -p "$OUT_DIR"

. asc/bootstrap.sh

reset_hook_cache() {
  rm -f data/asc/cache/hook/*.sh
}

inventory_build_once() {
  local out="${1:-$EXP_DIR/inventory.flat.txt}"
  {
    find . \( -path './.git' -o -path './.git/*' -o -path './data/exp' -o -path './data/exp/*' \) -prune -o \
      \( -type d -printf '%P/\n' -o -type f -printf '%P\n' \) 2>/dev/null
  } | LC_ALL=C sort -u > "$out"
}

synthetic_batch() {
  # ASC_ACTIONS are mostly subject/action (or subject/object/action). Build
  # distinct cold hook -w lookups from subject+bare-action pairs.
  local entry s a n=0
  local max="${ASC_HOOK_EXP_SYNTH_MAX:-80}"
  for entry in $ASC_ACTIONS; do
    case "$entry" in
      */*/*) continue ;; # object-dir actions are not hook targets
      */*)
        s="${entry%%/*}"
        a="${entry#*/}"
        ;;
      *)
        continue
        ;;
    esac
    hook -w -s "$s" -a "$a" -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE' || true
    n=$((n + 1))
    [[ $n -ge $max ]] && return 0
  done
}

run_batch() {
  case "$1" in
    post_init) . "$EXP_DIR/post_init_batch.sh" ;;
    synthetic) synthetic_batch ;;
  esac
}

echo "=== Wave 1: inventory build cost ==="
t0=$(date +%s%N)
inventory_build_once "$OUT_DIR/inventory.flat.txt"
t1=$(date +%s%N)
python3 - <<PY | tee "$OUT_DIR/inventory_build.timing.txt"
t0=$t0; t1=$t1
print(f"label=inventory_build")
print(f"elapsed_ms={(t1-t0)/1e6:.3f}")
print(f"inventory_lines={sum(1 for _ in open('$OUT_DIR/inventory.flat.txt'))}")
PY

echo "=== Wave 1: cold post_init timing (3 trials) ==="
for i in 1 2 3; do
  reset_hook_cache
  t0=$(date +%s%N)
  run_batch post_init
  t1=$(date +%s%N)
  keys=$(find data/asc/cache/hook -name '*.sh' 2>/dev/null | wc -l)
  python3 - <<PY | tee "$OUT_DIR/post_init_cold_t${i}.timing.txt"
t0=$t0; t1=$t1
print(f"label=post_init_cold_t${i}")
print(f"mode=cold")
print(f"batch=post_init")
print(f"elapsed_ms={(t1-t0)/1e6:.3f}")
print(f"distinct_cache_keys={$keys}")
PY
  find data/asc/cache/hook -name '*.sh' -printf '%f\n' 2>/dev/null | LC_ALL=C sort > "$OUT_DIR/post_init_cold_t${i}.keys.txt"
done

echo "=== Wave 1: cold post_init probes (separate) ==="
reset_hook_cache
ASC_HOOK_EXP_COUNT_PROBES=1
ASC_HOOK_EXP_PROBE_COUNT=0
ASC_HOOK_EXP_CACHE_HIT_COUNT=0
ASC_HOOK_EXP_CACHE_MISS_COUNT=0
ASC_HOOK_EXP_CANDIDATE_PROBE_COUNT=0
ASC_HOOK_EXP_OPTINC_PROBE_COUNT=0
ASC_HOOK_EXP_OVERRIDE_PROBE_COUNT=0
run_batch post_init
keys=$(find data/asc/cache/hook -name '*.sh' 2>/dev/null | wc -l)
{
  echo "label=post_init_cold"
  echo "mode=cold"
  echo "batch=post_init"
  echo "distinct_cache_keys=$keys"
  echo "probe_total=$ASC_HOOK_EXP_PROBE_COUNT"
  echo "cache_file_probes=$((ASC_HOOK_EXP_CACHE_HIT_COUNT + ASC_HOOK_EXP_CACHE_MISS_COUNT))"
  echo "cache_hits=$ASC_HOOK_EXP_CACHE_HIT_COUNT"
  echo "cache_misses=$ASC_HOOK_EXP_CACHE_MISS_COUNT"
  echo "candidate_probes=$ASC_HOOK_EXP_CANDIDATE_PROBE_COUNT"
  echo "optinc_probes=$ASC_HOOK_EXP_OPTINC_PROBE_COUNT"
  echo "override_probes=$ASC_HOOK_EXP_OVERRIDE_PROBE_COUNT"
} | tee "$OUT_DIR/post_init_cold.probes.txt"
ASC_HOOK_EXP_COUNT_PROBES=0

echo "=== Wave 1: all-hit post_init timing (3 trials) ==="
# warm once
run_batch post_init
for i in 1 2 3; do
  t0=$(date +%s%N)
  run_batch post_init
  t1=$(date +%s%N)
  keys=$(find data/asc/cache/hook -name '*.sh' 2>/dev/null | wc -l)
  python3 - <<PY | tee "$OUT_DIR/post_init_hit_t${i}.timing.txt"
t0=$t0; t1=$t1
print(f"label=post_init_hit_t${i}")
print(f"mode=hit")
print(f"batch=post_init")
print(f"elapsed_ms={(t1-t0)/1e6:.3f}")
print(f"distinct_cache_keys={$keys}")
PY
done

echo "=== Wave 1: all-hit post_init probes ==="
ASC_HOOK_EXP_COUNT_PROBES=1
ASC_HOOK_EXP_PROBE_COUNT=0
ASC_HOOK_EXP_CACHE_HIT_COUNT=0
ASC_HOOK_EXP_CACHE_MISS_COUNT=0
ASC_HOOK_EXP_CANDIDATE_PROBE_COUNT=0
ASC_HOOK_EXP_OPTINC_PROBE_COUNT=0
ASC_HOOK_EXP_OVERRIDE_PROBE_COUNT=0
run_batch post_init
keys=$(find data/asc/cache/hook -name '*.sh' 2>/dev/null | wc -l)
{
  echo "label=post_init_hit"
  echo "mode=hit"
  echo "batch=post_init"
  echo "distinct_cache_keys=$keys"
  echo "probe_total=$ASC_HOOK_EXP_PROBE_COUNT"
  echo "cache_file_probes=$((ASC_HOOK_EXP_CACHE_HIT_COUNT + ASC_HOOK_EXP_CACHE_MISS_COUNT))"
  echo "cache_hits=$ASC_HOOK_EXP_CACHE_HIT_COUNT"
  echo "cache_misses=$ASC_HOOK_EXP_CACHE_MISS_COUNT"
  echo "candidate_probes=$ASC_HOOK_EXP_CANDIDATE_PROBE_COUNT"
  echo "optinc_probes=$ASC_HOOK_EXP_OPTINC_PROBE_COUNT"
  echo "override_probes=$ASC_HOOK_EXP_OVERRIDE_PROBE_COUNT"
} | tee "$OUT_DIR/post_init_hit.probes.txt"
ASC_HOOK_EXP_COUNT_PROBES=0

echo "=== Wave 1: synthetic cold timing (3 trials) ==="
for i in 1 2 3; do
  reset_hook_cache
  t0=$(date +%s%N)
  run_batch synthetic
  t1=$(date +%s%N)
  keys=$(find data/asc/cache/hook -name '*.sh' 2>/dev/null | wc -l)
  python3 - <<PY | tee "$OUT_DIR/synthetic_cold_t${i}.timing.txt"
t0=$t0; t1=$t1
print(f"label=synthetic_cold_t${i}")
print(f"mode=cold")
print(f"batch=synthetic")
print(f"elapsed_ms={(t1-t0)/1e6:.3f}")
print(f"distinct_cache_keys={$keys}")
PY
done

echo "=== Wave 1: synthetic cold probes ==="
reset_hook_cache
ASC_HOOK_EXP_COUNT_PROBES=1
ASC_HOOK_EXP_PROBE_COUNT=0
ASC_HOOK_EXP_CACHE_HIT_COUNT=0
ASC_HOOK_EXP_CACHE_MISS_COUNT=0
ASC_HOOK_EXP_CANDIDATE_PROBE_COUNT=0
ASC_HOOK_EXP_OPTINC_PROBE_COUNT=0
ASC_HOOK_EXP_OVERRIDE_PROBE_COUNT=0
run_batch synthetic
keys=$(find data/asc/cache/hook -name '*.sh' 2>/dev/null | wc -l)
{
  echo "label=synthetic_cold"
  echo "mode=cold"
  echo "batch=synthetic"
  echo "distinct_cache_keys=$keys"
  echo "probe_total=$ASC_HOOK_EXP_PROBE_COUNT"
  echo "cache_file_probes=$((ASC_HOOK_EXP_CACHE_HIT_COUNT + ASC_HOOK_EXP_CACHE_MISS_COUNT))"
  echo "cache_hits=$ASC_HOOK_EXP_CACHE_HIT_COUNT"
  echo "cache_misses=$ASC_HOOK_EXP_CACHE_MISS_COUNT"
  echo "candidate_probes=$ASC_HOOK_EXP_CANDIDATE_PROBE_COUNT"
  echo "optinc_probes=$ASC_HOOK_EXP_OPTINC_PROBE_COUNT"
  echo "override_probes=$ASC_HOOK_EXP_OVERRIDE_PROBE_COUNT"
} | tee "$OUT_DIR/synthetic_cold.probes.txt"
ASC_HOOK_EXP_COUNT_PROBES=0

echo "=== Wave 1: synthetic all-hit ==="
run_batch synthetic
t0=$(date +%s%N)
run_batch synthetic
t1=$(date +%s%N)
keys=$(find data/asc/cache/hook -name '*.sh' 2>/dev/null | wc -l)
python3 - <<PY | tee "$OUT_DIR/synthetic_hit.timing.txt"
t0=$t0; t1=$t1
print(f"label=synthetic_hit")
print(f"mode=hit")
print(f"batch=synthetic")
print(f"elapsed_ms={(t1-t0)/1e6:.3f}")
print(f"distinct_cache_keys={$keys}")
PY

ASC_HOOK_EXP_COUNT_PROBES=1
ASC_HOOK_EXP_PROBE_COUNT=0
ASC_HOOK_EXP_CACHE_HIT_COUNT=0
ASC_HOOK_EXP_CACHE_MISS_COUNT=0
ASC_HOOK_EXP_CANDIDATE_PROBE_COUNT=0
ASC_HOOK_EXP_OPTINC_PROBE_COUNT=0
ASC_HOOK_EXP_OVERRIDE_PROBE_COUNT=0
run_batch synthetic
{
  echo "label=synthetic_hit"
  echo "mode=hit"
  echo "batch=synthetic"
  echo "distinct_cache_keys=$(find data/asc/cache/hook -name '*.sh' 2>/dev/null | wc -l)"
  echo "probe_total=$ASC_HOOK_EXP_PROBE_COUNT"
  echo "cache_file_probes=$((ASC_HOOK_EXP_CACHE_HIT_COUNT + ASC_HOOK_EXP_CACHE_MISS_COUNT))"
  echo "cache_hits=$ASC_HOOK_EXP_CACHE_HIT_COUNT"
  echo "cache_misses=$ASC_HOOK_EXP_CACHE_MISS_COUNT"
  echo "candidate_probes=$ASC_HOOK_EXP_CANDIDATE_PROBE_COUNT"
  echo "optinc_probes=$ASC_HOOK_EXP_OPTINC_PROBE_COUNT"
  echo "override_probes=$ASC_HOOK_EXP_OVERRIDE_PROBE_COUNT"
} | tee "$OUT_DIR/synthetic_hit.probes.txt"
ASC_HOOK_EXP_COUNT_PROBES=0

echo "=== Wave 1 done ==="
ls -la "$OUT_DIR"
