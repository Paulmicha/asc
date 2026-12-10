#!/usr/bin/env bash

##
# ASC core bootstrap-related tests.
#
# @requires asc/vendor/shunit2
#
# This file may be dynamically executed.
# @see asc/core/test.sh
#
# @example
#   asc/test/asc/bootstrap.test.sh
#

. asc/bootstrap.sh

##
# Are all required ASC core globals successfully initialized ?
#
# @see f_asc_extend()
#
test_asc_has_essential_globals() {
  assertFalse 'Global ASC_SUBJECTS is empty (bootstrap test failed)' "[ -e $ASC_SUBJECTS ]"
  assertFalse 'Global ASC_ACTIONS is empty (bootstrap test failed)' "[ -e $ASC_ACTIONS ]"
  assertFalse 'Global ASC_INC is empty (bootstrap test failed)' "[ -e $ASC_INC ]"
}

##
# Does the 'override' alteration mechanism work ?
#
test_asc_autoload_override_works() {
  local fixture
  local override_flag
  local override_source='asc/test/self.sh'
  local override_path='scripts/asc/override/asc/test/self.sh'

  if ! fixture="$(mktemp -d)"; then
    fail 'could not create override fixture'
    return
  fi
  if ! pushd "$fixture" >/dev/null; then
    rmdir "$fixture"
    fail 'could not enter override fixture'
    return
  fi

  # Test without match.
  override_flag=''
  f_autoload_override "$override_source" 'override_flag="NOK"'
  eval "$inc_override_evaled_code"

  assertEquals 'Missing counterpart leaves the flag empty' '' "$override_flag"

  # Test with match (populates the local override_flag variable).
  mkdir -p "${override_path%/*}"
  cat > "$override_path" <<'EOF'
#!/usr/bin/env bash
override_flag='not-empty'
EOF

  f_autoload_override "$override_source" '# (we have to pass some inoperant code here to carry on with the test)'
  eval "$inc_override_evaled_code"

  assertEquals 'Canonical counterpart sets the flag' 'not-empty' "$override_flag"

  # Extension paths retain the same project-relative prefix, including asc/.
  mkdir -p scripts/asc/override/asc/extensions/compose
  printf '%s\n' "override_flag='extension'" > scripts/asc/override/asc/extensions/compose/compose.inc.sh
  f_autoload_override "$PWD/asc/extensions/compose/compose.inc.sh" ':'
  eval "$inc_override_evaled_code"
  assertEquals 'Absolute extension path resolves its counterpart' 'extension' "$override_flag"

  # A counterpart in the former location must not shadow the original.
  mkdir -p scripts/asc/override/git
  printf '%s\n' "override_flag='legacy'" > scripts/asc/override/git/init.hook.sh
  override_flag=''
  f_autoload_override 'asc/git/init.hook.sh' ':'
  eval "$inc_override_evaled_code"
  assertEquals 'Former override path is not loaded' '' "$override_flag"

  popd >/dev/null
  rm -rf "$fixture"
}

##
# Stamp includes instance identity so a type change is a miss even if ignore
# mtimes are unchanged.
#
test_asc_cache_stamp_includes_instance_identity() {
  local stamp_a=''

  f_asc_cache_stamp_compute 'stamp_a'

  assertTrue 'stamp lists HOST_TYPE' "[[ \"\$stamp_a\" == *HOST_TYPE=${HOST_TYPE}* ]]"
  assertTrue 'stamp lists INSTANCE_TYPE' "[[ \"\$stamp_a\" == *INSTANCE_TYPE=${INSTANCE_TYPE}* ]]"
  assertTrue 'stamp lists STACK_VERSION' "[[ \"\$stamp_a\" == *STACK_VERSION=${STACK_VERSION}* ]]"
  assertTrue 'stamp lists selected extensions-ignore path' '[[ "$stamp_a" == *extensions_ignore=* ]]'
}

##
# Matching stamp must not rewrite primitives cache.
#
test_asc_primitives_cache_stamp_match_skips_extend() {
  local before
  local after

  f_asc_primitives_cache_ensure

  touch -d '2 seconds ago' data/asc/active.sh
  before=$(stat -c '%Y' data/asc/active.sh)

  f_asc_primitives_cache_ensure
  after=$(stat -c '%Y' data/asc/active.sh)

  assertEquals 'warm stamp must not rewrite core/active.sh' "$before" "$after"
}

##
# Ignore-file mtime change must rebuild primitives and wipe hook lookup.
#
test_asc_primitives_cache_ignore_touch_rebuilds_and_wipes_hooks() {
  local before
  local after

  f_asc_primitives_cache_ensure

  mkdir -p data/asc/cache/hook
  echo 'dummy' > data/asc/cache/hook/nftascstmpwipe.sh
  touch -d '2 seconds ago' data/asc/active.sh
  before=$(stat -c '%Y' data/asc/active.sh)

  touch .asc_extensions_ignore

  f_asc_primitives_cache_ensure
  after=$(stat -c '%Y' data/asc/active.sh)

  assertTrue 'ignore touch must rewrite core/active.sh' "[ '$after' -gt '$before' ]"
  assertFalse 'stamp mismatch must wipe cache/hook lookup files' '[ -f data/asc/cache/hook/nftascstmpwipe.sh ]'
}

##
# make cc / cache_clear wipes lookup only; next ensure recreates core cache.
#
test_asc_cache_clear_keeps_globals_and_rebuilds_core() {
  assertTrue 'global.vars.sh present before cc' '[ -f data/asc/globals.sh ]'
  assertTrue 'pivots.mk present before cc' '[ -f data/asc/pivots.mk ]'

  . asc/core/cache_clear.sh

  assertTrue 'cc must keep global.vars.sh' '[ -f data/asc/globals.sh ]'
  assertTrue 'cc must keep pivots.mk' '[ -f data/asc/pivots.mk ]'
  assertTrue 'cc must keep data/asc/active.sh (outside cache)' '[ -f data/asc/active.sh ]'
  assertFalse 'cc must remove data/asc/cache' '[ -e data/asc/cache ]'

  f_asc_primitives_cache_ensure

  assertTrue 'next ensure writes core/active.sh' '[ -f data/asc/active.sh ]'
  assertTrue 'next ensure writes core/stamp' '[ -f data/asc/cache/core/stamp ]'
}

##
# make uninit must purge data/asc/active.sh (relocated outside data/asc/cache).
# Runs the real uninit action in an isolated disposable instance — not a
# source-text check or a manual rm of active.sh in the live checkout.
#
test_asc_uninit_purges_active_sh() {
  local fixture status

  mkdir -p data/tmp
  fixture="$(mktemp -d "$PWD/data/tmp/uninit-active.XXXXXX")" || fail 'mktemp failed'

  mkdir -p "$fixture/data/asc/cache/core"
  cp -a asc "$fixture/"
  [[ -f .asc_extensions_ignore ]] && cp .asc_extensions_ignore "$fixture/"
  printf '%s\n' '#!/usr/bin/env bash' '# fixture primitives cache' \
    > "$fixture/data/asc/active.sh"
  printf '%s\n' 'export STACK_VERSION=v1' > "$fixture/data/asc/globals.sh"
  printf '%s\n' '# fixture pivots' > "$fixture/data/asc/pivots.mk"
  printf '%s\n' 'FIXTURE=1' > "$fixture/.env"
  printf '%s\n' 'fixture-stamp' > "$fixture/data/asc/cache/core/stamp"

  assertTrue 'fixture starts with data/asc/active.sh' \
    "[ -f \"$fixture/data/asc/active.sh\" ]"

  (cd "$fixture" && bash asc/instance/uninit.sh) >"$fixture/uninit.out" 2>&1
  status=$?

  assertEquals "isolated uninit succeeds: $(cat "$fixture/uninit.out")" 0 "$status"
  assertFalse 'isolated uninit removes data/asc/active.sh' \
    "[ -e \"$fixture/data/asc/active.sh\" ]"
  assertFalse 'isolated uninit removes data/asc/globals.sh' \
    "[ -e \"$fixture/data/asc/globals.sh\" ]"
  assertFalse 'isolated uninit removes data/asc/pivots.mk' \
    "[ -e \"$fixture/data/asc/pivots.mk\" ]"
  assertFalse 'isolated uninit removes .env' "[ -e \"$fixture/.env\" ]"
  assertFalse 'isolated uninit clears data/asc/cache' \
    "[ -e \"$fixture/data/asc/cache\" ]"

  # Live checkout must still be warm for later cases in this file.
  assertTrue 'live data/asc/active.sh untouched' '[ -f data/asc/active.sh ]'
  assertTrue 'live data/asc/globals.sh untouched' '[ -f data/asc/globals.sh ]'

  rm -rf "$fixture"
}

##
# yml.inc.sh has one home: ASC_INC (active dir `yml`). Not the kernel block.
# @see docs/plans/2026/09/19-lazy-opt-inc-remaining-core-waves.md
#
test_asc_yml_inc_not_in_kernel_includes() {
  local kernel

  kernel="$(sed -n '/Include ASC core utilities/,/ASC_BS_SKIP_GLOBALS/p' asc/bootstrap.sh)"

  assertFalse 'kernel block must not source yml.inc.sh' \
    "printf '%s' \"$kernel\" | grep -q 'yml/yml.inc.sh'"
}

##
# Kernel utils hub is `asc/core/utils.manual-inc.sh` (not `asc/utils/core_utils.inc.sh`).
#
test_asc_utils_inc_is_kernel_include() {
  local kernel

  kernel="$(sed -n '/Include ASC core utilities/,/ASC_BS_SKIP_GLOBALS/p' asc/bootstrap.sh)"

  assertTrue 'kernel block sources asc/core/utils.manual-inc.sh' \
    "printf '%s' \"$kernel\" | grep -q 'asc/core/utils.manual-inc.sh'"
  assertFalse 'old core_utils.inc.sh path must not remain in kernel block' \
    "printf '%s' \"$kernel\" | grep -q 'core_utils'"
}

##
# Kernel `core.manual-inc.sh`: bootstrap sources it. Discovery must not list
# it on `ASC_INC` (the eager name-match was leftover from `asc/asc` → `asc/core`).
#
test_asc_core_manual_inc_is_kernel_not_on_asc_inc() {
  local kernel
  local inc

  kernel="$(sed -n '/Include ASC core utilities/,/ASC_BS_SKIP_GLOBALS/p' asc/bootstrap.sh)"

  assertTrue 'kernel block sources asc/core/core.manual-inc.sh' \
    "printf '%s' \"$kernel\" | grep -q 'asc/core/core.manual-inc.sh'"
  assertTrue 'core.manual-inc.sh exists' \
    '[ -f asc/core/core.manual-inc.sh ]'
  assertFalse 'old core.inc.sh path must not remain' \
    '[ -f asc/core/core.inc.sh ]'
  inc="$(bash -c '. asc/bootstrap.sh; printf %s "$ASC_INC"')"

  assertFalse 'ASC_INC must not list core.inc.sh' \
    "printf '%s' \"$inc\" | grep -q 'asc/core/core.inc.sh'"
  assertFalse 'ASC_INC must not list core.manual-inc.sh' \
    "printf '%s' \"$inc\" | grep -q 'core.manual-inc.sh'"
}

##
# Wave B emptied kernel `global.inc.sh`; the stub was deleted. Helpers live in
# `asc/core/global.manual-inc.sh` (callers source it).
#
test_asc_global_inc_not_in_kernel_includes() {
  local kernel

  kernel="$(sed -n '/Include ASC core utilities/,/ASC_BS_SKIP_GLOBALS/p' asc/bootstrap.sh)"

  assertFalse 'kernel block must not source global.inc.sh' \
    "printf '%s' \"$kernel\" | grep -q 'global.inc.sh'"
}

##
# After bootstrap, yaml helpers still exist (ASC_INC active-dir name match).
#
test_asc_yml_inc_on_asc_inc_defines_parse() {
  assertTrue 'ASC_INC lists yml.inc.sh' \
    "[[ \" \$ASC_INC \" == *'asc/yml/yml.inc.sh'* ]]"
  assertEquals 'f_yaml_parse is defined' 'function' "$(type -t f_yaml_parse)"
}

##
# Empty `test.inc.sh` was deleted (same as kernel `global.inc.sh`). Helpers live
# in `asc/test/test.opt-inc.sh` with explicit `.`. `test` is not on ASC_INC.
#
test_asc_test_inc_not_on_asc_inc() {
  assertFalse 'empty test.inc.sh must not exist' '[ -f asc/test/test.inc.sh ]'
  local inc

  inc="$(bash -c '. asc/bootstrap.sh; printf %s "$ASC_INC"')"

  assertFalse 'ASC_INC must not list test.inc.sh' \
    "printf '%s' \"$inc\" | grep -q 'asc/test/test.inc.sh'"
}

##
# Wave C: git helpers are not eager. Bare bootstrap must not define them.
# Direct callers source asc/git/git.opt-inc.sh.
#
test_git_helpers_absent_from_bare_bootstrap() {
  local inc
  local kind

  assertFalse 'git.inc.sh must not remain' '[ -f asc/git/git.inc.sh ]'
  assertTrue 'git.opt-inc.sh holds the helpers' '[ -f asc/git/git.opt-inc.sh ]'

  inc="$(bash -c '. asc/bootstrap.sh; printf %s "$ASC_INC"')"

  assertFalse 'ASC_INC must not list git.inc.sh' \
    "printf '%s' \"$inc\" | grep -q 'asc/git/git.inc.sh'"
  kind="$(bash -c '. asc/bootstrap.sh; type -t giw || true')"

  assertNotEquals 'giw must be absent from a bare bootstrap' 'function' "$kind"

  kind="$(bash -c '. asc/bootstrap.sh; . asc/git/git.opt-inc.sh; type -t f_git_wrapper || true')"

  assertEquals 'explicit source defines f_git_wrapper' 'function' "$kind"
}

##
# Cleans up any leftovers from previous tests.
#
# (Internal shunit2 function called after all tests have run.)
#
oneTimeTearDown() {
  local base_dir='scripts'

  rm -rf "$base_dir/complements/test"
}

# Load and run shUnit2.
. asc/vendor/shunit2/shunit2
