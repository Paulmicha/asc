#!/usr/bin/env bash

##
# Reports whether a background thread is still running.
#
# @param 1 String : make entry point name (e.g. transcribe-all).
#
# @example
#   make thread-status e:transcribe-all
#   # Or :
#   asc/thread/status.sh transcribe-all
#

. asc/bootstrap.sh

p_entry="$1"

[[ -z "$p_entry" ]] && throw "
Error in $BASH_SOURCE line $LINENO - entry point name is required.
Aborting (1).
"

p_entry=${p_entry#'e:'}
thread_yml="data/threads/${p_entry}.yml"

if [[ ! -f "$thread_yml" ]]; then
  notice "Thread '$p_entry' : not started (no YAML record)."

  exit 1
fi

f_thread_yml_load "$p_entry" || throw "
Error in $BASH_SOURCE line $LINENO - cannot load $thread_yml.
Aborting (1).
"

p_last_update=''
f_thread_output_mtime_ms "$thread_output" 'p_last_update'

if [[ "$thread_status" == 'running' ]]; then
  if kill -0 "$thread_pid" 2>/dev/null; then
    notice "Thread '$p_entry' : running (PID $thread_pid).
  owner       : $thread_owner (uid $thread_uid)
  script      : $thread_script
  args        : $thread_args
  ppid        : $thread_ppid
  tree        : ${thread_tree_arr[*]}
  started_ms  : $thread_started_ms
  status      : $thread_status
  output      : $thread_output
  last_update : ${p_last_update:-n/a}
  yaml        : $thread_yml"

    exit 0
  fi

  f_thread_yml_mark_stale
  thread_status='stale'
fi

notice "Thread '$p_entry' : $thread_status (PID $thread_pid).
  owner       : $thread_owner (uid $thread_uid)
  script      : $thread_script
  args        : $thread_args
  ppid        : $thread_ppid
  tree        : ${thread_tree_arr[*]}
  started_ms  : $thread_started_ms
  status      : $thread_status
  exit_code   : $thread_exit_code
  ended_ms    : $thread_ended_ms
  output      : $thread_output
  last_update : ${p_last_update:-n/a}
  yaml        : $thread_yml"

exit 2
