#!/usr/bin/env bash

##
# Implements hook -s 'instance' -a 'notice' -v 'LV HANDLER HOST_TYPE'.
#
# @see asc/core/utils/shell.manual-inc.sh
#
# @example
#   make notice "Hello world"
#   # Or :
#   asc/instance/notice.sh
#

echo "$ARGS" >&2
