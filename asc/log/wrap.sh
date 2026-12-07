#!/usr/bin/env bash

##
# Log wrapper : runs cmd in the background + writes stdout & stderr.
#
# @param 1 String : path to wrapped script or DSL.
#
# @example
#   make log-wrap asc/extensions/transcription/transcribe/all.sh
#   # Or :
#   asc/log/wrap.sh \
#     asc/extensions/transcription/transcribe/all.sh
#
#   # TODO [wip] support DSl :
#   make log-wrap asc://test-asc
#   # Or :
#   asc/log/wrap.sh asc://test-asc
#

. asc/bootstrap.sh

p_script="$1"
shift

log_name="$p_script"
uses_thread_inner_wrap=0
is_valid=0

if [[ "$p_script" == *'/thread/wrap.sh' || "$p_script" == *'thread.wrap.sh' ]]; then
  uses_thread_inner_wrap=1
  log_name="$1"
fi

# Restrict to make entry points, and convert scripts paths to entry points names.
pivots_arr=()
real_scripts_arr=()

f_make_list_entry_points

for index in "${!real_scripts_arr[@]}"; do
  task="${pivots_arr[index]}"
  script="${real_scripts_arr[index]}"

  # Convert script path to make entry point name.
  case "$log_name" in "$script")
    log_name="${log_name/$script/$task}"
    is_valid=1
    continue
  esac

  # Check other values against make entry points (whitelist).
  if [[ $uses_thread_inner_wrap -eq 0 ]]; then
    case "$log_name" in "$task")
      p_script="$script"
      is_valid=1
    esac
  else
    case "$log_name" in "$task")
      is_valid=1
    esac
  fi
done

[[ $is_valid -ne 1 ]] && throw "
Error in $BASH_SOURCE line $LINENO - only supports valid make entry points.
Aborting (1).
"

# Pile-up: do not truncate/restart logs if the entry thread is still running.
p_entry_name="${log_name#e:}"

if f_thread_pileup_should_skip "$p_entry_name"; then
  notice "Log/thread '$p_entry_name' already running (PID $thread_pid); skip."
  exit 0
fi

hook_ms 'dry-run' -s 'log' -a 'write' -v 'STACK_VERSION PROVISION_USING HOST_TYPE HOST_OS'

[[ ! -f "$most_specific_match" ]] && throw "
  Error in $BASH_SOURCE line $LINENO - no implementation match :

  hook_ms 'dry-run' -s 'log' -a 'write' -v 'STACK_VERSION PROVISION_USING HOST_TYPE HOST_OS'

  STACK_VERSION = '$STACK_VERSION'
  PROVISION_USING = '$PROVISION_USING'
  HOST_TYPE = '$HOST_TYPE'
  HOST_OS = '$HOST_OS'
"

. "$most_specific_match" "$@"
