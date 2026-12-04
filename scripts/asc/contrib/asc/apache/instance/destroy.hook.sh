#!/usr/bin/env bash

##
# Implements hook -s 'instance' -a 'destroy' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
#
# Deletes VHost potentially generated for this local instance.
#

if [[ -L "/etc/apache2/sites-enabled/${INSTANCE_DOMAIN}.conf" ]]; then
  if i_am_su; then
    a2dissite "$INSTANCE_DOMAIN"
  else
    sudo a2dissite "$INSTANCE_DOMAIN"
  fi
  [[ $? -ne 0 ]] && throw "
Error in $BASH_SOURCE line $LINENO: unable to deactivate Apache vhost '/etc/apache2/sites-available/${INSTANCE_DOMAIN}.conf'.
Aborting (1).
"
  if i_am_su; then
    apache2_reload
  else
    sudo apache2_reload
  fi
  [[ $? -ne 0 ]] && CODE=2 throw "
Error in $BASH_SOURCE line $LINENO: unable to reload Apache configuration'.
Aborting (2).
"
fi

if [[ -f "/etc/apache2/sites-available/${INSTANCE_DOMAIN}.conf" ]]; then
  if i_am_su; then
    rm "/etc/apache2/sites-available/${INSTANCE_DOMAIN}.conf"
  else
    sudo rm "/etc/apache2/sites-available/${INSTANCE_DOMAIN}.conf"
  fi
  if [[ $? -ne 0 ]]; then
    echo >&2
    echo "Notice in $BASH_SOURCE line $LINENO: unable to delete the Apache VHost file '/etc/apache2/sites-available/${INSTANCE_DOMAIN}.conf'." >&2
    echo "You'll have to remove it manually." >&2
    echo >&2
  fi
fi
