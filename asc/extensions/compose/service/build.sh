#!/usr/bin/env bash

##
# Docker-compose single service "build" operation.
#
# @example
#   make service-build 'arcadedb'
#   # Or :
#   asc/extensions/compose/service/build.sh 'arcadedb'
#

. asc/bootstrap.sh

p_service="$1"

[[ -z "$p_service" ]] && throw "
Error in $BASH_SOURCE line $LINENO: service name is required.
Aborting (1).
"

notice "Building the '$p_service' service ..."

# TODO [wip] Differenciate single service pre-build hook ?
hook -s 'instance' -p 'pre' -a 'build' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

docker compose build --no-cache "$p_service"

# TODO [wip] Differenciate single service post-build hook ?
hook -s 'instance' -p 'post' -a 'build' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

notice "Building the '$p_service' service : done.
"
