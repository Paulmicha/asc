#!/usr/bin/env bash

##
# Docker-compose single service "run" operation.
#
# @example
#   make service-run 'arcadedb' 'bash'
#   # Or :
#   asc/extensions/compose/service/run.sh 'arcadedb' 'bash'
#

. asc/bootstrap.sh

p_service="$1"

[[ -z "$p_service" ]] && throw "
Error in $BASH_SOURCE line $LINENO: service name is required.
Aborting (1).
"

shift 1

docker compose run "$p_service" $@
