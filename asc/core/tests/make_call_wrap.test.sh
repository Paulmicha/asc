#!/usr/bin/env bash

##
# Make call_wrap / check_args fatal-path contracts (notice/throw slice B).
#
# @requires asc/vendor/shunit2
# @see asc/make/call_wrap.make.sh
# @see asc/make/make.inc.sh
#
# @example
#   asc/core/tests/make_call_wrap.test.sh
#

. asc/bootstrap.sh

oneTimeSetUp() {
  MAKE_CALL_WRAP_TMP="$(mktemp -d "${TMPDIR:-/tmp}/make-call-wrap.XXXXXX")"
}

oneTimeTearDown() {
  if [[ -n "${MAKE_CALL_WRAP_TMP:-}" && -d "$MAKE_CALL_WRAP_TMP" ]]; then
    rm -rf "$MAKE_CALL_WRAP_TMP"
  fi
}

##
# Missing real script aborts via throw (status 1, framed stderr).
#
test_call_wrap_missing_script_throws() {
  local rc=0
  local err=''

  err="$(bash asc/make/call_wrap.make.sh \
    'asc/make/__no_such_script__.sh' debug 2>&1 >/dev/null)" || rc=$?

  assertEquals 'missing script exits 1' 1 "$rc"
  assertTrue 'missing script diagnostic' \
    "[[ \"$err\" == *\"script 'asc/make/__no_such_script__.sh' not found\"* ]]"
  assertTrue 'missing script abort marker' "[[ \"$err\" == *'Aborting (1)'* ]]"
}

##
# Reserved Make entry as an argument aborts with status 2.
#
test_call_wrap_reserved_arg_throws_code_2() {
  local rc=0
  local err=''

  err="$(bash asc/make/call_wrap.make.sh \
    asc/make/echo.make.sh debug init 2>&1 >/dev/null)" || rc=$?

  assertEquals 'reserved arg exits 2' 2 "$rc"
  assertTrue 'reserved arg diagnostic' \
    "[[ \"$err\" == *\"The value 'init' is reserved as a Make entry point.\"* ]]"
  assertTrue 'reserved arg suggests direct script' \
    "[[ \"$err\" == *'asc/make/echo.make.sh init'* ]]"
}

##
# f_make_check_args reserved value uses throw with status 2.
#
test_f_make_check_args_reserved_throws_code_2() {
  local rc=0
  local err=''

  err="$(
    bash -c '
      . asc/bootstrap.sh
      f_make_check_args init
    ' 2>&1 >/dev/null
  )" || rc=$?

  assertEquals 'f_make_check_args reserved exits 2' 2 "$rc"
  assertTrue 'f_make_check_args reserved diagnostic' \
    "[[ \"$err\" == *\"The value 'init' is reserved as a Make entry point.\"* ]]"
  assertTrue 'f_make_check_args abort marker' "[[ \"$err\" == *'Aborting (2)'* ]]"
}

. asc/vendor/shunit2/shunit2
