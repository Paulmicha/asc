#!/usr/bin/env bash

##
# ASC "exceptions" handling. Dispatches instance error hooks, then exits.
#
# @see throw() in asc/core/utils/shell.manual-inc.sh
#
# @param 1 [optional] String : diagnostic text ($p_args).
#   Defaults to '' (empty).
# @param 2 [optional] Integer : exit status ($p_code).
#   Defaults to 1.
# @param 3 [optional] String : log level ($p_lv).
#   Defaults to 'error'.
# @param 4 [optional] String : handler variant ($p_handler).
#   Defaults to 'printf'.
# @param 5 [optional] String : space-separated hook variant variable names
#   ($p_variants). Defaults to 'p_lv p_handler HOST_TYPE'.
#
# The 'error' function triggers a 'pre'-prefixed hook before triggering the
# normal (unprefixed) hook. Same after ('post'-prefixed hook).
#
# To list all the possible paths that can be used among which existing files_arr
# will be sourced when the hook is triggered, run (in this order) :
# $ make hook-debug s:instance p:pre a:error v:p_lv p_handler HOST_TYPE
# $ make hook-debug s:instance a:error v:p_lv p_handler HOST_TYPE
# $ make hook-debug s:instance p:post a:error v:p_lv p_handler HOST_TYPE
#
# @example
#   make throw "Hello world"
#   # Or :
#   asc/instance/throw.sh "Hello world"
#   asc/instance/throw.sh "Hello world" 5
#

. asc/bootstrap.sh

# @see asc/core/utils/shell.manual-inc.sh
throw "$@"
