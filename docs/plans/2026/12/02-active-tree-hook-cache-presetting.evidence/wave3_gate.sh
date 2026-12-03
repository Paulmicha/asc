#!/usr/bin/env bash
##
# Wave 3 — parity check + 10 paired gate trials for post_init batch.
#
set -eo pipefail
set +u
cd "$(dirname "$0")/../../.."
EXP_DIR=data/exp/hook-cache
OUT_DIR="$EXP_DIR/wave3"
mkdir -p "$OUT_DIR"

. asc/bootstrap.sh
# Helpers available when INV enabled; also source for reset helpers.
. "$EXP_DIR/prototype_inv.inc.sh"
ASC_HOOK_EXP_INV_HELPERS=1

reset_hook_cache() {
  rm -f data/asc/cache/hook/*.sh
}

reset_inv_state() {
  ASC_HOOK_EXP_INV_READY=0
  ASC_HOOK_EXP_INV_FAILED=0
  unset ASC_HOOK_EXP_INV_SET
  declare -gA ASC_HOOK_EXP_INV_SET=()
  ASC_HOOK_EXP_INV_BUILD_COUNT=0
  ASC_HOOK_EXP_INV_LOAD_COUNT=0
  ASC_HOOK_EXP_FALLBACK_COUNT=0
  ASC_HOOK_EXP_INV_ANSWER_COUNT=0
  rm -f "$ASC_HOOK_EXP_INV_FILE"
}

run_post_init() {
  . "$EXP_DIR/post_init_batch.sh"
}

snapshot_cache() {
  local dest="$1"
  rm -rf "$dest"
  mkdir -p "$dest"
  cp -a data/asc/cache/hook/. "$dest/" 2>/dev/null || true
  find "$dest" -name '*.sh' -printf '%f\n' | LC_ALL=C sort > "$dest/_keys.txt"
}

echo "=== Wave 3: cache parity (baseline vs prototype) ==="
# Baseline
ASC_HOOK_EXP_INV=0
reset_hook_cache
reset_inv_state
run_post_init
snapshot_cache "$OUT_DIR/cache_baseline"
baseline_keys=$(wc -l < "$OUT_DIR/cache_baseline/_keys.txt")

# Prototype
ASC_HOOK_EXP_INV=1
reset_hook_cache
reset_inv_state
run_post_init
snapshot_cache "$OUT_DIR/cache_prototype"
proto_keys=$(wc -l < "$OUT_DIR/cache_prototype/_keys.txt")

if ! diff -q "$OUT_DIR/cache_baseline/_keys.txt" "$OUT_DIR/cache_prototype/_keys.txt" >/dev/null; then
  echo "PARITY FAIL: key sets differ"
  diff -u "$OUT_DIR/cache_baseline/_keys.txt" "$OUT_DIR/cache_prototype/_keys.txt" | tee "$OUT_DIR/parity_keys.diff"
  parity_keys=FAIL
else
  echo "key sets identical ($baseline_keys keys)"
  parity_keys=PASS
fi

parity_bytes=PASS
: > "$OUT_DIR/parity_bytes.diff"
while IFS= read -r key; do
  [[ -z "$key" ]] && continue
  if ! diff -q "$OUT_DIR/cache_baseline/$key" "$OUT_DIR/cache_prototype/$key" >/dev/null 2>&1; then
    echo "BYTE DIFF: $key" | tee -a "$OUT_DIR/parity_bytes.diff"
    diff -u "$OUT_DIR/cache_baseline/$key" "$OUT_DIR/cache_prototype/$key" >> "$OUT_DIR/parity_bytes.diff" || true
    parity_bytes=FAIL
  fi
done < "$OUT_DIR/cache_baseline/_keys.txt"
echo "parity_keys=$parity_keys parity_bytes=$parity_bytes" | tee "$OUT_DIR/parity_summary.txt"

echo "=== Wave 3: all-hit warm path (prototype must not build/load) ==="
ASC_HOOK_EXP_INV=1
# cache already warm from prototype parity run
reset_inv_state
ASC_HOOK_EXP_INV_BUILD_COUNT=0
ASC_HOOK_EXP_INV_LOAD_COUNT=0
# Do NOT clear hook cache
run_post_init
{
  echo "warm_build_count=$ASC_HOOK_EXP_INV_BUILD_COUNT"
  echo "warm_load_count=$ASC_HOOK_EXP_INV_LOAD_COUNT"
  echo "warm_fallback_count=$ASC_HOOK_EXP_FALLBACK_COUNT"
  echo "warm_inv_answers=$ASC_HOOK_EXP_INV_ANSWER_COUNT"
} | tee "$OUT_DIR/warm_path.txt"
if [[ ${ASC_HOOK_EXP_INV_BUILD_COUNT:-0} -eq 0 && ${ASC_HOOK_EXP_INV_LOAD_COUNT:-0} -eq 0 ]]; then
  warm_ok=PASS
else
  warm_ok=FAIL
fi
echo "warm_path=$warm_ok"

if [[ "$parity_keys" != PASS || "$parity_bytes" != PASS ]]; then
  echo "Stopping before speed gate: parity failed."
  exit 1
fi

echo "=== Wave 3: 10 paired cold trials (alternate order) ==="
# Pair i: if i odd → baseline first; if i even → prototype first
: > "$OUT_DIR/gate_raw.txt"
echo "pair,order,baseline_ms,prototype_ms,winner,proto_build,proto_load,proto_fallback,proto_inv_answers,proto_keys" >> "$OUT_DIR/gate_raw.csv"

for pair in $(seq 1 10); do
  if (( pair % 2 == 1 )); then
    order=baseline_first
  else
    order=prototype_first
  fi

  run_one() {
    local mode="$1" # baseline|prototype
    local ms_file="$2"
    reset_hook_cache
    reset_inv_state
    if [[ "$mode" == baseline ]]; then
      ASC_HOOK_EXP_INV=0
    else
      ASC_HOOK_EXP_INV=1
    fi
    local t0 t1
    t0=$(date +%s%N)
    run_post_init
    t1=$(date +%s%N)
    python3 -c "print(f'{($t1-$t0)/1e6:.3f}')" > "$ms_file"
    echo "$(find data/asc/cache/hook -name '*.sh' | wc -l)" > "${ms_file}.keys"
    if [[ "$mode" == prototype ]]; then
      echo "$ASC_HOOK_EXP_INV_BUILD_COUNT" > "${ms_file}.build"
      echo "$ASC_HOOK_EXP_INV_LOAD_COUNT" > "${ms_file}.load"
      echo "${ASC_HOOK_EXP_FALLBACK_COUNT:-0}" > "${ms_file}.fallback"
      echo "${ASC_HOOK_EXP_INV_ANSWER_COUNT:-0}" > "${ms_file}.answers"
    fi
  }

  b_ms_f="$OUT_DIR/pair${pair}_baseline.ms"
  p_ms_f="$OUT_DIR/pair${pair}_prototype.ms"

  if [[ "$order" == baseline_first ]]; then
    run_one baseline "$b_ms_f"
    run_one prototype "$p_ms_f"
  else
    run_one prototype "$p_ms_f"
    run_one baseline "$b_ms_f"
  fi

  b_ms=$(cat "$b_ms_f")
  p_ms=$(cat "$p_ms_f")
  winner=$(python3 -c "b=float('$b_ms'); p=float('$p_ms'); print('prototype' if p < b else 'baseline')")
  echo "pair=$pair order=$order baseline_ms=$b_ms prototype_ms=$p_ms winner=$winner" | tee -a "$OUT_DIR/gate_raw.txt"
  echo "$pair,$order,$b_ms,$p_ms,$winner,$(cat $p_ms_f.build),$(cat $p_ms_f.load),$(cat $p_ms_f.fallback),$(cat $p_ms_f.answers),$(cat $p_ms_f.keys)" >> "$OUT_DIR/gate_raw.csv"
done

python3 <<'PY' | tee "$OUT_DIR/gate_verdict.txt"
import csv, statistics
from pathlib import Path
rows = list(csv.DictReader(Path("data/exp/hook-cache/wave3/gate_raw.csv").open()))
b = [float(r["baseline_ms"]) for r in rows]
p = [float(r["prototype_ms"]) for r in rows]
wins = sum(1 for r in rows if r["winner"] == "prototype")
b_med = statistics.median(b)
p_med = statistics.median(p)
reduction = (b_med - p_med) / b_med * 100 if b_med else 0
speed_ok = reduction >= 10 and wins >= 8
print(f"baseline_median_ms={b_med:.3f}")
print(f"prototype_median_ms={p_med:.3f}")
print(f"median_reduction_pct={reduction:.2f}")
print(f"prototype_pair_wins={wins}/10")
print(f"speed_gate={'PASS' if speed_ok else 'FAIL'}")
print(f"parity_keys=PASS")
print(f"parity_bytes=PASS")
warm = Path("data/exp/hook-cache/wave3/warm_path.txt").read_text()
warm_ok = "warm_build_count=0" in warm and "warm_load_count=0" in warm
print(f"warm_path={'PASS' if warm_ok else 'FAIL'}")
overall = speed_ok and warm_ok
print(f"GATE_VERDICT={'PASS' if overall else 'FAIL'}")
print("baseline_ms=" + ",".join(f"{x:.3f}" for x in b))
print("prototype_ms=" + ",".join(f"{x:.3f}" for x in p))
PY

echo "=== Wave 3 done ==="
ls -la "$OUT_DIR" | head -40
