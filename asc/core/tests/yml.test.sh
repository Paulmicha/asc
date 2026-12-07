#!/usr/bin/env bash

##
# YAML consumer / integration caller tests (remain under core/test batch until owned).
#
# Parser / writer contract cases live under asc/yml/test/ (make yml-test).
#
# @requires asc/vendor/shunit2
#
# @see asc/core/test.sh
# @see asc/yml/test.sh
#

. asc/bootstrap.sh

oneTimeSetUp() {
  mkdir -p data/tmp/nftascymlhnc data/thread data/asc/software
  # Real software overlay path — backup before consumer rewrite.
  if [[ -f data/asc/software/apps.manifest.local.yml ]]; then
    cp -a data/asc/software/apps.manifest.local.yml \
      data/tmp/nftascymlhnc.apps.manifest.local.yml.bak
  else
    rm -f data/tmp/nftascymlhnc.apps.manifest.local.yml.bak
  fi
}

oneTimeTearDown() {
  rm -rf data/tmp/nftascymlhnc
  rm -f data/thread/nftascymlhnc.yml
  if [[ -f data/tmp/nftascymlhnc.apps.manifest.local.yml.bak ]]; then
    mv -f data/tmp/nftascymlhnc.apps.manifest.local.yml.bak \
      data/asc/software/apps.manifest.local.yml
  else
    rm -f data/asc/software/apps.manifest.local.yml
  fi
}

##
# f_instance_yaml_config_parse consumes parse output without process substitution.
#
test_f_instance_yaml_config_parse() {
  local f='data/tmp/nftascymlhnc/env.yml'
  local yaml_parsed_sp_init=''
  local yaml_parsed_globals=''

  cat > "$f" <<'EOF'
instance_type: nftascymlhnc
host_type: local
EOF

  f_instance_yaml_config_parse "$f"

  assertTrue 'globals declarations produced' "[[ \"$yaml_parsed_globals\" == *'global INSTANCE_TYPE'* ]]"
  assertTrue 'sp_init includes instance type' \
    "[[ \"$yaml_parsed_sp_init\" == *'YAML_INSTANCE_TYPE='* ]]"
}

##
# f_thread_yml_load evals parse output into thread_* vars.
#
test_f_thread_yml_load() {
  local f='data/thread/nftascymlhnc.yml'

  cat > "$f" <<'EOF'
entry: "nftascymlhnc"
status: "idle"
pid: "1"
EOF

  unset thread_entry thread_status thread_pid

  f_thread_yml_load 'nftascymlhnc'

  assertEquals 'thread entry' 'nftascymlhnc' "$thread_entry"
  assertEquals 'thread status' 'idle' "$thread_status"
}

##
# Crontab base templates load via f_yaml_parse output var.
#
test_f_crontab_load_base_templates() {
  . scripts/asc/contrib/asc/crontab/cron/cron.opt-inc.sh
  f_crontab_load_base_templates

  assertEquals 'cron default enabled' 'true' "$cron_tpl_defaults_enabled"
  assertEquals 'cron default wrap' 'lt' "$cron_tpl_defaults_wrap"
}

##
# Software manifests load via f_yaml_parse output var.
#
test_f_software_load_manifests() {
  . asc/extensions/software/host/provision.opt-inc.sh

  mkdir -p data/asc/software
  cat > data/asc/software/apps.manifest.local.yml <<'EOF'
apt_arr:
  - nftascymlhnc-pkg
EOF

  f_software_load_manifests

  assertTrue 'local apt id loaded' \
    "[[ \" \${sw_apt_arr[*]} \" == *' nftascymlhnc-pkg '* ]]"
}

##
# Remote-instances parse pattern (prefix + root keys) without hook lookup.
#
test_f_yaml_parse_remote_instances_pattern() {
  local f='data/tmp/nftascymlhnc/remote_instances.yml'
  local parsed_yaml_remotes=''

  cat > "$f" <<'EOF'
dev:
  host: 1.2.3.4
  domain: dev.example.com
EOF

  f_yaml_parse "$f" 'ascri_' 'parsed_yaml_remotes'
  eval "$parsed_yaml_remotes"
  f_yaml_get_root_keys "$f"

  assertEquals 'remote id' 'dev' "${yaml_keys_arr[0]}"
  assertEquals 'host' '1.2.3.4' "$ascri_dev_host"
  assertEquals 'domain' 'dev.example.com' "$ascri_dev_domain"
}

##
# DrupalWT sites parse pattern (memoized assignment string).
#
test_f_yaml_parse_dwt_sites_pattern() {
  local f='data/tmp/nftascymlhnc/sites.yml'
  local sites_parsed_yaml_str=''
  local dwt_vars_prefix='dwt_sites_'

  cat > "$f" <<'EOF'
alpha:
  dir: web/sites/alpha
EOF

  f_yaml_parse "$f" "$dwt_vars_prefix" 'sites_parsed_yaml_str'
  eval "$sites_parsed_yaml_str"

  assertEquals 'site dir' 'web/sites/alpha' "$dwt_sites_alpha_dir"
}

##
# reinit.sh / monitor.hook.sh prefix patterns.
#
test_f_yaml_parse_reinit_and_monitor_prefixes() {
  local envf='data/tmp/nftascymlhnc/reinit-env.yml'
  local hostf='data/tmp/nftascymlhnc/host-index.yml'
  local parsed=''

  cat > "$envf" <<'EOF'
stack_version: nftascymlhnc
asc_apps: site
EOF

  f_yaml_parse "$envf" 'yaml_' 'parsed'
  eval "$parsed"

  assertEquals 'reinit stack_version' 'nftascymlhnc' "$yaml_stack_version"
  assertEquals 'reinit asc_apps' 'site' "$yaml_asc_apps"

  cat > "$hostf" <<'EOF'
docroot: /tmp/nftascymlhnc
entry: nftascymlhnc
pid: "9"
status: running
EOF
  parsed=''
  f_yaml_parse "$hostf" 'thread_host_' 'parsed'
  eval "$parsed"

  assertEquals 'monitor docroot' '/tmp/nftascymlhnc' "$thread_host_docroot"
  assertEquals 'monitor entry' 'nftascymlhnc' "$thread_host_entry"
}

. asc/vendor/shunit2/shunit2
