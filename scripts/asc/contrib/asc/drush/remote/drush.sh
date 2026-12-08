#!/usr/bin/env bash

##
# Custom Make entry point to forward all arguments to remote drush calls.
#
# Requires the "remote" ASC extension to be enabled.
# @see asc/extensions/remote/remote/exec.sh
#
# @example
#   make remote-drush 'prod' st
#   make remote-drush 'prod' uli
#   make remote-drush 'prod' ev 'print "hello from Drupal php";'
#   # Or :
#   scripts/asc/contrib/asc/drush/remote/drush.sh 'prod' st
#   scripts/asc/contrib/asc/drush/remote/drush.sh 'prod' uli
#   scripts/asc/contrib/asc/drush/remote/drush.sh 'prod' ev 'print "hello from Drupal php";'
#

. asc/bootstrap.sh

remote_id="$1"
f_remote_check_id "$remote_id"
shift

[[ -z "$1" ]] && throw "
Error in $BASH_SOURCE line $LINENO: missing at least 1 argument (the remote drush command to exec) after arg 1 (the remote ID).
Aborting (1).
"

domain=''
f_remote_definition_get_key "$remote_id" 'domain' || exit $?

if [[ -n "$domain" ]]; then
  f_remote_exec_wrapper "$remote_id" drush --uri="$domain" $@
else
  f_remote_exec_wrapper "$remote_id" drush $@
fi
