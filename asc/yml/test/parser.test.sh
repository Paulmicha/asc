#!/usr/bin/env bash

##
# YAML parser / writer contract tests (yml-test pilot).
#
# @requires asc/vendor/shunit2
#
# @see asc/yml/test.sh
#

. asc/bootstrap.sh

oneTimeSetUp() {
  mkdir -p data/tmp/nftascymlparser
}

oneTimeTearDown() {
  rm -rf data/tmp/nftascymlparser
}

##
# Sample YAML matching the f_yaml_parse() docblock (maps + simple list).
#
_f_test_write_sample_yml() {
  cat > "$1" <<'EOF'
site:
  all: default-sites.txt
  new: new-sites.txt
urls:
  - preprod.example.com
  - example.com
EOF
}

##
# f_yaml_parse writes assignment text via printf -v (no caller capture).
#
test_f_yaml_parse_printf_v() {
  local f='data/tmp/nftascymlparser/sample.yml'
  local parsed=''

  _f_test_write_sample_yml "$f"
  f_yaml_parse "$f" 'conf_' 'parsed'

  assertTrue 'printf -v should populate output var' "[[ -n \"$parsed\" ]]"
  assertTrue 'should emit prefixed scalar assignment' \
    "[[ \"$parsed\" == *'conf_site_all='* ]]"
  assertTrue 'should emit list += assignment' \
    "[[ \"$parsed\" == *'conf_urls+='* ]]"

  eval "$parsed"

  assertEquals 'site.all' 'default-sites.txt' "$conf_site_all"
  assertEquals 'urls[0]' 'preprod.example.com' "${conf_urls[0]}"
  assertEquals 'urls[1]' 'example.com' "${conf_urls[1]}"
}

##
# Omitting the output var still prints to stdout (compat).
#
test_f_yaml_parse_stdout_fallback() {
  local f='data/tmp/nftascymlparser/sample.yml'
  local out

  _f_test_write_sample_yml "$f"
  out="$(f_yaml_parse "$f" 'conf_')"

  assertTrue 'stdout fallback should emit assignments' \
    "[[ \"$out\" == *'conf_site_all='* ]]"
}

##
# f_yaml_get_root_keys + f_yaml_get_keys (parsed string from printf -v).
#
test_f_yaml_get_keys() {
  local f='data/tmp/nftascymlparser/sample.yml'
  local parsed=''

  _f_test_write_sample_yml "$f"

  f_yaml_get_root_keys "$f"
  assertTrue 'root key site' "[[ \" \${yaml_keys_arr[*]} \" == *' site '* ]]"
  assertTrue 'root key urls' "[[ \" \${yaml_keys_arr[*]} \" == *' urls '* ]]"

  f_yaml_parse "$f" 'conf_' 'parsed'
  f_yaml_get_keys "$parsed" 'conf_site_'

  assertEquals 'level-1 site keys' 'all' "${yaml_keys_arr[0]}"
  assertTrue 'site.new present' "[[ \" \${yaml_keys_arr[*]} \" == *' new '* ]]"
}

##
# f_yaml_escape_double + f_yaml_write round-trip through f_yaml_parse.
#
test_f_yaml_write_roundtrip() {
  local f='data/tmp/nftascymlparser/write.yml'
  local parsed=''
  local yaml_escaped=''

  f_yaml_escape_double 'say "hi"' 'yaml_escaped'
  assertEquals 'escape double quotes' 'say \"hi\"' "$yaml_escaped"

  declare -A y_sc_dict=([entry]='nftascymlparser' [status]='running')
  local y_keys_arr=(entry status)
  local y_tree_arr=('123:bash' '1:systemd')

  f_yaml_write "$f" y_sc_dict y_keys_arr tree y_tree_arr

  f_yaml_parse "$f" 'rt_' 'parsed'
  eval "$parsed"

  rt_entry="${rt_entry#\"}"
  rt_entry="${rt_entry%\"}"
  rt_tree[0]="${rt_tree[0]#\"}"
  rt_tree[0]="${rt_tree[0]%\"}"
  rt_tree[1]="${rt_tree[1]#\"}"
  rt_tree[1]="${rt_tree[1]%\"}"

  assertEquals 'written entry' 'nftascymlparser' "$rt_entry"
  assertEquals 'written tree[0]' '123:bash' "${rt_tree[0]}"
  assertEquals 'written tree[1]' '1:systemd' "${rt_tree[1]}"
}

##
# No remaining $(f_yaml_parse …) capture subshells in ASC code.
#
test_f_yaml_parse_no_caller_capture_subshell() {
  local hits
  hits="$(rg -n --glob '!**/docs/plans/**' --glob '!**/vendor/**' --glob '!**/data/**' \
    --glob '!**/parser.test.sh' '\$\(f_yaml_parse|< <\(f_yaml_parse' . || true)"
  assertEquals 'callers must use printf -v output var, not $(f_yaml_parse)' '' "$hits"
}

##
# A failed parser pipeline must not be masked by its last command.
#
test_f_yaml_parse_propagates_pipeline_failure() {
  local status

  ( parse_yaml() { false | true; }; f_yaml_parse ignored prefix parsed )
  status=$?
  assertNotEquals 'output-variable parsing propagates pipeline failure' 0 "$status"

  ( parse_yaml() { false | true; }; f_yaml_parse ignored prefix )
  status=$?
  assertNotEquals 'stdout parsing propagates pipeline failure' 0 "$status"
}

. asc/vendor/shunit2/shunit2
