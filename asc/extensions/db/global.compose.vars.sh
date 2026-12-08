#!/usr/bin/env bash

##
# In order to convert "real" local DB dumps path to container bind mount volumes
# paths, we need the "in container" base path.
#
# @example
#   @see scripts/asc/contrib/asc/drush/db/exec.drush.compose.hook.sh
#

# Meant to be bind-mounted with the host DIR, e.g. :
# volumes:
#   - ./$ASC_DB_DUMPS_DIR:$ASC_DB_DUMPS_DIR_C
# Operative container key is DIR_C (not BASE_PATH_C). YAML legacy base_path_c
# aliases into dir_c when dir_c is unset or empty.
global ASC_DB_DUMPS_DIR_C "[default]=/asc/data/db/dumps [help]='Same as ASC_DB_DUMPS_DIR but within containers. Compose mounts and dump consumers use DIR_C, not ASC_DB_DUMPS_BASE_PATH_C.'"

for db_id in $ASC_DB_IDS; do
  f_str_uppercase "$db_id" 'DB_ID'

  global "${DB_ID}_DB_DUMPS_LOCAL_DIR_C" "[default]='${ASC_DB_DUMPS_DIR_C}/$db_id/local' [help]='Same as ${DB_ID}_DB_DUMPS_LOCAL_DIR_C but within containers.'"
done
