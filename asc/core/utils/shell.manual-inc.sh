#!/usr/bin/env bash

##
# Bash shell utilities.
#
# This file is sourced during core ASC bootstrap.
# @see asc/core/utils.manual-inc.sh
# @see asc/bootstrap.sh
#
# Convention : functions names are all prefixed by "f".
#
# Exceptions :
# - throw
# - error
# - notice
# - i_am_su
# - wait_for
#

##
# ASC "exceptions" handling. Dispatches instance 'error' hooks, then exits.
#
# @see error()
# @see asc/instance/throw.sh
#
# @example
#   # Defaults to : printf '%s\n' "Hello world" >&2 ; exit 1
#   # @see asc/instance/error.printf.hook.sh
#   throw "Hello world"
#
throw() {
  error "$@"
  exit $?
}

##
# Triggers the 'error' hook suite.
#
# TODO [wip] deprecate the exported "Mutable scoped env vars" :
# - ARGS
# - HANDLER
#
# Mutable scoped env vars :
#
# @var ARGS : String : all arguments passed (as string).
#   Defaults to "$*".
#
# @var LV : String : log level.
#   Defaults to 'error'.
#
# @var CODE : Integer : exit or return status.
#   Defaults to 1. After hooks, must be an integer in 1..255; invalid or zero
#   values fail closed with a stderr diagnostic and status 2.
#
# @var HANDLER : String : arbitrary hook variant variable to differenciate how
#   to record (or not) the "exception".
#   Defaults to 'printf'. Optional ASC_ERROR_HANDLER overrides only when
#   HANDLER is unset or empty (an explicit HANDLER=printf is kept).
#   Unlike notice(), these are exported into the caller; declare them local
#   when the caller needs isolation.
#
# @var VARIANTS : String : space-separated hooks variants' variable names.
#   Defaults to 'LV HANDLER HOST_TYPE'.
#
# To list all the possible paths that can be used among which existing files_arr
# will be sourced when the hook is triggered, run (in this order) :
# $ make hook-debug s:instance p:pre a:error v:LV HANDLER HOST_TYPE
# $ make hook-debug s:instance a:error v:LV HANDLER HOST_TYPE
# $ make hook-debug s:instance p:post a:error v:LV HANDLER HOST_TYPE
#
# @example
#   # Defaults to : printf '%s\n' "Hello world" >&2 ; exit 1
#   # @see asc/instance/error.printf.hook.sh
#   path/to/foobar.sh || throw "Hello world"
#
#   # Customize the exit code :
#   path/to/foobar.sh || CODE=3 throw "Hello world"
#
#   # Return instead of exit (when in function scope) :
#   path/to/foobar.sh || { error "Hello world" ; return $? ; }
#
error() {
  # TODO figure out if it really doesn't change much and choose the lighter
  # alternative between the 2 ($@ or $*):
  # export ARGS="$@"
  export ARGS="$*"

  export LV="${LV:-error}"
  export CODE=${CODE:-1}
  export VARIANTS="${VARIANTS:-LV HANDLER HOST_TYPE}"

  # Precedence: explicit non-empty HANDLER (including 'printf') wins; otherwise
  # ASC_ERROR_HANDLER when set; otherwise hardcoded 'printf'.
  if [[ -v HANDLER && -n "$HANDLER" ]]; then
    export HANDLER
  else
    export HANDLER="${ASC_ERROR_HANDLER:-printf}"
  fi

  hook -s 'instance' -p 'pre' -a 'error' -v "$VARIANTS"
  hook -s 'instance' -a 'error' -v "$VARIANTS"
  hook -s 'instance' -p 'post' -a 'error' -v "$VARIANTS"

  # Hooks may mutate CODE; fail closed on zero or non-status values.
  if ! [[ "$CODE" =~ ^[1-9][0-9]*$ ]] || (( CODE > 255 )); then
    printf '%s\n' "Error in throw(): invalid or zero CODE '$CODE' (expected 1-255)." >&2
    CODE=2
  fi

  return $CODE
}

##
# Dispatches notice hooks and returns their final status.
#
# TODO [wip] deprecate the exported "Mutable scoped env vars" :
# - ARGS
# - HANDLER
#
# Call-local env vars (do not leak to the caller after return). Caller values
# still override defaults for the duration of this call :
#
# @var ARGS : String : all arguments passed (as string).
#   Defaults to "$*".
#
# @var LV : String : log level.
#   Defaults to 'v'.
#
# @var HANDLER : String : arbitrary hook variant variable to differenciate how
#   to record (or not) the notice.
#   Defaults to 'printf'. Optional ASC_NOTICE_HANDLER overrides only when
#   HANDLER is unset or empty (an explicit HANDLER=printf is kept).
#
# @var VARIANTS : String : space-separated hooks variants' variable names.
#   Defaults to 'LV HANDLER HOST_TYPE'.
#
# The 'notice' action triggers a 'pre'-prefixed hook before triggering the
# normal (unprefixed) hook. Same after ('post'-prefixed hook).
#
# To list all the possible paths that can be used among which existing files_arr
# will be sourced when the hook is triggered, run (in this order) :
# $ make hook-debug s:instance p:pre a:notice v:LV HANDLER HOST_TYPE
# $ make hook-debug s:instance a:notice v:LV HANDLER HOST_TYPE
# $ make hook-debug s:instance p:post a:notice v:LV HANDLER HOST_TYPE
#
# @see asc/instance/notice.sh
#
# @example
#   # Defaults to : printf '%s\n' "Hello world"
#   # @see asc/instance/notice.printf.hook.sh
#   notice "Hello world"
#
notice() {
  local ARGS
  local LV="${LV:-v}"
  local HANDLER="${HANDLER-}"
  local VARIANTS="${VARIANTS:-LV HANDLER HOST_TYPE}"

  ARGS="$*"

  # Precedence: explicit non-empty HANDLER (including 'printf') wins; otherwise
  # ASC_NOTICE_HANDLER when set; otherwise hardcoded 'printf'. Locals keep these
  # from leaking into the caller (a notice must not alter a later error).
  if [[ -z "$HANDLER" ]]; then
    HANDLER="${ASC_NOTICE_HANDLER:-printf}"
  fi

  export ARGS LV HANDLER VARIANTS

  hook -s 'instance' -p 'pre' -a 'notice' -v "$VARIANTS"
  hook -s 'instance' -a 'notice' -v "$VARIANTS"
  hook -s 'instance' -p 'post' -a 'notice' -v "$VARIANTS"
}

##
# Gets current user name even if sudoing.
#
# See https://stackoverflow.com/questions/1629605/getting-user-inside-shell-script-when-running-with-sudo
#
# @param 1 [optional] String : output var name (default: print_current_user).
#
f_print_current_user() {
  local p_output_var_name="${1:-print_current_user}"
  local result

  result="$(logname 2>/dev/null || echo "$SUDO_USER")"
  printf -v "$p_output_var_name" '%s' "$result"
}

##
# Checks if current user is root (super user).
#
# See https://askubuntu.com/a/836092
#
# @example
#   if i_am_su; then
#     echo "I am root"
#   else
#     echo "I am not root"
#   fi
#
i_am_su() {
  ! ((${EUID:-0} || "$(id -u)"))
}

##
# Keep trying to call given command until it returns something.
#
# This function is adapted from a script from wodby/alpine Docker image :
# See https://github.com/wodby/alpine/blob/master/bin/wait_for
#
# Useful for containers like databases to wait until their service(s) are ready
# and/or accept connections. Examples :
# See https://github.com/wodby/docker4drupal/blob/master/tests/8/run.sh
# See https://github.com/wodby/mariadb/blob/master/10/bin/actions.mk
#
# @param 1 String : service name to check.
# @param 2 String : command to eval.
# @param 3 [optional] Integer : maximum number of retries.
#   Defaults to 24.
# @param 4 [optional] Integer : time to wait in seconds between retries.
#   Defaults to 2.
# @param 5 [optional] Integer : delay in seconds before beginning the checks.
#   Defaults to 0.
#
# @example
#   f_db_set
#   cmd=$(cat <<'EOF'
#     mysqladmin \
#       --user="$DB_ADMIN_USER" \
#       --password="$DB_ADMIN_PASS" \
#       --host="$DB_HOST" \
#       --port="$DB_PORT" \
#       status &> /dev/null
#   EOF
#   )
#   wait_for "MySQL" "$cmd"
#
wait_for() {
  local p_service="$1"
  local p_command="$2"
  local p_max_try=$3
  local p_wait_seconds=$4
  local p_delay_seconds=$5

  local started=0

  # Temporarily set the flag to exit immediately if a command exits with a
  # non-zero status.
  set -e

  if [[ -z "$p_max_try" ]]; then
    p_max_try=10
  fi
  if [[ -z "$p_wait_seconds" ]]; then
    p_wait_seconds=2
  fi
  if [[ -z "$p_delay_seconds" ]]; then
    p_delay_seconds=0
  fi

  if [[ $p_delay_seconds -ge 1 ]]; then
    sleep "${p_delay_seconds}"
  fi

  for i in $(seq 1 "${p_max_try}"); do
    if eval "${p_command}"; then
      started=1
      break
    fi
    echo "Waiting for ${p_service} to start..."
    sleep "${p_wait_seconds}"
  done

  if [[ $started -eq 0 ]]; then
    echo
    echo "Notice : wait_for(${p_service}) has not responded after $p_max_try tries of ${p_wait_seconds}s."
    echo
  else
    echo "${p_service} has started!"
  fi

  # Unset temporary flag to exit immediately if a command exits with a non-zero
  # status.
  set +e
}
