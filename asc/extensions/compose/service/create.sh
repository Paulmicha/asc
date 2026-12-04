#!/usr/bin/env bash

##
# Docker-compose single service "create" operation.
#
# TODO deprecated
#
# @example
#   make service-create 'arcadedb'
#   # Or :
#   asc/extensions/compose/service/create.sh 'arcadedb'
#

. asc/bootstrap.sh

p_service="$1"

[[ -z "$p_service" ]] && throw "
Error in $BASH_SOURCE line $LINENO: service name is required.
Aborting (1).
"

notice "Creating the '$p_service' service container ..."

docker compose create "$p_service"

notice "Creating the '$p_service' service container : done.
"
