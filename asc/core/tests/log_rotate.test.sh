#!/usr/bin/env bash

##
# Focused coverage for asc/log/rotate.sh (notice pilot).
#
# Uses disposable oversized logs under data/log/ and cleans them up.
#
# @requires asc/vendor/shunit2
#
# @example
#   bash asc/core/tests/log_rotate.test.sh
#   make core-test-log-rotate
#

. asc/bootstrap.sh

p_rotate_entry='notice-rotate-pilot'
p_rotate_log="data/log/${p_rotate_entry}.txt"

# Synthetic dated path (rotate finds by *.${entry}.txt under data/log/).
# Using a subject/action scope; legacy data/log/log/… trees still match find.
p_dated_dir="data/log/notice/rotate_pilot/2026/12/06"
p_dated_log="${p_dated_dir}/11.06.55.1234.${p_rotate_entry}.txt"

oneTimeTearDown() {
  rm -f \
    "$p_rotate_log" \
    "${p_rotate_log}.1" \
    "${p_rotate_log}.2" \
    "data/log/${p_rotate_entry}.sidecar.txt" \
    "$p_dated_log" \
    "${p_dated_log}.1" \
    "${p_dated_log}.2"
}

##
# Oversized primary log rotates, prints the Rotated line on stdout, status 0.
#
test_log_rotate_oversized_emits_rotated_notice() {
  local stdout_file stderr_file
  local exit_code=0
  local expected=''
  local size=0

  rm -f "$p_rotate_log" "${p_rotate_log}.1" "${p_rotate_log}.2"
  dd if=/dev/zero of="$p_rotate_log" bs=1048592 count=1 status=none
  size="$(stat -c '%s' "$p_rotate_log")"

  stdout_file="$(mktemp "$PWD/data/tmp/log-rotate-stdout.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/log-rotate-stderr.XXXXXX")"

  asc/log/rotate.sh "$p_rotate_entry" >"$stdout_file" 2>"$stderr_file" \
    || exit_code=$?

  expected="Rotated: ${p_rotate_log} -> ${p_rotate_log}.1 (${size} bytes)"

  assertEquals 'rotate must succeed' 0 "$exit_code"
  assertEquals 'exact Rotated stdout bytes' "$expected" "$(cat "$stdout_file")"
  assertEquals 'stderr must stay empty' '' "$(cat "$stderr_file")"
  assertTrue 'rotated archive exists' "[[ -f '${p_rotate_log}.1' ]]"
  assertEquals 'fresh log is empty' 0 "$(stat -c '%s' "$p_rotate_log")"

  rm -f -- "$stdout_file" "$stderr_file"
}

##
# Undersized log is a silent no-op (no notice, status 0).
#
test_log_rotate_undersized_is_silent() {
  local stdout_file stderr_file
  local exit_code=0

  rm -f "$p_rotate_log" "${p_rotate_log}.1" "${p_rotate_log}.2"
  printf 'small' >"$p_rotate_log"

  stdout_file="$(mktemp "$PWD/data/tmp/log-rotate-stdout.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/log-rotate-stderr.XXXXXX")"

  asc/log/rotate.sh "$p_rotate_entry" >"$stdout_file" 2>"$stderr_file" \
    || exit_code=$?

  assertEquals 'undersize rotate must succeed' 0 "$exit_code"
  assertEquals 'undersize stdout empty' '' "$(cat "$stdout_file")"
  assertEquals 'undersize stderr empty' '' "$(cat "$stderr_file")"
  assertFalse 'no .1 archive for undersize' "[[ -f '${p_rotate_log}.1' ]]"
  assertEquals 'undersize file unchanged' 'small' "$(cat "$p_rotate_log")"

  rm -f -- "$stdout_file" "$stderr_file"
}

##
# Sidecar *.sidecar.txt files must not rotate even when oversized.
#
test_log_rotate_skips_sidecar_txt() {
  local sidecar="data/log/${p_rotate_entry}.sidecar.txt"
  local exit_code=0

  rm -f "$p_rotate_log" "${p_rotate_log}.1" "$sidecar" "${sidecar}.1"
  dd if=/dev/zero of="$sidecar" bs=1048592 count=1 status=none

  asc/log/rotate.sh >/dev/null 2>&1 || exit_code=$?

  assertEquals 'all-logs rotate must succeed' 0 "$exit_code"
  assertTrue 'sidecar remains in place' "[[ -f '$sidecar' ]]"
  assertFalse 'sidecar must not gain .1' "[[ -f '${sidecar}.1' ]]"

  rm -f "$sidecar"
}

##
# Dated writer paths rotate by entry name the same way as legacy flat files.
#
test_log_rotate_dated_entry_path() {
  local stdout_file stderr_file
  local exit_code=0
  local size=0

  rm -f "$p_dated_log" "${p_dated_log}.1" "${p_dated_log}.2" "$p_rotate_log"
  mkdir -p "$p_dated_dir"
  dd if=/dev/zero of="$p_dated_log" bs=1048592 count=1 status=none
  size="$(stat -c '%s' "$p_dated_log")"

  stdout_file="$(mktemp "$PWD/data/tmp/log-rotate-dated-stdout.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/log-rotate-dated-stderr.XXXXXX")"

  asc/log/rotate.sh "$p_rotate_entry" >"$stdout_file" 2>"$stderr_file" \
    || exit_code=$?

  assertEquals 'dated rotate must succeed' 0 "$exit_code"
  assertEquals 'dated Rotated stdout' \
    "Rotated: ${p_dated_log} -> ${p_dated_log}.1 (${size} bytes)" \
    "$(cat "$stdout_file")"
  assertEquals 'dated stderr empty' '' "$(cat "$stderr_file")"
  assertTrue 'dated .1 archive exists' "[[ -f '${p_dated_log}.1' ]]"
  assertEquals 'dated fresh log empty' 0 "$(stat -c '%s' "$p_dated_log")"

  rm -f -- "$stdout_file" "$stderr_file"
}

##
# Non-default notice HANDLER still fires pre/main/post for the Rotated path.
#
test_log_rotate_notice_hooks_with_custom_handler() {
  local probe_dir probe_log
  local exit_code=0
  local stdout=''

  probe_dir="$(mktemp -d "$PWD/data/tmp/log-rotate-notice-probe.XXXXXX")"
  probe_log="$probe_dir/probe.log"
  export ROTATE_NOTICE_PROBE_LOG="$probe_log"

  cat >asc/instance/pre_notice.rotprobe.hook.sh <<'EOF'
#!/usr/bin/env bash
printf 'pre:%s\n' "$ARGS" >>"$ROTATE_NOTICE_PROBE_LOG"
EOF
  cat >asc/instance/notice.rotprobe.hook.sh <<'EOF'
#!/usr/bin/env bash
printf 'main:%s\n' "$ARGS" >>"$ROTATE_NOTICE_PROBE_LOG"
echo "$ARGS"
EOF
  cat >asc/instance/post_notice.rotprobe.hook.sh <<'EOF'
#!/usr/bin/env bash
printf 'post:%s\n' "$ARGS" >>"$ROTATE_NOTICE_PROBE_LOG"
EOF

  rm -f "$p_rotate_log" "${p_rotate_log}.1" "${p_rotate_log}.2"
  dd if=/dev/zero of="$p_rotate_log" bs=1048592 count=1 status=none

  # Warm inventories pick up the disposable HANDLER hooks.
  if [[ "$(type -t f_cache_clear)" == 'function' ]]; then
    f_cache_clear >/dev/null 2>&1 || true
  fi

  rm -f data/asc/cache/hooks/*notice*rotprobe* 2>/dev/null || true

  stdout="$(
    HANDLER='rotprobe' asc/log/rotate.sh "$p_rotate_entry" 2>/dev/null
  )" || exit_code=$?

  assertEquals 'custom-handler rotate succeeds' 0 "$exit_code"
  assertTrue 'stdout still carries Rotated text' "[[ '$stdout' == Rotated:* ]]"
  assertTrue 'pre notice hook ran' "grep -q '^pre:Rotated:' '$probe_log'"
  assertTrue 'main notice hook ran' "grep -q '^main:Rotated:' '$probe_log'"
  assertTrue 'post notice hook ran' "grep -q '^post:Rotated:' '$probe_log'"

  rm -f \
    asc/instance/pre_notice.rotprobe.hook.sh \
    asc/instance/notice.rotprobe.hook.sh \
    asc/instance/post_notice.rotprobe.hook.sh
  rm -rf -- "$probe_dir"
  unset ROTATE_NOTICE_PROBE_LOG
}

. asc/vendor/shunit2/shunit2
