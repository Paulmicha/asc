#!/usr/bin/env bash

##
# Smoke tests for log wrappers logged-chain (lc), logged-batch (lb), logged-pipe (lp).
#
# Parent observability = log/wrap dated capture under
# data/log/$scope/YYYY/MM/DD/HH.MM.SS.MS.<entry>.txt
# ($scope = subject/action of the wrapped parent entry)
#
# @requires asc/vendor/shunit2
#
# @example
#   asc/test/asc/logged_wrappers.test.sh
#   make core-test-logged-wrappers
#

. asc/bootstrap.sh

# Extract PID from "Log started (PID N)." lines.
f_test_log_pid() {
  local output="$1"

  echo "$output" | sed -n 's/.*PID \([0-9][0-9]*\).*/\1/p' | head -1
}

f_test_wait_pid() {
  local pid="$1"
  local i

  [[ -n "$pid" ]] || return 1

  for i in $(seq 1 80); do
    if ! kill -0 "$pid" 2>/dev/null; then
      return 0
    fi

    sleep 0.25
  done
  return 1
}

f_test_entry_scope() {
  case "$1" in
    chain) printf '%s' 'instance/chain' ;;
    thread-batch) printf '%s' 'thread/batch' ;;
    thread-pipe) printf '%s' 'thread/pipe' ;;
    *) printf '%s' '' ;;
  esac
}

f_test_latest_dated_log() {
  local p_entry="$1"
  local p_scope

  p_scope="$(f_test_entry_scope "$p_entry")"
  [[ -n "$p_scope" ]] || return 1

  find "data/log/${p_scope}" -type f -name "*.${p_entry}.txt" 2>/dev/null \
    | sort \
    | tail -1
}

f_test_clean_entry_logs() {
  local p_entry="$1"
  local p_scope

  p_scope="$(f_test_entry_scope "$p_entry")"
  rm -f "data/log/${p_entry}.txt" "data/log/${p_entry}.sidecar.txt"
  [[ -n "$p_scope" ]] || return 0
  find "data/log/${p_scope}" -type f -name "*.${p_entry}.txt*" \
    -delete 2>/dev/null || true
}

oneTimeTearDown() {
  f_test_clean_entry_logs chain
  f_test_clean_entry_logs thread-batch
  f_test_clean_entry_logs thread-pipe
}

test_logged_chain_parent_observability() {
  local output=''
  local exit_code=0
  local pid=''
  local log_file=''
  local marker="asc-logged-wrappers-smoke-chain-$$"

  f_test_clean_entry_logs chain

  # Two quiet steps: make debug (echo.make.sh) via e:N: ordering.
  output="$(asc/instance/logged/chain.sh \
    e:1:debug a:"${marker}-1" \
    e:2:debug a:"${marker}-2" 2>&1)" || exit_code=$?

  assertEquals 'logged_chain launcher must succeed' 0 "$exit_code"
  assertTrue 'announces Log started' "[[ '$output' == *'Log started'* ]]"
  assertTrue 'parent log path is dated under data/log/instance/chain/' \
    "[[ '$output' == *'data/log/instance/chain/'*'.chain.txt'* ]]"

  pid="$(f_test_log_pid "$output")"
  log_file="$(f_test_latest_dated_log chain)"

  assertTrue 'PID parsed' "[[ -n '$pid' ]]"
  assertTrue 'background chain finished' "f_test_wait_pid '$pid'"
  assertTrue 'dated output log exists' "[[ -n '$log_file' && -f '$log_file' ]]"
  assertTrue 'notice mentions created path' "[[ '$output' == *'$log_file'* ]]"
  assertTrue 'step 1 marker in parent log' \
    "grep -q '${marker}-1' '$log_file'"
  assertTrue 'step 2 marker in parent log' \
    "grep -q '${marker}-2' '$log_file'"
}

test_logged_batch_parent_observability() {
  local output=''
  local exit_code=0
  local pid=''
  local log_file=''
  local marker="asc-logged-wrappers-smoke-batch-$$"

  f_test_clean_entry_logs thread-batch

  output="$(asc/instance/logged/batch.sh \
    e:debug a:"${marker}-a" \
    e:debug a:"${marker}-b" 2>&1)" || exit_code=$?

  assertEquals 'logged_batch launcher must succeed' 0 "$exit_code"
  assertTrue 'announces Log started' "[[ '$output' == *'Log started'* ]]"
  assertTrue 'parent log path is dated under data/log/thread/batch/' \
    "[[ '$output' == *'data/log/thread/batch/'*'.thread-batch.txt'* ]]"

  pid="$(f_test_log_pid "$output")"
  log_file="$(f_test_latest_dated_log thread-batch)"

  assertTrue 'PID parsed' "[[ -n '$pid' ]]"
  assertTrue 'background batch finished' "f_test_wait_pid '$pid'"
  assertTrue 'dated output log exists' "[[ -n '$log_file' && -f '$log_file' ]]"
  assertTrue 'branch a in parent log' \
    "grep -q '${marker}-a' '$log_file'"
  assertTrue 'branch b in parent log' \
    "grep -q '${marker}-b' '$log_file'"
}

test_logged_pipe_shell_stages_observability() {
  local output=''
  local exit_code=0
  local pid=''
  local log_file=''
  local marker="asc-logged-wrappers-smoke-pipe-$$"

  f_test_clean_entry_logs thread-pipe

  output="$(asc/instance/logged/pipe.sh \
    "echo ${marker}" \
    "grep ${marker}" 2>&1)" || exit_code=$?

  assertEquals 'logged_pipe launcher must succeed' 0 "$exit_code"
  assertTrue 'announces Log started' "[[ '$output' == *'Log started'* ]]"
  assertTrue 'parent log path is dated under data/log/thread/pipe/' \
    "[[ '$output' == *'data/log/thread/pipe/'*'.thread-pipe.txt'* ]]"

  pid="$(f_test_log_pid "$output")"
  log_file="$(f_test_latest_dated_log thread-pipe)"

  assertTrue 'PID parsed' "[[ -n '$pid' ]]"
  assertTrue 'background pipe finished' "f_test_wait_pid '$pid'"
  assertTrue 'dated output log exists' "[[ -n '$log_file' && -f '$log_file' ]]"
  assertTrue 'piped marker in parent log' \
    "grep -q '${marker}' '$log_file'"
  assertFalse 'pipe must not show command-not-found' \
    "grep -q 'command not found' '$log_file'"
}

test_sequence_fail_fast() {
  local exit_code=0

  asc/thread/sequence.sh e:__logged_wrappers_smoke_missing__ e:debug \
    >/dev/null 2>&1 || exit_code=$?

  assertNotEquals 'unknown first entry must fail' 0 "$exit_code"
}

test_sequence_join_semicolon_continues() {
  local output=''
  local exit_code=0
  local marker="asc-logged-wrappers-join-$$"

  output="$(asc/thread/sequence.sh 'join:;' \
    e:__logged_wrappers_smoke_missing__ \
    e:debug a:"${marker}" 2>&1)" || exit_code=$?

  assertNotEquals 'join:; still nonzero when a step fails' 0 "$exit_code"
  assertTrue 'second step still ran' "[[ '$output' == *'${marker}'* ]]"
}

. asc/vendor/shunit2/shunit2
