#!/usr/bin/env bash

##
# Reads single Docker-compose service logs.
#
# @example
#   make service-logs 'arcadedb'
#   # Or :
#   asc/extensions/compose/service/logs.sh 'arcadedb'
#

. asc/bootstrap.sh

p_service="$1"

[[ -z "$p_service" ]] && throw "
Error in $BASH_SOURCE line $LINENO: service name is required.
Aborting (1).
"

docker compose logs "$p_service"
