#!/usr/bin/env bash

##
# Instance-related utility functions.
#
# This file is sourced during core ASC bootstrap.
# @see asc/bootstrap.sh
#
# Convention : functions names are all prefixed by "f".
#

##
# Instance initialization process ("instance init").
#
# This is the first action to execute in any project instance in order to make
# ASC useful. It generates readonly global (env) vars, optional Git hooks
# implementations, convenience "make" shortcuts for all subjects & actions, etc.
#
# @see f_global_aggregate()
# @see f_global_write() in asc/core/global_write.sh
# @see f_make_generate() in asc/make/generate.sh
#
# Default values :
# @see asc/core/global.vars.sh
#
# Gotcha : when calling this function in an already initialized instance, given
# its design, every 'append' type globals values would pile-up, creating
# duplicate values. Workaround :
# @see asc/instance/reinit.sh
#
# @example
#   # Calling this script without any arguments will use prompts in terminal
#   # to provide values for every globals.
#   f_instance_init
#
#   # Initializes an instance of type 'dev', host type 'local', provisionned
#   # using 'ansible', with apps 'site api', without prompts (-y flag).
#   # Each app may provide its own clone.hook.sh to create its repository.
#   f_instance_init \
#     -n 'instance' \
#     -t 'dev' \
#     -h 'local' \
#     -p 'ansible' \
#     -s 'asc_dev' \
#     -a 'site api' \
#     -y
#
# @param -o String : absolute path to project docroot (PROJECT_DOCROOT).
# @param -n String : DNA global value.
# @param -s String : STACK_VERSION global value.
# @param -a String : ASC_APPS space-separated list.
# @param -h String : HOST_TYPE global value.
# @param -t String : INSTANCE_TYPE global value.
# @param -p String : PROVISION_USING global value.
# @param -y Boolean (flag) : bypass interactive prompts (use defaults).
# @param -r Boolean (flag) : dry run (aggregate and debug without writing).
#
f_instance_init() {
  local app=''

  # Absolute path to project docroot.
  local p_ascii_project_docroot=''

  # Distinguishes ASC project instances (default DEFAULT_VARIANTS first entry).
  local p_ascii_dna=''

  # Stack version allows stack upgrades (e.g. switching compose files_arr).
  local p_ascii_stack_version=''

  # Space-separated list of "apps" of components (e.g. 'site api cas').
  local p_ascii_apps=''

  # Host type usually is 'local' or 'remote'.
  local p_ascii_host_type=''

  # Instance type usually is 'dev' or 'prod'.
  local p_ascii_instance_type=''

  # Some variants may play on the provisionning tool, if any (i.e. docker
  # compose).
  local p_ascii_provision_using=''

  # Flag to bypass interactive terminal prompts (input and/or confirmation).
  local p_ascii_yes=0

  # Flag to test the aggregation process without writing anything.
  local p_ascii_dry_run=0

  # Reads values optionally provided in YAML files placed in PROJECT_DOCROOT.
  # - yaml_parsed_sp_init contains a subset of vars - the default values,
  #   overridable via arguments to this function. This allows reinits that
  #   switch from e.g. instance type : dev to prod, without having to pass in
  #   all the values everytime (things unlinkely to change may be reused).
  # - yaml_parsed_globals contains all vars. The globals aggregation process
  #   favors YAML values over declarations using the "gobal.vars.sh" system in
  #   case of (intentional) collision - i.e. to override default global values
  #   provided by extensions.
  yaml_parsed_sp_init=''
  yaml_parsed_globals=''

  # TODO [evol] also allow asc.$STACK_VERSION.yml (+ 1 pass) ?
  if [[ -f "env.yml" ]] || [[ -f ".env-local.yml" ]]; then
    if [[ -f "env.yml" ]]; then
      f_instance_yaml_config_parse "env.yml"
    fi

    if [[ -f ".env-local.yml" ]]; then
      f_instance_yaml_config_parse ".env-local.yml"
    fi

    if [[ -n "$yaml_parsed_sp_init" ]]; then
      # This will evaluate variables declarations following the convention in :
      # @see f_yaml_parse() in asc/utilities/yaml.sh
      eval "$yaml_parsed_sp_init"

      # 1. Deal with hardcoded variable names used by ASC core. Some are needed
      # for the globals aggregation process (e.g. values depending on instance
      # type - dev, prod, or dependening on stack version, etc).
      if [[ -n "$YAML_PROJECT_DOCROOT" ]]; then
        p_ascii_project_docroot="$YAML_PROJECT_DOCROOT"
      fi

      if [[ -n "$YAML_DNA" ]]; then
        p_ascii_dna="$YAML_DNA"
      fi

      if [[ -n "$YAML_STACK_VERSION" ]]; then
        p_ascii_stack_version="$YAML_STACK_VERSION"
      fi

      if [[ -n "$YAML_ASC_APPS" ]]; then
        p_ascii_apps="$YAML_ASC_APPS"
      fi

      if [[ -n "$YAML_HOST_TYPE" ]]; then
        p_ascii_host_type="$YAML_HOST_TYPE"
      fi

      if [[ -n "$YAML_INSTANCE_TYPE" ]]; then
        p_ascii_instance_type="$YAML_INSTANCE_TYPE"
      fi

      if [[ -n "$YAML_PROVISION_USING" ]]; then
        p_ascii_provision_using="$YAML_PROVISION_USING"
      fi
    fi
  fi

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -o) p_ascii_project_docroot="$2"; shift 2;;
      -n) p_ascii_dna="$2"; shift 2;;
      -s) p_ascii_stack_version="$2"; shift 2;;
      -a) p_ascii_apps="$2"; shift 2;;
      -h) p_ascii_host_type="$2"; shift 2;;
      -t) p_ascii_instance_type="$2"; shift 2;;
      -p) p_ascii_provision_using="$2"; shift 2;;
      -y) p_ascii_yes=1; shift 1;;
      -r) p_ascii_dry_run=1; shift 1;;
      -*) echo "Error in $BASH_SOURCE line $LINENO: unknown option: $1" >&2; return;;
      *) echo "Notice in $BASH_SOURCE line $LINENO: unsupported unnamed argument: $1" >&2; shift 1;;
    esac
  done

  if [[ -n "$p_ascii_project_docroot" ]]; then
    PROJECT_DOCROOT="$p_ascii_project_docroot"
  fi

  if [[ -n "$p_ascii_dna" ]]; then
    DNA="$p_ascii_dna"
  fi

  if [[ -n "$p_ascii_stack_version" ]]; then
    STACK_VERSION="$p_ascii_stack_version"
  fi

  if [[ -n "$p_ascii_apps" ]]; then
    ASC_APPS="$p_ascii_apps"

    # for app in $ASC_APPS; do
    #   # "YAML_${app}_DOCROOT"
    #   # "YAML_${app}_DOMAIN"
    #   # "YAML_${app}_GIT_ORIGIN"
    #   # "YAML_${app}_SERVER_DOCROOT"
    #   if [[ -n "YAML_${app}_DOCROOT" ]]; then
    #   fi
    # done
  fi

  if [[ -n "$p_ascii_host_type" ]]; then
    HOST_TYPE="$p_ascii_host_type"
  fi

  if [[ -n "$p_ascii_instance_type" ]]; then
    INSTANCE_TYPE="$p_ascii_instance_type"
  fi

  if [[ -n "$p_ascii_provision_using" ]]; then
    PROVISION_USING="$p_ascii_provision_using"
  fi

  # Debug.
  # echo "step 1 (after yaml_parsed_sp_init + optional args override passed to f_instance_init()) :"
  # echo "  ASC_APPS = $ASC_APPS"

  # (Re)start global vars aggregation.
  unset GLOBALS
  declare -A GLOBALS
  GLOBALS_COUNT=0
  GLOBALS_UNIQUE_NAMES=()
  GLOBALS_UNIQUE_KEYS=()
  GLOBALS_DEFERRED=()
  GLOBALS['.defer-max']=0

  # Load default ASC 'core' globals.
  # These contain paths required for aggregating env vars and services.
  # `global()` lives in opt-inc; source before env/global.vars.sh (not a subject).
  if [[ "$(type -t global)" != function ]]; then
    # shellcheck disable=SC1091
    . asc/core/global.manual-inc.sh
  fi
  . asc/core/global.vars.sh

  # Any global vars defined in YAML takes precedence. Use the dynamic lookup now
  # that we have values for HOST_TYPE and INSTANCE_TYPE (for variants).
  yaml_parsed_sp_init=''
  yaml_parsed_globals=''

  f_instance_yaml_config_load

  if [[ -n "$yaml_parsed_globals" ]]; then
    eval "$yaml_parsed_globals" || throw "  Aborting(1)"
  fi

  # Debug.
  # echo "step 2 (after yaml_parsed_globals) :"
  # echo "  ASC_APPS = $ASC_APPS"

  # Normal process runs after YAML globals.
  f_global_aggregate 'skip-core'

  # Debug.
  # echo "step 3 (after f_global_aggregate()) :"
  # echo "  ASC_APPS = $ASC_APPS"

  # If used, loop through ASC_APPS.
  # Default to 'app' otherwise.
  local subject
  local subjects='app'

  if [[ -n "$ASC_APPS" ]]; then
    subjects="$ASC_APPS"
  fi

  # If we want to test instance init (when "dry run" flag is set), nothing is
  # written and hooks are replaced by a prefixed variant.
  if [[ $p_ascii_dry_run -eq 1 ]]; then
    . asc/core/global_debug.sh

    f_global_debug

    for subject in $subjects; do
      hook -s "$subjects" -a 'clone' -v 'STACK_VERSION HOST_TYPE INSTANCE_TYPE' -p 'dry_run'
    done

    hook -a 'init' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE' -p 'dry_run'
    hook -s "$subjects instance" -a 'ensure_dirs_exist' -p 'dry_run'

    return
  fi

  . asc/core/global_write.sh

  f_global_write

  if [[ "$(type -t f_make_generate)" != function ]]; then
    # shellcheck disable=SC1091
    . asc/make/generate.sh
  fi

  f_make_generate

  # Trigger instance init (optional) extra processes.
  hook -p 'pre' -a 'init'

  for subject in $subjects; do
    hook_ms -s "$subject" -a 'clone' -v 'STACK_VERSION HOST_TYPE INSTANCE_TYPE' || return $?
  done

  hook -a 'init' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

  # Make sure every writeable folders potentially git-ignored gets created
  # before attempting to (re)set their permissions (see below).
  hook -s "$subjects instance" -a 'ensure_dirs_exist'

  # (Re)set file system permissions.
  f_instance_set_permissions

  # Update local active tree data sidecar.
  asc/instance/tree/write.sh || throw \
    "Error in $BASH_SOURCE line $LINENO: tree-write failed."

  # Trigger post-init (optional) extra processes.
  hook -p 'post' -a 'init'
}

##
# Loads env.yml config files (+ variants) and converts them into declarations.
#
# @requires the following variables in calling scope :
# @var yaml_parsed_sp_init
# @var yaml_parsed_globals
#
# @see f_instance_init()
# @see f_instance_yaml_config_parse()
#
# To verify which files can be used (besides ".env-local.yml" in this project
# instance's docroot folder $PROJECT_DOCROOT + its variants) and check which one
# will be used - the most specific, run :
# $ hook -s 'instance' -a 'env' -c 'yml' \
#   -v 'STACK_VERSION HOST_TYPE INSTANCE_TYPE' \
#   -t -r -d
#
# @example
#   yaml_parsed_sp_init=''
#   yaml_parsed_globals=''
#   f_instance_yaml_config_load
#   # -> Usage 1 - special args override for f_instance_init() :
#   eval "$yaml_parsed_sp_init"
#   echo "$YAML_SERVER_DOCROOT"
#   echo "$YAML_APP_DOCROOT"
#   echo "$YAML_APP_GIT_ORIGIN"
#   # -> Usage 2 - globals declarations :
#   eval "$yaml_parsed_globals"
#
f_instance_yaml_config_load() {
  local instance_yaml_config_file
  local instance_yaml_config_root_files

  # Start by looking for any declarations in ASC dirs (with variants).
  hook_dry_run_matches=''

  # make hook-debug s:instance a:env c:yml v:STACK_VERSION HOST_TYPE INSTANCE_TYPE
  hook -s 'instance' -a 'env' -c 'yml' -v 'STACK_VERSION HOST_TYPE INSTANCE_TYPE' -t -r

  for instance_yaml_config_file in $hook_dry_run_matches; do
    f_instance_yaml_config_parse "$instance_yaml_config_file"
  done

  # Also support PROJECT_DOCROOT env.yml files variations, as well as local,
  # git-ignored declarations in PROJECT_DOCROOT (last loaded take precedence).
  instance_yaml_config_root_files="env.$HOST_TYPE.yml
env.$INSTANCE_TYPE.yml
env.$STACK_VERSION.yml
env.$HOST_TYPE.$INSTANCE_TYPE.yml
env.$STACK_VERSION.$HOST_TYPE.yml
env.$STACK_VERSION.$INSTANCE_TYPE.yml
env.$STACK_VERSION.$HOST_TYPE.$INSTANCE_TYPE.yml
.env-local.yml
.env-local.$HOST_TYPE.yml
.env-local.$INSTANCE_TYPE.yml
.env-local.$STACK_VERSION.yml
.env-local.$HOST_TYPE.$INSTANCE_TYPE.yml
.env-local.$STACK_VERSION.$HOST_TYPE.yml
.env-local.$STACK_VERSION.$INSTANCE_TYPE.yml
.env-local.$STACK_VERSION.$HOST_TYPE.$INSTANCE_TYPE.yml"

  for instance_yaml_config_file in $instance_yaml_config_root_files; do
    if [[ -f "$instance_yaml_config_file" ]]; then
      f_instance_yaml_config_parse "$instance_yaml_config_file"
    fi
  done

  # Legacy dump base_path → operative dir before globals assign/write.
  f_instance_yaml_alias_db_dumps_paths
}

##
# Alias YAML dump base_path keys into operative dir keys.
#
# After all YAML layers are loaded into yaml_parsed_globals, rewrite so that
# ASC_DB_DUMPS_DIR / DIR_C use the last effective nonempty dir / dir_c value;
# when those are absent or empty, nonempty base_path / base_path_c are aliased
# in. Empty or malformed dir declarations are dropped so they do not block the
# alias or core defaults (and so empty quoted YAML cannot leave a non-evalable
# declaration in the aggregate string).
#
# Operative precedence remains: nonempty init argument (see
# f_global_assign_value), then this YAML effective value, else the core default
# from asc/extensions/db/global.vars.sh.
#
# @requires yaml_parsed_globals in calling scope (may be empty)
#
# @see f_instance_yaml_config_load()
# @see f_global_assign_value() in asc/core/global.manual-inc.sh
#
f_instance_yaml_alias_db_dumps_paths() {
  [[ -z "$yaml_parsed_globals" ]] && return 0

  local rebuilt=''
  local part
  local rest
  local bare
  local eff_dir=''
  local eff_dir_c=''
  local eff_base=''
  local eff_base_c=''
  local decls=''
  local chunk=''
  local buf="$yaml_parsed_globals"
  local len=${#buf}
  local i
  local c
  local in_squote=0
  local in_dquote=0

  # Split on the declaration separator " ; " only outside quotes so values
  # that contain bare semicolons (URLs, credentials, etc.) stay intact.
  for (( i = 0; i < len; i++ )); do
    c="${buf:i:1}"

    if (( !in_squote && !in_dquote )) && [[ "${buf:i:3}" == ' ; ' ]]; then
      decls+="$chunk"$'\n'
      chunk=''
      i=$((i + 2))
      continue
    fi

    if [[ "$c" == '"' && $in_squote -eq 0 ]]; then
      if [[ $in_dquote -eq 1 && i -gt 0 && "${buf:i-1:1}" == '\' ]]; then
        :
      else
        in_dquote=$((1 - in_dquote))
      fi
    elif [[ "$c" == "'" && $in_dquote -eq 0 ]]; then
      in_squote=$((1 - in_squote))
    fi

    chunk+="$c"
  done

  [[ -n "$chunk" ]] && decls+="$chunk"$'\n'

  while IFS= read -r part; do
    part="${part#"${part%%[![:space:]]*}"}"
    part="${part%"${part##*[![:space:]]}"}"
    [[ -z "$part" ]] && continue

    # Match longer key names before their prefixes (DIR_C before DIR, etc.).
    # Also drop the malformed "NAME=(" form produced by empty quoted YAML.
    case "$part" in
      'global ASC_DB_DUMPS_DIR_C='*)
        # Empty/malformed YAML leaf — treat as absent.
        ;;
      'global ASC_DB_DUMPS_DIR_C '*)
        rest="${part#global ASC_DB_DUMPS_DIR_C }"
        bare="${rest#\"}"; bare="${bare%\"}"
        bare="${bare#\'}"; bare="${bare%\'}"
        if [[ -n "$bare" && "$bare" != '""' && "$rest" != *'('* ]]; then
          eff_dir_c="$rest"
        fi
        ;;
      'global ASC_DB_DUMPS_DIR='*)
        ;;
      'global ASC_DB_DUMPS_DIR '*)
        rest="${part#global ASC_DB_DUMPS_DIR }"
        bare="${rest#\"}"; bare="${bare%\"}"
        bare="${bare#\'}"; bare="${bare%\'}"
        if [[ -n "$bare" && "$bare" != '""' && "$rest" != *'('* ]]; then
          eff_dir="$rest"
        fi
        ;;
      'global ASC_DB_DUMPS_BASE_PATH_C='*)
        ;;
      'global ASC_DB_DUMPS_BASE_PATH_C '*)
        rest="${part#global ASC_DB_DUMPS_BASE_PATH_C }"
        bare="${rest#\"}"; bare="${bare%\"}"
        bare="${bare#\'}"; bare="${bare%\'}"
        if [[ -n "$bare" && "$bare" != '""' && "$rest" != *'('* ]]; then
          eff_base_c="$rest"
        fi
        rebuilt+="$part ; "
        ;;
      'global ASC_DB_DUMPS_BASE_PATH='*)
        ;;
      'global ASC_DB_DUMPS_BASE_PATH '*)
        rest="${part#global ASC_DB_DUMPS_BASE_PATH }"
        bare="${rest#\"}"; bare="${bare%\"}"
        bare="${bare#\'}"; bare="${bare%\'}"
        if [[ -n "$bare" && "$bare" != '""' && "$rest" != *'('* ]]; then
          eff_base="$rest"
        fi
        rebuilt+="$part ; "
        ;;
      *)
        rebuilt+="$part ; "
        ;;
    esac
  done <<< "$decls"

  [[ -z "$eff_dir" && -n "$eff_base" ]] && eff_dir="$eff_base"
  [[ -z "$eff_dir_c" && -n "$eff_base_c" ]] && eff_dir_c="$eff_base_c"

  [[ -n "$eff_dir" ]] && rebuilt+="global ASC_DB_DUMPS_DIR $eff_dir ; "
  [[ -n "$eff_dir_c" ]] && rebuilt+="global ASC_DB_DUMPS_DIR_C $eff_dir_c ; "

  yaml_parsed_globals="$rebuilt"
}

##
# Converts given YAML config file into declarations code (for eval).
#
# Does not support lists for now.
#
# @requires the following variables in calling scope :
# @var yaml_parsed_sp_init
# @var yaml_parsed_globals
#
# @see f_instance_init()
# @see f_instance_yaml_config_load()
#
# For details on the syntax used to determine variable names from the YAML file
# contents :
# @see f_yaml_parse() in asc/utilities/yaml.sh
#
# @example
#   yaml_parsed_sp_init=''
#   yaml_parsed_globals=''
#   f_instance_yaml_config_parse ./env.yml
#   # -> Usage 1 - special args override for f_instance_init() :
#   eval "$yaml_parsed_sp_init"
#   echo "$YAML_SERVER_DOCROOT"
#   echo "$YAML_APP_DOCROOT"
#   echo "$YAML_APP_GIT_ORIGIN"
#   # -> Usage 2 - globals declarations :
#   eval "$yaml_parsed_globals"
#
f_instance_yaml_config_parse() {
  local yaml_config_filepath="$1"
  local parsed_line=''
  local parsed_var=''
  local parsed_var_leaf=''
  local parsed_val=''
  local parsed_asc_apps=''
  local parsed_yaml_str=''
  local app=''

  if [[ ! -f "$yaml_config_filepath" ]]; then
    echo >&2
    echo "Error in f_instance_yaml_config_parse() - $BASH_SOURCE line $LINENO: given file path '$yaml_config_filepath' does not exist or is not accessible." >&2
    echo "-> Aborting (1)." >&2
    echo >&2
    return 1
  fi

  # Debug.
  # echo "u_instance_yaml_config_parse('$yaml_config_filepath')"

  # TODO [evol] support lists (convert to [append] in globals declarations) ?
  f_yaml_parse "$yaml_config_filepath" 'yaml_' 'parsed_yaml_str'
  while IFS= read -r parsed_line _; do
    parsed_val="$(echo "$parsed_line" | awk -F '[()]' '{print $2}')"
    parsed_var_leaf="=${parsed_line#*=}"
    parsed_var="${parsed_line%$parsed_var_leaf}"
    f_str_uppercase "$parsed_var" 'parsed_var'

    # The "asc apps" entry should be at the beginning.
    # Idem for the remaining "core" variants.
    case "$parsed_var" in
      'YAML_ASC_APPS')
        yaml_parsed_sp_init+="$parsed_var='$parsed_val' ; "
        parsed_asc_apps="$parsed_val"

        # Debug.
        # echo "  SP init 1 : $parsed_var='$parsed_val' ; "

        # continue
        ;;

      'YAML_DNA'|'YAML_STACK_VERSION'|'YAML_HOST_TYPE'|'YAML_INSTANCE_TYPE'|'YAML_PROVISION_USING'|'YAML_PROJECT_DOCROOT')
        yaml_parsed_sp_init+="$parsed_var=$parsed_val ; "
        ;;
    esac

    if [[ -n "$parsed_asc_apps" ]]; then
      for app in $parsed_asc_apps; do
        case "$parsed_var" in
          "YAML_${app}_DOCROOT"|"YAML_${app}_DOMAIN"|"YAML_${app}_GIT_ORIGIN"|"YAML_${app}_SERVER_DOCROOT")
          yaml_parsed_sp_init+="$parsed_var=$parsed_val ; "

          # Debug.
          # echo "  SP init 2 : $parsed_var='$parsed_val' ; "

          # continue 2
        esac
      done
    fi

    parsed_var="${parsed_var#'YAML_'}"

    # Debug.
    # echo "parsed_line = '$parsed_line'"
    # echo "parsed_var_leaf = '$parsed_var_leaf'"
    # echo "parsed_var = '$parsed_var'"
    # echo "parsed_val = '$parsed_val'"
    # case "$parsed_var" in 'ASC_APPS')
    #   echo "  global $parsed_var $parsed_val ; "
    # esac

    # Trim any ' or " prefix + suffix manually here.
    # parsed_val="${parsed_val%\'}"
    # parsed_val="${parsed_val#\'}"
    # parsed_val="${parsed_val%\"}"
    # parsed_val="${parsed_val#\"}"

    # Escape single quotes in a way that does not break the shell.
    # @link https://stackoverflow.com/a/1250279/2592338
    # parsed_val="${parsed_val//\'/\'\"\'\"\'}"

    yaml_parsed_globals+="global $parsed_var $parsed_val ; "

  done <<< "$parsed_yaml_str"
}

##
# (Re)sets filesystem permissions.
#
# This chain of hooks is meant for extensions (+ overrides) to provide and
# apply permissions of files and folders for current instance, according to its
# type, host type, and provisionning method.
#
# Additionally, the following globals may be used to specify lists of specific
# paths (non-mutable / declared like any other ASC global) :
# - PROTECTED_FILES : e.g. path to sensitive settings file(s).
# - EXECUTABLE_FILES : space-separated paths kept executable by fix-perms.
#     Core seeds asc/dsl.sh (asc/core/global.vars.sh). Append more the same way.
# - WRITEABLE_DIRS : e.g. path to folders (files_arr, tmp, private) that must be
#     writeable by the application.
# - WRITEABLE_FILES : additional files (outside of WRITEABLE_DIRS) that must be
#     writeable by the application.
#
# By default, ASC resets permissions only in ./data, ./asc, ./scripts/asc, and
# ./.git. Optional globals (env vars) mentionned above also have their
# corresponding permissions automatically applied during instance (re)init.
#
# Application sources and other project paths are handled by extension hooks
# (e.g. fs_perms_pre_set).
#
# @see f_instance_get_permissions()
# @see asc/instance/fix_perms.sh
# @see asc/instance/fs_perms_set.hook.sh
#
# To verify which files can be used (and will be sourced) when these hooks are
# triggered, in this order :
# $ make hook-debug s:app instance a:fs_perms_get v:STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
# $ make hook-debug s:app instance a:fs_perms_pre_set v:STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
# $ make hook-debug s:app instance a:fs_perms_set v:STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
# $ make hook-debug s:app instance a:fs_perms_post_set v:STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
#
# There is also a convenience 'make' shortcut to reset all permissions.
#
# @example
#   make fix-perms
#   # Or :
#   asc/instance/fix_perms.sh
#
f_instance_set_permissions() {
  f_instance_get_permissions

  # If used, loop through ASC_APPS.
  # Default to 'app' otherwise.
  local subjects='app'

  if [[ -n "$ASC_APPS" ]]; then
    subjects="$ASC_APPS"
  fi

  hook -s "$subjects instance" \
    -a 'fs_perms_pre_set' \
    -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

  hook -s "$subjects instance" \
    -a 'fs_perms_set' \
    -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

  hook -s "$subjects instance" \
    -a 'fs_perms_post_set' \
    -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
}

##
# Gets filesystem ownership and permissions settings.
#
# By convention, these are specified using the following (mutable) variables in
# calling scope :
#
# FS_NW_FILES : [optional] permissions to apply to Non-Writeable files.
#   Defaults to 0644.
# FS_NW_DIRS : [optional] permissions to apply to Non-Writeable folders.
#   Defaults to 0755.
# FS_P_FILES : [optional] permissions to apply to Protected files.
#   Defaults to 0444.
# FS_E_FILES : [optional] permissions to apply to Exectuable files.
#   Defaults to 0755.
# FS_W_FILES : [optional] permissions to apply to Writeable files.
#   Defaults to 0774.
# FS_W_DIRS: [optional] permissions to apply to Writeable folders.
#   Defaults to 1771.
#
# To verify which files can be used (and will be sourced) to declare these vars :
# $ make hook-debug s:app instance a:fs_perms_get v:STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
#
# @example
#   f_instance_get_permissions
#   # Show the result :
#   echo "file permissions = $FS_NW_FILES"
#   echo "folder permissions = $FS_NW_DIRS"
#   echo "writeable file permissions = $FS_W_FILES"
#   echo "writeable folder permissions = $FS_W_DIRS"
#   echo "protected file permissions = $FS_P_FILES"
#   echo "executable file permissions = $FS_E_FILES"
#
f_instance_get_permissions() {
  # If used, loop through ASC_APPS.
  # Default to 'app' otherwise.
  local subjects='app'

  if [[ -n "$ASC_APPS" ]]; then
    subjects="$ASC_APPS"
  fi

  hook -s "$subjects instance" \
    -a 'fs_perms_get' \
    -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

  if [[ -z "$FS_NW_FILES" ]]; then
    FS_NW_FILES='0644'
  fi
  if [[ -z "$FS_NW_DIRS" ]]; then
    FS_NW_DIRS='0755'
  fi

  if [[ -z "$FS_W_FILES" ]]; then
    FS_W_FILES='0774'
  fi
  if [[ -z "$FS_W_DIRS" ]]; then
    FS_W_DIRS='1774'
  fi

  if [[ -z "$FS_P_FILES" ]]; then
    FS_P_FILES='0444'
  fi

  if [[ -z "$FS_E_FILES" ]]; then
    FS_E_FILES='0755'
  fi
}

##
# (Re)sets filesystem ownership.
#
# This chain of hooks is meant for extensions (+ overrides) to provide and
# apply ownership of files and folders for current instance, according to its
# type, host type, and provisionning method.
#
# By default, ASC resets ownership only in ./asc, ./scripts/asc, and ./.git.
# Application sources and other project paths are handled by extension hooks.
#
# @see f_instance_get_ownership()
# @see asc/instance/fix_ownership.sh
# @see asc/instance/fs_ownership_set.hook.sh
#
# To verify which files can be used (and will be sourced) when these hooks are
# triggered, in this order :
# $ make hook-debug s:app instance a:fs_ownership_get v:STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
# $ make hook-debug s:app instance a:fs_ownership_pre_set v:STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
# $ make hook-debug s:app instance a:fs_ownership_set v:STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
# $ make hook-debug s:app instance a:fs_ownership_post_set v:STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
#
# There is also a convenience 'make' shortcut to reset all permissions.
#
# @example
#   make fix-ownership
#   # Or :
#   asc/instance/fix_ownership.sh
#
f_instance_set_ownership() {
  f_instance_get_ownership

  # If used, loop through ASC_APPS.
  # Default to 'app' otherwise.
  local subjects='app'

  if [[ -n "$ASC_APPS" ]]; then
    subjects="$ASC_APPS"
  fi

  hook -s "$subjects instance" \
    -a 'fs_ownership_pre_set' \
    -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

  hook -s "$subjects instance" \
    -a 'fs_ownership_set' \
    -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

  hook -s "$subjects instance" \
    -a 'fs_ownership_post_set' \
    -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'
}

##
# Gets filesystem ownership settings.
#
# By convention, these are specified using the following (mutable) variables in
# calling scope :
#
# FS_OWNER : [optional] owner of all files and dirs.
#   Defaults to current user, even if sudoing.
# FS_GROUP : [optional] group ownership of all files and dirs.
#   Defaults to $FS_OWNER.
# FS_W_OWNER : [optional] owner of Writeable files and dirs.
#   Defaults to $FS_OWNER.
# FS_W_GROUP : [optional] group ownership of Writeable files and dirs.
#   Defaults to $FS_W_OWNER.
#
# To verify which files can be used (and will be sourced) to declare these vars :
# $ make hook-debug s:app instance a:fs_ownership_get v:STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
#
# @example
#   f_instance_get_ownership
#   # Show the result :
#   echo "ownership = $FS_OWNER:$FS_GROUP"
#   echo "ownership for writeable files/dirs = $FS_W_OWNER:$FS_W_GROUP"
#
f_instance_get_ownership() {
  # If used, loop through ASC_APPS.
  # Default to 'app' otherwise.
  local subjects='app'

  if [[ -n "$ASC_APPS" ]]; then
    subjects="$ASC_APPS"
  fi

  hook -s "$subjects instance" -a 'fs_ownership_get' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'

  # Deal with optional values (defaults).
  if [[ -z "$FS_OWNER" ]]; then
    # Get current user even if sudoing.
    # See https://stackoverflow.com/questions/1629605/getting-user-inside-shell-script-when-running-with-sudo
    FS_OWNER="$(logname 2>/dev/null || echo $SUDO_USER)"
  fi
  if [[ -z "$FS_GROUP" ]]; then
    FS_GROUP="$FS_OWNER"
  fi
  if [[ -z "$FS_W_OWNER" ]]; then
    FS_W_OWNER="$FS_OWNER"
  fi
  if [[ -z "$FS_W_GROUP" ]]; then
    FS_W_GROUP="$FS_W_OWNER"
  fi
}

##
# Gets default value for this project instance's domain.
#
# TODO just use the cleaned up local dir name ?
#
# By default, attempt to read local machine IP address. If it's a LAN
# address like 192.168.0.43, the resulting domain will be :
#
# parent-dirname.host-lan-0-43.localhost
#
# @example
#   instance_domain="$(f_instance_domain)"
#   echo "instance_domain = $instance_domain"
#
f_instance_domain() {
  local p_local_host_name="$1"

  if [[ -z "$p_local_host_name" ]]; then
    f_host_ip 'p_local_host_name'
  fi

  case "$p_local_host_name" in "192.168."*)
    p_local_host_name="${p_local_host_name//192.168./lan-}"
  esac

  # The dir name is slugified + we remove any '-dev-stack' suffix + lowercase.
  local dirname="${PWD##*/}"
  f_str_sanitize "$dirname" '-' 'dirname'
  dirname="${dirname//-dev-stack/}"
  f_str_lowercase "$dirname" 'dirname'

  if [[ -n "$p_local_host_name" ]]; then
    p_local_host_name="${p_local_host_name//./-}"
    echo "${dirname}.host-${p_local_host_name}.localhost"
    return
  fi

  echo "${dirname}.localhost"
}

##
# [abstract] Sets instance-level registry value.
#
# TODO implement encryption.
#
# Writes to an abstract instance-level storage by given key. "Abstract" means that
# ASC core itself doesn't provide any actual implementation for this
# functionality. It is necessary to use an extension which does. E.g. :
# @see asc/extensions/file_registry
#
# @example
#   f_instance_registry_set 'my_key' 1
#
f_instance_registry_set() {
  local reg_key="$1"
  local reg_val=$2

  # Disallow empty keys.
  [[ -z "$reg_key" ]] && throw "
Error in f_instance_registry_set() - $BASH_SOURCE line $LINENO: key is required.
-> Aborting (1).
"

  # Allows empty values (in which case this entry acts as a boolean flag).
  if [[ -z "$reg_val" ]]; then
    reg_val=1
  fi

  # NB : any implementation of this hook MUST use the reg_val and reg_key
  # variables (which are restricted to this function scope).
  hook_ms -s 'instance' -a 'registry_set' -v 'HOST_TYPE INSTANCE_TYPE'
}

##
# [abstract] Gets instance-level registry value.
#
# TODO implement decryption.
#
# Reads from an abstract instance-level storage by given key. "Abstract" means that
# ASC core itself doesn't provide any actual implementation for this
# functionality. It is necessary to use an extension which does. E.g. :
# @see asc/extensions/file_registry
#
# NB : for performance reasons (to avoid using a subshell), this function
# writes its result to a variable subject to collision in calling scope.
#
# @var reg_val
#
# @example
#   f_instance_registry_get 'my_key'
#   echo "$reg_val" # <- Prints the value if there is an entry for 'my_key'.
#
f_instance_registry_get() {
  local reg_key="$1"

  # Prevents risks of intereference between multiple calls (since we reuse the
  # same variable).
  unset reg_val

  # NB : any implementation of this hook MUST set its result using the reg_val
  # variable, in this case NOT restricted to this function scope.
  hook_ms -s 'instance' -a 'registry_get' -v 'HOST_TYPE INSTANCE_TYPE'
}

##
# [abstract] Deletes instance-level registry value.
#
# Removes given entry from an abstract instance-level storage by given key.
# "Abstract" means that ASC core itself doesn't provide any actual
# implementation for this functionality. It is necessary to use an extension
# which does. E.g. :
# @see asc/extensions/file_registry
#
# @example
#   f_instance_registry_del 'my_key'
#
f_instance_registry_del() {
  local reg_key="$1"

  # NB : any implementation of this hook MUST use the reg_key variable (which is
  # restricted to this function scope).
  hook_ms -s 'instance' -a 'registry_del' -v 'HOST_TYPE INSTANCE_TYPE'
}

##
# Prevents running something more than once for current project instance.
#
# Checks boolean flag for this instance.
# @see f_instance_registry_get()
# @see f_instance_registry_set()
#
# @example
#   # When you need to proceed inside the condition :
#   if f_instance_once "my_once_id" ; then
#     echo "Proceed."
#   else
#     echo "Notice in $BASH_SOURCE line $LINENO : this has already been run on this instance."
#     echo "-> Aborting."
#     exit
#   fi
#
#   # When you need to stop/exit inside the condition :
#   if ! f_instance_once "my_once_id" ; then
#     echo "Notice in $BASH_SOURCE line $LINENO: already run for current project instance."
#     echo "-> Aborting."
#     exit
#   fi
#
f_instance_once() {
  local p_flag="$1"

  # TODO check what happens in case of unexpected collisions (if that var
  # already exists in calling scope).
  local reg_val

  f_instance_registry_get "$p_flag"

  if [[ $reg_val -ne 1 ]]; then
    f_instance_registry_set "$p_flag"
    return
  fi

  false
}
