#!/usr/bin/env bash

##
# Docker stats for the whole local stack services.
#
# @example
#   make stack-stats
#   # Or :
#   asc/extensions/compose/stack/stats.sh
#

. asc/bootstrap.sh

containers="$(docker compose ps -q)"

[[ -z "$containers" ]] && throw "
Error in $BASH_SOURCE line $LINENO: no running containers for current docker compose project.
Aborting (1).
"

# shellcheck disable=SC2086
docker stats $containers
