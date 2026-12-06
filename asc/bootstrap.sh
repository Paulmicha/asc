#!/usr/bin/env bash

##
# Bootstraps ASC.
#
# Loads all env vars and Bash functions in the current shell scope.
#
# @example
#   . asc/bootstrap.sh
#

# Make sure the heavy bootstrap runs only once in current shell scope.
if [[ $ASC_BS_FLAG -ne 1 ]]; then
  ASC_BS_FLAG=1

  # Enable alias expansion in non-interactive shells.
  # NB: aliases are not expanded when the shell is not interactive, unless the
  # expand_aliases shell option is set using shopt.
  # See https://unix.stackexchange.com/a/1498
  shopt -s expand_aliases

  # Include ASC core utilities (always; do not concatenate these into active.sh).
  . asc/core/utils.manual-inc.sh
  . asc/core/core.manual-inc.sh
  . asc/core/hook.manual-inc.sh
  . asc/core/autoload.manual-inc.sh
  . asc/core/dsl.manual-inc.sh

  # If instance init was run at least once, automatically load locally generated
  # global env vars.
  # This can be opted-out by setting the flag ASC_BS_SKIP_GLOBALS to 1.
  # @see asc/instance/init.sh
  if [[ $ASC_BS_SKIP_GLOBALS -ne 1 ]]; then
    if [[ -f data/asc/globals.sh ]]; then
      . data/asc/globals.sh
    fi
  fi

  # Bare vs warm is this stamp check, not a second bootstrap file.
  # Warm: core/active.sh exists and data/asc/cache/core/stamp matches discovery
  # inputs (instance identity + ignore/dir mtimes) → source primitives.
  # Cold / mismatch: f_asc_extend, rewrite active.sh + stamp, wipe hook lookup.
  # v1: pre_bootstrap / alias / bootstrap still run on both paths.
  f_asc_primitives_cache_ensure

  # Because aliases are expanded when a function definition is read, *not* when
  # the function is executed, we need to have the possibility to define aliases
  # *before* the includes are sourced.
  # And because aliases may depend on optionally preset variables, we trigger
  # the "pre_bootstrap" hook before.
  # To verify which files can be used (and will be sourced) when these hooks are
  # triggered, use the following commands *in this order* :
  # $ make hook-debug s:asc a:pre_bootstrap v:STACK_VERSION PROVISION_USING
  # $ make hook-debug s:asc a:alias v:STACK_VERSION PROVISION_USING
  # $ make hook-debug s:asc a:bootstrap v:STACK_VERSION PROVISION_USING
  hook -s 'asc' -a 'pre_bootstrap' -v 'STACK_VERSION PROVISION_USING'
  hook -s 'asc' -a 'alias' -v 'STACK_VERSION PROVISION_USING'

  # Load additional includes (including extensions').
  if [[ -n "$ASC_INC" ]]; then
    for file in $ASC_INC; do
      # Includes under asc/ can have counterparts in scripts/asc/override/.
      f_autoload_override "$file" 'continue'
      if [[ -n "$inc_override_evaled_code" ]]; then
        eval "$inc_override_evaled_code"
      fi
      if [[ -f "$file" ]]; then
        . "$file"
      fi
    done
  fi

  # Allow extensions to implement custom additional env. variables.
  hook -s 'asc' -a 'bootstrap' -v 'STACK_VERSION PROVISION_USING'
fi

# TODO rewrite below as a single helper (extraction only; keep today's failure
# behavior). Do not treat bare `f_asc_opt_inc_resolve || throw …` as the
# unquestioned call shape: a function on the left of `||` suppresses Bash
# `errexit` inside that function (and in opt-incs it sources). Prefer a safer
# shape once designed — e.g. status capture + explicit check, or keep the
# loader inline under `set -e`. See author-code conditions/errors guidance.
# @see docs/ideas/2026/12/03-opt-inc-resolve-speedup.md

# Always: caller opt-inc — lazy-load *.opt-inc.sh for the script that sourced
# this file (subject + action). Interactive `. asc/bootstrap.sh` has no caller.
# Nested `$extension/$subject/$action.sh` is 2-level (caller-dir only). It does
# not load `$extension/$extension.opt-inc.sh`. Pick A.
# @see asc/core/tests/caller_opt_inc.test.sh
bootstrap_caller=''

if [[ ${#BASH_SOURCE[@]} -gt 1 && -n "${BASH_SOURCE[1]}" ]]; then
  # BASH_SOURCE[0] is this file (bootstrap.sh); [1] is the real caller.
  bootstrap_caller="${BASH_SOURCE[1]}"
  bootstrap_caller_dir="${bootstrap_caller%/*}"
  bootstrap_subject="${bootstrap_caller_dir##*/}"
  bootstrap_action="${bootstrap_caller##*/}"
  bootstrap_action="${bootstrap_action%.sh}"
  bootstrap_subject_dir="$bootstrap_caller_dir"

  # 3-level entry point: `$subject/$object/$action.sh` — subject opt-inc lives
  # in the parent `$subject` dir. Do not use "parent ∈ *_SUBJECTS" (`asc` is a
  # subject). Classify only from discovered `$subject/$object` pairs.
  bootstrap_parent_dir="${bootstrap_caller_dir%/*}"

  if [[ -n "$bootstrap_parent_dir" && "$bootstrap_parent_dir" != "$bootstrap_caller_dir" ]]; then
    bootstrap_object="${bootstrap_caller_dir##*/}"
    bootstrap_subject_candidate="${bootstrap_parent_dir##*/}"

    if f_asc_objects_has_pair "${bootstrap_subject_candidate}/${bootstrap_object}"; then
      bootstrap_subject="$bootstrap_subject_candidate"
      bootstrap_subject_dir="$bootstrap_parent_dir"
    fi
  fi

  bootstrap_subject_opt="${bootstrap_subject_dir}/${bootstrap_subject}.opt-inc.sh"
  bootstrap_action_opt="${bootstrap_caller_dir}/${bootstrap_action}.opt-inc.sh"

  # Source named opt-incs (override-aware). Deduplicate when subject + action
  # resolve to the same path.
  bootstrap_opt_candidates_arr=("$bootstrap_subject_opt")
  if [[ "$bootstrap_action_opt" != "$bootstrap_subject_opt" ]]; then
    bootstrap_opt_candidates_arr+=("$bootstrap_action_opt")
  fi

  for file in "${bootstrap_opt_candidates_arr[@]}"; do
    [[ -f "$file" ]] || continue

    f_autoload_override "$file" 'continue'

    if [[ -n "${inc_override_evaled_code:-}" ]]; then
      eval "$inc_override_evaled_code"
    fi

    if [[ -f "$file" ]]; then
      . "$file"
    fi
  done

  # Native Git wrappers generated before `*.git-hook.sh` omit `-c 'git-hook.sh'`.
  # That lookup misses the listener, caches an empty hit, and skips work such as
  # the README TOC refresh. Upgrade ASC-generated wrappers in place, then re-exec.
  # @see asc/git/write_hooks.sh
  case "$bootstrap_caller" in
    */.git/hooks/*|.git/hooks/*)
      if [[ -n "${ASC_GIT_HOOKS_WIRED:-}" ]] \
        && grep -Fq 'automatically generated during "instance init"' "$bootstrap_caller" \
        && ! grep -Fq " -c 'git-hook.sh'" "$bootstrap_caller"; then
        # shellcheck disable=SC1091
        . asc/git/write_hooks.sh
        f_git_write_hooks "$ASC_GIT_HOOKS_WIRED" || exit $?
        # An old wrapper can remain installed after its event was unwired.
        # Only re-exec when this particular wrapper was actually upgraded.
        if grep -Fq " -c 'git-hook.sh'" "$bootstrap_caller"; then
          exec "$bootstrap_caller" "$@"
        fi
      fi
      ;;
  esac

  unset bootstrap_caller_dir bootstrap_subject bootstrap_action \
    bootstrap_subject_dir bootstrap_parent_dir bootstrap_object \
    bootstrap_subject_candidate bootstrap_subject_opt bootstrap_action_opt \
    bootstrap_opt_candidates_arr file
fi

unset bootstrap_caller
