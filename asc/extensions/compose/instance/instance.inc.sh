#!/usr/bin/env bash

##
# Docker-compose instance-related utility functions.
#
# This file is sourced during core ASC bootstrap.
# @see asc/bootstrap.sh
#
# Convention : functions names are all prefixed by "f".
#

##
# Pulls (if needed) images & starts containers.
#
# @see https://github.com/wodby/docker4drupal/blob/master/docker.mk
#
f_dc_instance_start() {
  notice "Starting $INSTANCE_DOMAIN containers ..."

  # Update 2026-09-28 workaround timeouts (keep cached images, do manual pulls
  # explicitly during upgrades if needed instead).
  # docker compose pull
  # if [[ $? -ne 0 ]]; then
  #   echo >&2
  #   echo "Error in f_dc_instance_start() - $BASH_SOURCE line $LINENO : 'docker compose pull' exited with non-zero status." >&2
  #   echo "-> Aborting (1)." >&2
  #   echo >&2
  #   exit 1
  # fi

  docker compose up -d --remove-orphans || CODE=2 throw "
Error in f_dc_instance_start() - $BASH_SOURCE line $LINENO : 'docker compose up -d --remove-orphans' exited with non-zero status.
Aborting (2).
"

  # Create an opportunity for containers like databases to wait until their
  # service(s) are ready / accept connections. Examples :
  # See https://github.com/wodby/docker4drupal/blob/master/tests/8/run.sh
  # See https://github.com/wodby/mariadb/blob/master/10/bin/actions.mk
  # See https://github.com/wodby/alpine/blob/master/bin/wait_for
  # This needs to happen before the "post-start" hook, for some implementations
  # may depend on this check.
  # @see asc/instance/start.sh
  hook -s 'instance' -a 'wait_for' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

  notice "Starting $INSTANCE_DOMAIN containers : done.
"
}

##
# Stops containers.
#
# @see https://github.com/wodby/docker4drupal/blob/master/docker.mk
#
f_dc_instance_stop() {
  notice "Stopping $INSTANCE_DOMAIN containers ..."

  docker compose stop

  notice "Stopping $INSTANCE_DOMAIN containers : done.
"
}

##
# Builds containers.
#
# @see https://github.com/wodby/docker4drupal/blob/master/docker.mk
#
f_dc_instance_build() {
  notice "Building $INSTANCE_DOMAIN containers ..."

  docker compose build --no-cache

  notice "Building $INSTANCE_DOMAIN containers : done.
"
}

##
# Deletes containers and remove networks (except if external).
#
# @see https://docs.docker.com/compose/reference/down/
#
f_dc_instance_destroy() {
  notice "Destroying $INSTANCE_DOMAIN (stops and removes containers, networks, volumes, and images) ..."

  docker compose down --remove-orphans --volumes

  notice "Destroying $INSTANCE_DOMAIN (stops and removes containers, networks, volumes, and images) : done.
"
}
