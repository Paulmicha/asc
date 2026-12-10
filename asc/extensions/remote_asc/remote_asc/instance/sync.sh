#!/usr/bin/env bash

##
# Triggers synchonization on given remote ASC project instance.
#
# @example
#   make remote-asc-instance-sync 'my_remote_id'
#   # Or :
#   asc/extensions/remote_asc/remote_asc/instance/sync.sh 'my_remote_id'
#

. asc/bootstrap.sh

asc/extensions/remote/remote/exec.sh "$p_remote_id" \
  "git pull && asc/instance/reinit.sh && asc/instance/sync.sh" \
  || throw "Error in $BASH_SOURCE line $LINENO: remote-exec failed."
