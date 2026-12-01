#!/usr/bin/env bash

##
# ASC shell utility tests (asc/core/utils/shell.manual-inc.sh).
#
# @requires asc/vendor/shunit2
#
# This file may be dynamically executed.
# @see asc/test/core.sh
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
# A quoted default inside double quotes made VARIANTS start with 'LV, which
# broke hook cache-key indirect expansion (${!name}).
#
test_throw_default_variants_are_bare() {
  local err

  err="$(
    (
      unset LV CODE HANDLER VARIANTS ARGS
      throw 'hello-from-throw-test' 2>&1
    )
    echo "status:$?"
  )"

  assertFalse 'throw must not hit invalid variable name' \
    "[[ \"$err\" == *'invalid variable name'* ]]"
  assertTrue 'throw echo hook should print ARGS' \
    "[[ \"$err\" == *'hello-from-throw-test'* ]]"
  assertTrue 'throw should exit with default CODE 1' \
    "[[ \"$err\" == *'status:1'* ]]"
}

##
# notice must not leave default LV/HANDLER/VARIANTS/ARGS in the caller when
# those names were unset on entry (later throw would inherit LV=v).
#
test_notice_does_not_leak_defaults_when_unset() {
  local out=''
  local out_file

  out_file="$(mktemp "$PWD/data/tmp/notice-scope.XXXXXX")"
  unset LV HANDLER VARIANTS ARGS
  # Run in the current shell (not a subshell) so leakage would be visible.
  notice 'notice-scope-unset' >"$out_file" 2>&1
  out="$(cat "$out_file")"
  rm -f -- "$out_file"
  assertTrue 'notice echo hook should print ARGS' \
    "[[ \"$out\" == *'notice-scope-unset'* ]]"
  assertFalse 'LV must remain unset after notice' '[[ -v LV ]]'
  assertFalse 'HANDLER must remain unset after notice' '[[ -v HANDLER ]]'
  assertFalse 'VARIANTS must remain unset after notice' '[[ -v VARIANTS ]]'
  assertFalse 'ARGS must remain unset after notice' '[[ -v ARGS ]]'
}

##
# notice must restore caller-provided LV/HANDLER/VARIANTS/ARGS after return.
#
test_notice_preserves_existing_caller_values() {
  local out=''
  local out_file

  out_file="$(mktemp "$PWD/data/tmp/notice-scope.XXXXXX")"
  LV='caller-lv'
  HANDLER='echo'
  VARIANTS='LV HANDLER HOST_TYPE'
  ARGS='caller-args'
  # Run in the current shell (not a subshell) so caller values are checked.
  notice 'notice-scope-keep' >"$out_file" 2>&1
  out="$(cat "$out_file")"
  rm -f -- "$out_file"
  assertTrue 'notice echo hook should print ARGS' \
    "[[ \"$out\" == *'notice-scope-keep'* ]]"
  assertEquals 'caller LV preserved' 'caller-lv' "$LV"
  assertEquals 'caller HANDLER preserved' 'echo' "$HANDLER"
  assertEquals 'caller VARIANTS preserved' 'LV HANDLER HOST_TYPE' "$VARIANTS"
  assertEquals 'caller ARGS preserved' 'caller-args' "$ARGS"
  unset LV HANDLER VARIANTS ARGS
}

# Load and run shUnit2.
. asc/vendor/shunit2/shunit2
