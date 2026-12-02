#!/usr/bin/env bash

##
# TODO cleanly reverse asc/core/install.sh
#
# @example
#   make core-uninstall path/to/folder
#   # Or :
#   asc/core/uninstall.sh path/to/folder
#

. asc/bootstrap.sh

p_instance_path="$1"

[[ -z "$p_instance_path" ]] && throw \
  "Error in $BASH_SOURCE line $LINENO: new instance folder path required."

[[ ! -d "$p_instance_path" ]] && throw \
  "Error in $BASH_SOURCE line $LINENO: new instance folder path does not exist."

# TODO
