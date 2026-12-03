#!/usr/bin/env bash

##
# Downloads traefik logs from a remote 'dev' type instance.
#
# Prefers remote data/log/traefik.log. Falls back to legacy
# data/logs/traefik.log when the remote still mounts the old host path
# (Compose override ./data/logs:/logs until the remote upgrades ASC and
# reapplies the stack with ./data/log:/logs). Local copies always land
# under data/log/remote/$remote_id/.
#
# @param 1 [optional] String : the remote instance ID. Defaults to 'prod'.
#
# @example
#   # From 'prod' :
#   make remote-traefik-logs-fetch
#   # Or :
#   asc/extensions/remote_traefik/remote/traefik_logs_fetch.sh
#
#   # Specify target remote instance :
#   make remote-traefik-logs-fetch 'stage'
#   # Or :
#   asc/extensions/remote_traefik/remote/traefik_logs_fetch.sh 'stage'
#

. asc/bootstrap.sh

p_remote_id="$1"

if [[ -z "$p_remote_id" ]]; then
  p_remote_id='prod'
fi

f_remote_check_id "$p_remote_id"

[[ -d "data/log/remote/$p_remote_id" ]] || mkdir -p "data/log/remote/$p_remote_id"

datestamp="$(date +"%Y-%m-%d.%H-%M-%S")"
local_dest="data/log/remote/$p_remote_id/${datestamp}.traefik.log"
local_tmp="${local_dest}.partial"

remote_download_skip_errors='true'

if ! f_remote_download "$p_remote_id" \
  "data/log/traefik.log" \
  "$local_tmp"; then
  if ! f_remote_download "$p_remote_id" \
    "data/logs/traefik.log" \
    "$local_tmp"; then
    rm -f "$local_tmp"
    unset remote_download_skip_errors
    throw \
      "Error in $BASH_SOURCE line $LINENO: remote traefik log not found at data/log/traefik.log or legacy data/logs/traefik.log on '$p_remote_id'."
  fi
fi

unset remote_download_skip_errors

# DEBUG_MODE only prints scp command(s); no local file is created.
[[ -n "$DEBUG_MODE" ]] && exit 0

[[ -f "$local_tmp" ]] || throw \
  "Error in $BASH_SOURCE line $LINENO: remote traefik log download produced no file for '$p_remote_id'."

mv -f "$local_tmp" "$local_dest"
