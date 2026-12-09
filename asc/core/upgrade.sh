#!/usr/bin/env bash

##
# Upgrades ASC from the source repo on Github.
#
# Uses the selected upstream tree's installer to replace the following folders :
# - asc
# - docs/specs/asc
# - docs/anti-patterns/asc, general, and python
# - scripts/asc/contrib/asc
# - the shared ASC skill directories under .agents/skills
#
# It also updates shared files and keeps instance-owned configuration, as in
# asc/core/install.sh.
# The remote branch/tag is overridable using a global named 'ASC_BRANCH'
# (defaults to 'main').
#
# @example
#   make core-upgrade
#   # Or :
#   asc/core/upgrade.sh
#
#   # Upgrade from a specific branch or tag :
#   ASC_BRANCH=main make core-upgrade
#
#   # If the temporary directory already exists, use existing folder without
#   # prompt :
#   make core-upgrade n
#   # Or :
#   asc/core/upgrade.sh n
#
#   # If the temporary directory already exists, force re-download the sources
#   # from remote repo without prompt :
#   make core-upgrade y
#   # Or :
#   asc/core/upgrade.sh y
#
#   # To keep the temporary directory once completed, use arg 2 (value 'k') :
#   make core-upgrade n k
#   # Or :
#   asc/core/upgrade.sh n k
#

. asc/bootstrap.sh

echo "Upgrading ASC core from upstream repo ..."

tmp_dir="data/tmp/upstream-asc"

if [[ ! -d 'data/tmp' ]]; then
  mkdir -p 'data/tmp'

  if [[ $? -ne 0 ]]; then
    echo >&2
    echo "Error in $BASH_SOURCE line $LINENO: failed to create tmp dir 'data/tmp'." >&2
    echo "-> Aborting (1)." >&2
    echo >&2
    exit 1
  fi
fi

# Support retries without having to re-download the sources from remote repo
# every time.
proceed_with_download='y'

if [[ -d "$tmp_dir" ]]; then
  if [[ -z "$1" ]]; then
    echo
    echo "It seems the temporary directory '$tmp_dir' already exists."
    echo "Should we delete it and re-download the sources from the main public repository on Github ?"
    read -p "Yes/no (y/n); 'no' = skip download, use existing folder : " proceed_with_download
  else
    case "$1" in n|no)
      proceed_with_download='n'
    esac
  fi
fi

case "$proceed_with_download" in y|yes)
  if [[ -d "$tmp_dir" ]]; then
    rm -rf "$tmp_dir"
  fi

  asc_upstream_git='https://github.com/Paulmicha/asc.git'
  asc_branch="${ASC_BRANCH:-main}"
  f_str_sanitize "$asc_branch" '-' 'asc_branch'

  git clone --depth 1 -b "$asc_branch" "$asc_upstream_git" "$tmp_dir"

  if [[ $? -ne 0 ]]; then
    echo >&2
    echo "Error in $BASH_SOURCE line $LINENO: unable to clone ASC 'core' from the main public repository on Github." >&2
    echo "-> Aborting (1)." >&2
    echo >&2
    exit 1
  fi
esac

# Apply the selected source tree through the same installer as core-install.
# Pass only the instance path so omitted variant args preserve existing .env
# values (DNA, STACK_VERSION, INSTANCE_TYPE, HOST_TYPE, plus PROVISION_USING
# and ASC_APPS). The installer also re-initializes generated state.
# Run in a subshell so relative source paths resolve inside the upstream tree.
instance_path="$PWD"

if ! (cd "$tmp_dir" && bash asc/core/install.sh "$instance_path"); then
  echo >&2
  echo "Error in $BASH_SOURCE line $LINENO: unable to install ASC from '$tmp_dir'." >&2
  echo "-> Aborting (2)." >&2
  echo >&2
  exit 2
fi

# Clean up temporary folder, unless prevented in arg 2 (pass 'k').
if [[ "$2" != 'k' ]]; then
  rm -rf "$tmp_dir"
fi

echo "Upgrading ASC core from upstream repo : done."
echo
