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
  export ASC_TEST_SCOPE='test/core'
  export ASC_TEST_SUT='local'
}

setUp() {
  cd "$test_results_self_tmp" || exit 1
  export ASC_TEST_SCOPE='test/core'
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
  f_test_results_batch_begin 'asc/test/core' 0
  first="$test_results_root"
  assertTrue 'batch output directory exists' "[ -f '$first/output.txt' ]"
  assertTrue 'hierarchical local scope root' "[[ '$first' == *data/test/result/local/test/core/* ]]"
  f_test_results_tree_put 'demo' 'test_first' 'PASS'
  f_test_results_tree_put 'other' 'test_keep' 'PASS'
  f_test_results_batch_end 0

  f_test_results_batch_begin 'asc/test/core' 1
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
  mkdir -p "data/test/frozen/preprod/test/core/${slug}/state"
  printf 'protocol: event-v1\nsuite: demo\nstatus: COMPLETE\ngeneration: frozen1\n' \
    > "data/test/frozen/preprod/test/core/${slug}/state/demo"
  mkdir -p "data/test/frozen/preprod/test/core/${slug}/attempts/frozen1/demo/test_old"
  printf 'protocol: event-v1\noutcome: PASS\ncomplete: 1\nassertion_count: 1\ncapture_ok: 1\n' \
    > "data/test/frozen/preprod/test/core/${slug}/attempts/frozen1/demo/test_old/case.yml"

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
  # empty explicit becomes default local via :-local only when unset; empty string must fail
  ASC_TEST_SUT=''
  unset ASC_TEST_SUT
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
  export ASC_TEST_SCOPE='test/core'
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
    ASC_TEST_SCOPE='test/core'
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

. asc/vendor/shunit2/shunit2
