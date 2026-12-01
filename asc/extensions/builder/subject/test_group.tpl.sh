#!/usr/bin/env bash

##
# Runs {{ test_group }} test suite(s).
#
# @example
#   make test-{{ test_group }}
#   Or :
#   scripts/asc/extend/test/{{ test_group }}.sh
#

. asc/bootstrap.sh

if [[ "$(type -t f_test_batch_exec)" != function ]]; then
  # shellcheck disable=SC1091
  . asc/test/test.opt-inc.sh
fi

ASC_TEST_SCOPE='test/{{ test_group }}'
# Default only when unset. Explicit empty must not become local
# (archive init rejects empty SUT; see docs/specs/asc/test-archive.md).
if ! [[ -v ASC_TEST_SUT ]]; then
  ASC_TEST_SUT='local'
fi
export ASC_TEST_SCOPE ASC_TEST_SUT

<asc-for each="test_suites as test_suite">
f_test_batch_exec '{{ path }}/test/{{ test_suite }}'
</asc-for>
