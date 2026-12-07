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

  # Exact framing matches the former multi-echo Aborting block
  # (leading blank line + trailing blank line → ends with \n\n).
  # Byte check in Python: $(...) would strip a lone trailing newline.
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

  rm -f \
    "data/log/${p_test_entry}.txt" \
    "data/log/${p_test_entry}.sidecar.txt" \
    "$p_yml"

  output="$(asc/log/wrap.sh asc/thread/wrap.sh "$p_test_entry" 2>&1)" || exit_code=$?

  assertEquals 'log wrap chain must succeed' 0 "$exit_code"
  assertTrue 'log sidecar must exist' \
    "[[ -f 'data/log/${p_test_entry}.sidecar.txt' ]]"
  assertTrue 'log output must exist' \
    "[[ -f 'data/log/${p_test_entry}.txt' ]]"
  assertTrue 'output mentions PID' "[[ '$output' == *'Log started'* ]]"
  assertTrue 'yaml record must exist' "f_test_wait_yml '$p_yml'"
  assertFalse 'thread output file must not exist' \
    "[[ -f 'data/thread/${p_test_entry}.txt' ]]"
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

  stdout_file="$(mktemp "$PWD/data/tmp/log-wrap-pileup-stdout.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/log-wrap-pileup-stderr.XXXXXX")"

  rm -f \
    "data/log/${p_test_entry}.txt" \
    "data/log/${p_test_entry}.sidecar.txt" \
    "data/thread/${p_test_entry}.yml"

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
  local no_log=0

  [[ ! -f "data/log/${p_test_entry}.txt" ]] && no_log=1

  # Cleanup fixtures before asserts so a failure cannot leave a sleeper running.
  kill "$sleeper_pid" 2>/dev/null || true
  wait "$sleeper_pid" 2>/dev/null || true
  rm -f -- "data/thread/${p_test_entry}.yml"

  assertEquals 'pile-up skip must exit 0' 0 "$exit_code"
  assertEquals 'stderr empty on pile-up skip' '' "$(cat "$stderr_file")"
  assertEquals 'exact pile-up skip stdout' "$expected" "$(cat "$stdout_file")"
  # Prefer byte framing that keeps the single trailing newline from notice/echo.
  assertEquals 'pile-up stdout ends with one newline' '1 0' "$frame_flags"
  assertEquals 'pile-up must not create log output' 1 "$no_log"

  rm -f -- "$stdout_file" "$stderr_file"
}

##
# Missing log/storage hook aborts via throw (stderr + status 1) in a child shell.
# Temporarily hides the production hook under data/tmp when present; always
# restore the original tree state (present or absent) before asserts.
#
test_log_wrap_missing_storage_throws() {
  local stdout_file stderr_file hook_path hook_bak=''
  local exit_code=0
  local frame_flags=''
  local had_hook=0
  local restore_ok=0

  hook_path='asc/log/storage.hook.sh'
  stdout_file="$(mktemp "$PWD/data/tmp/log-wrap-storage-stdout.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/log-wrap-storage-stderr.XXXXXX")"

  rm -f \
    "data/log/${p_test_entry}.txt" \
    "data/log/${p_test_entry}.sidecar.txt" \
    "data/thread/${p_test_entry}.yml"

  if [[ -e "$hook_path" ]]; then
    had_hook=1
    hook_bak="$(mktemp "$PWD/data/tmp/log-wrap-storage.hook.XXXXXX")"
    mv -- "$hook_path" "$hook_bak"
  else
    rm -f -- "$hook_path"
  fi

  rm -f data/asc/cache/hooks/*log*storage* 2>/dev/null || true

  asc/log/wrap.sh "$p_test_entry" >"$stdout_file" 2>"$stderr_file" \
    || exit_code=$?

  # Restore original hook presence before any assert can leave the tree broken.
  if [[ $had_hook -eq 1 ]]; then
    mv -- "$hook_bak" "$hook_path" && restore_ok=1
  else
    rm -f -- "$hook_path"
    [[ -n "$hook_bak" ]] && rm -f -- "$hook_bak"
    restore_ok=1
  fi

  assertEquals 'storage.hook.sh original state restored' 1 "$restore_ok"

  if [[ $had_hook -eq 1 ]]; then
    assertTrue 'restored storage.hook.sh must exist' "[[ -e '$hook_path' ]]"
  else
    assertFalse 'absent storage.hook.sh must stay absent' "[[ -e '$hook_path' ]]"
  fi

  assertEquals 'missing storage must abort with 1' 1 "$exit_code"
  assertEquals 'missing storage keeps stdout empty' '' "$(cat "$stdout_file")"
  assertTrue 'stderr names log.wrap source' \
    "grep -q 'asc/log/wrap.sh' '$stderr_file'"
  assertTrue 'stderr explains no implementation match' \
    "grep -q 'no implementation match' '$stderr_file'"
  assertTrue 'stderr includes Aborting (1)' \
    "grep -q 'Aborting (1).' '$stderr_file'"
  assertTrue 'stderr still shows STACK_VERSION = HOST_OS value slot' \
    "grep -q \"STACK_VERSION =\" '$stderr_file'"

  frame_flags="$(python3 -c \
    'import pathlib,sys; b=pathlib.Path(sys.argv[1]).read_bytes(); print(int(b.startswith(b"\n")), int(b.endswith(b"\n\n")))' \
    "$stderr_file")"
  assertEquals 'stderr framed with leading and trailing blank lines' '1 1' "$frame_flags"

  rm -f -- "$stdout_file" "$stderr_file"
}

. asc/vendor/shunit2/shunit2
