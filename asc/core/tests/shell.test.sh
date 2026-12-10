#!/usr/bin/env bash

##
# ASC shell utility tests (asc/core/utils/shell.manual-inc.sh).
#
# @requires asc/vendor/shunit2
#
# This file may be dynamically executed.
# @see asc/core/test.sh
#

. asc/bootstrap.sh

##
# f_print_current_user should write a non-empty username via printf -v.
#
test_f_print_current_user() {
  local user=''

  f_print_current_user 'user'

  assertNotNull 'f_print_current_user should print something' "$user"
  assertTrue 'f_print_current_user should look like a username' \
    "[[ \"$user\" =~ ^[A-Za-z0-9._-]+\$ ]]"
}

##
# f_host_os / f_host_ip write via printf -v (wave 6).
#
test_f_host_os_and_ip_output_vars() {
  local host_os='' host_ip=''

  f_host_os 'host_os'

  assertTrue 'f_host_os should write a non-empty slug' "[[ -n \"$host_os\" ]]"
  assertTrue 'f_host_os should be lowercase slug-ish' \
    "[[ \"$host_os\" =~ ^[a-z0-9._-]+\$ ]]"

  f_host_ip 'host_ip'
  # May be empty on hosts without a global-scope IPv4; still must not echo.
  assertTrue 'f_host_ip output var is set (possibly empty)' "[[ -n \"\${host_ip+x}\" ]]"
}

##
# i_am_su reflects whether the effective user is root.
#
test_i_am_su() {
  if [[ "$(id -u)" -eq 0 ]]; then
    assertTrue 'root should satisfy i_am_su' 'i_am_su'
  else
    assertFalse 'non-root should not satisfy i_am_su' 'i_am_su'
  fi
}

##
# wait_for should succeed quickly when the command is already true.
#
test_wait_for() {
  local output

  output="$(wait_for 'shunit-ready' 'true' 3 0 0)"

  assertTrue 'wait_for should report started' \
    "[[ \"$output\" == *'has started'* ]]"
}

##
# throw defaults must be bare names/values (no literal quotes in ${var:-…}).
#
# A quoted default inside double quotes made DEFAULT_VARIANTS start with 'LV, which
# broke hook cache-key indirect expansion (${!name}).
#
test_throw_default_variants_are_bare() {
  local err

  err="$(
    (
      unset LV CODE HANDLER DEFAULT_VARIANTS ARGS
      throw 'hello-from-throw-test' 2>&1
    )
    echo "status:$?"
  )"

  assertFalse 'throw must not hit invalid variable name' \
    "[[ \"$err\" == *'invalid variable name'* ]]"
  assertTrue 'throw printf hook should print p_args' \
    "[[ \"$err\" == *'hello-from-throw-test'* ]]"
  assertTrue 'throw should exit with default p_code 1' \
    "[[ \"$err\" == *'status:1'* ]]"
}

##
# notice must not leave default LV/HANDLER/DEFAULT_VARIANTS/ARGS in the caller when
# those names were unset on entry (later throw would inherit LV=v).
#
test_notice_does_not_leak_defaults_when_unset() {
  local out=''
  local out_file

  out_file="$(mktemp "$PWD/data/tmp/notice-scope.XXXXXX")"
  unset LV HANDLER DEFAULT_VARIANTS ARGS
  # Run in the current shell (not a subshell) so leakage would be visible.
  notice 'notice-scope-unset' >"$out_file" 2>&1
  out="$(cat "$out_file")"

  rm -f -- "$out_file"

  assertTrue 'notice printf hook should print ARGS' \
    "[[ \"$out\" == *'notice-scope-unset'* ]]"
  assertFalse 'LV must remain unset after notice' '[[ -v LV ]]'
  assertFalse 'HANDLER must remain unset after notice' '[[ -v HANDLER ]]'
  assertFalse 'DEFAULT_VARIANTS must remain unset after notice' '[[ -v DEFAULT_VARIANTS ]]'
  assertFalse 'ARGS must remain unset after notice' '[[ -v ARGS ]]'
}

##
# notice must restore caller-provided LV/HANDLER/DEFAULT_VARIANTS/ARGS after return.
#
test_notice_preserves_existing_caller_values() {
  local out=''
  local out_file

  out_file="$(mktemp "$PWD/data/tmp/notice-scope.XXXXXX")"
  LV='caller-lv'
  HANDLER='printf'
  DEFAULT_VARIANTS='LV HANDLER HOST_TYPE'
  ARGS='caller-args'
  # Run in the current shell (not a subshell) so caller values are checked.
  notice 'notice-scope-keep' >"$out_file" 2>&1
  out="$(cat "$out_file")"

  rm -f -- "$out_file"

  assertTrue 'notice printf hook should print ARGS' \
    "[[ \"$out\" == *'notice-scope-keep'* ]]"
  assertEquals 'caller LV preserved' 'caller-lv' "$LV"
  assertEquals 'caller HANDLER preserved' 'printf' "$HANDLER"
  assertEquals 'caller DEFAULT_VARIANTS preserved' 'LV HANDLER HOST_TYPE' "$DEFAULT_VARIANTS"
  assertEquals 'caller ARGS preserved' 'caller-args' "$ARGS"

  unset LV HANDLER DEFAULT_VARIANTS ARGS
}

##
# ASC_NOTICE_HANDLER applies only when HANDLER is unset/empty; explicit wins.
#
test_notice_handler_global_precedence() {
  local out=''
  local probe_dir probe_log

  probe_dir="$(mktemp -d "$PWD/data/tmp/notice-handler-probe.XXXXXX")"
  probe_log="$probe_dir/probe.log"
  export NOTICE_HANDLER_PROBE_LOG="$probe_log"

  cat >asc/instance/notice.nhprobe.hook.sh <<'EOF'
printf 'nhprobe:%s\n' "$ARGS" >>"$NOTICE_HANDLER_PROBE_LOG"
printf '%s\n' "$ARGS"
EOF

  rm -f data/asc/cache/hook/*notice*nhprobe* 2>/dev/null || true

  unset LV HANDLER DEFAULT_VARIANTS ARGS
  ASC_NOTICE_HANDLER='nhprobe' notice 'from-global' >/dev/null 2>&1
  assertTrue 'unset HANDLER uses ASC_NOTICE_HANDLER' \
    "grep -q '^nhprobe:from-global$' '$probe_log'"
  assertFalse 'ASC_NOTICE_HANDLER path must not leak HANDLER' '[[ -v HANDLER ]]'

  : >"$probe_log"
  unset LV HANDLER DEFAULT_VARIANTS ARGS
  ASC_NOTICE_HANDLER='nhprobe' HANDLER='printf' notice 'explicit-printf' >/dev/null
  out="$(cat "$probe_log")"
  assertEquals 'explicit HANDLER=printf ignores ASC_NOTICE_HANDLER' '' "$out"

  rm -f -- asc/instance/notice.nhprobe.hook.sh
  rm -f data/asc/cache/hook/*notice*nhprobe* 2>/dev/null || true
  rm -rf -- "$probe_dir"
  unset NOTICE_HANDLER_PROBE_LOG ASC_NOTICE_HANDLER LV HANDLER DEFAULT_VARIANTS ARGS
}

##
# ASC_ERROR_HANDLER applies only when p_handler is unset/empty; explicit wins.
#
test_error_handler_global_precedence() {
  local status=0
  local probe_dir probe_log

  probe_dir="$(mktemp -d "$PWD/data/tmp/error-handler-probe.XXXXXX")"
  probe_log="$probe_dir/probe.log"
  export ERROR_HANDLER_PROBE_LOG="$probe_log"

  cat >asc/instance/error.ehprobe.hook.sh <<'EOF'
printf 'ehprobe:%s\n' "$p_args" >>"$ERROR_HANDLER_PROBE_LOG"
EOF

  rm -f data/asc/cache/hook/*error*ehprobe* 2>/dev/null || true

  unset ASC_ERROR_HANDLER
  ASC_ERROR_HANDLER='ehprobe' error 'from-global' >/dev/null 2>&1 || status=$?
  assertEquals 'empty p_handler uses ASC_ERROR_HANDLER status' 1 "$status"
  assertTrue 'empty p_handler uses ASC_ERROR_HANDLER hook' \
    "grep -q '^ehprobe:from-global$' '$probe_log'"

  : >"$probe_log"
  status=0
  ASC_ERROR_HANDLER='ehprobe' \
    error 'explicit-printf' 1 error printf >/dev/null 2>&1 || status=$?
  assertEquals 'explicit p_handler=printf still returns 1' 1 "$status"
  assertEquals 'explicit p_handler=printf ignores ASC_ERROR_HANDLER' \
    '' "$(cat "$probe_log")"

  rm -f -- asc/instance/error.ehprobe.hook.sh
  rm -f data/asc/cache/hook/*error*ehprobe* 2>/dev/null || true
  rm -rf -- "$probe_dir"
  unset ERROR_HANDLER_PROBE_LOG ASC_ERROR_HANDLER
}

##
# Real error hooks record the dispatch sequence and may change p_code.
#
oneTimeSetUp() {
  THROW_PROBE_DIR="$(mktemp -d "$PWD/data/tmp/error-probe.XXXXXX")" || return 1
  export THROW_PROBE_DIR THROW_PROBE_LOG="$THROW_PROBE_DIR/probe.log"
  cat >asc/instance/pre_error.tmprobe.hook.sh <<'EOF'
printf 'pre:%s\n' "$p_args" >>"$THROW_PROBE_LOG"
EOF
  cat >asc/instance/error.tmprobe.hook.sh <<'EOF'
printf 'main:%s\n' "$p_args" >>"$THROW_PROBE_LOG"
EOF
  cat >asc/instance/post_error.tmprobe.hook.sh <<'EOF'
printf 'post:%s\n' "$p_args" >>"$THROW_PROBE_LOG"
[[ -z "${THROW_PROBE_MUTATE_CODE:-}" ]] || p_code="$THROW_PROBE_MUTATE_CODE"
EOF
}

oneTimeTearDown() {
  rm -f -- asc/instance/pre_error.tmprobe.hook.sh \
    asc/instance/error.tmprobe.hook.sh asc/instance/post_error.tmprobe.hook.sh
  rm -f -- data/asc/cache/hook/s-instance.a-error*tmprobe* 2>/dev/null || true
  [[ -z "${THROW_PROBE_DIR:-}" ]] || rm -rf -- "$THROW_PROBE_DIR"
  unset THROW_PROBE_DIR THROW_PROBE_LOG THROW_PROBE_MUTATE_CODE
}

setUp() {
  : >"$THROW_PROBE_LOG"
  unset THROW_PROBE_MUTATE_CODE ASC_ERROR_HANDLER
}

test_error_returns_hook_status_and_allows_cleanup() {
  local status=0 cleaned=0

  error 'recoverable' 4 error tmprobe || { status=$?; cleaned=1; }

  assertEquals 'error returns p_code' 4 "$status"
  assertEquals 'caller continues for cleanup' 1 "$cleaned"
  assertEquals 'pre, main and post hooks run in order' \
    "$(printf 'pre:recoverable\nmain:recoverable\npost:recoverable')" "$(cat "$THROW_PROBE_LOG")"
}

test_error_honors_hook_code_and_rejects_zero() {
  local status=0

  export THROW_PROBE_MUTATE_CODE=9
  error 'mutate' 1 error tmprobe || status=$?

  assertEquals 'hook p_code is returned' 9 "$status"

  THROW_PROBE_MUTATE_CODE=0
  status=0
  error 'zero' 1 error tmprobe 2>/dev/null || status=$?

  assertEquals 'zero p_code fails closed' 2 "$status"
}

test_error_invalid_code_and_local_scope() {
  local status=0 output

  output="$(
    error 'invalid' invalid error tmprobe 2>&1
  )" || status=$?

  assertEquals 'invalid p_code fails closed' 2 "$status"
  assertTrue 'invalid p_code diagnostic is present' \
    "[[ \"$output\" == *\"invalid or zero p_code 'invalid'\"* ]]"
}

test_error_propagates_after_cleanup_with_errexit() {
  local status=0 output

  output="$(
    set -e
    error 'cleanup' 6 error tmprobe || { status=$?; echo cleaned; return "$status"; }
  )" || status=$?

  assertEquals 'handled error propagates p_code under set -e' 6 "$status"
  assertEquals 'cleanup ran before propagation' 'cleaned' "$output"
}

test_throw_exits_after_error_hooks() {
  local status=0

  ( throw 'fatal' 8 error tmprobe; echo SURVIVED ) || status=$?

  assertEquals 'throw exits with p_code' 8 "$status"
  assertEquals 'throw dispatches error hooks' \
    "$(printf 'pre:fatal\nmain:fatal\npost:fatal')" "$(cat "$THROW_PROBE_LOG")"
}

test_error_default_handler_prints_exact_newline() {
  local output status=0 file

  file="$(mktemp "$PWD/data/tmp/error-output.XXXXXX")"

  error 'message' 2>"$file" || status=$?
  output="$(od -An -tx1 "$file" | tr -d ' \n')"

  rm -f -- "$file"

  assertEquals 'error returns default p_code' 1 "$status"
  assertEquals 'default handler writes message and newline' '6d6573736167650a' "$output"
}

##
# Message-only error() must establish defaults under set -u.
#
test_error_message_only_under_nounset() {
  local status=0 output

  output="$(
    set -u
    unset ASC_ERROR_HANDLER
    error 'nounset-msg' 2>&1
  )" || status=$?

  assertEquals 'error under set -u returns default p_code' 1 "$status"
  assertEquals 'error under set -u prints diagnostic' 'nounset-msg' "$output"

  status=0
  output="$(
    set -u
    unset ASC_ERROR_HANDLER
    error 'nounset-code' 7 2>&1
  )" || status=$?

  assertEquals 'positional p_code under set -u is returned' 7 "$status"
  assertEquals 'positional p_code path still prints diagnostic' 'nounset-code' "$output"
}

test_error_does_not_leak_locals() {
  local status=0

  unset ASC_ERROR_HANDLER
  error 'no-leak' >/dev/null 2>&1 || status=$?

  assertEquals 'error returns default p_code' 1 "$status"
  assertFalse 'p_args must not leak' '[[ -v p_args ]]'
  assertFalse 'p_code must not leak' '[[ -v p_code ]]'
  assertFalse 'p_lv must not leak' '[[ -v p_lv ]]'
  assertFalse 'p_handler must not leak' '[[ -v p_handler ]]'
  assertFalse 'p_variants must not leak' '[[ -v p_variants ]]'
}

test_throw_action_exits_with_code() {
  local status=0 output

  output="$(bash asc/instance/throw.sh 'action' 5 2>&1)" || status=$?

  assertEquals 'action exits with p_code' 5 "$status"
  assertEquals 'action prints diagnostic' 'action' "$output"
}

# Load and run shUnit2.
. asc/vendor/shunit2/shunit2
