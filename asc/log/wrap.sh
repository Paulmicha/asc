#!/usr/bin/env bash

##
# Log wrapper : runs cmd in the background + writes stdout & stderr.
#
# Mutable scoped env vars :
#
# @var WRITER : String : arbitrary hook variant variable to differenciate how
#   and/or where to write the logs.
#   Defaults to 'fs' (local file system in data/log), e.g. :
#   data/log/service/restart/2026/07/17/11.06.55.1234.restart.txt
#
# @var VARIANTS : String : space-separated hooks variants' variable names.
#   Defaults to 'WRITER HOST_TYPE HOST_OS'.
#
# To list all the possible paths that can be used among which existing files_arr
# will be sourced when the hook is triggered, run (in this order) :
# $ make hook-debug s:log p:pre a:write v:LV HANDLER HOST_TYPE
# $ make hook-debug s:log a:write v:LV HANDLER HOST_TYPE
# $ make hook-debug s:log p:post a:write v:LV HANDLER HOST_TYPE
#
# @param 1 String : path to wrapped script or DSL.
#
# @example
#   make log-wrap asc/extensions/transcription/transcribe/all.sh
#   # Or :
#   asc/log/wrap.sh \
#     asc/extensions/transcription/transcribe/all.sh
#
#   # TODO [wip] postponed - support DSl :
#   make log-wrap asc://transcribe-all
#   # Or :
#   asc/log/wrap.sh asc://transcribe-all
#

. asc/bootstrap.sh

p_script="$1"
shift

export WRITER="${WRITER:-fs}"
export VARIANTS="${VARIANTS:-WRITER HOST_TYPE INSTANCE_TYPE}"

# If a read-only global named "ASC_LOG_WRITER" is non-empty, its value will be
# used instead of the hardcoded default 'fs' fallback.
case "$WRITER" in 'fs')
  if [[ -n "$ASC_LOG_WRITER" ]]; then
    WRITER="$ASC_LOG_WRITER"
  fi
esac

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

# TODO how to determine $scope (e.g. service/restart) ?
# shoud we just add arguments to the log call ?
scope="log"

hook -s 'log' -p 'pre' -a 'write' -v "$VARIANTS"
hook_ms 'dry-run' -s 'log' -a 'write' -v "$VARIANTS"

[[ ! -f "$most_specific_match" ]] && throw "
  Error in $BASH_SOURCE line $LINENO - no implementation match :

  hook_ms 'dry-run' -s 'log' -a 'write' -v "$VARIANTS"

  STACK_VERSION = '$STACK_VERSION'
  WRITER = '$WRITER'
  HOST_TYPE = '$HOST_TYPE'
  HOST_OS = '$HOST_OS'
"

. "$most_specific_match" "$@"

hook -s 'log' -p 'post' -a 'write' -v "$VARIANTS"
