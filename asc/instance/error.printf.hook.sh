#!/usr/bin/env bash

##
# Implements hook -s 'instance' -a 'error' -v 'p_lv p_handler HOST_TYPE'.
#
# @see asc/core/utils/shell.manual-inc.sh
#
# @example
#   make throw "Hello world"
#   # Or :
#   asc/instance/throw.sh
#

printf '%s\n' "$p_message" >&2
