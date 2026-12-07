#!/usr/bin/env bash

##
# Thread wrapper to run a make entry point in the background.
#
# Backgrounds the wrapped command under a supervised subshell that records
# lifecycle data in data/thread/{entrypoint}.yml. Output capture is log-wrap's
# job when composed via logged-thread (asc/log/wrap.sh asc/thread/wrap.sh …).
#
# Supports pile-up skip (flock + YAML), optional inner retry, dual identity when
# sudoing, and noninteractive stdin (/dev/null).
#
# @param 1 String : make entry point name or path to wrapped script.
#
# @example
#   make thread-wrap e:transcribe-all
#   asc/thread/wrap.sh transcribe-all
#

. asc/bootstrap.sh

p_script="$1"
shift

p_is_wrapper=0
thread_file="$p_script"

if [[ "$p_script" == *'/log/wrap.sh' || "$p_script" == *'log.wrap.sh' ]]; then
  p_is_wrapper=1
  thread_file="$1"
fi

# Restrict to make entry points, and convert scripts paths to entry points names.
pivots_arr=()
real_scripts_arr=()
is_thread_file_valid=0

f_make_list_entry_points

for index in "${!real_scripts_arr[@]}"; do
  task="${pivots_arr[index]}"
  script="${real_scripts_arr[index]}"

  case "$thread_file" in "$script")
    thread_file="${thread_file/$script/$task}"
    is_thread_file_valid=1
    continue
  esac

  if [[ $p_is_wrapper -eq 0 ]]; then
    case "$thread_file" in "$task")
      p_script="$script"
      is_thread_file_valid=1
    esac
  else
    case "$thread_file" in "$task")
      is_thread_file_valid=1
    esac
  fi
done

[[ $is_thread_file_valid -ne 1 ]] && throw "
Error in $BASH_SOURCE line $LINENO - only supports valid make entry points.
Aborting (1).
"

p_entry="${thread_file#e:}"
p_script_real="$(realpath -e "$p_script")"

# Refuse interactive-required scripts under wrap.
grep -q '@requires interactive' "$p_script_real" 2>/dev/null && throw \
  "Error: '$p_entry' requires an interactive shell; refuse wrap.
Run in the foreground: make $p_entry"

# Fast-fail @requires sudoing without root.
if grep -q '@requires sudoing' "$p_script_real" 2>/dev/null; then
  [[ "$(id -u)" -eq 0 ]] || throw \
    "Error: '$p_entry' requires sudoing / root; refuse wrap as uid $(id -u).
Example: sudo make lt e:$p_entry"
fi

p_args="$*"
f_print_current_user 'p_owner'
p_uid="$(id -u)"
p_euid="${EUID:-$p_uid}"
p_run_as="$(id -un)"
p_sudoing='false'

if [[ -n "${SUDO_USER:-}" ]] || [[ "$p_euid" -eq 0 && "$p_owner" != "$p_run_as" ]]; then
  p_sudoing='true'
fi

if [[ -n "${SUDO_USER:-}" ]]; then
  p_owner="$SUDO_USER"
fi

p_started_ms="$(date +%Y-%m-%dT%H:%M:%S.%3N)"
p_lock_mode="${ASC_THREAD_LOCK_MODE:-skip}"
p_retry_max="${ASC_WRAP_RETRY_MAX:-0}"
p_retry_delay="${ASC_WRAP_RETRY_DELAY:-10s}"
p_trigger="${ASC_THREAD_TRIGGER:-manual}"

# When composed under log-wrap, prefer the writer's actual path (dated layout).
# Fall back to the legacy flat path when ASC_LOG_FILE is absent.
if [[ -n "${ASC_LOG_WRAP_ACTIVE:-}" ]]; then
  p_output="${ASC_LOG_FILE:-data/log/${p_entry}.txt}"
else
  p_output='nohup.out'
fi

mkdir -p data/thread

# Pile-up prevention (P1 + P5) via YAML/PID before backgrounding.
if f_thread_pileup_should_skip "$p_entry"; then
  notice "Thread '$p_entry' already running (PID $thread_pid); skip."
  exit 0
fi

export ASC_WRAP_NONINTERACTIVE=1
export GIT_TERMINAL_PROMPT=0

export ASC_THREAD_ENTRY="$p_entry"
export ASC_THREAD_OWNER="$p_owner"
export ASC_THREAD_UID="$p_uid"
export ASC_THREAD_EUID="$p_euid"
export ASC_THREAD_RUN_AS="$p_run_as"
export ASC_THREAD_SUDOING="$p_sudoing"
export ASC_THREAD_SCRIPT="$p_script_real"
export ASC_THREAD_ARGS="$p_args"
export ASC_THREAD_STARTED_MS="$p_started_ms"
export ASC_THREAD_OUTPUT="$p_output"
export ASC_THREAD_STATUS='running'
export ASC_THREAD_EXIT_CODE=''
export ASC_THREAD_ENDED_MS=''
export ASC_THREAD_MAX_ATTEMPTS="$p_retry_max"
export ASC_THREAD_LOCK_MODE="$p_lock_mode"
export ASC_THREAD_TRIGGER="$p_trigger"
export ASC_THREAD_NEEDS_INTERACTIVE='false'
export ASC_WRAP_EMITTER="${ASC_WRAP_EMITTER:-manual}"
export ASC_WRAP_RECEIVER="${ASC_WRAP_RECEIVER:-$p_entry}"
export ASC_WRAP_KIND="${ASC_WRAP_KIND:-thread-wrap}"

# Supervisor writes YAML (start + EXIT) so short jobs cannot race the parent.
f_thread_supervised_run() {
  trap 'u_thread_supervisor_exit $?' EXIT

  if ! f_thread_lock_acquire "$ASC_THREAD_ENTRY" "$p_lock_mode"; then
    notice "Thread '$ASC_THREAD_ENTRY' lock busy; skip."
    ASC_THREAD_STATUS='exited'
    ASC_THREAD_EXIT_CODE=0
    ASC_THREAD_ENDED_MS="$(date +%Y-%m-%dT%H:%M:%S.%3N)"
    # Avoid overwriting a running peer's YAML on skip.
    trap - EXIT
    exit 0
  fi

  export ASC_THREAD_PID="$BASHPID"
  export ASC_THREAD_PPID="$PPID"

  f_thread_proc_tree "$BASHPID"
  export ASC_THREAD_TREE="$(printf '%s\n' "${thread_tree_arr[@]}")"

  local attempt=1
  local max_try=$((p_retry_max + 1))
  local delay_s
  local rc=0

  delay_s="$(f_thread_delay_seconds "$p_retry_delay")"

  while true; do
    export ASC_THREAD_ATTEMPT="$attempt"
    f_thread_yml_write "$ASC_THREAD_ENTRY"
    f_thread_chown_human "data/thread/${ASC_THREAD_ENTRY}.yml"

    # Noninteractive: no stdin (fail-fast on prompts).
    "$p_script_real" "$@" </dev/null
    rc=$?

    # Do not retry on SIGINT/SIGTERM-ish or success.
    if [[ $rc -eq 0 || $rc -eq 130 || $rc -eq 143 ]]; then
      return "$rc"
    fi

    if [[ $attempt -ge $max_try ]]; then
      return "$rc"
    fi

    notice "Thread retry $attempt/$p_retry_max after exit $rc (sleep ${delay_s}s) ..."
    sleep "$delay_s"
    attempt=$((attempt + 1))
  done
}

if [[ -n "${ASC_LOG_WRAP_ACTIVE:-}" ]]; then
  f_thread_supervised_run "$@" &
else
  (
    trap '' HUP
    f_thread_supervised_run "$@"
  ) >> "$p_output" 2>&1 </dev/null &
fi

p_pid=$!

# Brief wait so supervisor can create the YAML before we print its path.
sleep 0.05

f_thread_chown_human "data/thread/${p_entry}.yml"
f_thread_chown_human "data/thread/${p_entry}.lock"

notice "Thread started (PID $p_pid).
  script    : $p_script_real $*
  thread    : data/thread/${p_entry}.yml
  output    : $p_output"
