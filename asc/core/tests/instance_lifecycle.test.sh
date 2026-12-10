#!/usr/bin/env bash

##
# Focused coverage for Slice E instance lifecycle notice/throw sites.
#
# @requires asc/vendor/shunit2
#
# @example
#   bash asc/core/tests/instance_lifecycle.test.sh
#

. asc/bootstrap.sh

_lifecycle_probe_cleanup() {
  rm -f \
    asc/instance/pre_notice.lifecycleprobe.hook.sh \
    asc/instance/notice.lifecycleprobe.hook.sh \
    asc/instance/post_notice.lifecycleprobe.hook.sh
  unset POST_INIT_NOTICE_PROBE_LOG
}

oneTimeTearDown() {
  _lifecycle_probe_cleanup
}

##
# uninit skip-dir notice + successful file removal notice (isolated fixture).
#
test_uninit_skip_dir_and_file_notices() {
  local fixture status=0 stdout_file stderr_file

  mkdir -p data/tmp
  fixture="$(mktemp -d "$PWD/data/tmp/uninit-notice.XXXXXX")" || fail 'mktemp failed'
  stdout_file="$(mktemp "$PWD/data/tmp/uninit-stdout.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/uninit-stderr.XXXXXX")"

  mkdir -p "$fixture/data/asc/cache/core"
  cp -a asc "$fixture/"
  [[ -f .asc_extensions_ignore ]] && cp .asc_extensions_ignore "$fixture/"
  printf '%s\n' '#!/usr/bin/env bash' > "$fixture/data/asc/active.sh"
  printf '%s\n' 'export STACK_VERSION=v1' 'export DNA=fixture' > "$fixture/data/asc/globals.sh"
  printf '%s\n' '# pivots' > "$fixture/data/asc/pivots.mk"
  printf '%s\n' 'FIXTURE=1' > "$fixture/.env"

  mkdir -p "$fixture/scripts/asc/extend/instance"
  cat >"$fixture/scripts/asc/extend/instance/uninit.fixture.hook.sh" <<'EOF'
#!/usr/bin/env bash
purge_list_arr+=('data/asc/cache')
EOF

  (cd "$fixture" && bash asc/instance/uninit.sh) >"$stdout_file" 2>"$stderr_file" \
    || status=$?

  assertEquals "uninit succeeds: $(cat "$stderr_file")" 0 "$status"
  assertTrue 'stdout mentions skipped dir' \
    "grep -q 'skipped dir : data/asc/cache' '$stdout_file'"
  assertTrue 'stdout mentions Successfully removed for .env' \
    "grep -q \"Successfully removed file '.env'.\" '$stdout_file'"
  assertEquals 'stderr empty on success' '' "$(cat "$stderr_file")"
  assertFalse 'active.sh removed' "[ -e \"$fixture/data/asc/active.sh\" ]"

  # Exact skip-dir framing (leading/trailing blank lines via notice ARGS).
  python3 - "$stdout_file" <<'PY' || fail 'skip-dir notice framing mismatch'
import pathlib, sys
text = pathlib.Path(sys.argv[1]).read_bytes()
needle = b"\nNotice : entire folders are not purged in 'uninit' (only files_arr).\n  -> skipped dir : data/asc/cache\n"
sys.exit(0 if needle in text else 1)
PY

  rm -rf -- "$fixture" "$stdout_file" "$stderr_file"
}

##
# uninit rm failure exits 1 through throw with framed Aborting stderr.
#
test_uninit_rm_failure_throws() {
  local fixture status=0 stdout_file stderr_file bindir

  mkdir -p data/tmp
  fixture="$(mktemp -d "$PWD/data/tmp/uninit-rmfail.XXXXXX")" || fail 'mktemp failed'
  stdout_file="$(mktemp "$PWD/data/tmp/uninit-rmfail-out.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/uninit-rmfail-err.XXXXXX")"
  bindir="$(mktemp -d "$PWD/data/tmp/uninit-rmfail-bin.XXXXXX")"

  mkdir -p "$fixture/data/asc"
  cp -a asc "$fixture/"
  [[ -f .asc_extensions_ignore ]] && cp .asc_extensions_ignore "$fixture/"
  printf '%s\n' 'FIXTURE=1' > "$fixture/.env"

  cat >"$bindir/rm" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
  chmod +x "$bindir/rm"

  (cd "$fixture" && PATH="$bindir:$PATH" bash asc/instance/uninit.sh) \
    >"$stdout_file" 2>"$stderr_file" || status=$?

  assertEquals 'rm failure must exit 1' 1 "$status"
  assertTrue 'stderr has unable to delete' \
    "grep -q \"unable to delete file '.env'\" '$stderr_file'"
  assertTrue 'stderr has Aborting (1)' \
    "grep -q 'Aborting (1)' '$stderr_file'"
  assertEquals 'stdout empty on throw' '' "$(cat "$stdout_file")"

  python3 - "$stderr_file" <<'PY' || fail 'rm-fail throw framing mismatch'
import pathlib, sys
text = pathlib.Path(sys.argv[1]).read_bytes()

assert b'unable to delete file' in text
assert b'Aborting (1).' in text
# blank-framed throw ARGS: leading + trailing newlines around the two lines
assert text.startswith(b'\n')
assert text.endswith(b'\n')

sys.exit(0)
PY

  rm -rf -- "$fixture" "$stdout_file" "$stderr_file" "$bindir"
}

##
# f_instance_registry_set with empty key is a fatal throw (default exit 1).
#
test_instance_registry_set_empty_key_throws() {
  local status=0 stderr_file

  stderr_file="$(mktemp "$PWD/data/tmp/regset-err.XXXXXX")"

  (f_instance_registry_set '' 'x') >/dev/null 2>"$stderr_file" || status=$?

  assertEquals 'empty key exits 1' 1 "$status"
  assertTrue 'stderr names key is required' \
    "grep -q 'key is required' '$stderr_file'"
  assertTrue 'stderr has Aborting (1)' \
    "grep -q 'Aborting (1)' '$stderr_file'"

  rm -f -- "$stderr_file"
}

##
# fs_ownership_set Aborting path uses throw (fake chown on PATH).
# Bootstraps inside a disposable tree so throw echo hooks resolve.
#
test_fs_ownership_set_chown_failure_throws() {
  local fixture bindir status=0 stderr_file

  mkdir -p data/tmp
  fixture="$(mktemp -d "$PWD/data/tmp/own-throw.XXXXXX")" || fail 'mktemp'
  bindir="$(mktemp -d "$PWD/data/tmp/own-bin.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/own-err.XXXXXX")"

  mkdir -p "$fixture/data"
  cp -a asc "$fixture/"
  [[ -f .asc_extensions_ignore ]] && cp .asc_extensions_ignore "$fixture/"

  cat >"$bindir/chown" <<'EOF'
#!/usr/bin/env bash
exit 42
EOF
  chmod +x "$bindir/chown"

  (cd "$fixture" && PATH="$bindir:$PATH" bash -c '
    . asc/bootstrap.sh
    export FS_OWNER=nobody FS_GROUP=nogroup
    # shellcheck disable=SC1091
    . asc/instance/fs_ownership_set.hook.sh
  ') >/dev/null 2>"$stderr_file" || status=$?

  assertEquals "chown failure exits 1: $(cat "$stderr_file")" 1 "$status"
  assertTrue 'stderr mentions chown non-zero' \
    "grep -q 'chown exited with non-zero status (42)' '$stderr_file'"
  assertTrue 'stderr has Aborting' \
    "grep -q 'Aborting' '$stderr_file'"

  rm -rf -- "$fixture" "$bindir" "$stderr_file"
}

##
# fs_perms_set Aborting (1) uses throw (fake chmod on PATH).
# Bootstraps inside a disposable tree so throw echo hooks resolve.
#
test_fs_perms_set_chmod_failure_throws_code_1() {
  local fixture bindir status=0 stderr_file

  mkdir -p data/tmp
  fixture="$(mktemp -d "$PWD/data/tmp/perms-throw.XXXXXX")" || fail 'mktemp'
  bindir="$(mktemp -d "$PWD/data/tmp/perms-bin.XXXXXX")"
  stderr_file="$(mktemp "$PWD/data/tmp/perms-err.XXXXXX")"

  mkdir -p "$fixture/data"
  cp -a asc "$fixture/"
  [[ -f .asc_extensions_ignore ]] && cp .asc_extensions_ignore "$fixture/"
  printf 'x' >"$fixture/.env"

  cat >"$bindir/chmod" <<'EOF'
#!/usr/bin/env bash
exit 7
EOF
  chmod +x "$bindir/chmod"

  (cd "$fixture" && PATH="$bindir:$PATH" bash -c '
    . asc/bootstrap.sh
    export FS_NW_FILES=644 FS_NW_DIRS=755 FS_E_FILES=755 FS_W_DIRS=775 FS_P_FILES=440
    # shellcheck disable=SC1091
    . asc/instance/fs_perms_set.hook.sh
  ') >/dev/null 2>"$stderr_file" || status=$?

  assertEquals "chmod failure on .env exits 1: $(cat "$stderr_file")" 1 "$status"
  assertTrue 'stderr mentions non-zero status 7' \
    "grep -q 'exited with non-zero status (7)' '$stderr_file'"
  assertTrue 'stderr has Aborting (1)' \
    "grep -q 'Aborting (1)' '$stderr_file'"

  rm -rf -- "$fixture" "$bindir" "$stderr_file"
}

##
# setup pre-bootstrap existing-init Aborting (2) retained (throw unavailable).
#
test_setup_requires_uninit_prebootstrap_exit_2() {
  local fixture status=0 stderr_file

  mkdir -p data/tmp
  fixture="$(mktemp -d "$PWD/data/tmp/setup-retain.XXXXXX")" || fail 'mktemp'
  stderr_file="$(mktemp "$PWD/data/tmp/setup-retain-err.XXXXXX")"

  mkdir -p "$fixture/asc/instance"
  cp "$PROJECT_DOCROOT/asc/instance/setup.sh" "$fixture/asc/instance/setup.sh"
  printf 'FIXTURE=1\n' >"$fixture/.env"

  (cd "$fixture" && bash asc/instance/setup.sh) >/dev/null 2>"$stderr_file" \
    || status=$?

  assertEquals 'existing .env forces exit 2' 2 "$status"
  assertTrue 'stderr says uninit is required' \
    "grep -q 'uninit is required' '$stderr_file'"
  assertTrue 'stderr has Aborting (2)' \
    "grep -q 'Aborting (2)' '$stderr_file'"

  rm -rf -- "$fixture" "$stderr_file"
}

##
# post_init warmup banners go through notice; custom HANDLER still fires hooks.
#
test_post_init_warmup_uses_notice() {
  local probe_dir probe_log status=0 stdout_file

  probe_dir="$(mktemp -d "$PWD/data/tmp/post-init-notice.XXXXXX")"
  probe_log="$probe_dir/probe.log"
  stdout_file="$(mktemp "$PWD/data/tmp/post-init-out.XXXXXX")"
  export POST_INIT_NOTICE_PROBE_LOG="$probe_log"

  cat >asc/instance/pre_notice.lifecycleprobe.hook.sh <<'EOF'
#!/usr/bin/env bash
printf 'pre:%s\n' "$ARGS" >>"$POST_INIT_NOTICE_PROBE_LOG"
EOF
  cat >asc/instance/notice.lifecycleprobe.hook.sh <<'EOF'
#!/usr/bin/env bash
printf 'main:%s\n' "$ARGS" >>"$POST_INIT_NOTICE_PROBE_LOG"
echo "$ARGS"
EOF
  cat >asc/instance/post_notice.lifecycleprobe.hook.sh <<'EOF'
#!/usr/bin/env bash
printf 'post:%s\n' "$ARGS" >>"$POST_INIT_NOTICE_PROBE_LOG"
EOF

  assertTrue 'post_init starts with notice warmup' \
    "grep -q 'notice \"Warming up a bunch of ASC hooks cache \.\.\.\"' asc/instance/post_init.hook.sh"
  assertTrue 'post_init ends with notice done' \
    "grep -q 'Warming up a bunch of ASC hooks cache : done' asc/instance/post_init.hook.sh"
  assertFalse 'post_init must not keep echo warmup' \
    "grep -q '^echo \"Warming up' asc/instance/post_init.hook.sh"

  if [[ "$(type -t f_cache_clear)" == 'function' ]]; then
    f_cache_clear >/dev/null 2>&1 || true
  fi

  rm -f data/asc/cache/hooks/*notice*lifecycleprobe* 2>/dev/null || true

  HANDLER=lifecycleprobe notice "Warming up a bunch of ASC hooks cache ..." \
    >"$stdout_file" || status=$?

  assertEquals 'custom notice handler returns 0' 0 "$status"
  assertEquals 'stdout still echoes ARGS' \
    'Warming up a bunch of ASC hooks cache ...' "$(cat "$stdout_file")"
  assertTrue 'pre fired' "grep -q '^pre:' '$probe_log'"
  assertTrue 'main fired' "grep -q '^main:' '$probe_log'"
  assertTrue 'post fired' "grep -q '^post:' '$probe_log'"

  _lifecycle_probe_cleanup
  rm -rf -- "$probe_dir" "$stdout_file"
}

##
# list_extensions invalid filter remains recoverable stderr+return (retained).
#
test_list_extensions_invalid_filter_retained_return() {
  local status=0 stderr_file

  stderr_file="$(mktemp "$PWD/data/tmp/list-ext-err.XXXXXX")"

  # shellcheck disable=SC1091
  . asc/instance/list_extensions.sh
  f_asc_get_extensions 'bogus' 2>"$stderr_file" || status=$?

  assertEquals 'invalid filter returns 1' 1 "$status"
  assertTrue 'stderr names invalid filter' \
    "grep -q \"invalid extensions filter 'bogus'\" '$stderr_file'"

  rm -f -- "$stderr_file"
}

. asc/vendor/shunit2/shunit2
