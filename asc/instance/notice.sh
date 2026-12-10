#!/usr/bin/env bash

##
# Same as notice() but does not exit.
#
# Mutable scoped env vars :
#
# @var LV : String : log level.
#   Defaults to 'error'.
#
# @var HANDLER : String : arbitrary hook variant variable to differenciate how
#   to record (or not) the "exception".
#   Defaults to 'echo'.
#
# @var DEFAULT_VARIANTS : String : space-separated hooks variants' variable names.
#   Defaults to 'LV HANDLER HOST_TYPE'.
#
# @var ARGS : String : all arguments passed (as string).
#   Defaults to "$@".
#
# The 'notice' action triggers a 'pre'-prefixed hook before triggering the
# normal (unprefixed) hook. Same after ('post'-prefixed hook).
#
# To list all the possible paths that can be used among which existing files_arr
# will be sourced when the hook is triggered, run (in this order) :
# $ make hook-debug s:instance p:pre a:notice v:LV HANDLER HOST_TYPE
# $ make hook-debug s:instance a:notice v:LV HANDLER HOST_TYPE
# $ make hook-debug s:instance p:post a:notice v:LV HANDLER HOST_TYPE
#
# @example
#   make notice "Hello world"
#   # Or :
#   asc/instance/notice.sh "Hello world"
#

. asc/bootstrap.sh

# @see asc/core/utils/shell.manual-inc.sh
notice "$@"
