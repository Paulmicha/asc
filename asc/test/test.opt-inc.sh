#!/usr/bin/env bash

##
# Test-run / init-generate helpers — not derived by bootstrap.
#
# Callers must `.` this file. `asc/test/` entry points seed it (caller opt-inc /
# colocated hook). Entity/builder/compose test hooks sit outside that dir.
# @see docs/plans/2026/09/19-lazy-opt-inc-remaining-core-waves.md
#
# Convention : functions names are all prefixed by "f".
#

##
# Custom hook test assertion helper.
#
# @param 1 String : failed test error message.
# @param 2 Int : numerical flag (error number).
#
# TODO [wip] @example
#
f_test_lookup_paths_assertion() {
  local p_msg="$1"
  local p_flag=$2
  local fail_reason

  case $flag in
    1) fail_reason='missing matching lookup paths' ;;
    2) fail_reason='too many matching lookup paths found' ;;
    *) fail_reason='unexpected error' ;;
  esac

  assertTrue "$p_msg (error $flag : $fail_reason)" "[ $flag -eq 0 ]"
}

##
# Custom hook expected result comparator helper.
#
# Writes result in the following variable in calling scope :
# @var flag
#
# @requires the following vars in calling scope :
# - hook_dry_run_matches
# - expected_list
#
# TODO [wip] implement proper params (instead of requiring
#   $hook_dry_run_matches + $expected_list vars in calling scope).
# TODO [wip] @example
#
f_test_compare_expected_lookup_paths() {
  local i
  local j
  local is_found

  local expected_count=0
  for i in $expected_list; do
    ((++expected_count))
  done

  local count_found=0
  for j in $hook_dry_run_matches; do
    ((++count_found))
  done

  flag=0

  for i in $expected_list; do
    is_found=0

    for j in $hook_dry_run_matches; do
      if [[ "$i" == "$j" ]]; then
        is_found=1
        break
      fi
    done

    if [[ $is_found -eq 0 ]]; then
      flag=1
      break
    fi
  done

  if [[ $flag -eq 0 ]] && [[ $count_found -ne $expected_count ]]; then
    flag=2
  fi
}

# shellcheck disable=SC1091
. asc/test/test_results.opt-inc.sh

##
# Resolve sibling batch directory from a batch action script path.
#
# @param $1 batch action script (e.g. scripts/asc/extend/test/browser.sh)
# @param $2 [optional] output variable name (default: batch_dir)
#
f_test_batch_dir_from_script() {
  local batch_script="$1"
  local out_var="${2:-batch_dir}"
  local dir base result

  dir="${batch_script%/*}"
  base="${batch_script##*/}"
  base="${base%.sh}"
  result="${dir}/${base}"

  # Established core exception: public action asc/core/test.sh still runs the
  # plural sibling batch asc/core/tests until suites move to asc/core/test/.
  if [[ ! -d "$result" && -d "${result}s" ]]; then
    result="${result}s"
  fi

  printf -v "$out_var" '%s' "$result"
}

##
# Convert a test case stem to the dashed suffix used in make targets.
#
# @param $1 case stem (e.g. search_results)
# @param $2 [optional] output variable name (default: test_case_suffix)
#
f_test_case_stem_to_suffix() {
  local stem="$1"
  local out_var="${2:-test_case_suffix}"

  printf -v "$out_var" '%s' "${stem//_/-}"
}

##
# Build make target name for a batch task + case stem.
#
# @param $1 batch make task (e.g. test-browser)
# @param $2 case stem (e.g. impersonation)
# @param $3 [optional] output variable name (default: test_case_make_target)
#
f_test_case_make_target() {
  local batch_task="$1"
  local case_stem="$2"
  local out_var="${3:-test_case_make_target}"
  local suffix

  f_test_case_stem_to_suffix "$case_stem" 'suffix'
  printf -v "$out_var" '%s' "${batch_task}-${suffix}"
}

##
# Path to optional custom case runner ({batch_dir}.case.sh).
#
# @param $1 batch directory
# @param $2 [optional] output variable name (default: test_case_runner_path)
#
f_test_case_runner_path() {
  local batch_dir="$1"
  local out_var="${2:-test_case_runner_path}"

  printf -v "$out_var" '%s' "${batch_dir}.case.sh"
}

##
# Read non-comment case stems from a .test-cases manifest.
#
# @param $1 manifest path
# @param $2 [optional] output variable name (default: test_manifest_cases)
#
f_test_read_manifest_cases() {
  local manifest="$1"
  local out_var="${2:-test_manifest_cases}"
  local stems=''
  local line

  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    [[ -z "$line" ]] && continue
    stems+="$line "
  done <"$manifest"

  printf -v "$out_var" '%s' "$stems"
}

##
# Discover test cases for a batch action script.
#
# Writes: mode (flat|env_subdir|manifest), batch_dir, case_stems (space-separated).
# Returns 1 when no cases found.
#
# @param $1 batch action script path
#
f_test_discover_batch_cases() {
  local batch_script="$1"
  local batch_dir=''
  local manifest=''
  local p_env=''
  local stems=''
  local stem=''
  local found=0

  f_test_batch_dir_from_script "$batch_script" 'batch_dir'

  if [[ ! -d "$batch_dir" ]]; then
    return 1
  fi

  manifest="${batch_dir}/.test-cases"
  if [[ -f "$manifest" ]]; then
    f_test_read_manifest_cases "$manifest" 'stems'
    if [[ -n "$stems" ]]; then
      test_case_mode='manifest'
      test_case_batch_dir="$batch_dir"
      test_case_stems="$stems"
      return 0
    fi
  fi

  for p_env in $ASC_TEST_CASE_ENVS; do
    if [[ -d "${batch_dir}/${p_env}" ]]; then
      f_fs_file_list "${batch_dir}/${p_env}" '*.test.sh'
      for stem in "${file_list_arr[@]}"; do
        stem="${stem%.test.sh}"
        [[ "$stem" == 'orchestrated' ]] && continue
        if ! f_str_contains_word "$stem" "$stems"; then
          stems+="$stem "
        fi
      done
      found=1
    fi
  done

  if [[ "$found" -eq 1 && -n "$stems" ]]; then
    test_case_mode='env_subdir'
    test_case_batch_dir="$batch_dir"
    test_case_stems="$stems"
    return 0
  fi

  f_fs_file_list "$batch_dir" '*.test.sh'
  for stem in "${file_list_arr[@]}"; do
    stem="${stem%.test.sh}"
    [[ "$stem" == 'orchestrated' ]] && continue
    stems+="$stem "
  done

  if [[ -z "$stems" ]]; then
    return 1
  fi

  test_case_mode='flat'
  test_case_batch_dir="$batch_dir"
  test_case_stems="$stems"
  return 0
}

##
# Execute a single shunit2 test case file.
#
# @param $1 path to *.test.sh
#
f_test_file_exec() {
  local test_file="$1"
  local test_dir test_name exit_code

  if [[ ! -f "$test_file" ]]; then
    echo >&2
    echo "Error in f_test_file_exec() - $BASH_SOURCE line $LINENO: missing test file '$test_file'." >&2
    echo "-> Aborting." >&2
    echo >&2
    return 1
  fi

  if [[ "$test_file" != *.test.sh ]]; then
    echo >&2
    echo "Error in f_test_file_exec() - $BASH_SOURCE line $LINENO: '$test_file' is not a *.test.sh file." >&2
    echo "-> Aborting." >&2
    echo >&2
    return 1
  fi

  test_dir="${test_file%/*}"
  test_name="${test_file##*/}"

  echo "# Executing ${test_file} ..."

  if f_test_results_enabled && [[ "${test_results_active:-0}" -eq 1 ]]; then
    local tmp event_file suite_stem adapter
    local -a capture_status
    tmp="$(mktemp)" || return $?
    event_file="$(mktemp)" || {
      rm -f "$tmp"
      return 1
    }
    suite_stem="${test_name%.test.sh}"
    adapter="${PROJECT_DOCROOT:-$PWD}/asc/test/shunit2_result_adapter.inc.sh"

    f_test_results_suite_invalidate "$suite_stem" || {
      rm -f "$tmp" "$event_file"
      return 1
    }

    if [[ ! -f "$adapter" ]]; then
      echo "Error in f_test_file_exec(): result adapter missing: ${adapter}" >&2
      test_results_capture_failed=1
      f_test_results_suite_publish "$suite_stem" 1 || true
      rm -f "$tmp" "$event_file"
      return 1
    fi

    ASC_TEST_RESULT_CAPTURE=1 \
      ASC_TEST_EVENT_FILE="$event_file" \
      ASC_TEST_ADAPTER="$adapter" \
      ASC_TEST_CASE_EVIDENCE=0 \
      ASC_TEST_CAPTURE_PID= \
      "$test_file" 2>&1 | tee "$tmp" | tee -a "${test_results_full_output_path}"
    capture_status=("${PIPESTATUS[@]}")
    exit_code=${capture_status[0]}

    if [[ ${capture_status[1]} -ne 0 || ${capture_status[2]} -ne 0 ]]; then
      rm -f "$tmp" "$event_file"
      echo "Error in f_test_file_exec(): failed to capture output for '$test_file'." >&2
      test_results_capture_failed=1
      f_test_results_suite_publish "$suite_stem" 1 || true
      return 1
    fi

    if [[ ! -s "$event_file" ]]; then
      # Fall back to legacy stdout markers when the adapter produced nothing.
      f_test_results_parse_shunit_suite "$suite_stem" "$tmp" || {
        test_results_capture_failed=1
        rm -f "$tmp" "$event_file"
        return 1
      }
    else
      f_test_results_consume_event_file "$suite_stem" "$event_file" || {
        test_results_capture_failed=1
        f_test_results_suite_publish "$suite_stem" 1 || true
        rm -f "$tmp" "$event_file"
        # Capture failure is fatal even when the test process exited zero.
        [[ "$exit_code" -ne 0 ]] || exit_code=1
        echo >&2
        echo "The test case '$test_name' did not pass" >&2
        echo "-> aborting (evidence capture failed)." >&2
        echo >&2
        echo "# Executing ${test_file} : done."
        echo
        return "$exit_code"
      }
      f_test_results_suite_publish "$suite_stem" || {
        test_results_capture_failed=1
        rm -f "$tmp" "$event_file"
        [[ "$exit_code" -ne 0 ]] || exit_code=1
        echo >&2
        echo "The test case '$test_name' did not pass" >&2
        echo "-> aborting (suite publication failed)." >&2
        echo >&2
        echo "# Executing ${test_file} : done."
        echo
        return "$exit_code"
      }
    fi

    rm -f "$tmp" "$event_file"

    if [[ "${test_results_capture_failed:-0}" -eq 1 && "$exit_code" -eq 0 ]]; then
      exit_code=1
    fi
  else
    "$test_file"
    exit_code=$?
  fi

  if [[ "$exit_code" -ne 0 ]]; then
    echo >&2
    echo "The test case '$test_name' did not pass" >&2
    echo "-> aborting (see details above)." >&2
    echo >&2
    echo "# Executing ${test_file} : done."
    echo
    return "$exit_code"
  fi

  echo "# Executing ${test_file} : done."
  echo
  return 0
}

##
# Load generated test-case registry cache (if present).
#
f_test_case_cache_load() {
  if [[ "${test_case_registry_loaded:-0}" -eq 1 ]]; then
    return 0
  fi

  test_case_registry_targets_arr=()
  test_case_registry_batch_tasks_arr=()
  test_case_registry_stems_arr=()
  test_case_registry_modes_arr=()
  test_case_registry_batch_dirs_arr=()
  test_case_registry_batch_scripts_arr=()
  test_case_registry_scopes_arr=()

  if [[ ! -f "$ASC_TEST_CASE_CACHE" ]]; then
    return 1
  fi

  # shellcheck disable=SC1090
  . "$ASC_TEST_CASE_CACHE"
  test_case_registry_loaded=1
  return 0
}

##
# Find registry row index for a make target name.
#
# @param $1 case make target (e.g. test-browser-impersonation)
# @param $2 [optional] output variable for index
#
f_test_case_registry_index() {
  local target="$1"
  local i=''

  f_test_case_cache_load || return 1

  for i in "${!test_case_registry_targets_arr[@]}"; do
    if [[ "${test_case_registry_targets_arr[i]}" == "$target" ]]; then
      echo "$i"
      return 0
    fi
  done

  return 1
}

##
# Resolve ASC_TEST_SCOPE from the calling entry-point script when unset.
#
# Walks BASH_SOURCE against discovered entry points (sp_pairs_arr). Public test
# actions should still set ASC_TEST_SCOPE explicitly; this keeps pre-cutover
# entry points that call f_test_batch_exec directly from failing closed at
# archive init.
#
# @return 0 when scope is set; 1 when it cannot be resolved
#
f_test_scope_ensure_from_caller() {
  local frame script normalized j

  if [[ -n "${ASC_TEST_SCOPE:-}" ]]; then
    return 0
  fi

  local pivots_arr=() real_scripts_arr=() sp_pairs_arr=()

  f_make_list_entry_points

  for frame in "${BASH_SOURCE[@]}"; do
    [[ -n "$frame" ]] || continue
    script="${frame#./}"
    for j in "${!real_scripts_arr[@]}"; do
      normalized="${real_scripts_arr[j]#./}"
      if [[ "$script" == "$normalized" || "$script" == */"$normalized" || "$normalized" == "$script" ]]; then
        ASC_TEST_SCOPE="${sp_pairs_arr[j]}"
        export ASC_TEST_SCOPE
        return 0
      fi
      # Absolute vs project-relative match.
      if [[ "$script" == *"/${normalized}" && -n "$normalized" ]]; then
        ASC_TEST_SCOPE="${sp_pairs_arr[j]}"
        export ASC_TEST_SCOPE
        return 0
      fi
    done
  done

  echo "Error in f_test_scope_ensure_from_caller(): ASC_TEST_SCOPE is unset and no calling entry point was found." >&2
  echo "-> Public test actions must export ASC_TEST_SCOPE (subject/action path), or call f_test_batch_exec from a discovered entry-point script." >&2

  return 1
}

##
# Run a single discovered test case for a batch.
#
# @param $1 batch make task
# @param $2 case stem
# @param $3 [optional] env id (env_subdir batches)
#
f_test_run_case() {
  local batch_task="$1"
  local case_stem="$2"
  local p_env="${3:-local}"
  local i='' mode='' batch_dir='' batch_script='' runner='' test_file=''
  local exit_code=0
  local registry_scope=''
  local pivots_arr=() real_scripts_arr=() sp_pairs_arr=()
  local j='' discovered_scope=''

  f_test_case_cache_load || true

  for i in "${!test_case_registry_targets_arr[@]}"; do
    if [[ "${test_case_registry_batch_tasks_arr[i]}" == "$batch_task" \
      && "${test_case_registry_stems_arr[i]}" == "$case_stem" ]]; then
      mode="${test_case_registry_modes_arr[i]}"
      batch_dir="${test_case_registry_batch_dirs_arr[i]}"
      batch_script="${test_case_registry_batch_scripts_arr[i]}"
      registry_scope="${test_case_registry_scopes_arr[i]:-}"
      break
    fi
  done

  if [[ -n "$registry_scope" ]]; then
    ASC_TEST_SCOPE="$registry_scope"
    export ASC_TEST_SCOPE
  fi

  if [[ -z "$mode" || -z "${ASC_TEST_SCOPE:-}" ]]; then
    f_make_list_entry_points
    for j in "${!pivots_arr[@]}"; do
      if [[ "${pivots_arr[j]}" == "$batch_task" ]]; then
        [[ -z "$batch_script" ]] && batch_script="${real_scripts_arr[j]}"
        discovered_scope="${sp_pairs_arr[j]:-}"
        break
      fi
    done
  fi

  if [[ -z "$mode" ]]; then
    if [[ -z "$batch_script" ]]; then
      echo >&2
      echo "Error in f_test_run_case() - unknown batch task '$batch_task'." >&2
      echo "-> Run make reinit to regenerate test-case targets." >&2
      echo >&2
      return 1
    fi

    f_test_discover_batch_cases "$batch_script" || return 1
    mode="$test_case_mode"
    batch_dir="$test_case_batch_dir"

    if ! f_str_contains_word "$case_stem" "$test_case_stems"; then
      echo >&2
      echo "Error in f_test_run_case() - unknown case '$case_stem' for batch '$batch_task'." >&2
      echo >&2
      return 1
    fi
  fi

  local archive_dir="$batch_dir"

  if f_test_results_enabled; then
    if [[ -z "${ASC_TEST_SCOPE:-}" && -n "$discovered_scope" ]]; then
      ASC_TEST_SCOPE="$discovered_scope"
      export ASC_TEST_SCOPE
    fi

    if [[ -z "${ASC_TEST_SCOPE:-}" ]]; then
      f_test_scope_ensure_from_caller || return $?
    fi
  fi

  # Instance extension may validate/resolve SUT and propagate suite env.
  # Fail closed for unresolved remote cases before archive initialization.
  # Callers without u_test_case_resolve_sut may still establish identity by
  # exporting ASC_TEST_SUT to the non-local $p_env before this runs.
  if [[ "$(type -t u_test_case_resolve_sut)" == function ]]; then
    u_test_case_resolve_sut "$batch_task" "$p_env" || return $?
  elif f_test_results_enabled; then
    if [[ "$p_env" != 'local' ]]; then
      if ! [[ -v ASC_TEST_SUT ]] || [[ -z "$ASC_TEST_SUT" ]]; then
        echo >&2
        echo "Error in f_test_run_case() - remote env '${p_env}' requires ASC_TEST_SUT or u_test_case_resolve_sut before archive init." >&2
        echo >&2
        return 1
      fi
    elif ! [[ -v ASC_TEST_SUT ]]; then
      ASC_TEST_SUT='local'
      export ASC_TEST_SUT
    fi
  fi

  # Remote filter must not archive under a mismatched/local SUT.
  if f_test_results_enabled && [[ "$p_env" != 'local' ]]; then
    if ! [[ -v ASC_TEST_SUT ]] || [[ -z "$ASC_TEST_SUT" ]] || [[ "$ASC_TEST_SUT" != "$p_env" ]]; then
      echo >&2
      echo "Error in f_test_run_case() - ASC_TEST_SUT='${ASC_TEST_SUT-}' mismatches remote env '${p_env}'." >&2
      echo >&2
      return 1
    fi
  fi

  f_test_case_runner_path "$batch_dir" 'runner'

  # A custom runner executes in a separate shell and owns its archive. Opening
  # the same batch here would hold its lock while that shell tries to acquire it.
  if [[ ( "$mode" == 'manifest' || "$mode" == 'env_subdir' ) && -f "$runner" ]]; then
    bash "$runner" "$p_env" "$case_stem"
    return $?
  fi

  # env_subdir canonical archive dir includes $p_env (batch ≡ individual).
  if [[ "$mode" == 'env_subdir' ]]; then
    archive_dir="${batch_dir}/${p_env}"
  fi

  if f_test_results_enabled; then
    f_test_results_batch_begin "$archive_dir" 1 || return $?
  fi

  case "$mode" in
    manifest)
      echo >&2
      echo "Error in f_test_run_case() - manifest batch requires case runner: ${runner}" >&2
      echo >&2
      return 1
      ;;
    env_subdir)
      test_file="${batch_dir}/${p_env}/${case_stem}.test.sh"
      f_test_file_exec "$test_file"
      exit_code=$?
      if f_test_results_enabled && [[ "${test_results_active:-0}" -eq 1 ]]; then
        f_test_results_batch_end "$exit_code" || return $?
      fi
      return "$exit_code"
      ;;
    flat)
      test_file="${batch_dir}/${case_stem}.test.sh"
      f_test_file_exec "$test_file"
      exit_code=$?
      if f_test_results_enabled && [[ "${test_results_active:-0}" -eq 1 ]]; then
        f_test_results_batch_end "$exit_code" || return $?
      fi
      return "$exit_code"
      ;;
    *)
      echo >&2
      echo "Error in f_test_run_case() - unknown mode '$mode'." >&2
      echo >&2
      return 1
      ;;
  esac
}

##
# Run a test case by its make target name.
#
# @param $1 case make target (e.g. test-browser-impersonation)
# @param $2 [optional] env id
#
f_test_run_case_by_target() {
  local target="$1"
  local p_env="${2:-local}"
  local i=''

  if ! f_test_case_cache_load; then
    echo >&2
    echo "Error in f_test_run_case_by_target() - missing ${ASC_TEST_CASE_CACHE}." >&2
    echo "-> Run make reinit to regenerate test-case targets." >&2
    echo >&2
    return 1
  fi

  for i in "${!test_case_registry_targets_arr[@]}"; do
    if [[ "${test_case_registry_targets_arr[i]}" == "$target" ]]; then
      f_test_run_case \
        "${test_case_registry_batch_tasks_arr[i]}" \
        "${test_case_registry_stems_arr[i]}" \
        "$p_env"
      return $?
    fi
  done

  echo >&2
  echo "Error in f_test_run_case_by_target() - unknown test-case target '$target'." >&2
  echo "-> Run make reinit to regenerate ${ASC_TEST_CASE_CACHE}" >&2
  echo >&2
  return 1
}

##
# Executes a series of tests dynamically loaded from given dir.
#
# @requires that the folder contains files using the double extension pattern :
# *.test.sh
#
# @param 1 String : path to folder containing test cases.
#
# @example
#   f_test_batch_exec asc/extensions/mysql/test/mysql
#
f_test_batch_exec() {
  local p_dir="$1"
  local batch_exit=0

  if [[ ! -d "$p_dir" ]]; then
    echo >&2
    echo "Error in f_test_batch_exec() - $BASH_SOURCE line $LINENO: the '$p_dir' folder is missing or inaccessible." >&2
    echo "-> Aborting." >&2
    echo >&2
    exit 1
  fi

  if f_test_results_enabled; then
    f_test_scope_ensure_from_caller || return $?
    # Unset defaults to local in batch_begin; explicit empty must fail validation.
    if ! [[ -v ASC_TEST_SUT ]]; then
      ASC_TEST_SUT='local'
      export ASC_TEST_SUT
    fi
  fi

  f_test_results_batch_begin "$p_dir" 0 || return $?

  f_fs_file_list "$p_dir" '*.test.sh'

  # Full batches clear live suite state. Invalidate every suite that will run
  # before the first execution so an interrupted / fail-fast stop cannot revive
  # frozen PASS for suites that never started.
  if f_test_results_enabled && [[ "${test_results_active:-0}" -eq 1 ]]; then
    for test_script in "${file_list_arr[@]}"; do
      f_test_results_suite_invalidate "${test_script%.test.sh}" || return $?
    done
  fi

  for test_script in "${file_list_arr[@]}"; do
    f_test_file_exec "$p_dir/$test_script" || batch_exit=$?

    if [[ "$batch_exit" -ne 0 ]]; then
      break
    fi
  done

  if [[ "${test_results_capture_failed:-0}" -eq 1 && "$batch_exit" -eq 0 ]]; then
    batch_exit=1
  fi

  f_test_results_batch_end "$batch_exit" || return $?

  return "$batch_exit"
}

##
# Tests if given program or alias is executable from current instance.
#
# @param $1 String : the program to test.
# @return Int : 0 if OK, or 1 if program was not found or not executable.
#
# @example
#   f_test_program_is_executable 'git'
#
f_test_program_is_executable() {
  local p_program="$1"
  local check=0

  if [[ "$(type -t $p_program)" == 'alias' ]]; then
    # TODO [fail] there seems to be no reliable way to test if an alias can run
    # successfully. Meanwhile, we assume that if an alias is found, it will be
    # executable.
    check=0
  elif ! [ -x "$(command -v $p_program)" ]; then
    check=1
  fi

  return $check
}

##
# Helper: true when word is in space-separated list.
#
f_str_contains_word() {
  local word="$1"
  local list="$2"
  case " $list " in
    *" $word "*) return 0 ;;
    *) return 1 ;;
  esac
}
