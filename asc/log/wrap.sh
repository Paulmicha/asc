#!/usr/bin/env bash

##
# Log wrapper : runs cmd in the background + writes stdout & stderr.
#
# TODO [wip] deprecate the "Mutable scoped env vars" here.
#
# Mutable scoped env vars :
#
# @var WRITER : String : arbitrary hook variant variable to differenciate how
#   and/or where to write the logs.
#   Defaults to 'fs' (local file system in data/log), e.g. :
#   data/log/instance/restart/2026/07/17/11.06.55.1234.restart.txt
#   Optional ASC_LOG_WRITER overrides only when WRITER is unset or empty
#   (an explicit WRITER=fs is kept).
#   $scope is the logged entry's subject/action (or subject/object/action)
#   pair from discovery — never a bare "log" segment.
#
# @var DEFAULT_VARIANTS : String : space-separated hooks variants' variable names.
#   Defaults to 'WRITER HOST_TYPE INSTANCE_TYPE'.
#
# To list all the possible paths that can be used among which existing files_arr
# will be sourced when the hook is triggered, run (in this order) :
# $ make hook-debug s:log p:pre a:write v:WRITER HOST_TYPE INSTANCE_TYPE
# $ make hook-debug s:log a:write v:WRITER HOST_TYPE INSTANCE_TYPE
# $ make hook-debug s:log p:post a:write v:WRITER HOST_TYPE INSTANCE_TYPE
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

# Precedence: explicit non-empty WRITER (including 'fs') wins; otherwise
# ASC_LOG_WRITER when set; otherwise hardcoded 'fs'.
if [[ -v WRITER && -n "$WRITER" ]]; then
  export WRITER
else
  export WRITER="${ASC_LOG_WRITER:-fs}"
fi

# Variant *names* for write hooks only. Do not export DEFAULT_VARIANTS here: that would
# leak into notice()/error() and select the wrong instance handlers.
p_write_variants="${DEFAULT_VARIANTS:-WRITER HOST_TYPE INSTANCE_TYPE}"

log_name="$p_script"
uses_thread_inner_wrap=0
is_valid=0

if [[ "$p_script" == *'/thread/wrap.sh' || "$p_script" == *'thread.wrap.sh' ]]; then
  uses_thread_inner_wrap=1
  log_name="$1"
fi

# Restrict to make entry points, and convert scripts paths to entry points names.
# sp_pairs_arr stays zipped with pivots/scripts: that slash path is $scope.
pivots_arr=()
real_scripts_arr=()
sp_pairs_arr=()
scope=''

f_make_list_entry_points

for index in "${!real_scripts_arr[@]}"; do
  task="${pivots_arr[index]}"
  script="${real_scripts_arr[index]}"

  # Convert script path to make entry point name.
  case "$log_name" in "$script")
    log_name="${log_name/$script/$task}"
    scope="${sp_pairs_arr[index]}"
    is_valid=1
    continue
  esac

  # Check other values against make entry points (whitelist).
  if [[ $uses_thread_inner_wrap -eq 0 ]]; then
    case "$log_name" in "$task")
      p_script="$script"
      scope="${sp_pairs_arr[index]}"
      is_valid=1
    esac
  else
    case "$log_name" in "$task")
      scope="${sp_pairs_arr[index]}"
      is_valid=1
    esac
  fi
done

[[ $is_valid -ne 1 ]] && throw "
Error in $BASH_SOURCE line $LINENO - only supports valid make entry points.
Aborting (1).
"

[[ -z "$scope" ]] && throw "
Error in $BASH_SOURCE line $LINENO - missing entry scope for '$log_name'.
Aborting (1).
"

# Pile-up: do not truncate/restart logs if the entry thread is still running.
p_entry_name="${log_name#e:}"

if f_thread_pileup_should_skip "$p_entry_name"; then
  notice "Log/thread '$p_entry_name' already running (PID $thread_pid); skip."
  exit 0
fi

hook -s 'log' -p 'pre' -a 'write' -v "$p_write_variants"
hook_ms 'dry-run' -s 'log' -a 'write' -v "$p_write_variants"

[[ ! -f "$most_specific_match" ]] && throw "
  Error in $BASH_SOURCE line $LINENO - no implementation match :

  hook_ms 'dry-run' -s 'log' -a 'write' -v '${p_write_variants}'

  WRITER = '${WRITER}'
  HOST_TYPE = '${HOST_TYPE}'
  INSTANCE_TYPE = '${INSTANCE_TYPE}'
"

. "$most_specific_match" "$@"

hook -s 'log' -p 'post' -a 'write' -v "$p_write_variants"
