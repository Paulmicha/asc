#!/usr/bin/env bash

##
# ASC core test : isolated test result archive behavior (event-v1).
#
# @requires asc/vendor/shunit2
#

. asc/bootstrap.sh
. asc/test/test.opt-inc.sh

test_results_self_root="$PWD"
test_results_self_tmp=''

oneTimeSetUp() {
  test_results_self_tmp="$(mktemp -d)"
  export ASC_TEST_RESULTS=1
  export ASC_TEST_SCOPE='core/test'
  export ASC_TEST_SUT='local'
}

setUp() {
  cd "$test_results_self_tmp" || exit 1
  export ASC_TEST_SCOPE='core/test'
  export ASC_TEST_SUT='local'
}

tearDown() {
  if [[ "${test_results_active:-0}" -eq 1 ]]; then
    f_test_results_batch_end "${test_results_batch_exit:-1}" 2>/dev/null || true
  fi

  cd "$test_results_self_root" || exit 1
}

oneTimeTearDown() {
  cd "$test_results_self_root" || exit 1
  rm -rf "$test_results_self_tmp"
}

##
# Full and partial batches retain other suites; same basename stays distinct.
#
test_archive_partial_merge_and_distinct_batches() {
  local first second

  mkdir -p data/test/report/local
  printf 'saved report\n' > data/test/report/local/report.txt

  f_test_results_batch_begin 'asc/core/tests' 0
  first="$test_results_root"

  assertTrue 'batch output directory exists' "[ -f '$first/output.txt' ]"
  assertTrue 'hierarchical local scope root' "[[ '$first' == *data/test/result/local/core/test/* ]]"

  f_test_results_tree_put 'demo' 'test_first' 'PASS'
  f_test_results_tree_put 'other' 'test_keep' 'PASS'
  f_test_results_batch_end 0

  f_test_results_batch_begin 'asc/core/tests' 1
  f_test_results_tree_put 'demo' 'test_second' 'FAIL'
  f_test_results_batch_end 1

  assertNotEquals 'suite replacement drops absent case' 'PASS' \
    "$(f_test_results_case_status "$first" demo test_first)"
  assertEquals 'partial replaces demo suite' 'FAIL' \
    "$(f_test_results_case_status "$first" demo test_second)"
  assertEquals 'other suite preserved' 'PASS' \
    "$(f_test_results_case_status "$first" other test_keep)"

  f_test_results_batch_begin 'asc/extensions/foo/test/core' 0
  second="$test_results_root"
  f_test_results_tree_put 'demo' 'test_first' 'FAIL'
  f_test_results_batch_end 1

  assertNotEquals 'same basename has independent root' "$first" "$second"
  assertEquals 'first batch remains unchanged' 'PASS' \
    "$(f_test_results_case_status "$first" other test_keep)"
  assertEquals 'second batch has its own result' 'FAIL' \
    "$(f_test_results_case_status "$second" demo test_first)"
  assertEquals 'batch runs preserve reports' 'saved report' \
    "$(cat data/test/report/local/report.txt 2>/dev/null)"
}

##
# Legacy flat and wrong-qualifier frozen PASS cannot satisfy lookup.
#
test_archive_legacy_and_frozen_statuses_are_not_trusted() {
  local root

  f_test_results_batch_begin 'fixtures/legacy' 0
  root="$test_results_root"
  slug="$test_results_slug"
  f_test_results_tree_put demo test_seed PASS
  f_test_results_batch_end 0

  mkdir -p 'data/test/frozen'
  printf 'evidence: case-v1\ndemo:\n  test_old: PASS\n' > "data/test/frozen/${slug}.txt"
  mkdir -p "data/test/frozen/preprod/core/test/${slug}/state"
  printf 'protocol: event-v1\nsuite: demo\nstatus: COMPLETE\ngeneration: frozen1\n' \
    > "data/test/frozen/preprod/core/test/${slug}/state/demo"
  mkdir -p "data/test/frozen/preprod/core/test/${slug}/attempts/frozen1/demo/test_old"
  printf 'protocol: event-v1\noutcome: PASS\ncomplete: 1\nassertion_count: 1\ncapture_ok: 1\n' \
    > "data/test/frozen/preprod/core/test/${slug}/attempts/frozen1/demo/test_old/case.yml"

  f_test_results_batch_begin 'fixtures/legacy' 1
  f_test_results_tree_put demo test_new PASS
  f_test_results_batch_end 0

  assertNotEquals 'legacy PASS must not survive as trusted' 'PASS' \
    "$(f_test_results_case_status "$root" demo test_old)"
  assertEquals 'new result is trusted' 'PASS' \
    "$(f_test_results_case_status "$root" demo test_new)"
  assertEquals 'wrong qualifier frozen is not used for local root' 'MISSING' \
    "$(f_test_results_case_status "$root" demo test_old)"
  assertNotEquals 'flat frozen file is not trusted via slug' 'PASS' \
    "$(f_test_results_case_status "$slug" demo test_old)"
}

##
# Qualifier isolation and reserved/invalid SUT fail closed.
#
test_archive_sut_isolation_and_validation() {
  local local_root remote_a remote_b

  f_test_results_batch_begin fixtures 0
  local_root="$test_results_root"
  f_test_results_tree_put demo test_one PASS
  f_test_results_batch_end 0

  ASC_TEST_SUT=preprod
  f_test_results_batch_begin fixtures 0
  remote_a="$test_results_root"
  f_test_results_tree_put demo test_one FAIL
  f_test_results_batch_end 1

  ASC_TEST_SUT=staging
  f_test_results_batch_begin fixtures 0
  remote_b="$test_results_root"
  f_test_results_tree_put demo test_one SKIP
  f_test_results_batch_end 0

  assertNotEquals 'local vs preprod roots differ' "$local_root" "$remote_a"
  assertNotEquals 'preprod vs staging roots differ' "$remote_a" "$remote_b"
  assertEquals 'local PASS' 'PASS' "$(f_test_results_case_status "$local_root" demo test_one)"
  assertEquals 'preprod FAIL' 'FAIL' "$(f_test_results_case_status "$remote_a" demo test_one)"
  assertEquals 'staging SKIP' 'SKIP' "$(f_test_results_case_status "$remote_b" demo test_one)"

  ASC_TEST_SUT=local
  f_test_results_batch_begin fixtures 0 2>/dev/null || true
  ASC_TEST_SUT='a/b'
  f_test_results_batch_begin fixtures 0 2>/dev/null

  assertNotEquals 'slash sut rejected' 0 $?

  ASC_TEST_SUT='..'
  f_test_results_batch_begin fixtures 0 2>/dev/null

  assertNotEquals 'dotdot sut rejected' 0 $?

  ASC_TEST_SUT=''
  f_test_results_validate_sut '' >/dev/null

  assertNotEquals 'empty sut rejected' 0 $?

  f_test_results_validate_sut 'local' >/dev/null

  assertEquals 'literal local ok' 0 $?
}

##
# Missing scope fails before archive write.
#
test_archive_missing_scope_fails_closed() {
  local status

  unset ASC_TEST_SCOPE

  f_test_results_batch_begin fixtures 0 2>/dev/null
  status=$?

  assertNotEquals 'missing scope rejected' 0 "$status"

  export ASC_TEST_SCOPE='core/test'
}

##
# Real shUnit2 captures attribute failures and leave mixed skips unknown.
#
test_archive_real_mixed_suites() {
  local root suite_test="test_"

  mkdir -p fixtures
  cat > fixtures/mixed.test.sh <<SUITE
#!/usr/bin/env bash
${suite_test}first() { assertEquals 1 2; }
${suite_test}second() { assertEquals 1 1; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x fixtures/mixed.test.sh

  f_test_results_batch_begin fixtures 0
  root="$test_results_root"
  f_test_file_exec fixtures/mixed.test.sh >/dev/null 2>&1 || :
  f_test_results_batch_end 1

  assertEquals 'first failing assertion belongs to first case' 'FAIL' \
    "$(f_test_results_case_status "$root" mixed test_first)"
  assertEquals 'second passing case is not aggregate failure' 'PASS' \
    "$(f_test_results_case_status "$root" mixed test_second)"
  assertTrue 'assertion leaf exists' \
    "[[ -n \"\$(find '$root'/attempts -name 'assertion-*.yml' | head -n 1)\" ]]"

  cat > fixtures/mixed.test.sh <<SUITE
#!/usr/bin/env bash
${suite_test}first() { assertEquals 1 1; }
${suite_test}second() { assertEquals 1 2; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE

  f_test_results_batch_begin fixtures 0
  root="$test_results_root"
  f_test_file_exec fixtures/mixed.test.sh >/dev/null 2>&1 || :
  f_test_results_batch_end 1

  assertEquals 'first passing case' 'PASS' "$(f_test_results_case_status "$root" mixed test_first)"
  assertEquals 'second failing case' 'FAIL' "$(f_test_results_case_status "$root" mixed test_second)"

  cat > fixtures/mixed.test.sh <<SUITE
#!/usr/bin/env bash
${suite_test}first() { startSkipping; assertEquals 1 1; }
${suite_test}second() { assertEquals 1 1; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE

  f_test_results_batch_begin fixtures 0
  root="$test_results_root"
  f_test_file_exec fixtures/mixed.test.sh >/dev/null 2>&1 || :
  f_test_results_batch_end 0

  assertEquals 'first case records its own skip' 'SKIP' \
    "$(f_test_results_case_status "$root" mixed test_first)"
  assertEquals 'second case records its own pass' 'PASS' \
    "$(f_test_results_case_status "$root" mixed test_second)"
}

##
# Zero-assertion cases are UNKNOWN; setup assertion failures stay on that case.
#
test_archive_zero_assertions_and_setup_failure() {
  local root suite_test="test_"

  mkdir -p fixtures
  cat > fixtures/empty.test.sh <<SUITE
#!/usr/bin/env bash
${suite_test}noop() { :; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x fixtures/empty.test.sh

  f_test_results_batch_begin fixtures 0
  root="$test_results_root"
  f_test_file_exec fixtures/empty.test.sh >/dev/null 2>&1 || :
  f_test_results_batch_end 0

  assertEquals 'zero assertions are unknown' 'UNKNOWN' \
    "$(f_test_results_case_status "$root" empty test_noop)"

  cat > fixtures/setup.test.sh <<SUITE
#!/usr/bin/env bash
setUp() { count=\$((\${count:-0} + 1)); if [[ \$count -eq 2 ]]; then assertEquals 1 2; fi; }
${suite_test}first() { assertEquals 1 1; }
${suite_test}second() { assertEquals 1 1; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x fixtures/setup.test.sh

  f_test_results_batch_begin fixtures 0
  root="$test_results_root"
  f_test_file_exec fixtures/setup.test.sh >/dev/null 2>&1 || :
  f_test_results_batch_end 1

  assertEquals 'first case passes before later setup fails' 'PASS' \
    "$(f_test_results_case_status "$root" setup test_first)"
  assertEquals 'second case includes its setup failure' 'FAIL' \
    "$(f_test_results_case_status "$root" setup test_second)"
}

##
# Nonzero lifecycle return fails the case under capture.
#
test_archive_nonzero_lifecycle_return() {
  local root suite_test="test_"

  mkdir -p fixtures
  cat > fixtures/lifecycle.test.sh <<SUITE
#!/usr/bin/env bash
${suite_test}body() { assertEquals 1 1; return 2; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x fixtures/lifecycle.test.sh

  f_test_results_batch_begin fixtures 0
  root="$test_results_root"
  f_test_file_exec fixtures/lifecycle.test.sh >/dev/null 2>&1 || :
  f_test_results_batch_end 1

  assertEquals 'nonzero test phase return is FAIL' 'FAIL' \
    "$(f_test_results_case_status "$root" lifecycle test_body)"
}

##
# Nested test runners cannot close or replace the enclosing case boundary.
#
test_archive_nested_runner_keeps_outer_case() {
  local root suite_test="test_"

  mkdir -p fixtures
  cat > fixtures/nested.sh <<SUITE
#!/usr/bin/env bash
${suite_test}inner() { assertEquals 1 1; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x fixtures/nested.sh
  cat > fixtures/outer.test.sh <<SUITE
#!/usr/bin/env bash
${suite_test}outer() { bash fixtures/nested.sh; assertEquals 1 1; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x fixtures/outer.test.sh

  f_test_results_batch_begin fixtures 0
  root="$test_results_root"
  f_test_file_exec fixtures/outer.test.sh >/dev/null 2>&1 || :
  f_test_results_batch_end 0

  assertEquals 'outer case has its own complete evidence' 'PASS' \
    "$(f_test_results_case_status "$root" outer test_outer)"
}

##
# Suite names containing punctuation survive a partial archive merge.
#
test_archive_suite_names_round_trip() {
  local root

  f_test_results_batch_begin 'fixtures/names' 0
  root="$test_results_root"
  f_test_results_tree_put 'foo-bar' 'test_first' 'PASS'
  f_test_results_tree_put 'foo.bar' 'test_first' 'FAIL'
  f_test_results_batch_end 1

  assertEquals 'hyphenated suite is readable' 'PASS' \
    "$(f_test_results_case_status "$root" foo-bar test_first)"
  assertEquals 'dotted suite is readable' 'FAIL' \
    "$(f_test_results_case_status "$root" foo.bar test_first)"

  f_test_results_batch_begin 'fixtures/names' 1
  f_test_results_tree_put 'new' 'test_second' 'PASS'
  f_test_results_batch_end 0

  assertEquals 'hyphenated suite survives merge' 'PASS' \
    "$(f_test_results_case_status "$root" foo-bar test_first)"
  assertEquals 'dotted suite survives merge' 'FAIL' \
    "$(f_test_results_case_status "$root" foo.bar test_first)"
}

##
# A failed rerun cannot leave old PASS results for that suite.
#
test_archive_failed_partial_invalidates_attempted_suite() {
  local root

  mkdir -p fixtures

  f_test_results_batch_begin fixtures 0
  root="$test_results_root"
  f_test_results_tree_put 'example' test_old PASS
  f_test_results_tree_put 'example.other' test_keep PASS
  f_test_results_batch_end 0

  printf '#!/usr/bin/env bash\nexit 7\n' > fixtures/example.test.sh
  chmod +x fixtures/example.test.sh

  f_test_results_batch_begin fixtures 1
  f_test_file_exec fixtures/example.test.sh >/dev/null 2>&1 || :
  f_test_results_batch_end 7

  assertNotEquals 'attempted suite cannot retain prior PASS' 'PASS' \
    "$(f_test_results_case_status "$root" example test_old)"
  assertEquals 'other suite remains valid' 'PASS' \
    "$(f_test_results_case_status "$root" example.other test_keep)"

  printf '#!/usr/bin/env bash\nprintf "__ASC_CASE_BEGIN__ %%s test_new\\n" "$$"\nexit 7\n' \
    > fixtures/example.test.sh
  f_test_results_batch_begin fixtures 1
  f_test_file_exec fixtures/example.test.sh >/dev/null 2>&1 || :
  f_test_results_batch_end 7

  assertEquals 'incomplete rerun remains unknown' 'UNKNOWN' \
    "$(f_test_results_case_status "$root" example test_new)"
  assertEquals 'unattempted suite still remains valid' 'PASS' \
    "$(f_test_results_case_status "$root" example.other test_keep)"
}

##
# Concurrent second writer is rejected.
#
test_archive_concurrent_writer_rejected() {
  local status

  f_test_results_batch_begin fixtures/lock 0 || fail 'first writer should start'
  (
    ASC_TEST_SCOPE='core/test'
    ASC_TEST_SUT='local'
    f_test_results_batch_begin fixtures/lock 0 2>/dev/null
    exit $?
  )
  status=$?

  assertNotEquals 'second writer rejected' 0 "$status"

  f_test_results_batch_end 0
}

##
# Archive output errors must stop the batch rather than report success.
#
test_archive_output_write_failures_propagate() {
  local status

  f_test_results_batch_begin fixtures/write_failure 0 || fail 'cannot initialize archive fixture'

  chmod a-w "${test_results_root}/attempts" || fail 'cannot lock attempts dir'

  f_test_results_tree_put example test_case PASS 2>/dev/null
  status=$?

  chmod u+w "${test_results_root}/attempts" 2>/dev/null || true

  assertNotEquals 'case capture failure propagates' 0 "$status"

  f_test_results_batch_end 1 2>/dev/null || true
}

##
# Capture disabled keeps direct shUnit2 usable without archive writes.
#
test_archive_capture_disabled() {
  local suite_test="test_"

  mkdir -p fixtures
  cat > fixtures/plain.test.sh <<SUITE
#!/usr/bin/env bash
${suite_test}ok() { assertEquals 1 1; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x fixtures/plain.test.sh

  ASC_TEST_RESULTS=0
  f_test_results_batch_begin fixtures 0

  assertEquals 'archiving inactive' 0 "${test_results_active:-0}"

  fixtures/plain.test.sh >/dev/null 2>&1

  assertEquals 'direct shunit2 passes' 0 $?

  ASC_TEST_RESULTS=1
}

##
# Truncated event streams without suite_end must not publish trusted PASS.
#
test_archive_incomplete_event_stream_not_trusted() {
  local root events state_status

  f_test_results_batch_begin fixtures/stream 0
  root="$test_results_root"
  f_test_results_suite_invalidate truncated

  events="$(mktemp)"
  cat > "$events" <<'EVENTS'
v1 1 suite_begin - - - 4242
v1 2 phase_end suite_setup - 0 4242
v1 3 case_begin - test_ok - 4242
v1 4 phase_end setup test_ok 0 4242
v1 5 assertion test test_ok PASS 4242
v1 6 phase_end test test_ok 0 4242
v1 7 phase_end teardown test_ok 0 4242
v1 8 case_end - test_ok 1 4242
EVENTS

  f_test_results_consume_event_file truncated "$events" || true
  f_test_results_suite_publish truncated
  f_test_results_batch_end 0

  rm -f "$events"

  f_test_results_state_field "${root}/state/truncated" 'status' 'state_status'

  assertNotEquals 'truncated stream is not COMPLETE' 'COMPLETE' "$state_status"
  assertNotEquals 'truncated stream cannot yield trusted PASS' 'PASS' \
    "$(f_test_results_case_status "$root" truncated test_ok)"
}

##
# Completed live suite replaces the case set; absent cases do not frozen-fallback.
#
test_archive_completed_live_blocks_removed_case_frozen() {
  local root frozen slug

  f_test_results_batch_begin fixtures/removed 0
  root="$test_results_root"
  slug="$test_results_slug"
  f_test_results_tree_put demo test_keep PASS
  f_test_results_tree_put demo test_removed PASS
  f_test_results_batch_end 0

  frozen="${root/data\/test\/result/data\/test\/frozen}"
  mkdir -p "${frozen}/state" \
    "${frozen}/attempts/frozen1/demo/test_removed" \
    "${frozen}/attempts/frozen1/demo/test_keep"
  printf 'protocol: event-v1\nsuite: demo\nstatus: COMPLETE\ngeneration: frozen1\n' \
    > "${frozen}/state/demo"
  printf 'protocol: event-v1\noutcome: PASS\ncomplete: 1\nassertion_count: 1\ncapture_ok: 1\n' \
    > "${frozen}/attempts/frozen1/demo/test_removed/case.yml"
  printf 'protocol: event-v1\nrun_id: frozen1\noutcome: PASS\n' \
    > "${frozen}/attempts/frozen1/demo/test_removed/assertion-000001.yml"
  printf 'protocol: event-v1\noutcome: PASS\ncomplete: 1\nassertion_count: 1\ncapture_ok: 1\n' \
    > "${frozen}/attempts/frozen1/demo/test_keep/case.yml"
  printf 'protocol: event-v1\nrun_id: frozen1\noutcome: PASS\n' \
    > "${frozen}/attempts/frozen1/demo/test_keep/assertion-000001.yml"

  f_test_results_batch_begin fixtures/removed 1
  f_test_results_tree_put demo test_keep PASS
  f_test_results_batch_end 0

  assertEquals 'kept case remains PASS' 'PASS' \
    "$(f_test_results_case_status "$root" demo test_keep)"
  assertNotEquals 'removed case must not recover frozen PASS' 'PASS' \
    "$(f_test_results_case_status "$root" demo test_removed)"
}

##
# Suite teardown failure prevents trusted suite PASS/COMPLETE.
#
test_archive_suite_teardown_failure_not_trusted() {
  local root suite_test="test_" state_status

  mkdir -p fixtures
  cat > fixtures/suite_td.test.sh <<SUITE
#!/usr/bin/env bash
${suite_test}ok() { assertEquals 1 1; }
oneTimeTearDown() { return 9; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x fixtures/suite_td.test.sh

  f_test_results_batch_begin fixtures 0
  root="$test_results_root"
  f_test_file_exec fixtures/suite_td.test.sh >/dev/null 2>&1 || :
  f_test_results_batch_end 1
  f_test_results_state_field "${root}/state/suite_td" 'status' 'state_status'

  assertNotEquals 'suite teardown failure is not COMPLETE' 'COMPLETE' "$state_status"
  assertNotEquals 'suite teardown failure cannot yield trusted PASS' 'PASS' \
    "$(f_test_results_case_status "$root" suite_td test_ok)"
}

##
# Legacy entry points that omit ASC_TEST_SCOPE still archive via caller discovery.
#
test_archive_batch_exec_resolves_missing_scope() {
  local status out entry_script batch_dir suite_test="test_"

  batch_dir="$test_results_self_tmp/legacy_scope_batch"
  entry_script="$test_results_self_tmp/legacy_scope_entry.sh"
  mkdir -p "$batch_dir"
  cat > "$batch_dir/ok.test.sh" <<SUITE
#!/usr/bin/env bash
${suite_test}ok() { assertEquals 1 1; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x "$batch_dir/ok.test.sh"
  cat > "$entry_script" <<ENTRY
#!/usr/bin/env bash
cd '$test_results_self_root' || exit 1
. asc/bootstrap.sh
. asc/test/test.opt-inc.sh
unset ASC_TEST_SCOPE
f_make_list_entry_points() {
  pivots_arr=('test-legacy-scope')
  real_scripts_arr=('$entry_script')
  sp_pairs_arr=('test/legacy_scope')
}
f_test_batch_exec '$batch_dir' >/dev/null
rc=\$?
printf 'SCOPE=%s\\nROOT=%s\\nRC=%s\\n' "\${ASC_TEST_SCOPE:-}" "\${test_results_root:-}" "\$rc"
exit "\$rc"
ENTRY
  chmod +x "$entry_script"

  out="$("$entry_script" 2>/dev/null)"
  status=$?

  export ASC_TEST_SCOPE='core/test'

  assertEquals 'legacy entry point exits cleanly' 0 "$status"
  assertTrue 'scope resolved to entry-point pair' \
    "[[ '$out' == *'SCOPE=test/legacy_scope'* ]]"
  assertTrue 'archive under resolved scope' \
    "[[ '$out' == *'/data/test/result/local/test/legacy_scope/'* ]]"
}

##
# Individual-case fallback discovery carries the entry-point scope.
#
test_archive_run_case_fallback_sets_scope() {
  local status out fixture_batch entry_script suite_test="test_"

  fixture_batch="$test_results_self_tmp/fb_scope_batch"
  entry_script="$test_results_self_tmp/fb_scope_entry.sh"
  mkdir -p "$fixture_batch"
  cat > "$fixture_batch/alpha.test.sh" <<SUITE
#!/usr/bin/env bash
${suite_test}alpha() { assertEquals 1 1; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x "$fixture_batch/alpha.test.sh"
  printf '%s\n' '#!/usr/bin/env bash' > "$entry_script"
  chmod +x "$entry_script"

  out="$(
    cd "$test_results_self_root" || exit 1
    . asc/test/test.opt-inc.sh
    unset ASC_TEST_SCOPE
    test_case_registry_loaded=1
    test_case_registry_targets_arr=()
    test_case_registry_batch_tasks_arr=()
    test_case_registry_stems_arr=()
    test_case_registry_modes_arr=()
    test_case_registry_batch_dirs_arr=()
    test_case_registry_batch_scripts_arr=()
    test_case_registry_scopes_arr=()
    f_make_list_entry_points() {
      pivots_arr=('test-fb-scope')
      real_scripts_arr=("$entry_script")
      sp_pairs_arr=('test/fb_scope')
    }
    # Avoid clashing with f_test_run_case's local batch_dir.
    f_test_batch_dir_from_script() {
      printf -v "${2:-batch_dir}" '%s' "$fixture_batch"
    }

    f_test_run_case 'test-fb-scope' 'alpha' >/dev/null 2>&1
    rc=$?

    printf 'SCOPE=%s\nRC=%s\n' "${ASC_TEST_SCOPE:-}" "$rc"
    exit "$rc"
  )"
  status=$?

  export ASC_TEST_SCOPE='core/test'

  assertEquals 'fallback case run succeeds' 0 "$status"
  assertTrue 'fallback assigned discovered scope' \
    "[[ '$out' == *'SCOPE=test/fb_scope'* ]]"
}

##
# Readers derive outcome from assertion leaves, not stale case.yml.
#
test_archive_reader_derives_from_assertion_leaves() {
  local root case_dir

  f_test_results_batch_begin fixtures/leaves 0
  root="$test_results_root"
  f_test_results_tree_put demo test_stale PASS
  f_test_results_batch_end 0

  case_dir="$(find "$root/attempts" -type d -name test_stale | head -n 1)"

  assertTrue 'case dir exists' "[[ -d '$case_dir' ]]"

  rm -f "$case_dir"/assertion-*.yml
  printf 'protocol: event-v1\nrun_id: x\noutcome: FAIL\nphase: test\nseq: 1\n' \
    > "$case_dir/assertion-000001.yml"
  # case.yml still claims PASS — reader must prefer leaves.
  assertEquals 'stale PASS overridden by FAIL leaf' 'FAIL' \
    "$(f_test_results_case_status "$root" demo test_stale)"

  rm -f "$case_dir"/assertion-*.yml

  f_test_results_regenerate_summary "$root" 0

  assertEquals 'missing leaves yield UNKNOWN not stale PASS' 'UNKNOWN' \
    "$(f_test_results_case_status "$root" demo test_stale)"
  assertFalse 'summary must not keep stale PASS' \
    "grep -q 'test_stale: PASS' '$root/summary.yml'"
}

##
# assertion_count greater than found leaves must never yield trusted PASS.
#
test_archive_partial_assertion_leaves_not_trusted() {
  local root case_dir

  f_test_results_batch_begin fixtures/partial_leaves 0
  root="$test_results_root"
  f_test_results_tree_put demo test_partial PASS
  f_test_results_batch_end 0

  case_dir="$(find "$root/attempts" -type d -name test_partial | head -n 1)"

  assertTrue 'case dir exists' "[[ -d '$case_dir' ]]"
  # Writer claimed two assertions; only one PASS leaf remains on disk.
  printf 'protocol: event-v1\noutcome: PASS\ncomplete: 1\nassertion_count: 2\ncapture_ok: 1\nlifecycle_failed: 0\n' \
    > "$case_dir/case.yml"
  assertNotEquals 'missing assertion leaf cannot yield trusted PASS' 'PASS' \
    "$(f_test_results_case_status "$root" demo test_partial)"
}

##
# Event streams with a missing sequence number are invalid.
#
test_archive_event_sequence_gap_not_trusted() {
  local root events state_status

  f_test_results_batch_begin fixtures/seq_gap 0
  root="$test_results_root"
  f_test_results_suite_invalidate gapped

  events="$(mktemp)"
  cat > "$events" <<'EVENTS'
v1 1 suite_begin - - - 4242
v1 2 phase_end suite_setup - 0 4242
v1 3 case_begin - test_ok - 4242
v1 4 phase_end setup test_ok 0 4242
v1 5 assertion test test_ok PASS 4242
v1 7 phase_end test test_ok 0 4242
v1 8 phase_end teardown test_ok 0 4242
v1 9 case_end - test_ok 1 4242
v1 10 phase_end suite_teardown - 0 4242
v1 11 suite_end - - - 4242
EVENTS

  f_test_results_consume_event_file gapped "$events" || true
  f_test_results_suite_publish gapped
  f_test_results_batch_end 0

  rm -f "$events"

  f_test_results_state_field "${root}/state/gapped" 'status' 'state_status'

  assertNotEquals 'sequence gap is not COMPLETE' 'COMPLETE' "$state_status"
  assertNotEquals 'sequence gap cannot yield trusted PASS' 'PASS' \
    "$(f_test_results_case_status "$root" gapped test_ok)"
}

##
# ASC_TEST_RESULTS=0 must not require archive scope discovery.
#
test_archive_disabled_skips_scope_discovery() {
  local status out entry_script batch_dir suite_test="test_"

  batch_dir="$test_results_self_tmp/disabled_scope_batch"
  entry_script="$test_results_self_tmp/disabled_scope_entry.sh"
  mkdir -p "$batch_dir"
  cat > "$batch_dir/ok.test.sh" <<SUITE
#!/usr/bin/env bash
${suite_test}ok() { assertEquals 1 1; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x "$batch_dir/ok.test.sh"
  cat > "$entry_script" <<ENTRY
#!/usr/bin/env bash
cd '$test_results_self_root' || exit 1
. asc/bootstrap.sh
. asc/test/test.opt-inc.sh
unset ASC_TEST_SCOPE
ASC_TEST_RESULTS=0
f_make_list_entry_points() {
  pivots_arr=()
  real_scripts_arr=()
  sp_pairs_arr=()
}
f_test_batch_exec '$batch_dir' >/dev/null
rc=\$?
printf 'RC=%s\\n' "\$rc"
exit "\$rc"
ENTRY
  chmod +x "$entry_script"

  out="$("$entry_script" 2>/dev/null)"
  status=$?

  export ASC_TEST_SCOPE='core/test'
  export ASC_TEST_RESULTS=1

  assertEquals 'disabled archives still run tests' 0 "$status"
  assertTrue 'exit status reported' "[[ '$out' == *'RC=0'* ]]"
}

##
# Explicit empty ASC_TEST_SUT must fail closed (not become local).
#
test_archive_empty_sut_not_defaulted_by_batch_exec() {
  local status out entry_script batch_dir suite_test="test_"

  batch_dir="$test_results_self_tmp/empty_sut_batch"
  entry_script="$test_results_self_tmp/empty_sut_entry.sh"
  mkdir -p "$batch_dir"
  cat > "$batch_dir/ok.test.sh" <<SUITE
#!/usr/bin/env bash
${suite_test}ok() { assertEquals 1 1; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x "$batch_dir/ok.test.sh"
  cat > "$entry_script" <<ENTRY
#!/usr/bin/env bash
cd '$test_results_self_root' || exit 1
. asc/bootstrap.sh
. asc/test/test.opt-inc.sh
export ASC_TEST_SCOPE='core/test'
ASC_TEST_SUT=''
export ASC_TEST_SUT
ASC_TEST_RESULTS=1
f_test_batch_exec '$batch_dir' >/dev/null 2>&1
rc=\$?
printf 'RC=%s\\n' "\$rc"
exit "\$rc"
ENTRY
  chmod +x "$entry_script"

  out="$("$entry_script" 2>/dev/null)"
  status=$?

  export ASC_TEST_SCOPE='core/test'
  export ASC_TEST_SUT='local'

  assertNotEquals 'explicit empty SUT is rejected' 0 "$status"
  assertTrue 'non-zero exit reported' "[[ '$out' == *'RC='* && '$out' != *'RC=0'* ]]"
}

##
# Invalid event streams fail the capturing command even when assertions passed.
#
test_archive_capture_failure_fails_file_exec() {
  local root events status suite

  f_test_results_batch_begin fixtures/capture_rc 0
  root="$test_results_root"
  f_test_results_suite_invalidate truncated

  events="$(mktemp)"
  cat > "$events" <<'EVENTS'
v1 1 suite_begin - - - 4242
v1 2 phase_end suite_setup - 0 4242
v1 3 case_begin - test_ok - 4242
v1 4 phase_end setup test_ok 0 4242
v1 5 assertion test test_ok PASS 4242
v1 6 phase_end test test_ok 0 4242
v1 7 phase_end teardown test_ok 0 4242
v1 8 case_end - test_ok 1 4242
EVENTS

  f_test_results_consume_event_file truncated "$events"
  status=$?

  rm -f "$events"

  f_test_results_suite_publish truncated 1 || true
  f_test_results_batch_end 1

  assertNotEquals 'invalid stream fails consume' 0 "$status"
  assertNotEquals 'invalid stream cannot yield trusted PASS' 'PASS' \
    "$(f_test_results_case_status "$root" truncated test_ok)"

  suite="$test_results_self_tmp/truncated.test.sh"
  cat > "$suite" <<'SUITE'
#!/usr/bin/env bash
printf 'v1 1 suite_begin - - - %s\n' "$$" > "$ASC_TEST_EVENT_FILE"
exit 0
SUITE
  chmod +x "$suite"

  f_test_results_batch_begin fixtures/capture_command 0
  f_test_file_exec "$suite" >/dev/null 2>&1
  status=$?
  f_test_results_batch_end "$status"

  assertNotEquals 'incomplete capture fails a successful test process' 0 "$status"
}

##
# Fail-fast full batch must not revive frozen PASS for suites that never ran.
#
test_archive_full_batch_fail_fast_blocks_later_suite_frozen() {
  local batch_dir root frozen suite_test="test_" status later_state

  batch_dir="$test_results_self_tmp/fail_fast_batch"
  mkdir -p "$batch_dir"
  cat > "$batch_dir/first.test.sh" <<SUITE
#!/usr/bin/env bash
${suite_test}boom() { assertEquals 1 2; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  cat > "$batch_dir/later.test.sh" <<SUITE
#!/usr/bin/env bash
${suite_test}ok() { assertEquals 1 1; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x "$batch_dir/first.test.sh" "$batch_dir/later.test.sh"

  f_test_results_batch_begin "$batch_dir" 0
  root="$test_results_root"
  f_test_results_tree_put later test_ok PASS
  f_test_results_batch_end 0

  frozen="${root/data\/test\/result/data\/test\/frozen}"
  mkdir -p "${frozen}/state" "${frozen}/attempts/frozen1/later/test_ok"
  printf 'protocol: event-v1\nsuite: later\nstatus: COMPLETE\ngeneration: frozen1\n' \
    > "${frozen}/state/later"
  printf 'protocol: event-v1\noutcome: PASS\ncomplete: 1\nassertion_count: 1\ncapture_ok: 1\n' \
    > "${frozen}/attempts/frozen1/later/test_ok/case.yml"
  printf 'protocol: event-v1\nrun_id: frozen1\nphase: test\nseq: 1\noutcome: PASS\n' \
    > "${frozen}/attempts/frozen1/later/test_ok/assertion-000001.yml"

  f_test_batch_exec "$batch_dir" >/dev/null 2>&1
  status=$?

  assertNotEquals 'fail-fast batch is non-zero' 0 "$status"

  f_test_results_state_field "${root}/state/later" 'status' 'later_state'

  assertNotEquals 'unrun suite must keep live state' '' "$later_state"
  assertNotEquals 'unrun suite must not stay COMPLETE from a prior run' 'COMPLETE' "$later_state"
  assertNotEquals 'unrun suite must not revive frozen PASS' 'PASS' \
    "$(f_test_results_case_status "$root" later test_ok)"
}

##
# Generic ASC must fail closed for remote individual cases without a resolver.
#
test_archive_run_case_remote_without_resolver_fail_closed() {
  local batch_dir status before after out suite_test="test_"

  batch_dir='fixtures/remote_case_batch'
  mkdir -p "${batch_dir}/preprod"
  cat > "${batch_dir}/preprod/example.test.sh" <<SUITE
#!/usr/bin/env bash
${suite_test}ok() { assertEquals 0 0; }
. '$test_results_self_root/asc/vendor/shunit2/shunit2'
SUITE
  chmod +x "${batch_dir}/preprod/example.test.sh"
  before="$(find data/test/result -type f 2>/dev/null | sort | sha256sum)"
  test_case_registry_loaded=1
  test_case_registry_targets_arr=('browser-lighthouse-example')
  test_case_registry_batch_tasks_arr=('browser-lighthouse')
  test_case_registry_stems_arr=('example')
  test_case_registry_modes_arr=('env_subdir')
  test_case_registry_batch_dirs_arr=("$batch_dir")
  test_case_registry_batch_scripts_arr=('fixtures/remote_case_batch.sh')
  test_case_registry_scopes_arr=('browser/lighthouse')
  unset -f u_test_case_resolve_sut 2>/dev/null || true
  unset ASC_TEST_SUT

  ASC_TEST_SCOPE='browser/lighthouse'

  export ASC_TEST_SCOPE

  out="$(f_test_run_case 'browser-lighthouse' 'example' 'preprod' 2>&1)"
  status=$?
  after="$(find data/test/result -type f 2>/dev/null | sort | sha256sum)"

  assertNotEquals 'unresolved remote must fail closed' 0 "$status"
  assertEquals 'unresolved remote must not write archive files' "$before" "$after"
  assertTrue 'unresolved remote names the gap' \
    "[[ '$out' == *'requires ASC_TEST_SUT'* || '$out' == *'mismatches remote env'* ]]"

  ASC_TEST_SUT='local'

  export ASC_TEST_SUT

  out="$(f_test_run_case 'browser-lighthouse' 'example' 'preprod' 2>&1)"
  status=$?

  assertNotEquals 'local SUT vs remote env must fail' 0 "$status"
  assertTrue 'mismatch diagnostic' "[[ '$out' == *'mismatches remote env'* ]]"

  # Caller-established matching SUT is the generic identity path.
  ASC_TEST_SUT='preprod'

  export ASC_TEST_SUT

  f_test_run_case 'browser-lighthouse' 'example' 'preprod' >/dev/null 2>&1
  status=$?

  assertEquals 'matching caller SUT allows remote individual archive' 0 "$status"

  test_case_registry_loaded=0
  export ASC_TEST_SUT='local'
  export ASC_TEST_SCOPE='core/test'
}

##
# After Git conflict markers and uncommitted leaf add/edit/delete, regenerating
# the summary from a frozen working tree reflects leaf truth (not the conflicted
# summary bytes).
#
test_archive_frozen_regenerate_summary_after_conflict_and_leaf_edits() {
  local root frozen case_dir generation keep_dir edit_dir delete_dir add_dir

  f_test_results_batch_begin fixtures/frozen_regen 0
  root="$test_results_root"
  f_test_results_tree_put demo test_keep PASS
  f_test_results_tree_put demo test_edit PASS
  f_test_results_tree_put demo test_delete PASS
  f_test_results_batch_end 0

  frozen="${root/data\/test\/result/data\/test\/frozen}"
  mkdir -p "$(dirname "$frozen")"
  rm -rf "$frozen"
  cp -a "$root" "$frozen"

  printf '%s\n' \
    '<<<<<<< HEAD' \
    'demo:' \
    '  test_keep: FAIL' \
    '=======' \
    'demo:' \
    '  test_keep: PASS' \
    '>>>>>>> other' \
    > "$frozen/summary.yml"

  keep_dir="$(find "$frozen/attempts" -type d -name test_keep | head -n 1)"
  edit_dir="$(find "$frozen/attempts" -type d -name test_edit | head -n 1)"
  delete_dir="$(find "$frozen/attempts" -type d -name test_delete | head -n 1)"

  assertTrue 'frozen keep case exists' "[[ -d '$keep_dir' ]]"
  assertTrue 'frozen edit case exists' "[[ -d '$edit_dir' ]]"
  assertTrue 'frozen delete case exists' "[[ -d '$delete_dir' ]]"

  generation="$(basename "$(dirname "$(dirname "$keep_dir")")")"

  rm -f "$edit_dir"/assertion-*.yml
  printf 'protocol: event-v1\nrun_id: edit\noutcome: FAIL\nphase: test\nseq: 1\n' \
    > "$edit_dir/assertion-000001.yml"
  printf 'protocol: event-v1\noutcome: FAIL\ncomplete: 1\nassertion_count: 1\ncapture_ok: 1\nlifecycle_failed: 0\n' \
    > "$edit_dir/case.yml"

  rm -rf "$delete_dir"

  add_dir="$frozen/attempts/${generation}/demo/test_added"
  mkdir -p "$add_dir"
  printf 'protocol: event-v1\nrun_id: add\noutcome: PASS\nphase: test\nseq: 1\n' \
    > "$add_dir/assertion-000001.yml"
  printf 'protocol: event-v1\noutcome: PASS\ncomplete: 1\nassertion_count: 1\ncapture_ok: 1\nlifecycle_failed: 0\n' \
    > "$add_dir/case.yml"

  f_test_results_regenerate_summary "$frozen" 0

  assertFalse 'conflict markers removed from summary' \
    "grep -q '<<<<<<' '$frozen/summary.yml'"
  assertTrue 'kept PASS remains in regenerated summary' \
    "grep -q 'test_keep: PASS' '$frozen/summary.yml'"
  assertTrue 'edited FAIL leaf is reflected' \
    "grep -q 'test_edit: FAIL' '$frozen/summary.yml'"
  assertFalse 'deleted case absent from summary' \
    "grep -q 'test_delete:' '$frozen/summary.yml'"
  assertTrue 'added leaf appears in summary' \
    "grep -q 'test_added: PASS' '$frozen/summary.yml'"
  assertEquals 'reader sees edited FAIL on frozen root' 'FAIL' \
    "$(f_test_results_case_status "$frozen" demo test_edit)"
  assertEquals 'reader sees added PASS on frozen root' 'PASS' \
    "$(f_test_results_case_status "$frozen" demo test_added)"
  assertEquals 'reader misses deleted case on frozen root' 'MISSING' \
    "$(f_test_results_case_status "$frozen" demo test_delete)"
}

##
# A separate case runner must be able to acquire the batch archive lock.
#
test_archive_custom_runner_owns_batch_lock() {
  local batch_dir runner slug lock_path status

  batch_dir='fixtures/browser'
  runner="${batch_dir}.case.sh"
  mkdir -p "$batch_dir/local"
  slug="browser-$(printf '%s' "$batch_dir" | sha256sum | cut -d' ' -f1)"
  lock_path="$PWD/data/test/result/local/browser/lighthouse/$slug/lock"
  export TEST_CASE_LOCK_PATH="$lock_path"
  cat > "$runner" <<'RUNNER'
#!/usr/bin/env bash
mkdir -p "${TEST_CASE_LOCK_PATH%/*}"
flock -n "$TEST_CASE_LOCK_PATH" -c true
RUNNER
  chmod +x "$runner"
  test_case_registry_loaded=1
  test_case_registry_targets_arr=('browser-lighthouse-example')
  test_case_registry_batch_tasks_arr=('browser-lighthouse')
  test_case_registry_stems_arr=('example')
  test_case_registry_modes_arr=('env_subdir')
  test_case_registry_batch_dirs_arr=("$batch_dir")
  test_case_registry_batch_scripts_arr=('fixtures/browser.sh')
  test_case_registry_scopes_arr=('browser/lighthouse')
  f_test_run_case 'browser-lighthouse' 'example' 'local'
  status=$?

  assertEquals 'runner can acquire its archive lock' 0 "$status"

  unset TEST_CASE_LOCK_PATH
  test_case_registry_loaded=0
}

. asc/vendor/shunit2/shunit2
