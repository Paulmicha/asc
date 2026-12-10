#!/usr/bin/env bash

##
# Implements hook -s 'instance' -a 'registry_set'.
#
# Uses the following vars in calling scope :
# - reg_key
# - reg_val
#
# @see f_instance_registry_set() in asc/instance/instance.inc.sh
#

reg_file_path=''

f_file_registry_get_path "$reg_key"

printf '%s\n' "$reg_val" > "$reg_file_path"
