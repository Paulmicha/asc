#!/usr/bin/env bash

##
# Test result archive writer / reader (event-v1 hierarchy).
#
# Sourced from asc/test/test.opt-inc.sh. Not an action entry point.
#

##
# True when result archiving is enabled.
#
f_test_results_enabled() {
  [[ "${ASC_TEST_RESULTS:-1}" != '0' ]]
}

##
# Validate SUT qualifier. Echoes normalized value or returns nonzero.
#
# @param $1 candidate sut
#
f_test_results_validate_sut() {
  local sut="$1"

  [[ -n "$sut" ]] || return 1
  [[ "$sut" == 'local' ]] && {
    printf '%s' "$sut"
    return 0
  }
  [[ "$sut" =~ ^[a-zA-Z0-9_]+$ ]] || return 1
  [[ "$sut" == '.' || "$sut" == '..' ]] && return 1
  printf '%s' "$sut"
}

##
# Validate scope path components.
#
# @param $1 scope
#
f_test_results_validate_scope() {
  local scope="$1"
  local part

  [[ -n "$scope" ]] || return 1
  [[ "$scope" == /* || "$scope" == *..* ]] && return 1

  IFS='/' read -r -a _asc_scope_parts <<<"$scope"
  for part in "${_asc_scope_parts[@]}"; do
    [[ -n "$part" ]] || return 1
    [[ "$part" =~ ^[a-zA-Z0-9_][a-zA-Z0-9_-]*$ ]] || return 1
  done

  printf '%s' "$scope"
}

##
# Begin archiving context for a batch run.
#
# Requires ASC_TEST_SCOPE. ASC_TEST_SUT defaults to local.
#
# @param $1 batch directory
# @param $2 [optional] partial : 1 = keep other suites (default 0)
#
f_test_results_batch_begin() {
  local p_dir="$1"
  local partial="${2:-0}"
  local scope sut slug root lock_fd

  if ! f_test_results_enabled; then
    test_results_active=0
    return 0
  fi

  scope="$(f_test_results_validate_scope "${ASC_TEST_SCOPE:-}")" || {
    echo "Error in f_test_results_batch_begin(): missing or invalid ASC_TEST_SCOPE." >&2
    return 1
  }
  if [[ -v ASC_TEST_SUT ]]; then
    sut="$(f_test_results_validate_sut "$ASC_TEST_SUT")" || {
      echo "Error in f_test_results_batch_begin(): invalid ASC_TEST_SUT '${ASC_TEST_SUT}'." >&2
      return 1
    }
  else
    sut='local'
  fi

  p_dir="${p_dir#./}"
  p_dir="${p_dir%/}"
  slug="${p_dir##*/}-$(printf '%s' "$p_dir" | sha256sum | cut -d' ' -f1)"
  # Absolute root so default archive hooks still write when cwd changes for hook
  # lookup (fixture tests often run under a temporary directory).
  root="${PWD}/data/test/result/${sut}/${scope}/${slug}"

  mkdir -p "$root/state" "$root/attempts" "$root/suites" || return $?
  mkdir -p "${PWD}/data/test/report" || return $?

  test_results_sut="$sut"
  test_results_scope="$scope"
  test_results_slug="$slug"
  test_results_batch_dir="$p_dir"
  test_results_root="$root"
  test_results_active=1
  test_results_partial="$partial"
  test_results_capture_failed=0
  test_results_run_id="$(date +%s)-$$-${RANDOM}"
  test_results_full_output_path="${root}/output.txt"
  test_results_lock_path="${root}/lock"
  test_results_lock_fd=''

  exec {test_results_lock_fd}>"$test_results_lock_path" || return $?
  if ! flock -n "$test_results_lock_fd"; then
    echo "Error in f_test_results_batch_begin(): batch archive is locked: ${root}" >&2
    exec {test_results_lock_fd}>&-
    test_results_active=0
    return 1
  fi

  if [[ "$partial" -eq 1 ]]; then
    {
      echo
      echo "# --- partial run $(date -Iseconds) ---"
    } >> "$test_results_full_output_path" || return $?
  else
    : > "$test_results_full_output_path" || return $?
    rm -rf "${root}/attempts" "${root}/state" "${root}/suites"
    mkdir -p "$root/state" "$root/attempts" "$root/suites" || return $?
  fi

  {
    echo "protocol: event-v1"
    echo "sut: ${sut}"
    echo "scope: ${scope}"
    echo "batch: ${slug}"
    echo "batch_dir: ${p_dir}"
    echo "partial: ${partial}"
    echo "updated: $(date -Iseconds)"
  } > "${root}/batch.yml" || return $?

  return 0
}

##
# Atomically write a suite state file.
#
# @param $1 suite
# @param $2 status IN_PROGRESS|COMPLETE|INCOMPLETE
# @param $3 generation / run id
# @param $4 [optional] reason
#
f_test_results_suite_state_write() {
  local suite="$1"
  local status="$2"
  local generation="$3"
  local reason="${4:-}"
  local state_dir state_file temp_file

  state_dir="${test_results_root}/state"
  mkdir -p "$state_dir" || return $?
  state_file="${state_dir}/${suite}"
  temp_file="$(mktemp "${state_dir}/.state.${suite}.XXXXXXXX")" || return 1

  {
    echo "protocol: event-v1"
    echo "suite: ${suite}"
    echo "status: ${status}"
    echo "generation: ${generation}"
    echo "updated: $(date -Iseconds)"
    if [[ -n "$reason" ]]; then
      echo "reason: ${reason}"
    fi
  } > "$temp_file" || {
    rm -f "$temp_file"
    return 1
  }

  mv -fT "$temp_file" "$state_file" || {
    rm -f "$temp_file"
    return 1
  }
}

##
# Read one field from a suite state file into a variable.
#
# @param $1 state file
# @param $2 field name
# @param $3 output var
#
f_test_results_state_field() {
  local file="$1"
  local field="$2"
  local out_var="$3"
  local line value=''

  [[ -f "$file" ]] || {
    printf -v "$out_var" ''
    return 1
  }

  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" == "${field}:"* ]]; then
      value="${line#*: }"
      value="${value# }"
      break
    fi
  done <"$file"

  printf -v "$out_var" '%s' "$value"
}

##
# Mark a suite attempt in progress before execution.
#
# @param $1 suite stem
#
f_test_results_suite_invalidate() {
  local suite="$1"

  [[ "${test_results_active:-0}" -eq 1 ]] || return 0
  f_test_results_suite_state_write "$suite" 'IN_PROGRESS' "${test_results_run_id}" || return $?
  rm -rf "${test_results_root}/attempts/${test_results_run_id}/${suite}"
  mkdir -p "${test_results_root}/attempts/${test_results_run_id}/${suite}" || return $?
}

##
# Derive case outcome from assertion leaves + case.yml fields already gathered.
#
# Sets: case_outcome case_complete case_reason
#
f_test_results_derive_case_outcome() {
  local failed="$1"
  local skipped="$2"
  local passed="$3"
  local complete="$4"
  local lifecycle_failed="$5"

  case_complete="$complete"
  case_reason=''

  if [[ "$lifecycle_failed" -eq 1 || "$failed" -gt 0 ]]; then
    case_outcome='FAIL'
    return 0
  fi

  if [[ "$complete" -ne 1 ]]; then
    case_outcome='UNKNOWN'
    case_reason='incomplete'
    return 0
  fi

  if [[ $((failed + skipped + passed)) -eq 0 ]]; then
    case_outcome='UNKNOWN'
    case_reason='zero_assertions'
    return 0
  fi

  if [[ "$failed" -eq 0 && "$passed" -eq 0 && "$skipped" -gt 0 ]]; then
    case_outcome='SKIP'
    return 0
  fi

  if [[ "$failed" -eq 0 && "$passed" -gt 0 && "$skipped" -gt 0 ]]; then
    case_outcome='UNKNOWN'
    case_reason='partial_skip'
    return 0
  fi

  if [[ "$failed" -eq 0 && "$skipped" -eq 0 && "$passed" -gt 0 ]]; then
    case_outcome='PASS'
    return 0
  fi

  case_outcome='UNKNOWN'
  case_reason='undetermined'
}

##
# Write one assertion leaf under the current suite attempt.
#
f_test_results_write_assertion_leaf() {
  local suite="$1"
  local case_name="$2"
  local seq="$3"
  local phase="$4"
  local outcome="$5"
  local message="${6:-}"
  local case_dir leaf

  case_dir="${test_results_root}/attempts/${test_results_run_id}/${suite}/${case_name}"
  mkdir -p "$case_dir" || return $?
  leaf="$(printf '%s/assertion-%06d.yml' "$case_dir" "$seq")"

  {
    echo "protocol: event-v1"
    echo "run_id: ${test_results_run_id}"
    echo "suite: ${suite}"
    echo "case: ${case_name}"
    echo "seq: ${seq}"
    echo "phase: ${phase}"
    echo "outcome: ${outcome}"
    if [[ -n "$message" ]]; then
      echo "message: ${message}"
    fi
  } > "$leaf" || return $?
}

##
# Write case.yml for a captured case.
#
# @param $1 suite
# @param $2 case
# @param $3 outcome
# @param $4 complete 0|1
# @param $5 reason
# @param $6 assertion_count
# @param $7 capture_ok 0|1
# @param $8 [optional] lifecycle_failed 0|1
#
f_test_results_write_case_yml() {
  local suite="$1"
  local case_name="$2"
  local outcome="$3"
  local complete="$4"
  local reason="$5"
  local assertion_count="$6"
  local capture_ok="$7"
  local lifecycle_failed="${8:-0}"
  local case_dir

  case_dir="${test_results_root}/attempts/${test_results_run_id}/${suite}/${case_name}"
  mkdir -p "$case_dir" || return $?

  {
    echo "protocol: event-v1"
    echo "run_id: ${test_results_run_id}"
    echo "suite: ${suite}"
    echo "case: ${case_name}"
    echo "outcome: ${outcome}"
    echo "complete: ${complete}"
    if [[ -n "$reason" ]]; then
      echo "reason: ${reason}"
    fi
    echo "assertion_count: ${assertion_count}"
    echo "capture_ok: ${capture_ok}"
    echo "lifecycle_failed: ${lifecycle_failed}"
  } > "${case_dir}/case.yml" || return $?
}

##
# Record a synthetic complete case (fixture helper).
#
# Multiple puts for the same suite in one batch share one generation. Suite
# publication happens in f_test_results_batch_end.
#
# @param $1 suite
# @param $2 case
# @param $3 PASS|FAIL|SKIP|UNKNOWN
#
f_test_results_tree_put() {
  local suite="$1"
  local case_name="$2"
  local status="$3"

  [[ "${test_results_active:-0}" -eq 1 ]] || return 0

  if [[ ! -d "${test_results_root}/attempts/${test_results_run_id}/${suite}" ]]; then
    f_test_results_suite_invalidate "$suite" || return $?
  else
    f_test_results_suite_state_write "$suite" 'IN_PROGRESS' "${test_results_run_id}" || return $?
  fi

  case "$status" in
    PASS)
      f_test_results_write_assertion_leaf "$suite" "$case_name" 1 test PASS || return $?
      f_test_results_write_case_yml "$suite" "$case_name" PASS 1 '' 1 1 || return $?
      ;;
    FAIL)
      f_test_results_write_assertion_leaf "$suite" "$case_name" 1 test FAIL || return $?
      f_test_results_write_case_yml "$suite" "$case_name" FAIL 1 '' 1 1 || return $?
      ;;
    SKIP)
      f_test_results_write_assertion_leaf "$suite" "$case_name" 1 test SKIP || return $?
      f_test_results_write_case_yml "$suite" "$case_name" SKIP 1 '' 1 1 || return $?
      ;;
    UNKNOWN)
      f_test_results_write_case_yml "$suite" "$case_name" UNKNOWN 0 incomplete 0 1 || return $?
      ;;
    *)
      echo "Error in f_test_results_tree_put(): invalid status '$status'." >&2
      return 1
      ;;
  esac
}

##
# Default archive handler for one ASC_TEST_EVENT_* dispatch.
#
f_test_results_archive_event() {
  local type="${ASC_TEST_EVENT_TYPE:-}"
  local suite="${ASC_TEST_EVENT_SUITE:-}"
  local case_name="${ASC_TEST_EVENT_CASE:-}"
  local phase="${ASC_TEST_EVENT_PHASE:-}"
  local outcome="${ASC_TEST_EVENT_OUTCOME:-}"
  local seq="${ASC_TEST_EVENT_SEQ:-0}"
  local message="${ASC_TEST_EVENT_MESSAGE:-}"

  [[ "${test_results_active:-0}" -eq 1 ]] || return 0
  [[ -n "$suite" ]] || return 0

  case "$type" in
    assertion)
      f_test_results_write_assertion_leaf \
        "$suite" "$case_name" "$seq" "${phase:-test}" "$outcome" "$message" || {
        test_results_capture_failed=1
        return 1
      }
      ;;
    case_end|case_begin|phase_begin|phase_end|suite_begin|suite_end)
      :
      ;;
    *)
      :
      ;;
  esac
}

##
# Dispatch a result event (throw-like hooks, but returns).
#
f_test_result_event() {
  local saved_handler="${ASC_TEST_EVENT_HANDLER:-}"
  local saved_variants="${ASC_TEST_EVENT_VARIANTS:-}"
  local rc=0
  local hook_cwd="$PWD"

  ASC_TEST_EVENT_HANDLER="${ASC_TEST_EVENT_HANDLER:-archive}"
  ASC_TEST_EVENT_VARIANTS="${ASC_TEST_EVENT_VARIANTS:-ASC_TEST_EVENT_HANDLER}"

  export ASC_TEST_EVENT_TYPE ASC_TEST_EVENT_SUITE ASC_TEST_EVENT_CASE
  export ASC_TEST_EVENT_PHASE ASC_TEST_EVENT_OUTCOME ASC_TEST_EVENT_SEQ
  export ASC_TEST_EVENT_MESSAGE ASC_TEST_EVENT_RUN_ID ASC_TEST_EVENT_PROTOCOL
  export ASC_TEST_EVENT_HANDLER ASC_TEST_EVENT_VARIANTS

  ASC_TEST_EVENT_PROTOCOL="${ASC_TEST_EVENT_PROTOCOL:-event-v1}"
  ASC_TEST_EVENT_RUN_ID="${ASC_TEST_EVENT_RUN_ID:-${test_results_run_id:-}}"

  # Hook path lookup is cwd-relative; resolve from the project docroot.
  cd "${PROJECT_DOCROOT:-$hook_cwd}" || return 1
  hook -s 'test' -p 'pre' -a 'result' -v "$ASC_TEST_EVENT_VARIANTS" || rc=$?
  hook -s 'test' -a 'result' -v "$ASC_TEST_EVENT_VARIANTS" || rc=$?
  hook -s 'test' -p 'post' -a 'result' -v "$ASC_TEST_EVENT_VARIANTS" || rc=$?
  cd "$hook_cwd" || return 1

  if [[ -n "$saved_handler" ]]; then
    ASC_TEST_EVENT_HANDLER="$saved_handler"
  else
    unset ASC_TEST_EVENT_HANDLER
  fi
  if [[ -n "$saved_variants" ]]; then
    ASC_TEST_EVENT_VARIANTS="$saved_variants"
  else
    unset ASC_TEST_EVENT_VARIANTS
  fi

  return "$rc"
}

##
# Consume a capture event stream file into archive leaves + case.yml.
#
# Validates consecutive sequence numbers, process identity, suite_begin/suite_end,
# and phase ordering. Incomplete or invalid streams fail closed (no trusted PASS).
#
# @param $1 suite stem
# @param $2 event file
#
f_test_results_consume_event_file() {
  local suite="$1"
  local event_file="$2"
  local line version seq type phase case_name outcome pid message rest
  local current='' begin=0 end=0
  local failed=0 skipped=0 passed=0
  local lifecycle_failed=0 complete=1 capture_ok=1
  local setup_done=0 test_done=0 teardown_done=0
  local case_outcome case_complete case_reason
  local expected_seq=0 stream_pid='' suite_begin_seen=0 suite_end_seen=0
  local suite_setup_done=0 suite_teardown_done=0 suite_lifecycle_failed=0
  local last_case_phase='' stream_invalid=0

  [[ -f "$event_file" ]] || {
    test_results_capture_failed=1
    return 1
  }

  mark_stream_invalid() {
    stream_invalid=1
    test_results_capture_failed=1
    complete=0
    capture_ok=0
  }

  flush_case() {
    [[ -n "$current" ]] || return 0

    if [[ "$begin" -ne 1 || "$end" -ne 1 || "$setup_done" -ne 1 || "$test_done" -ne 1 || "$teardown_done" -ne 1 ]]; then
      complete=0
    fi
    if [[ "${test_results_capture_failed:-0}" -eq 1 || "$stream_invalid" -eq 1 ]]; then
      capture_ok=0
      complete=0
    fi

    f_test_results_derive_case_outcome \
      "$failed" "$skipped" "$passed" "$complete" "$lifecycle_failed"
    f_test_results_write_case_yml \
      "$suite" "$current" "$case_outcome" "$case_complete" "$case_reason" \
      "$((failed + skipped + passed))" "$capture_ok" "$lifecycle_failed" || return $?

    current=''
    begin=0
    end=0
    failed=0
    skipped=0
    passed=0
    lifecycle_failed=0
    complete=1
    capture_ok=1
    setup_done=0
    test_done=0
    teardown_done=0
    last_case_phase=''
  }

  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" ]] && continue
    # v1 seq type phase case outcome pid [message...]
    version="${line%% *}"
    rest="${line#* }"
    [[ "$version" == 'v1' ]] || {
      mark_stream_invalid
      continue
    }

    seq="${rest%% *}"
    rest="${rest#* }"
    type="${rest%% *}"
    rest="${rest#* }"
    phase="${rest%% *}"
    rest="${rest#* }"
    case_name="${rest%% *}"
    rest="${rest#* }"
    outcome="${rest%% *}"
    rest="${rest#* }"
    pid="${rest%% *}"
    message="${rest#* }"
    [[ "$message" == "$pid" ]] && message=''

    if [[ ! "$seq" =~ ^[1-9][0-9]*$ ]] || [[ "$seq" -ne $((expected_seq + 1)) ]]; then
      mark_stream_invalid
    else
      expected_seq="$seq"
    fi

    if [[ -z "$stream_pid" ]]; then
      stream_pid="$pid"
    elif [[ "$pid" != "$stream_pid" ]]; then
      mark_stream_invalid
    fi

    ASC_TEST_EVENT_TYPE="$type"
    ASC_TEST_EVENT_SUITE="$suite"
    ASC_TEST_EVENT_CASE="$case_name"
    ASC_TEST_EVENT_PHASE="$phase"
    ASC_TEST_EVENT_OUTCOME="$outcome"
    ASC_TEST_EVENT_SEQ="$seq"
    ASC_TEST_EVENT_MESSAGE="$message"
    f_test_result_event || test_results_capture_failed=1

    case "$type" in
      suite_begin)
        if [[ "$suite_begin_seen" -eq 1 || "$suite_end_seen" -eq 1 || -n "$current" ]]; then
          mark_stream_invalid
        fi
        suite_begin_seen=1
        ;;
      suite_end)
        if [[ "$suite_begin_seen" -ne 1 || "$suite_end_seen" -eq 1 || -n "$current" ]]; then
          mark_stream_invalid
        fi
        suite_end_seen=1
        ;;
      case_begin)
        if [[ "$suite_begin_seen" -ne 1 || "$suite_end_seen" -eq 1 || "$suite_teardown_done" -eq 1 ]]; then
          mark_stream_invalid
        fi
        flush_case || return $?
        current="$case_name"
        begin=1
        last_case_phase=''
        ;;
      phase_begin)
        if [[ "$phase" == 'suite_setup' || "$phase" == 'suite_teardown' ]]; then
          if [[ "$suite_begin_seen" -ne 1 || -n "$current" ]]; then
            mark_stream_invalid
          fi
        elif [[ -n "$current" && ( "$case_name" == "$current" || "$case_name" == '-' ) ]]; then
          :
        fi
        ;;
      phase_end)
        if [[ "$phase" == 'suite_setup' || "$phase" == 'suite_teardown' ]]; then
          if [[ "$suite_begin_seen" -ne 1 || -n "$current" ]]; then
            mark_stream_invalid
          fi
          if [[ "$phase" == 'suite_setup' ]]; then
            suite_setup_done=1
          else
            suite_teardown_done=1
          fi
          if [[ "$outcome" != '0' && -n "$outcome" && "$outcome" != '-' ]]; then
            suite_lifecycle_failed=1
            mark_stream_invalid
          fi
          continue
        fi

        [[ -n "$current" && "$current" == "$case_name" ]] || continue

        case "$phase" in
          setup)
            [[ -z "$last_case_phase" ]] || mark_stream_invalid
            setup_done=1
            last_case_phase='setup'
            ;;
          test)
            [[ "$last_case_phase" == 'setup' ]] || mark_stream_invalid
            test_done=1
            last_case_phase='test'
            ;;
          teardown)
            [[ "$last_case_phase" == 'test' ]] || mark_stream_invalid
            teardown_done=1
            last_case_phase='teardown'
            ;;
        esac
        if [[ "$outcome" != '0' && -n "$outcome" && "$outcome" != '-' ]]; then
          lifecycle_failed=1
        fi
        ;;
      assertion)
        if [[ "$case_name" == '-' || -z "$case_name" ]]; then
          if [[ "$outcome" == 'FAIL' ]]; then
            suite_lifecycle_failed=1
            mark_stream_invalid
          fi
          continue
        fi
        [[ -n "$current" && "$current" == "$case_name" ]] || continue
        case "$outcome" in
          FAIL) failed=$((failed + 1)) ;;
          SKIP) skipped=$((skipped + 1)) ;;
          PASS) passed=$((passed + 1)) ;;
        esac
        ;;
      case_end)
        if [[ -n "$current" && "$current" == "$case_name" ]]; then
          end=1
        else
          complete=0
          mark_stream_invalid
        fi
        flush_case || return $?
        ;;
      capture_fail)
        mark_stream_invalid
        ;;
    esac
  done <"$event_file"

  flush_case || return $?

  if [[ "$suite_begin_seen" -ne 1 || "$suite_end_seen" -ne 1 \
    || "$suite_setup_done" -ne 1 || "$suite_teardown_done" -ne 1 \
    || "$suite_lifecycle_failed" -eq 1 || "$stream_invalid" -eq 1 ]]; then
    test_results_capture_failed=1
  fi

  # Incomplete / invalid streams must fail the capturing command, not only
  # mark archive state. Callers treat a zero return as trusted success.
  [[ "${test_results_capture_failed:-0}" -eq 0 ]] || return 1
}

##
# Publish suite generation after capture (or mark incomplete).
#
# @param $1 suite
# @param $2 [optional] force_incomplete 1
#
f_test_results_suite_publish() {
  local suite="$1"
  local force_incomplete="${2:-0}"
  local gen="${test_results_run_id}"
  local attempt_dir status='COMPLETE'
  local case_yml_count=0

  attempt_dir="${test_results_root}/attempts/${gen}/${suite}"

  if [[ -d "$attempt_dir" ]]; then
    case_yml_count="$(find "$attempt_dir" -mindepth 2 -maxdepth 2 -name 'case.yml' | wc -l)"
  fi

  if [[ "$force_incomplete" -eq 1 || "${test_results_capture_failed:-0}" -eq 1 ]]; then
    status='INCOMPLETE'
  elif [[ ! -d "$attempt_dir" || "$case_yml_count" -eq 0 ]]; then
    status='INCOMPLETE'
  fi

  f_test_results_suite_state_write "$suite" "$status" "$gen" || return $?
}

##
# Derive a case outcome from assertion leaves + case.yml lifecycle fields.
#
# Sets: case_outcome case_complete case_reason
#
# @param $1 case directory containing case.yml and assertion-*.yml
#
f_test_results_derive_case_from_dir() {
  local case_dir="$1"
  local case_file="${case_dir}/case.yml"
  local line leaf outcome='' complete='0' capture_ok='1' lifecycle_failed=0
  local failed=0 skipped=0 passed=0 leaf_count=0 assertion_count=''
  local leaf_protocol='' leaf_phase='' leaf_seq='' leaf_run_id=''

  case_outcome='UNKNOWN'
  case_complete=0
  case_reason='missing_case'

  [[ -f "$case_file" ]] || return 1

  if ! grep -qx 'protocol: event-v1' "$case_file"; then
    case_reason='invalid_protocol'
    return 0
  fi

  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ "$line" == complete:* ]] && complete="${line#*: }"
    [[ "$line" == capture_ok:* ]] && capture_ok="${line#*: }"
    [[ "$line" == lifecycle_failed:* ]] && lifecycle_failed="${line#*: }"
    [[ "$line" == assertion_count:* ]] && assertion_count="${line#*: }"
    [[ "$line" == reason:* ]] && case_reason="${line#*: }"
  done <"$case_file"

  for leaf in "$case_dir"/assertion-*.yml; do
    [[ -f "$leaf" ]] || continue
    outcome=''
    leaf_protocol=''
    leaf_phase=''
    leaf_seq=''
    leaf_run_id=''
    while IFS= read -r line || [[ -n "$line" ]]; do
      [[ "$line" == protocol:* ]] && leaf_protocol="${line#*: }"
      [[ "$line" == run_id:* ]] && leaf_run_id="${line#*: }"
      [[ "$line" == phase:* ]] && leaf_phase="${line#*: }"
      [[ "$line" == seq:* ]] && leaf_seq="${line#*: }"
      [[ "$line" == outcome:* ]] && outcome="${line#*: }"
    done <"$leaf"
    if [[ "$leaf_protocol" != 'event-v1' \
      || -z "$leaf_run_id" \
      || -z "$leaf_phase" \
      || ! "$leaf_seq" =~ ^[1-9][0-9]*$ ]]; then
      case_outcome='UNKNOWN'
      case_complete=0
      case_reason='invalid_assertion'
      return 0
    fi
    case "$outcome" in
      FAIL) failed=$((failed + 1)) ;;
      SKIP) skipped=$((skipped + 1)) ;;
      PASS) passed=$((passed + 1)) ;;
      *)
        case_outcome='UNKNOWN'
        case_complete=0
        case_reason='invalid_assertion'
        return 0
        ;;
    esac
    leaf_count=$((leaf_count + 1))
  done

  if [[ "$capture_ok" == '0' || "$capture_ok" == 'false' ]]; then
    complete=0
  fi
  if [[ "$complete" == '1' || "$complete" == 'true' ]]; then
    complete=1
  else
    complete=0
  fi
  if [[ "$lifecycle_failed" == '1' || "$lifecycle_failed" == 'true' ]]; then
    lifecycle_failed=1
  else
    lifecycle_failed=0
  fi

  if [[ ! "$assertion_count" =~ ^[0-9]+$ || "$leaf_count" -ne "$assertion_count" ]]; then
    complete=0
    case_reason='assertion_count_mismatch'
  fi

  f_test_results_derive_case_outcome \
    "$failed" "$skipped" "$passed" "$complete" "$lifecycle_failed"
}

##
# Read case outcome from a published generation under a batch root.
#
# @param $1 batch root (result or frozen)
# @param $2 suite
# @param $3 case
#
f_test_results_case_status_from_root() {
  local root="$1"
  local suite="$2"
  local case_name="$3"
  local state_file status generation case_dir
  local case_outcome case_complete case_reason

  state_file="${root}/state/${suite}"
  if [[ ! -f "$state_file" ]]; then
    echo 'MISSING'
    return 0
  fi

  f_test_results_state_field "$state_file" 'status' 'status'
  f_test_results_state_field "$state_file" 'generation' 'generation'

  case "$status" in
    IN_PROGRESS)
      echo 'UNKNOWN'
      return 0
      ;;
    INCOMPLETE)
      case_dir="${root}/attempts/${generation}/${suite}/${case_name}"
      if [[ -d "$case_dir" ]] && f_test_results_derive_case_from_dir "$case_dir"; then
        if [[ "$case_outcome" == 'FAIL' ]]; then
          echo 'FAIL'
          return 0
        fi
      fi
      echo 'UNKNOWN'
      return 0
      ;;
    COMPLETE)
      case_dir="${root}/attempts/${generation}/${suite}/${case_name}"
      if [[ ! -f "${case_dir}/case.yml" ]]; then
        echo 'MISSING'
        return 0
      fi
      f_test_results_derive_case_from_dir "$case_dir" || {
        echo 'UNKNOWN'
        return 0
      }
      if [[ "$case_complete" -ne 1 && "$case_outcome" != 'FAIL' ]]; then
        echo 'UNKNOWN'
        return 0
      fi
      echo "${case_outcome:-UNKNOWN}"
      return 0
      ;;
    *)
      echo 'UNKNOWN'
      return 0
      ;;
  esac
}

##
# Read archived case status for finish: / assertions.
#
# @param $1 batch root under data/test/result/... OR legacy slug (rejected for PASS)
# @param $2 suite stem
# @param $3 case name
#
f_test_results_case_status() {
  local root_or_slug="$1"
  local suite="$2"
  local case_name="$3"
  local root frozen status

  if [[ "$root_or_slug" == /* || "$root_or_slug" == data/test/result/* || "$root_or_slug" == */data/test/result/* ]]; then
    root="$root_or_slug"
  elif [[ -n "${test_results_root:-}" && "$root_or_slug" == "${test_results_slug:-}" ]]; then
    root="$test_results_root"
  elif [[ -d "${PWD}/data/test/result/${test_results_sut:-local}/${test_results_scope:-}/${root_or_slug}" ]]; then
    root="${PWD}/data/test/result/${test_results_sut}/${test_results_scope}/${root_or_slug}"
  else
    # Legacy flat slug or unknown: never trusted PASS.
    echo 'UNKNOWN'
    return 0
  fi

  status="$(f_test_results_case_status_from_root "$root" "$suite" "$case_name")"
  if [[ "$status" != 'MISSING' ]]; then
    echo "$status"
    return 0
  fi

  # A completed live suite replaces the entire case set. Missing cases stay
  # absent — do not revive them from frozen. Frozen applies only when there is
  # no live suite evidence for this batch/attempt boundary.
  if [[ -f "${root}/state/${suite}" ]]; then
    local live_status=''
    f_test_results_state_field "${root}/state/${suite}" 'status' 'live_status'
    if [[ "$live_status" == 'COMPLETE' ]]; then
      echo 'MISSING'
      return 0
    fi
    if [[ "$live_status" == 'IN_PROGRESS' || "$live_status" == 'INCOMPLETE' ]]; then
      echo 'UNKNOWN'
      return 0
    fi
  fi

  frozen="${root/data\/test\/result/data\/test\/frozen}"
  if [[ "$frozen" != "$root" && -d "$frozen" ]]; then
    f_test_results_case_status_from_root "$frozen" "$suite" "$case_name"
    return 0
  fi

  echo 'MISSING'
}

##
# Regenerate batch summary.yml from suite states + assertion leaves.
#
f_test_results_regenerate_summary() {
  local root="${1:-$test_results_root}"
  local batch_exit="${2:-0}"
  local state_file suite generation status case_dir case_name outcome line
  local temp_file
  local case_outcome case_complete case_reason
  local -a lines_arr=()

  [[ -d "$root/state" ]] || return 0

  for state_file in "$root"/state/*; do
    [[ -f "$state_file" ]] || continue
    suite="${state_file##*/}"
    [[ "$suite" == .* ]] && continue
    f_test_results_state_field "$state_file" 'status' 'status'
    f_test_results_state_field "$state_file" 'generation' 'generation'

    if [[ "$status" != 'COMPLETE' && "$status" != 'INCOMPLETE' ]]; then
      continue
    fi

    for case_dir in "${root}/attempts/${generation}/${suite}"/*; do
      [[ -d "$case_dir" ]] || continue
      case_name="${case_dir##*/}"
      [[ -f "${case_dir}/case.yml" ]] || continue
      outcome='UNKNOWN'
      if f_test_results_derive_case_from_dir "$case_dir"; then
        outcome="$case_outcome"
        if [[ "$case_complete" -ne 1 && "$outcome" != 'FAIL' ]]; then
          outcome='UNKNOWN'
        fi
      fi
      if [[ "$status" == 'INCOMPLETE' && "$outcome" != 'FAIL' ]]; then
        outcome='UNKNOWN'
      fi
      lines_arr+=("${suite}/${case_name} ${outcome}")
    done
  done

  temp_file="$(mktemp "${root}/.summary.XXXXXXXX")" || return 1
  {
    echo "protocol: event-v1"
    echo "evidence: event-v1"
    echo "sut: ${test_results_sut:-}"
    echo "scope: ${test_results_scope:-}"
    echo "batch: ${test_results_slug:-${root##*/}}"
    echo "updated: $(date -Iseconds)"
    echo "exit: ${batch_exit}"
    local current_suite='' key case_stem
    while IFS= read -r line; do
      [[ -z "$line" ]] && continue
      key="${line%% *}"
      outcome="${line#* }"
      suite="${key%%/*}"
      case_stem="${key#*/}"
      if [[ "$suite" != "$current_suite" ]]; then
        echo "${suite}:"
        current_suite="$suite"
      fi
      echo "  ${case_stem}: ${outcome}"
    done < <(printf '%s\n' "${lines_arr[@]}" | sort)
  } > "$temp_file" || {
    rm -f "$temp_file"
    return 1
  }

  mv -fT "$temp_file" "${root}/summary.yml" || {
    rm -f "$temp_file"
    return 1
  }
}

##
# End batch archive context: publish open suites, regenerate summary, unlock.
#
# @param $1 batch exit code
#
f_test_results_batch_end() {
  local batch_exit="${1:-0}"
  local state_file suite status generation force

  if ! f_test_results_enabled || [[ "${test_results_active:-0}" -ne 1 ]]; then
    return 0
  fi

  for state_file in "${test_results_root}/state"/*; do
    [[ -f "$state_file" ]] || continue
    suite="${state_file##*/}"
    [[ "$suite" == .* ]] && continue
    f_test_results_state_field "$state_file" 'status' 'status'
    f_test_results_state_field "$state_file" 'generation' 'generation'
    if [[ "$status" == 'IN_PROGRESS' && "$generation" == "${test_results_run_id}" ]]; then
      force=0
      [[ "${test_results_capture_failed:-0}" -eq 1 || "$batch_exit" -ne 0 ]] && force=1
      # Incomplete only when capture failed or no cases were written; a failed
      # assertion still publishes COMPLETE evidence with FAIL outcomes.
      if [[ "${test_results_capture_failed:-0}" -eq 1 ]]; then
        force=1
      else
        force=0
      fi
      f_test_results_suite_publish "$suite" "$force" || return $?
    fi
  done

  f_test_results_regenerate_summary "$test_results_root" "$batch_exit" || return $?

  if [[ -n "${test_results_lock_fd:-}" ]]; then
    flock -u "$test_results_lock_fd" 2>/dev/null || true
    exec {test_results_lock_fd}>&-
    test_results_lock_fd=''
  fi

  test_results_active=0
  return 0
}

##
# Flush helpers retained for write-failure fixtures (case leaf path).
#
f_test_results_flush_case() {
  local suite="$1"
  local case_name="$2"
  local block="$3"
  local status="${4:-PASS}"
  local out_file

  [[ "${test_results_active:-0}" -eq 1 ]] || return 0

  f_test_results_suite_invalidate "$suite" || return $?
  out_file="${test_results_root}/attempts/${test_results_run_id}/${suite}/${case_name}.output.txt"
  mkdir -p "${out_file%/*}" || return $?
  printf '%s' "$block" > "$out_file" || return $?
  f_test_results_tree_put "$suite" "$case_name" "$status" || return $?
}

##
# Remove CSI color sequences from one line.
#
f_test_results_plain_line() {
  local line="$1"

  printf '%s' "$line" | sed -E $'s/\033\\[[0-9;]*[[:alpha:]]//g'
}

##
# Legacy stdout marker parser — maps incomplete captures to UNKNOWN cases.
#
f_test_results_parse_shunit_suite() {
  local suite="$1"
  local capture="$2"
  local case_name='' block='' line plain status='UNKNOWN'
  local case_success skipped assertions marker_pid='' marked=0

  if ! f_test_results_enabled || [[ "${test_results_active:-0}" -ne 1 ]]; then
    return 0
  fi

  f_test_results_suite_invalidate "$suite" || return $?

  while IFS= read -r line || [[ -n "$line" ]]; do
    plain="$(f_test_results_plain_line "$line")"

    if [[ "$plain" =~ ^__ASC_CASE_BEGIN__\ ([0-9]+)\ (test_[a-zA-Z0-9_]+)$ ]]; then
      if [[ "$marked" -eq 1 && "${BASH_REMATCH[1]}" != "$marker_pid" ]]; then
        block+="$line"$'\n'
        continue
      fi

      if [[ -n "$case_name" ]]; then
        f_test_results_write_case_yml "$suite" "$case_name" 'UNKNOWN' 0 incomplete 0 1 || return $?
      fi

      marker_pid="${BASH_REMATCH[1]}"
      case_name="${BASH_REMATCH[2]}"
      block="$line"$'\n'
      marked=1
    elif [[ "$marked" -eq 0 && "$plain" =~ ^test_[a-zA-Z0-9_]+$ ]]; then
      if [[ -n "$case_name" ]]; then
        f_test_results_write_case_yml "$suite" "$case_name" 'UNKNOWN' 0 incomplete 0 1 || return $?
      fi
      case_name="$plain"
      block="$line"$'\n'
    elif [[ -n "$case_name" ]]; then
      block+="$line"$'\n'
      if [[ "$marked" -eq 1 && "$plain" =~ ^__ASC_CASE_END__\ ([0-9]+)\ (test_[a-zA-Z0-9_]+)\ ([01])\ ([0-9]+)\ ([0-9]+)$ ]] && [[ "${BASH_REMATCH[1]}" == "$marker_pid" && "${BASH_REMATCH[2]}" == "$case_name" ]]; then
        case_success="${BASH_REMATCH[3]}"
        skipped="${BASH_REMATCH[4]}"
        assertions="${BASH_REMATCH[5]}"
        status='UNKNOWN'
        if [[ "$case_success" -ne 0 ]]; then
          status='FAIL'
          f_test_results_write_assertion_leaf "$suite" "$case_name" 1 test FAIL || return $?
        elif [[ "$assertions" -eq 0 ]]; then
          status='UNKNOWN'
        elif [[ "$skipped" -eq 0 ]]; then
          status='PASS'
          f_test_results_write_assertion_leaf "$suite" "$case_name" 1 test PASS || return $?
        elif [[ "$skipped" -eq "$assertions" ]]; then
          status='SKIP'
          f_test_results_write_assertion_leaf "$suite" "$case_name" 1 test SKIP || return $?
        fi
        local complete=1
        [[ "$status" == 'UNKNOWN' ]] && complete=0
        f_test_results_write_case_yml "$suite" "$case_name" "$status" "$complete" '' "$assertions" 1 || return $?
        case_name=''
        block=''
        marked=0
      fi
    fi
  done <"$capture"

  if [[ -n "$case_name" ]]; then
    f_test_results_write_case_yml "$suite" "$case_name" 'UNKNOWN' 0 incomplete 0 1 || return $?
  fi

  f_test_results_suite_publish "$suite" || return $?
}

##
# Write browser artifact tree summary (unchanged layout; out of cutover).
#
f_test_results_write_browser_tree() {
  local kind="$1"
  local p_env="$2"
  local dest summary

  summary="data/test/result/${kind}/${p_env}.txt"

  mkdir -p "data/test/result/${kind}"

  {
    echo "# kind: ${kind}"
    echo "# env: ${p_env}"
    echo "# updated: $(date -Iseconds)"
    echo

    if [[ -d "data/test/result/${kind}" ]]; then
      find "data/test/result/${kind}" -type f | sort | sed "s|^data/test/result/${kind}/||"
    fi

  } > "$summary"
}
