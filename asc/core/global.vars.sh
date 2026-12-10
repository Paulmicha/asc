#!/usr/bin/env bash

##
# ASC core global env vars.
#
# This file (and every others named like it in ASC extensions and in the ASC
# customization dir) is used during "instance init" to generate a single script :
#
# data/asc/globals.sh
#
# That script file will contain declarations for every global variables found in
# this project instance as readonly. It is git-ignored and loaded on every
# bootstrap - if it exists, that is if "instance init" was already launched once
# in current project instance.
#
# Unless the "instance init" command is set to bypass prompts, most calls to
# global() will prompt for confirming or replacing default values or for simply
# entering a value if no default is declared. The only exceptions are global
# declarations explicitly providing a value.
#
# @see asc/instance/instance.inc.sh
# @see asc/core/global.manual-inc.sh
# @see asc/bootstrap.sh
#

# 1. Mandatory ASC "core" globals.
global PROJECT_DOCROOT "[default]='$PWD' [help]='Absolute path to project instance. All scripts using ASC *must* be run from this dir. No trailing slash.'"

global DNA "[default]='instance' [help]='A string that is used to distinguish ASC project instances - e.g. between ’instance’ (generic default pivot) and ’mother’ (when working on ASC upstream core files locally). Wether it accepts DSL syntax is still debated - i.e. freeform ’asc://’. Example values (except the default value = instance) : ’mother’, ’home’, ’remote-controller’, ’remote-instance’'"

global DEFAULT_VARIANTS "[default]='DNA STACK_VERSION INSTANCE_TYPE HOST_TYPE' [help]='very generic lower-level hook variants defaults meant as a kind of ’naming & paths design patterns’'"

global STACK_VERSION "[default]=v1 [help]='A string that is used for example when we upgrade one or more services (or the whole stack_arr). See asc/extensions/compose/stack/switch.sh'"

global INSTANCE_TYPE "[default]=dev [help]='E.g. dev, stage, prod... It is used as the default variant for hook calls that do not pass any in args.'"

global PROVISION_USING "[default]=asc [help]='Generic differenciator used by many hooks. It does not have to be explicitly named after the host provisioning tool used. It could be any distinction used as variants in hook implementations.'"

global HOST_TYPE "[default]=local [help]='Idem. E.g. local, remote...'"

global HOST_OS "$(f_host_os)"

# [optional] Provide additional custom makefile includes, and short subjects
# or actions replacements used for generating Makefile task names.
# @see f_make_generate()
# @see f_make_task_name()
# @see Makefile
# @see asc/instance/list_makefiles.sh
. asc/instance/list_makefiles.sh
_asc_make_inc_ext=''
f_asc_extensions_get_makefiles '_asc_make_inc_ext'
global ASC_MAKE_INC "[append]='${_asc_make_inc_ext}'"
unset _asc_make_inc_ext

global ASC_SYNONYMS "[append]='core-cache-clear/cc'"
global ASC_SYNONYMS "[append]='logged-thread/lt'"
global ASC_SYNONYMS "[append]='logged-batch/lb'"
global ASC_SYNONYMS "[append]='logged-chain/lc'"
global ASC_SYNONYMS "[append]='logged-sequence/ls'"
global ASC_SYNONYMS "[append]='logged-loop/ll'"
global ASC_SYNONYMS "[append]='logged-pipe/lp'"
global ASC_SYNONYMS "[append]='lookup-path/pl'"
global ASC_SYNONYMS "[append]='registry/reg'"
global ASC_SYNONYMS "[append]='nested-git/subgit'"
# global ASC_SYNONYMS "[append]='wrapper/bridge'"

# Per-case test registry written by f_make_generate_test_cases() during reinit.
# @see f_make_generate_test_cases() in asc/make/make.inc.sh
# @see f_test_case_cache_load() in asc/test/test.opt-inc.sh
global ASC_TEST_CASE_CACHE "[default]='data/asc/cache/test-cases.sh'"
global ASC_TEST_CASE_ENVS "[default]='local preprod recette prod'"

# 2. ASC "apps" (or components) enforce a naming convention for dynamically
# generated globals var names. Space-separated list. Defaults to "site".
# @see f_instance_init() in asc/instance/instance.inc.sh
global ASC_APPS "[default]='site' [help]='ASC apps allow for example to provide as many compose definitions, domains, etc. as we need. Each app may have its own git repo, its own database(s), etc.'"


# TODO [refacto] ex. ASC_COMPONENTS='site api log proxy'
# -> need to provide the following global vars e.g. via /env.yml :
# TODO [evol] provide defaults to only require specifying overrides in /env.yml
#   - SITE_DOCROOT='site'
#   - SITE_DOCROOT_C='/var/www/html'
#   - SITE_DOMAIN='my-project-site.localhost'
#   - SITE_SERVER_DOCROOT='site/web'
#   - SITE_SERVER_DOCROOT_C='/var/www/html/web'
#   - SITE_SERVICES='cache:varnish front:apache app:drupal db:drush cache:redis index:solr db-dev-tool:adminer'
#   - SITE_FRONT_DOMAIN='my-project-site.localhost:82'
#   - SITE_VARNISH_DOMAIN=$SITE_DOMAIN

# TODO [refacto] wip: instead of e.g. :
#   SITE_SERVICES='cache:varnish front:apache ...'
# we could use :
#   SITE_SERVICES='varnish apache ...'
#   SITE_VARNISH_SERVICE_PRESET='cache'
#   SITE_FRONT_SERVICE_PRESET='front'
#   ...

# TODO [refacto] wip: maybe not worth implementing templates of global vars,
# just comment / explain in e.g. /SPECIMEN.env.yml + provide basic mandatory
# checks on dynamic global var names.

# TODO [refacto] wip: and for mandatory global vars that can have a default
# value automatically generated, use the ':' as separator. E.g. :
# mandatory_globals_arr+=('{{ APP }}_{{ SERVICE }}_DB_ID:{{ APP }}')
# mandatory_globals_arr+=('{{ APP }}_{{ SERVICE }}_DB_DRIVER:mysql')
# @see asc/extensions/builder/templates/services/db/list_mandatory_globals.hook.tpl.sh

# TODO [refacto] wip: ASC_DB_IDS : allow multiple databases per component.
# For now, provided on an opt-in basis like :
# SITE_SERVICES='mysql'
# SITE_MYSQL_SERVICE_PRESET='db'
# SITE_MYSQL_DB_ID='site' # -> default to {{ APP }} + to be automatically
# added to ASC_DB_IDS

# Host-level alias map: $HOME/<plug>_asc.
# Default plug .bash_aliases → $HOME/.bash_aliases_asc.
# Not an instance data dir. $HOME does not have to be an ASC project instance.
# That plug (.bash_aliases, .bashrc, or .profile) sources its own map once.
# - 'ds' is a global ASC shortcut for the DSL,
# - 'ssk' is used to switch between groups of loaded SSH keys,
# - ASC core "git" extension get shortcuts out of the box,
# @see asc/host/shell/write_aliases.sh
global ASC_HOST_SHELL_ALIASES "[default]='ds gu gmp gacp ssk' [help]='Space-separated opt-in list of host-level global shell aliases (mapped to given ASC entry points).'"

# Space-separated project-relative paths that fix-perms must keep executable.
# Core seeds asc/dsl.sh (make dsl). Extensions append custom scripts the same way.
# @see asc/instance/fs_perms_set.hook.sh
# @see f_instance_set_permissions() in asc/instance/instance.inc.sh
global EXECUTABLE_FILES "[append]='asc/dsl.sh'"

# Empty: instance init writes no git hooks. Append hook names to write only those.
# @see asc/git/init.hook.sh
global ASC_GIT_HOOKS_WIRED "[default]='' [help]='Space-separated git hooks to write: pre-commit or asc:pre-commit targets this repo; site:pre-commit targets SITE_DOCROOT. Empty writes none.'"

# TODO see if we want that always wired in by default.
# Currently ASC core uses it to automatically rebuild the table of contents in
# the main README.md
# @see asc/git/pre-commit.git-hook.sh
global ASC_GIT_HOOKS_WIRED "[append]='pre-commit'"
