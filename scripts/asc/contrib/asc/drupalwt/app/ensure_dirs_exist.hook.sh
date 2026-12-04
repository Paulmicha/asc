#!/usr/bin/env bash

##
# Implements hook -a 'ensure_dirs_exist' -s 'app'.
#
# Makes sure all git-ignored dirs exist :
# - DRUPAL_FILES_DIR
# - DRUPAL_TMP_DIR
# - DRUPAL_TRANSLATION_DIR # Update : this does not appear to be supported in settings file declaration -> commented out for now
# - DRUPAL_CONFIG_SYNC_DIR
# - DRUPAL_PRIVATE_DIR
#
# This file is dynamically included when the "hook" is triggered.
# @see asc/instance/instance.inc.sh
#

# required_dirs="$DRUPAL_FILES_DIR $DRUPAL_TMP_DIR $DRUPAL_TRANSLATION_DIR $DRUPAL_CONFIG_SYNC_DIR $DRUPAL_PRIVATE_DIR"
required_dirs="$DRUPAL_FILES_DIR $DRUPAL_TMP_DIR $DRUPAL_CONFIG_SYNC_DIR $DRUPAL_PRIVATE_DIR"

for required_dir in $required_dirs; do
  if [[ -n "$required_dir" ]] && [[ ! -d "$required_dir" ]]; then

    echo "Creating missing dir ${required_dir}"
    mkdir -p "$required_dir" || throw "
Error in $BASH_SOURCE line $LINENO: unable to create the required dir '$required_dir'.
Aborting (1).
"

  fi
done

# Multisite support.
case "$DWT_MULTISITE" in 'true')
  f_dwt_sites
  for site_id in "${dwt_sites_ids_arr[@]}"; do
    f_str_sanitize_var_name "$site_id" 'site_id'

    # The 'default' dir should be done already.
    # @see asc/extensions/drupalwt/app/global.vars.sh
    case "$site_dir" in 'default')
      continue
    esac

    dwt_sites_writeable_paths_arr=()
    f_dwt_get_sites_writeable_paths "$site_id"
    for required_dir in "${dwt_sites_writeable_paths_arr[@]}"; do
      if [[ ! -d "$required_dir" ]]; then
        echo "Creating missing dir ${required_dir}"
        mkdir -p "$required_dir" || CODE=3 throw "
Error in $BASH_SOURCE line $LINENO: unable to create the required dir '$required_dir'.
Aborting (3).
"
      fi
    done
  done
esac
