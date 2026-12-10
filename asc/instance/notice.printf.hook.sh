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

# TODO Should we sanitize output and/or limit length ?
# notice() is not meant to print massive amounts of text...
printf '%s\n' "$p_message"
