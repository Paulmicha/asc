#!/usr/bin/env bash

##
# Deletes any traces of previous init in current project instance.
#
# The following hook is provided for letting extensions clean up their own
# generated files and/or alter the purge_list_arr :
#
# $ make hook-debug s:instance a:uninit v:DNA STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
#
# These implementations may optionally alter entries to the following var in
# calling scope :
#
# @var purge_list_arr
#
# @example
#   make uninit
#   # Or :
#   asc/instance/uninit.sh
#

. asc/bootstrap.sh

purge_list_arr=()

# Manual cleanup of ASC global env vars.
purge_list_arr+=('.env')
purge_list_arr+=('data/asc/globals.sh')

# ASC make shortcuts too.
purge_list_arr+=('data/asc/pivots.mk')
purge_list_arr+=('data/asc/generated.mk')

# Primitives discovery cache (outside data/asc/cache after relocation).
purge_list_arr+=('data/asc/active.sh')

# Let extensions clean up their own generated files and/or alter the purge_list_arr.
hook -s 'instance' -a 'uninit' -v 'DNA STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

# Process the purge_list_arr.
for entry in "${purge_list_arr[@]}"; do
  if [[ -z "$entry" ]]; then
    continue
  fi

  if [[ -d "$entry" ]]; then
    notice "
Notice : entire folders are not purged in 'uninit' (only files_arr).
  -> skipped dir : $entry
"

    continue
  fi

  if [[ -f "$entry" ]]; then
    rm "$entry" || throw "
Error in $BASH_SOURCE line $LINENO: unable to delete file '$entry'.
-> Aborting (1).
"
    notice "Successfully removed file '$entry'."
  fi
done

# Clear all ASC cache entries.
. asc/core/cache_clear.sh
