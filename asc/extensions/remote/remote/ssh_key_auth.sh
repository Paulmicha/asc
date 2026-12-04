#!/usr/bin/env bash

##
# TODO [wip] te re-test.
# ASC remote ssh key auth action.
#
# @param 1 String : the remote ID.
# @param 2 [optional] String : the SSH public key file path.
#   Defaults to "$HOME/.ssh/id_rsa.pub" or "$ASC_SSH_PUBKEY" if not empty.
#
# @example
#   make remote-ssh-key-auth 'my_short_id'
#   # Or :
#   asc/extensions/remote/remote/ssh_key_auth.sh 'my_short_id'
#

. asc/bootstrap.sh

p_id="$1"
p_key="$2"

f_remote_check_id "$p_id"

public_key_path="$HOME/.ssh/id_rsa.pub"

if [[ -n "$ASC_SSH_PUBKEY" ]]; then
  public_key_path="$ASC_SSH_PUBKEY"
fi

if [[ -n "$p_key" ]]; then
  public_key_path="$p_key"
fi

f_remote_instance_load "$p_id" || exit $?

[[ -z "$REMOTE_INSTANCE_SSH_CONNECT_CMD" ]] && throw "
Error in $BASH_SOURCE line $LINENO: no conf found for remote id '$p_id'.
Aborting (1).
"

# Current $USER must already have a public key.
[[ ! -f "$public_key_path" ]] && CODE=2 throw "
Error in $BASH_SOURCE line $LINENO: the public key '$public_key_path' was not found.
E.g. generate with command : ssh-keygen -t rsa
Aborting (2).
"

# Ensures SSH agent is running with the key loaded.
if [[ -z "$SSH_AUTH_SOCK" ]]; then
  notice "SSH agent is not running (or not detected in $BASH_SOURCE line $LINENO)"
  echo "-> Launching ssh-agent and load the key in current terminal session..."
  notice "Note : if a passphrase was used to generate the key, this will prompt for it."

  eval `ssh-agent -s`
  ssh-add "$public_key_path"

  if [[ $? -ne 0 ]]; then
    CODE=3 throw "
Error in $BASH_SOURCE line $LINENO: the command 'ssh-add' exited with a non-zero status.
Aborting (3).
"
  else
    notice "Launching ssh-agent and load the key in current terminal session : done."
  fi
fi

echo
notice "Sending our local key to the remote server 'authorized_keys' file ..."

ssh-copy-id -i "$public_key_path" "$REMOTE_INSTANCE_HOST"

notice "Sending our local key to the remote server 'authorized_keys' file : done.
"
