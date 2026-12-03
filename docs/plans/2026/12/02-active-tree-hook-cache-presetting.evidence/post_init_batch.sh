#!/usr/bin/env bash
##
# Exact post-init warmup batch from asc/instance/post_init.hook.sh
# (body only — no echo noise). Discovery must already be loaded.
#

hook -w -s 'instance' -p 'pre' -a 'start' -v 'STACK_VERSION STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
hook -w -s 'instance' -a 'start' -v 'STACK_VERSION STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
hook -w -s 'instance' -p 'post' -a 'start' -v 'STACK_VERSION STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
hook -w -s 'instance' -p 'pre' -a 'stop' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
hook -w -s 'instance' -a 'stop' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
hook -w -s 'instance' -p 'post' -a 'stop' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
hook -w -s 'instance' -p 'stage2' -a 'setup' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
hook -w -s 'instance' -p 'post' -a 'setup' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

subjects='app'
if [[ -n "$ASC_APPS" ]]; then
  subjects="$ASC_APPS"
fi

actions='
fs_ownership_get
fs_ownership_pre_set
fs_ownership_set
fs_ownership_post_set
fs_perms_get
fs_perms_pre_set
fs_perms_set
fs_perms_post_set
'

for action in $actions; do
  hook -w -s "$subjects instance" -a "$action" -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
done
