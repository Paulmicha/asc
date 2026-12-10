#!/usr/bin/env bash

##
# Smoke tests for asc/log/wrap.sh and asc/thread/wrap.sh.
#
# @requires asc/vendor/shunit2
#
# @example
#   asc/test/asc/wrap.test.sh
#

. asc/bootstrap.sh

p_test_entry='make-list-entry-points'
p_log_scope='make/list_entry_points'

# Newest dated capture for an entry under data/log/$scope/…/$time.$entry.txt
f_test_latest_dated_log() {
  local p_entry="$1"
  local p_scope="${2:-log}"

  find "data/log/$p_scope" -type f -name "*.${p_entry}.txt" 2>/dev/null \
    | sort \
    | tail -1
}

# log.wrap returns before inner thread.wrap writes YAML; poll instead of sleep.
f_test_wait_yml() {
  local p_yml="$1"
  local i

  for i in $(seq 1 80); do
    if [[ -f "$p_yml" ]]; then
      return 0
    fi

    sleep 0.1
  done
  return 1
}

oneTimeTearDown() {
  rm -f \
    "data/thread/${p_test_entry}.txt" \
    "data/thread/${p_test_entry}.sidecar.txt" \
    "data/thread/${p_test_entry}.pid" \
    "data/thread/${p_test_entry}.yml" \
    "data/log/${p_test_entry}.txt" \
    "data/log/${p_test_entry}.sidecar.txt"
  find "data/log/${p_log_scope}" -type f -name "*.${p_test_entry}.txt*" \
    -delete 2>/dev/null || true
}

test_wrap_rejects_invalid_entry() {
  local stdout_file stderr_file
  local exit_code=0
  local frame_flags=''

  stdout_file="$(mktemp "$PWD/data/tmp/thread-wrap-stdout.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/thread-wrap-stderr.XXXXXX")"

  asc/thread/wrap.sh '__not_a_make_entry__' >"$stdout_file" 2>"$stderr_file" \
    || exit_code=$?

  assertEquals 'invalid entry point must abort' 1 "$exit_code"
  assertEquals 'thread.wrap invalid entry keeps stdout empty' '' "$(cat "$stdout_file")"
  assertTrue 'stderr names thread.wrap source' \
    "grep -q 'asc/thread/wrap.sh' '$stderr_file'"
  assertTrue 'stderr explains valid make entry points' \
    "grep -q 'only supports valid make entry points' '$stderr_file'"
  assertTrue 'stderr includes Aborting (1)' \
    "grep -q 'Aborting (1).' '$stderr_file'"

  # Exact framing matches the former multi-echo Aborting block
  # (leading blank line + trailing blank line → ends with \n\n).
  # Byte check in Python: $(...) would strip a lone trailing newline.
  frame_flags="$(python3 -c \
    'import pathlib,sys; b=pathlib.Path(sys.argv[1]).read_bytes(); print(int(b.startswith(b"\n")), int(b.endswith(b"\n\n")))' \
    "$stderr_file")"
  assertEquals 'stderr framed with leading and trailing blank lines' '1 1' "$frame_flags"

  rm -f -- "$stdout_file" "$stderr_file"
}

##
# log.wrap invalid entry aborts via throw (stderr + status 1) in a child shell.
#
test_log_wrap_rejects_invalid_entry() {
  local stdout_file stderr_file
  local exit_code=0
  local frame_flags=''

  stdout_file="$(mktemp "$PWD/data/tmp/log-wrap-stdout.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/log-wrap-stderr.XXXXXX")"

  asc/log/wrap.sh '__not_a_make_entry__' >"$stdout_file" 2>"$stderr_file" \
    || exit_code=$?

  assertEquals 'log.wrap invalid entry must abort with 1' 1 "$exit_code"
  assertEquals 'log.wrap invalid entry keeps stdout empty' '' "$(cat "$stdout_file")"
  assertTrue 'stderr names log.wrap source' \
    "grep -q 'asc/log/wrap.sh' '$stderr_file'"
  assertTrue 'stderr explains valid make entry points' \
    "grep -q 'only supports valid make entry points' '$stderr_file'"
  assertTrue 'stderr includes Aborting (1)' \
    "grep -q 'Aborting (1).' '$stderr_file'"

  frame_flags="$(python3 -c \
    'import pathlib,sys; b=pathlib.Path(sys.argv[1]).read_bytes(); print(int(b.startswith(b"\n")), int(b.endswith(b"\n\n")))' \
    "$stderr_file")"
  assertEquals 'stderr framed with leading and trailing blank lines' '1 1' "$frame_flags"

  rm -f -- "$stdout_file" "$stderr_file"
}

test_thread_wrap_starts_debug() {
  local output=''
  local exit_code=0
  local p_yml="data/thread/${p_test_entry}.yml"

  rm -f "$p_yml" "data/thread/${p_test_entry}.pid"

  output="$(asc/thread/wrap.sh "$p_test_entry" 2>&1)" || exit_code=$?

  assertEquals 'thread wrap must succeed' 0 "$exit_code"
  assertTrue 'yaml record must exist' "f_test_wait_yml '$p_yml'"
  assertTrue 'output mentions PID' "[[ '$output' == *'Thread started'* ]]"
  assertFalse 'thread output file must not exist' \
    "[[ -f 'data/thread/${p_test_entry}.txt' ]]"
  assertFalse 'legacy pid file must not exist' \
    "[[ -f 'data/thread/${p_test_entry}.pid' ]]"

  unset thread_tree_arr

  f_thread_yml_load "$p_test_entry"

  assertTrue 'owner must be set' "[[ -n '$thread_owner' ]]"
  assertTrue 'script must be absolute' "[[ '$thread_script' == /* ]]"
  assertTrue 'started_ms has fractional seconds' \
    "[[ '$thread_started_ms' == *.* ]]"
  assertTrue 'status is set' \
    "[[ '$thread_status' == 'running' || '$thread_status' == 'exited' ]]"
}

test_log_wrap_chains_thread_wrap() {
  local output=''
  local exit_code=0
  local p_yml="data/thread/${p_test_entry}.yml"
  local log_file=''

  rm -f \
    "data/log/${p_test_entry}.txt" \
    "data/log/${p_test_entry}.sidecar.txt" \
    "$p_yml"
  find "data/log/${p_log_scope}" -type f -name "*.${p_test_entry}.txt*" \
    -delete 2>/dev/null || true

  output="$(asc/log/wrap.sh asc/thread/wrap.sh "$p_test_entry" 2>&1)" || exit_code=$?

  assertEquals 'log wrap chain must succeed' 0 "$exit_code"
  assertTrue 'output mentions PID' "[[ '$output' == *'Log started'* ]]"
  assertTrue 'notice names dated log path' \
    "[[ '$output' == *'data/log/${p_log_scope}/'*'.${p_test_entry}.txt'* ]]"

  log_file="$(f_test_latest_dated_log "$p_test_entry" "$p_log_scope")"

  assertTrue 'dated log output must exist' "[[ -n '$log_file' && -f '$log_file' ]]"
  assertFalse 'legacy flat log must not be created' \
    "[[ -f 'data/log/${p_test_entry}.txt' ]]"
  assertTrue 'yaml record must exist' "f_test_wait_yml '$p_yml'"
  assertFalse 'thread output file must not exist' \
    "[[ -f 'data/thread/${p_test_entry}.txt' ]]"

  unset thread_tree_arr
  f_thread_yml_load "$p_test_entry"

  assertEquals 'thread output records ASC_LOG_FILE path' "$log_file" "$thread_output"
}

##
# Pile-up skip is nonfatal stdout notice (status 0); does not start storage.
#
test_log_wrap_pileup_skip_notice() {
  local stdout_file stderr_file
  local exit_code=0
  local sleeper_pid=''
  local expected=''
  local frame_flags=''
  local before_logs=''
  local after_logs=''

  stdout_file="$(mktemp "$PWD/data/tmp/log-wrap-pileup-stdout.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/log-wrap-pileup-stderr.XXXXXX")"

  rm -f \
    "data/log/${p_test_entry}.txt" \
    "data/log/${p_test_entry}.sidecar.txt" \
    "data/thread/${p_test_entry}.yml"

  before_logs="$(find "data/log/${p_log_scope}" -type f \
    -name "*.${p_test_entry}.txt" 2>/dev/null | sort | tr '\n' ' ')"

  sleep 120 &
  sleeper_pid=$!
  ASC_THREAD_PID="$sleeper_pid" \
    ASC_THREAD_ENTRY="$p_test_entry" \
    ASC_THREAD_STATUS='running' \
    f_thread_yml_write "$p_test_entry"

  asc/log/wrap.sh "$p_test_entry" >"$stdout_file" 2>"$stderr_file" \
    || exit_code=$?

  expected="Log/thread '${p_test_entry}' already running (PID ${sleeper_pid}); skip."
  frame_flags="$(python3 -c \
    'import pathlib,sys; b=pathlib.Path(sys.argv[1]).read_bytes(); print(int(b.endswith(b"\n")), int(b.endswith(b"\n\n")))' \
    "$stdout_file")"
  after_logs="$(find "data/log/${p_log_scope}" -type f \
    -name "*.${p_test_entry}.txt" 2>/dev/null | sort | tr '\n' ' ')"
  local no_flat=0

  [[ ! -f "data/log/${p_test_entry}.txt" ]] && no_flat=1

  # Cleanup fixtures before asserts so a failure cannot leave a sleeper running.
  kill "$sleeper_pid" 2>/dev/null || true
  wait "$sleeper_pid" 2>/dev/null || true
  rm -f -- "data/thread/${p_test_entry}.yml"

  assertEquals 'pile-up skip must exit 0' 0 "$exit_code"
  assertEquals 'stderr empty on pile-up skip' '' "$(cat "$stderr_file")"
  assertEquals 'exact pile-up skip stdout' "$expected" "$(cat "$stdout_file")"
  # Prefer byte framing that keeps the single trailing newline from notice/echo.
  assertEquals 'pile-up stdout ends with one newline' '1 0' "$frame_flags"
  assertEquals 'pile-up must not create flat log' 1 "$no_flat"
  assertEquals 'pile-up must not create dated log' "$before_logs" "$after_logs"

  rm -f -- "$stdout_file" "$stderr_file"
}

##
# Default fs writer creates a dated capture under data/log/$scope/.
#
test_log_wrap_default_writer_creates_dated_log() {
  local output=''
  local exit_code=0
  local log_file=''
  local pid=''

  find "data/log/${p_log_scope}" -type f -name "*.${p_test_entry}.txt*" \
    -delete 2>/dev/null || true

  output="$(asc/log/wrap.sh "$p_test_entry" 2>&1)" || exit_code=$?

  assertEquals 'default writer must succeed' 0 "$exit_code"
  assertTrue 'announces Log started' "[[ '$output' == *'Log started'* ]]"

  log_file="$(f_test_latest_dated_log "$p_test_entry" "$p_log_scope")"
  pid="$(echo "$output" | sed -n 's/.*PID \([0-9][0-9]*\).*/\1/p' | head -1)"

  assertTrue 'dated log created' "[[ -n '$log_file' && -f '$log_file' ]]"
  assertTrue 'notice mentions created path' "[[ '$output' == *'$log_file'* ]]"
  assertTrue 'PID parsed' "[[ -n '$pid' ]]"

  # Wait briefly so background make-list-entry-points can finish.
  local i
  for i in $(seq 1 40); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
}

##
# Explicit WRITER=fs wins over ASC_LOG_WRITER; missing writer aborts safely.
#
test_log_wrap_writer_precedence_and_missing() {
  local stdout_file stderr_file
  local exit_code=0
  local hook_path='asc/log/write.fs.hook.sh'
  local hook_bak=''
  local had_hook=0
  local restore_ok=0
  local output=''
  local log_file=''

  # Explicit default beats a bogus global.
  find "data/log/${p_log_scope}" -type f -name "*.${p_test_entry}.txt*" \
    -delete 2>/dev/null || true

  output="$(
    ASC_LOG_WRITER='missing-writer' WRITER='fs' \
      asc/log/wrap.sh "$p_test_entry" 2>&1
  )" || exit_code=$?

  assertEquals 'explicit WRITER=fs must succeed despite ASC_LOG_WRITER' \
    0 "$exit_code"
  log_file="$(f_test_latest_dated_log "$p_test_entry" "$p_log_scope")"
  assertTrue 'explicit fs still writes dated log' \
    "[[ -n '$log_file' && -f '$log_file' ]]"

  # Missing writer implementation: hide fs hook; restore even on interrupt.
  exit_code=0
  stdout_file="$(mktemp "$PWD/data/tmp/log-wrap-writer-stdout.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/log-wrap-writer-stderr.XXXXXX")"

  if [[ -e "$hook_path" ]]; then
    had_hook=1
    hook_bak="$(mktemp "$PWD/data/tmp/log-wrap-writer.hook.XXXXXX")"
    mv -- "$hook_path" "$hook_bak"
  else
    rm -f -- "$hook_path"
  fi

  restore_writer_hook() {
    if [[ $had_hook -eq 1 && -n "$hook_bak" && -e "$hook_bak" ]]; then
      mv -- "$hook_bak" "$hook_path" && restore_ok=1
    else
      rm -f -- "$hook_path"
      [[ -n "$hook_bak" ]] && rm -f -- "$hook_bak"
      restore_ok=1
    fi
  }
  trap restore_writer_hook EXIT INT TERM

  rm -f data/asc/cache/hook/*log*write* 2>/dev/null || true

  ASC_LOG_WRITER='missing-writer' \
    asc/log/wrap.sh "$p_test_entry" >"$stdout_file" 2>"$stderr_file" \
    || exit_code=$?

  trap - EXIT INT TERM
  restore_writer_hook

  assertEquals 'write.fs.hook.sh original state restored' 1 "$restore_ok"

  if [[ $had_hook -eq 1 ]]; then
    assertTrue 'restored write.fs.hook.sh must exist' "[[ -e '$hook_path' ]]"
  else
    assertFalse 'absent write.fs.hook.sh must stay absent' "[[ -e '$hook_path' ]]"
  fi

  assertEquals 'missing writer must abort with 1' 1 "$exit_code"
  assertEquals 'missing writer keeps stdout empty' '' "$(cat "$stdout_file")"
  assertTrue 'stderr names log.wrap source' \
    "grep -q 'asc/log/wrap.sh' '$stderr_file'"
  assertTrue 'stderr explains no implementation match' \
    "grep -q 'no implementation match' '$stderr_file'"
  assertTrue 'stderr shows WRITER value slot' \
    "grep -q \"WRITER =\" '$stderr_file'"

  rm -f -- "$stdout_file" "$stderr_file"
}

##
# notice must not leave HANDLER/LV that would skew a later error()'s defaults.
#
test_log_wrap_notice_does_not_pollute_error_handler() {
  local status=0

  unset LV HANDLER DEFAULT_VARIANTS ARGS ASC_ERROR_HANDLER
  notice 'wrap-isolation-probe' >/dev/null
  assertFalse 'HANDLER unset after notice' '[[ -v HANDLER ]]'
  assertFalse 'LV unset after notice' '[[ -v LV ]]'
  assertFalse 'DEFAULT_VARIANTS unset after notice' '[[ -v DEFAULT_VARIANTS ]]'

  error 'after-notice' >/dev/null 2>&1 || status=$?
  assertEquals 'error after notice returns default p_code' 1 "$status"
  assertFalse 'error does not leak p_handler' '[[ -v p_handler ]]'
  assertFalse 'error does not leak p_lv' '[[ -v p_lv ]]'
  assertFalse 'error does not leave HANDLER set' '[[ -v HANDLER ]]'
  assertFalse 'error does not leave LV set' '[[ -v LV ]]'

  unset LV HANDLER DEFAULT_VARIANTS ARGS ASC_ERROR_HANDLER
}

. asc/vendor/shunit2/shunit2
