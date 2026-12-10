#!/usr/bin/env bash

##
# ASC remote instance switch action.
#
# Remotely executes asc/instance/switch_type.sh and restarts all stack services.
#
# @param 1 [optional] String : the remote instance ID. Defaults to 'prod'.
# @param 2 [optional] String : the new instance type. Defaults to 'prod'.
#
# @example
#   # Switches the 'prod' remote instance to type 'prod'.
#   make remote-asc-instance-switch
#   # Or :
#   asc/extensions/remote_asc/remote_asc/instance/switch.sh
#
#   # Switches the 'stage' remote instance to type 'prod'.
#   make remote-asc-instance-switch 'stage'
#   # Or :
#   asc/extensions/remote_asc/remote_asc/instance/switch.sh 'stage'
#
#   # Switches the 'dev' remote instance to type 'stage'.
#   make remote-asc-instance-switch 'dev' 'stage'
#   # Or :
#   asc/extensions/remote_asc/remote_asc/instance/switch.sh 'dev' 'stage'
#

. asc/bootstrap.sh

p_remote_id="$1"
p_new_type="$2"

if [[ -z "$p_remote_id" ]]; then
  p_remote_id='prod'
fi

f_remote_check_id "$p_remote_id"

if [[ -z "$p_new_type" ]]; then
  p_new_type='prod'
fi

. asc/extensions/remote/remote/exec.sh "$p_remote_id" \
  "asc/instance/switch_type.sh $p_new_type && asc/instance/restart.sh"
