#!/usr/bin/env bash

##
# [abstract] Run a scheduled cron entry.
#
# @example
#   make cron-run e:insta-save
#   asc/extensions/cron/cron/run.sh insta-save
#

. asc/bootstrap.sh

p_entry="${1:-}"
p_entry="${p_entry#e:}"

[[ -z "$p_entry" ]] && throw "
Error in $BASH_SOURCE line $LINENO - entry name required (e:<make-entry>).
Aborting (1).
"

# Check before dispatch: the selected hook can itself call hook_ms and replace
# most_specific_match. Dispatch still goes through hook_ms for overrides.
hook_ms 'dry-run' -s 'cron' -a 'run' \
  -v 'STACK_VERSION PROVISION_USING HOST_TYPE HOST_OS'

[[ -z "${most_specific_match:-}" || ! -f "$most_specific_match" ]] && throw \
  "Error: no hook -s cron -a run implementation found."

hook_ms -s 'cron' -a 'run' \
  -v 'STACK_VERSION PROVISION_USING HOST_TYPE HOST_OS' || exit $?
