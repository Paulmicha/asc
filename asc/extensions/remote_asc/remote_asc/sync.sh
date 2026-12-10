#!/usr/bin/env bash

##
# Triggers both host and instance remote asc sync actions.
#
# @example
#   make remote-asc-sync 'my_remote_id'
#   # Or :
#   asc/extensions/remote_asc/remote_asc/sync.sh 'my_remote_id'
#

. asc/boostrap.sh

# 1. Host-level sync.
notice "remote-asc-host-sync ..."

asc/extensions/remote_asc/remote_asc/host/sync.sh "$@" || throw \
  "Error in $BASH_SOURCE line $LINENO: remote-asc-host-sync failed."

notice "remote-asc-host-sync : done."


# 2. Instance-level sync.
notice "remote-asc-instance-sync ..."

asc/extensions/remote_asc/remote_asc/instance/sync.sh "$@" || throw \
  "Error in $BASH_SOURCE line $LINENO: remote-asc-instance-sync failed."

notice "remote-asc-instance-sync : done."
