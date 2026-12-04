#!/usr/bin/env bash

##
# Docker-compose single service "rm" operation.
#
# @example
#   make service-rm 'arcadedb'
#   # Or :
#   asc/extensions/compose/service/rm.sh 'arcadedb'
#

. asc/bootstrap.sh

p_service="$1"

[[ -z "$p_service" ]] && throw "
Error in $BASH_SOURCE line $LINENO: service name is required.
Aborting (1).
"

notice "Removing the '$p_service' service ..."

docker compose rm -fsv "$p_service"

notice "Removing the '$p_service' service : done.
"
