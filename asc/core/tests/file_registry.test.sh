#!/usr/bin/env bash

##
# Focused coverage for asc/extensions/file_registry (notice/throw slice D / F1).
#
# mkdir-failure uses a disposable namespace under the configured host registry
# root with a temporary a-w lock (restored in tearDown). FILE_REGISTRY_* is
# readonly after bootstrap, so the path cannot be redirected in-process.
#
# Throw-path coverage uses disposable ASC_ERROR_HANDLER=frprobe pre/main/post hooks with
# trap + tearDown cleanup so bare echo+exit cannot pass.
#
# @requires asc/vendor/shunit2
# @see asc/extensions/file_registry/file_registry.inc.sh
#
# @example
#   bash asc/core/tests/file_registry.test.sh
#

. asc/bootstrap.sh

p_fr_host_root=''
p_fr_host_locked=0
p_fr_fail_ns=''
p_fr_probe_log=''
p_fr_probe_dir=''

_fr_probe_cleanup() {
  rm -f -- \
    asc/instance/pre_error.frprobe.hook.sh \
    asc/instance/error.frprobe.hook.sh \
    asc/instance/post_error.frprobe.hook.sh
  rm -f -- data/asc/cache/hook/s-instance.a-error*frprobe* 2>/dev/null || true
  if [[ -n "${p_fr_probe_dir:-}" && -d "$p_fr_probe_dir" ]]; then
    rm -rf -- "$p_fr_probe_dir"
  fi

  p_fr_probe_dir=''
  p_fr_probe_log=''
  unset FR_PROBE_LOG
}

oneTimeSetUp() {
  p_fr_host_root="$FILE_REGISTRY_HOST_LEVEL_PATH"
  p_fr_fail_ns="slice_d_mkdir_fail_$$"
  mkdir -p "$p_fr_host_root" || return 1
}

oneTimeTearDown() {
  _fr_probe_cleanup
  if [[ "$p_fr_host_locked" -eq 1 && -n "$p_fr_host_root" && -d "$p_fr_host_root" ]]; then
    chmod u+w "$p_fr_host_root" 2>/dev/null || true
    p_fr_host_locked=0
  fi

  if [[ -n "$p_fr_host_root" && -n "$p_fr_fail_ns" ]]; then
    rm -rf -- "${p_fr_host_root}/${p_fr_fail_ns}" 2>/dev/null || true
  fi
}

##
# Host-namespace mkdir failure aborts via throw (status 2 + HANDLER hooks).
#
# Custom HANDLER pre/main/post must fire; bare echo+exit cannot write the probe
# log. Main still echoes ARGS so default Aborting framing stays observable.
#
test_file_registry_mkdir_failure_throws_code_2() {
  local rc=0
  local err_file=''
  local frame_flags=''

  assertTrue 'host registry root must exist' "[[ -d '$p_fr_host_root' ]]"
  assertFalse 'fail namespace must be absent' \
    "[[ -e '${p_fr_host_root}/${p_fr_fail_ns}' ]]"

  err_file="$(mktemp "$PWD/data/tmp/file-registry-err.XXXXXX")"
  p_fr_probe_dir="$(mktemp -d "$PWD/data/tmp/file-registry-probe.XXXXXX")"
  p_fr_probe_log="$p_fr_probe_dir/probe.log"
  export FR_PROBE_LOG="$p_fr_probe_log"
  : >"$p_fr_probe_log"

  cat >asc/instance/pre_error.frprobe.hook.sh <<'EOF'
#!/usr/bin/env bash
printf 'pre:%s\n' "$p_args" >>"$FR_PROBE_LOG"
EOF
  cat >asc/instance/error.frprobe.hook.sh <<'EOF'
#!/usr/bin/env bash
printf 'main:%s\n' "$p_args" >>"$FR_PROBE_LOG"
echo "$p_args" >&2
EOF
  cat >asc/instance/post_error.frprobe.hook.sh <<'EOF'
#!/usr/bin/env bash
printf 'post:%s\n' "$p_args" >>"$FR_PROBE_LOG"
EOF

  trap '_fr_probe_cleanup' EXIT

  if [[ "$(type -t f_cache_clear)" == 'function' ]]; then
    f_cache_clear >/dev/null 2>&1 || true
  fi

  rm -f -- data/asc/cache/hook/s-instance.a-error*frprobe* 2>/dev/null || true

  chmod a-w "$p_fr_host_root"
  p_fr_host_locked=1

  (
    ASC_ERROR_HANDLER='frprobe'
    f_file_registry_get_path 'slice-d-mkdir-fail' "$p_fr_fail_ns"
  ) >/dev/null 2>"$err_file" || rc=$?

  chmod u+w "$p_fr_host_root"
  p_fr_host_locked=0

  assertEquals 'mkdir failure exits 2' 2 "$rc"
  assertTrue 'stderr names file_registry.inc.sh' \
    "grep -q 'file_registry.inc.sh' '$err_file'"
  assertTrue 'stderr mentions failed to create' \
    "grep -q 'failed to create file registry dir' '$err_file'"
  assertTrue 'stderr mentions permission' \
    "grep -q 'permission error' '$err_file'"
  assertTrue 'stderr includes Aborting (2)' \
    "grep -q 'Aborting (2).' '$err_file'"

  # throw ARGS still carry leading/trailing blank lines; mkdir may print first,
  # so require a blank line before Error and a trailing blank (ends with \n\n).
  # Byte check in Python: $(...) would strip a lone trailing newline.
  frame_flags="$(python3 -c \
    'import pathlib,sys; b=pathlib.Path(sys.argv[1]).read_bytes(); print(int(b"\n\nError in" in b or b.startswith(b"\nError in")), int(b.endswith(b"\n\n")))' \
    "$err_file")"
  assertEquals 'throw diagnostic framed with blank lines' '1 1' "$frame_flags"

  # These fail if production regresses to bare echo+exit (no throw dispatch).
  assertTrue 'throw pre hook fired' "grep -q '^pre:' '$p_fr_probe_log'"
  assertTrue 'throw main hook fired' "grep -q '^main:' '$p_fr_probe_log'"
  assertTrue 'throw post hook fired' "grep -q '^post:' '$p_fr_probe_log'"
  assertTrue 'probe p_args name mkdir failure' \
    "grep -q 'failed to create file registry dir' '$p_fr_probe_log'"

  trap - EXIT
  _fr_probe_cleanup
  rm -f -- "$err_file"
}

##
# Existing instance registry dir: sets reg_file_path without fatal feedback.
#
test_file_registry_get_path_instance_sets_reg_file_path() {
  local exit_code=0
  local got_path=''
  local out_file err_file

  out_file="$(mktemp "$PWD/data/tmp/file-registry-out.XXXXXX")"
  err_file="$(mktemp "$PWD/data/tmp/file-registry-err.XXXXXX")"

  (
    f_file_registry_get_path 'slice-d-ok'

    printf '%s' "$reg_file_path"
  ) >"$out_file" 2>"$err_file" || exit_code=$?

  got_path="$(cat "$out_file")"

  assertEquals 'instance get_path must succeed' 0 "$exit_code"
  assertEquals 'stderr empty on success' '' "$(cat "$err_file")"
  assertTrue 'instance registry dir exists' "[[ -d 'data/asc/registry' ]]"
  assertEquals 'reg_file_path points at slug file' \
    'data/asc/registry/.slice-d-ok.reg' "$got_path"

  rm -f -- "$out_file" "$err_file"
}

. asc/vendor/shunit2/shunit2
