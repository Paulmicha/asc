#!/usr/bin/env bash

##
# Host registry helper fatal-path contracts (notice/throw slice B).
#
# @requires asc/vendor/shunit2
# @see asc/host/host.inc.sh
#
# @example
#   asc/core/tests/host_registry.test.sh
#

. asc/bootstrap.sh

##
# Empty registry key aborts via throw (status 1, framed stderr).
#
test_f_host_registry_set_empty_key_throws() {
  local rc=0
  local err=''

  err="$(
    bash -c '
      . asc/bootstrap.sh
      f_host_registry_set "" 1
    ' 2>&1 >/dev/null
  )" || rc=$?

  assertEquals 'empty key exits 1' 1 "$rc"
  assertTrue 'empty key diagnostic' "[[ \"$err\" == *'key is required'* ]]"
  assertTrue 'empty key abort marker' "[[ \"$err\" == *'Aborting (1)'* ]]"
}

. asc/vendor/shunit2/shunit2
