#!/usr/bin/env bash

##
# Implements hook -s 'test' -a 'core' -v 'HOST_TYPE PROVISION_USING'.
#
# Runs ASC core low-level tests (checks ASC itself). Verifies that generic ASC
# functions can successfully run on the current host.
#
# @requires running the tests with the same user that will use ASC.
#
# @see asc/core/test.sh
# @see f_test_batch_exec() in asc/test/test.opt-inc.sh
#
# @example
#   make core-test
#   # Or :
#   asc/core/test.sh
#

f_test_batch_exec 'asc/core/tests' || exit $?
