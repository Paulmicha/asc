#!/usr/bin/env bash

##
# Implements hook -a 'fs_perms_set' -s 'app instance' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'.
#
# (Re)sets ASC-managed filesystem permissions.
#
# By default, only touches ./data, ./asc, ./scripts/asc, and ./.git. Application
# sources and project root entries are handled by extension hooks (e.g.
# fs_perms_pre_set) when needed.
#
# This file is dynamically included when the "hook" is triggered.
# @see f_instance_set_permissions() in asc/instance/instance.inc.sh
#
# To verify which files can be used (and will be sourced) when this hook is
# triggered :
# $ make hook-debug s:app instance a:fs_perms_set v:STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
#

# Whitelisted root files default permissions.
default_files_arr=()
default_files_arr+=('./.env')
default_files_arr+=('./.gitconfig')
default_files_arr+=('./.gitignore')
default_files_arr+=('./env.yml')
default_files_arr+=('./Makefile')

for f in "${default_files_arr[@]}"; do
  if [[ ! -f "$f" ]]; then
    continue
  fi

  chmod "$FS_NW_FILES" "$f"
  check_chmod=$?

  [[ $check_chmod -ne 0 ]] && throw "
Error in $BASH_SOURCE line $LINENO: 'chmod $FS_NW_FILES $f' exited with non-zero status ($check_chmod).
-> Aborting (1).
"
done

# ASC "core" files and folders default permissions.
if [[ -d './asc' ]]; then
  find './asc' -type f -exec chmod "$FS_NW_FILES" {} +
  find './asc' -type d -exec chmod "$FS_NW_DIRS" {} +
fi

# ASC project-specific files and folders default permissions.
if [[ -d './scripts' ]]; then
  chmod "$FS_NW_DIRS" './scripts'
  check_chmod=$?

  [[ $check_chmod -ne 0 ]] && CODE=2 throw "
Error in $BASH_SOURCE line $LINENO: chmod exited with non-zero status ($check_chmod).
-> Aborting (2).
"
fi

if [[ -d './scripts/asc' ]]; then
  chmod "$FS_NW_DIRS" './scripts/asc'
  check_chmod=$?

  [[ $check_chmod -ne 0 ]] && CODE=3 throw "
Error in $BASH_SOURCE line $LINENO: chmod exited with non-zero status ($check_chmod).
-> Aborting (3).
"

  find './scripts/asc' -type d -exec chmod "$FS_NW_DIRS" {} +
  find './scripts/asc' -type f -exec chmod "$FS_E_FILES" {} +
fi

# ASC "actions" - and the ones of its active extensions - need to be executable.
. asc/instance/list_actions.sh
f_asc_get_actions

for f in "${asc_action_scripts_arr[@]}"; do
  chmod "$FS_E_FILES" "$f"
  check_chmod=$?

  [[ $check_chmod -ne 0 ]] && CODE=4 throw "
Error in $BASH_SOURCE line $LINENO: chmod exited with non-zero status ($check_chmod).
-> Aborting (4).
"
done

# Apply the ./data folder default permissions.

# Test files (*.test.sh in ./asc and ./scripts/asc) need to be executable.
# ASC make shortcut scripts as well.
for scope in './asc' './scripts/asc'; do
  if [[ ! -d "$scope" ]]; then
    continue
  fi

  # Test files (*.test.sh).
  f_fs_file_list "$scope" '*.test.sh' 32

  for f in "${file_list_arr[@]}"; do
    chmod "$FS_E_FILES" "$scope/$f"
    check_chmod=$?

    [[ $check_chmod -ne 0 ]] && CODE=5 throw "
Error in $BASH_SOURCE line $LINENO: chmod exited with non-zero status ($check_chmod).
-> Aborting (5).
"
  done

  # ASC make shortcut scripts (*.make.sh), wrappers (*.wrap.sh), and helpers.
  # escape.sh / list_entry_points.sh live only under ./asc.
  file_list_arr=()
  f_fs_file_list_append "$scope" '*.make.sh' 32
  f_fs_file_list_append "$scope" '*.wrap.sh' 32
  exec_files=("${file_list_arr[@]}")

  if [[ "$scope" == './asc' ]]; then
    exec_files+=(
      escape.sh
      bootstrap.sh
      dsl.sh
      make/list_entry_points.sh
      test/core.sh
    )
    # Nested instance entry points (compat wrappers are depth-1; implementations
    # live one level deeper and are also invoked directly by tests).
    for nf in batch chain loop pipe sequence thread; do
      exec_files+=("instance/logged/${nf}.sh")
    done
    for nf in del get set; do
      exec_files+=("instance/registry/${nf}.sh")
    done
  fi

  for f in "${exec_files[@]}"; do
    if [[ ! -f "$scope/$f" ]]; then
      continue
    fi

    chmod "$FS_E_FILES" "$scope/$f"
    check_chmod=$?

    [[ $check_chmod -ne 0 ]] && CODE=6 throw "
Error in $BASH_SOURCE line $LINENO: chmod exited with non-zero status ($check_chmod).
-> Aborting (6).
"
  done
done

# Same for '.git' folders and files_arr, except for git hooks which need executable
# file permissions.
if [[ -d './.git' ]]; then
  find './.git' -type f -exec chmod "$FS_NW_FILES" {} +
  find './.git' -type d -exec chmod "$FS_NW_DIRS" {} +

  if [[ -d './.git/hooks' ]]; then
    find './.git/hooks' -type f -exec chmod "$FS_E_FILES" {} +
  fi
fi

# Writeable dirs, if declared, must have their permissions enforced by default.
if [[ -n "$WRITEABLE_DIRS" ]]; then
  for d in $WRITEABLE_DIRS; do
    if [[ ! -d "$d" ]]; then
      continue
    fi

    chmod "$FS_W_DIRS" "$d"
    check_chmod=$?

    [[ $check_chmod -ne 0 ]] && CODE=7 throw "
Error in $BASH_SOURCE line $LINENO: chmod exited with non-zero status ($check_chmod).
-> Aborting (7).
"
  done
fi


# Writeable files_arr, if declared, must have their permissions enforced by default.
if [[ -n "$WRITEABLE_FILES" ]]; then
  for f in $WRITEABLE_FILES; do
    if [[ ! -f "$f" ]]; then
      continue
    fi

    chmod "$FS_E_FILES" "$f"
    check_chmod=$?

    [[ $check_chmod -ne 0 ]] && CODE=8 throw "
Error in $BASH_SOURCE line $LINENO: chmod exited with non-zero status ($check_chmod).
-> Aborting (8).
"
  done
fi

# Executable files_arr, if declared, must have their permissions enforced by default.
if [[ -n "$EXECUTABLE_FILES" ]]; then
  for f in $EXECUTABLE_FILES; do
    if [[ ! -f "$f" ]]; then
      continue
    fi

    chmod "$FS_E_FILES" "$f"
    check_chmod=$?

    [[ $check_chmod -ne 0 ]] && CODE=9 throw "
Error in $BASH_SOURCE line $LINENO: chmod exited with non-zero status ($check_chmod).
-> Aborting (9).
"
  done
fi

# Protected files_arr, if declared, must have their permissions enforced by default.
if [[ -n "$PROTECTED_FILES" ]]; then
  for f in $PROTECTED_FILES; do
    if [[ ! -f "$f" ]]; then
      continue
    fi

    chmod "$FS_P_FILES" "$f"
    check_chmod=$?

    [[ $check_chmod -ne 0 ]] && CODE=10 throw "
Error in $BASH_SOURCE line $LINENO: chmod exited with non-zero status ($check_chmod).
-> Aborting (10).
"
  done
fi
