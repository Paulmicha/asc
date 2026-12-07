#!/usr/bin/env bash

##
# Implements hook -s 'log' -a 'write' -v 'WRITER' (WRITER=fs).
#
# Writes files like :
# data/log/instance/restart/2026/07/17/11.06.55.1234.restart.txt
# ($scope = subject/action or subject/object/action from the logged entry)
#
# Exports ASC_LOG_FILE so composed wrappers (e.g. thread/wrap) can record the
# actual capture path in thread metadata.
#
# The following variables are available from calling scope here :
# @see asc/log/wrap.sh
#
# - $scope
# - $log_name
# - $p_script
#
# @example
#   make log-wrap asc/extensions/transcription/transcribe/all.sh
#   # Or :
#   asc/log/wrap.sh \
#     asc/extensions/transcription/transcribe/all.sh
#
#   # TODO [wip] support DSl ?
#   make log-wrap asc://transcribe-all
#   # Or :
#   asc/log/wrap.sh asc://transcribe-all
#

if [[ ! -d data/log ]]; then
  mkdir -p data/log || throw \
    "Error in $BASH_SOURCE line $LINENO: mkdir failed."
fi

date_part="$(date +"%Y/%m/%d")"
time_part="$(date +"%H.%M.%S.%3N")"
log_dir="data/log/$scope/$date_part"
log_file="$log_dir/$time_part.$log_name.txt"

mkdir -p "$log_dir" || throw \
  "Error in $BASH_SOURCE line $LINENO: mkdir failed."

export ASC_LOG_FILE="$log_file"
export ASC_LOG_WRAP_ACTIVE=1
export ASC_WRAP_NONINTERACTIVE=1
export GIT_TERMINAL_PROMPT=0

# Noninteractive: close stdin so prompts fail fast instead of hanging.
nohup "$p_script" "$@" </dev/null > "$log_file" 2>&1 &
p_pid=$!

# Prefer human-owned artifacts when sudoing (S1).
if [[ -n "${SUDO_USER:-}" ]]; then
  chown "$SUDO_USER:" "$log_file" 2> /dev/null || true
  chown "$SUDO_USER:" data/log 2> /dev/null || true
fi

notice "
  Log started (PID $p_pid).
    script    : $p_script $*
    output    : $log_file
"
