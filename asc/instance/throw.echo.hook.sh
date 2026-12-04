#!/usr/bin/env bash

##
# Legacy hook for the former 'throw' dispatcher. The current dispatcher uses
# 'error' hooks; see asc/instance/error.printf.hook.sh.
#
# @see asc/core/utils/shell.manual-inc.sh
#
# @example
#   make throw "Hello world"
#   # Or :
#   asc/instance/throw.sh
#

echo "$ARGS" >&2
