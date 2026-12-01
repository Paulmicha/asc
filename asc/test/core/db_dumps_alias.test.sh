#!/usr/bin/env bash

##
# Dump-path YAML alias: base_path → dir before globals assign/write.
#
# @requires asc/vendor/shunit2
# @see f_instance_yaml_alias_db_dumps_paths() in asc/instance/instance.inc.sh
# @see Design B in docs/plans/2026/11/30-core-doc-dump-stub-regressions.md
#
# @example
#   bash asc/test/core/db_dumps_alias.test.sh
#

. asc/bootstrap.sh

##
# Trim and return last effective nonempty dump-path value from a globals string.
#
_db_dumps_alias_eff() {
  local haystack="$1"
  local name="$2"
  local part rest bare found=''

  while IFS= read -r part; do
    part="${part#"${part%%[![:space:]]*}"}"
    part="${part%"${part##*[![:space:]]}"}"
    [[ -z "$part" ]] && continue
    case "$part" in
      "global ${name} "*)
        rest="${part#global ${name} }"
        bare="${rest#\"}"; bare="${bare%\"}"
        bare="${bare#\'}"; bare="${bare%\'}"
        if [[ -n "$bare" && "$bare" != '""' && "$rest" != *'('* ]]; then
          found="$bare"
        fi
        ;;
    esac
  done <<< "$(printf '%s\n' "${haystack//;/$'\n'}")"

  printf '%s' "$found"
}

##
# Parse one or more YAML files into yaml_parsed_globals then apply the alias.
#
_db_dumps_alias_from_files() {
  yaml_parsed_sp_init=''
  yaml_parsed_globals=''
  local f
  for f in "$@"; do
    f_instance_yaml_config_parse "$f"
  done
  f_instance_yaml_alias_db_dumps_paths
}

##
# Build a disposable instance, write env.yml payloads, init -y, read .env keys.
#
_db_dumps_alias_fixture_init() {
  local fixture_root="$1"
  shift
  local env_body="$1"
  local local_body="${2:-}"
  local status

  mkdir -p "$fixture_root/data/asc/cache" "$fixture_root/data/tmp" \
    "$fixture_root/.git/hooks"
  cp -a asc "$fixture_root/"
  [[ -f .asc_extensions_ignore ]] && cp .asc_extensions_ignore "$fixture_root/"
  [[ -f Makefile ]] && cp Makefile "$fixture_root/"
  printf '%s\n' "$env_body" > "$fixture_root/env.yml"
  if [[ -n "$local_body" ]]; then
    printf '%s\n' "$local_body" > "$fixture_root/.env-local.yml"
  fi

  (cd "$fixture_root" && bash asc/instance/init.sh -y) \
    >"$fixture_root/init.out" 2>&1
  status=$?
  assertEquals "fixture init succeeds: $(tail -n 40 "$fixture_root/init.out")" 0 "$status"
}

##
# Defaults: no dump keys → alias leaves globals alone; DIR stays core default.
#
test_db_dumps_alias_defaults_no_yaml_keys() {
  yaml_parsed_globals='global INSTANCE_TYPE "dev" ; '
  f_instance_yaml_alias_db_dumps_paths
  assertEquals 'unrelated globals preserved' \
    'global INSTANCE_TYPE "dev" ; ' "$yaml_parsed_globals"
  assertEquals 'no DIR injected without base_path' \
    '' "$(_db_dumps_alias_eff "$yaml_parsed_globals" ASC_DB_DUMPS_DIR)"
}

##
# Legacy-only nonempty base_path / base_path_c alias into dir / dir_c.
#
test_db_dumps_alias_legacy_only_nonempty() {
  local dir="$PWD/data/tmp/db-dumps-alias"
  mkdir -p "$dir"
  cat > "$dir/legacy.yml" <<'EOF'
asc:
  db:
    dumps:
      base_path: data/db-dumps
      base_path_c: /cwt/data/db-dumps
EOF

  _db_dumps_alias_from_files "$dir/legacy.yml"
  assertEquals 'DIR aliases from base_path' \
    'data/db-dumps' "$(_db_dumps_alias_eff "$yaml_parsed_globals" ASC_DB_DUMPS_DIR)"
  assertEquals 'DIR_C aliases from base_path_c' \
    '/cwt/data/db-dumps' "$(_db_dumps_alias_eff "$yaml_parsed_globals" ASC_DB_DUMPS_DIR_C)"
  assertEquals 'BASE_PATH retained' \
    'data/db-dumps' "$(_db_dumps_alias_eff "$yaml_parsed_globals" ASC_DB_DUMPS_BASE_PATH)"
}

##
# Nonempty dir wins over base_path.
#
test_db_dumps_alias_nonempty_dir_wins() {
  local dir="$PWD/data/tmp/db-dumps-alias"
  mkdir -p "$dir"
  cat > "$dir/dir-wins.yml" <<'EOF'
asc:
  db:
    dumps:
      base_path: data/db-dumps
      dir: custom/dumps
      base_path_c: /cwt/data/db-dumps
      dir_c: /custom/dumps
EOF

  _db_dumps_alias_from_files "$dir/dir-wins.yml"
  assertEquals 'DIR keeps nonempty dir' \
    'custom/dumps' "$(_db_dumps_alias_eff "$yaml_parsed_globals" ASC_DB_DUMPS_DIR)"
  assertEquals 'DIR_C keeps nonempty dir_c' \
    '/custom/dumps' "$(_db_dumps_alias_eff "$yaml_parsed_globals" ASC_DB_DUMPS_DIR_C)"
}

##
# Cross-file: earlier dir, later only base_path → keep dir.
#
test_db_dumps_alias_cross_file_keeps_earlier_dir() {
  local dir="$PWD/data/tmp/db-dumps-alias"
  mkdir -p "$dir"
  cat > "$dir/earlier.yml" <<'EOF'
asc:
  db:
    dumps:
      dir: keep/this
EOF
  cat > "$dir/later.yml" <<'EOF'
asc:
  db:
    dumps:
      base_path: data/db-dumps
EOF

  _db_dumps_alias_from_files "$dir/earlier.yml" "$dir/later.yml"
  assertEquals 'earlier nonempty dir wins' \
    'keep/this' "$(_db_dumps_alias_eff "$yaml_parsed_globals" ASC_DB_DUMPS_DIR)"
}

##
# Cross-file: earlier nonempty base_path, later empty dir → alias from base_path.
#
test_db_dumps_alias_cross_file_empty_dir_does_not_block() {
  local dir="$PWD/data/tmp/db-dumps-alias"
  mkdir -p "$dir"
  cat > "$dir/earlier.yml" <<'EOF'
asc:
  db:
    dumps:
      base_path: data/db-dumps
EOF
  cat > "$dir/later.yml" <<'EOF'
asc:
  db:
    dumps:
      dir: ""
EOF

  _db_dumps_alias_from_files "$dir/earlier.yml" "$dir/later.yml"
  assertEquals 'empty later dir aliases from base_path' \
    'data/db-dumps' "$(_db_dumps_alias_eff "$yaml_parsed_globals" ASC_DB_DUMPS_DIR)"
  assertFalse 'malformed empty dir declaration removed' \
    "[[ \"\$yaml_parsed_globals\" == *'ASC_DB_DUMPS_DIR=('* ]]"
}

##
# Init argument nonempty wins over YAML alias (assign_value contract).
#
test_db_dumps_alias_init_arg_wins() {
  local dir="$PWD/data/tmp/db-dumps-alias"
  local p_ascii_asc_db_dumps_dir='arg/wins'
  mkdir -p "$dir"
  cat > "$dir/legacy.yml" <<'EOF'
asc:
  db:
    dumps:
      base_path: data/db-dumps
EOF

  _db_dumps_alias_from_files "$dir/legacy.yml"

  if [[ "$(type -t global)" != function ]]; then
    # shellcheck disable=SC1091
    . asc/core/global.manual-inc.sh
  fi

  unset GLOBALS
  declare -A GLOBALS
  GLOBALS_COUNT=0
  GLOBALS_UNIQUE_NAMES=()
  GLOBALS_UNIQUE_KEYS=()
  GLOBALS_DEFERRED=()
  GLOBALS['.defer-max']=0
  GLOBALS_DRY_RUN=0
  p_ascii_yes=1
  test_asc_global_aggregate=0
  globals_skip_yaml=0
  unset ASC_DB_DUMPS_DIR

  eval "$yaml_parsed_globals"
  assertEquals 'init arg wins over aliased YAML DIR' \
    'arg/wins' "$ASC_DB_DUMPS_DIR"
}

##
# Unrelated quoted values keep bare semicolons through the YAML load + alias path.
#
test_db_dumps_alias_preserves_semicolon_in_unrelated_value() {
  local dir="$PWD/data/tmp/db-dumps-alias"
  mkdir -p "$dir"
  cat > "$dir/semi.yml" <<'EOF'
asc:
  db:
    dumps:
      base_path: data/db-dumps
custom:
  url: "https://example.test/a;b=c"
EOF

  _db_dumps_alias_from_files "$dir/semi.yml"
  assertEquals 'DIR aliases from base_path' \
    'data/db-dumps' "$(_db_dumps_alias_eff "$yaml_parsed_globals" ASC_DB_DUMPS_DIR)"
  assertTrue 'unrelated URL keeps bare semicolon' \
    "[[ \"\$yaml_parsed_globals\" == *'https://example.test/a;b=c'* ]]"
  assertFalse 'alias must not inject spaces around semicolon in URL' \
    "[[ \"\$yaml_parsed_globals\" == *'https://example.test/a ; b=c'* ]]"
}

##
# Disposable init writes DIR / DIR_C into .env and globals.sh (legacy-only YAML).
#
test_db_dumps_alias_fixture_init_writes_env() {
  local fixture
  mkdir -p data/tmp
  fixture="$(mktemp -d "$PWD/data/tmp/db-dumps-alias-init.XXXXXX")"

  _db_dumps_alias_fixture_init "$fixture" "$(cat <<'EOF'
provision_using: compose
host_type: local
instance_type: dev
asc:
  db:
    dumps:
      base_path: data/db-dumps
      base_path_c: /cwt/data/db-dumps
EOF
)"

  assertTrue 'fixture .env exists' "[ -f \"$fixture/.env\" ]"
  assertTrue 'fixture globals.sh exists' "[ -f \"$fixture/data/asc/globals.sh\" ]"
  assertTrue 'DIR in .env' \
    "rg -q '^ASC_DB_DUMPS_DIR=.?data/db-dumps.?' \"$fixture/.env\""
  assertTrue 'DIR_C in .env' \
    "rg -q '^ASC_DB_DUMPS_DIR_C=.?/cwt/data/db-dumps.?' \"$fixture/.env\""
  assertTrue 'DIR in globals.sh' \
    "rg -q 'ASC_DB_DUMPS_DIR=.?data/db-dumps.?' \"$fixture/data/asc/globals.sh\""

  rm -rf -- "$fixture"
}

# Load and run shUnit2.
. asc/vendor/shunit2/shunit2
