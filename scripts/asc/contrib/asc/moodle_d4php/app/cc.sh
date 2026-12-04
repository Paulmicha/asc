#!/usr/bin/env bash

##
# Clears Moodle application cache.
#
# TODO for now, this simply deletes 'cache' and 'sesion' subfolders - see proper
# implementation in official doc.
# e.g. $ php admin/cli/purge_caches.php
#
# @example
#   make app-cc
#   # Or :
#   asc/extensions/moodle_d4php/app/cc.sh
#

. asc/bootstrap.sh

notice "Clearing Moodle caches..."

dirs_to_delete="$MOODLE_DATA_DIR/cache $MOODLE_DATA_DIR/session"

for dir_to_delete in $dirs_to_delete; do
  if [[ -n "$dir_to_delete" ]] && [[ ! -d "$dir_to_delete" ]]; then

    rm -rf "$dir_to_delete" || throw "
Error in $BASH_SOURCE line $LINENO: unable to create the required dir '$dir_to_delete'.
Aborting (1).
"

  fi
done

notice "Clearing Moodle caches : done."
