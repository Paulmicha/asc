#!/usr/bin/env bash

##
# f_make_generate human progress uses notice (stdout continuation).
#
# @requires asc/vendor/shunit2
# @see asc/make/generate.sh
#
# @example
#   asc/core/tests/make_generate_notice.test.sh
#

. asc/bootstrap.sh

##
# Empty entry-point list continues with a notice on stdout (not throw).
#
test_f_make_generate_empty_entry_points_notice() {
  local out=''
  local rc=0
  local err=''

  # Child shell: stub discovery so generate takes the empty-list notice path.
  out="$(
    bash -c '
      . asc/bootstrap.sh
      . asc/make/generate.sh
      f_make_list_hardcoded() { :; }
      f_make_list_entry_points() { :; }
      f_asc_list_sp_pairs_by_depth() { discovered_sp_pairs_arr=(); }
      f_make_generate
    ' 2> >(cat >&2)
  )" || rc=$?

  err="$(
    bash -c '
      . asc/bootstrap.sh
      . asc/make/generate.sh
      f_make_list_hardcoded() { :; }
      f_make_list_entry_points() { :; }
      f_asc_list_sp_pairs_by_depth() { discovered_sp_pairs_arr=(); }
      f_make_generate >/dev/null
    ' 2>&1 >/dev/null
  )" || true

  assertEquals 'empty generate returns 0' 0 "$rc"
  assertTrue 'empty generate notice on stdout' \
    "[[ \"$out\" == *'no Make entry points have been found'* ]]"
  assertEquals 'empty generate leaves stderr empty' '' "$err"
}

. asc/vendor/shunit2/shunit2
