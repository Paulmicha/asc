#!/usr/bin/env bash

##
# ASC core tests entry point (subject test / action asc).
#
# Triggers the `test asc` hook so core and enabled extensions can run low-level
# checks that validate the base stack on the current host/instance.
#
# @see asc/test/asc.hook.sh
#
# @example
#   make test-core
#   # Or :
#   asc/test/core.sh
#

. asc/bootstrap.sh

ASC_TEST_SCOPE='test/core'

# Default only when unset. Explicit empty must not become local
# (archive init rejects empty SUT; see docs/specs/asc/test-archive.md).
if ! [[ -v ASC_TEST_SUT ]]; then
  ASC_TEST_SUT='local'
fi

export ASC_TEST_SCOPE ASC_TEST_SUT

hook -s 'test' -a 'core' -v 'PROVISION_USING HOST_TYPE HOST_OS'
