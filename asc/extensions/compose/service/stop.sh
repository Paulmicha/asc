#!/usr/bin/env bash

##
# Docker-compose single service "stop" operation.
#
# @example
#   make service-stop 'arcadedb'
#   # Or :
#   asc/extensions/compose/service/stop.sh 'arcadedb'
#

. asc/bootstrap.sh

p_service="$1"

[[ -z "$p_service" ]] && throw "
Error in $BASH_SOURCE line $LINENO: service name is required.
Aborting (1).
"

notice "Stopping the '$p_service' service ..."

docker compose stop "$p_service"

notice "Stopping the '$p_service' service : done.
"
