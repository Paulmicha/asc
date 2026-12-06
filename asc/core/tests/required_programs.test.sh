#!/usr/bin/env bash

##
# ASC core program-related tests.
#
# This group of tests ensures current host has all the programs (and versions)
# required to execute ASC core actions.
#
# @requires asc/vendor/shunit2
#
# This file may be dynamically executed.
# @see asc/core/test.sh
#
# @example
#   asc/test/asc/required_programs.test.sh
#

. asc/bootstrap.sh

if [[ "$(type -t f_test_batch_exec)" != function ]]; then
  # shellcheck disable=SC1091
  . asc/test/test.opt-inc.sh
fi

##
# Can we use all required commands from this instance ?
#
test_asc_required_programs() {
  local p
  local programs_to_check='nohup git tar'

  for p in $programs_to_check; do
    f_test_program_is_executable "$p"

    assertTrue \
      "The program or alias '$p' appears to be missing (or is not executable) on current host or instance." \
      "[ $? -eq 0 ]"
  done
}

# Load and run shUnit2.
. asc/vendor/shunit2/shunit2
