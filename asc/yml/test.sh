#!/usr/bin/env bash

##
# YAML parser / writer subject tests.
#
# Runs the sibling batch under asc/yml/test/ (parser subset). Archive scope is
# yml/test — not the legacy test/core batch identity.
#
# @example
#   make yml-test
#   # Or :
#   asc/yml/test.sh
#

. asc/bootstrap.sh

if [[ "$(type -t f_test_batch_exec)" != function ]]; then
  # shellcheck disable=SC1091
  . asc/test/test.opt-inc.sh
fi

ASC_TEST_SCOPE='yml/test'
# Default only when unset. Explicit empty must not become local
# (archive init rejects empty SUT; see docs/specs/asc/test-archive.md).
if ! [[ -v ASC_TEST_SUT ]]; then
  ASC_TEST_SUT='local'
fi
export ASC_TEST_SCOPE ASC_TEST_SUT

f_test_batch_exec 'asc/yml/test' || exit $?
