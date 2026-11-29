#!/usr/bin/env bash

##
# Upgrades ASC from the source repo on Github.
#
# Deletes and replaces the following folders with contents from ASC main public
# repo :
# - asc
# - docs/specs/asc
# - docs/anti-patterns/asc, general, and python
# - scripts/asc/contrib/asc
# - the shared ASC skill directories under .agents/skills
#
# It also replaces AGENTS.asc.md, leaving the instance's AGENTS.md untouched.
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

# Consolidated synchronizing of entire folders.
dirs_swapped=()
dirs_swapped+=('asc')
dirs_swapped+=('docs/specs/asc')
dirs_swapped+=('docs/anti-patterns/asc')
dirs_swapped+=('docs/anti-patterns/general')
dirs_swapped+=('docs/anti-patterns/python')
dirs_swapped+=('scripts/asc/contrib/asc')
dirs_swapped+=('.agents/skills/asc-actions-priority')
dirs_swapped+=('.agents/skills/asc-author-code')
dirs_swapped+=('.agents/skills/asc-author-docs')
dirs_swapped+=('.agents/skills/asc-mother-guard')

# Ensure the parent folders of every path that needs replacing already exists.
mkdir -p 'docs/specs'
mkdir -p 'docs/anti-patterns'
mkdir -p 'scripts/asc/contrib'
mkdir -p '.agents/skills'

# Delete the paths whose contents are to be entirely replaced (= swapped), then
# copy the new ones in their place.
for dir_swapped in "${dirs_swapped[@]}"; do
  if [[ -d "$dir_swapped" ]]; then
    rm -rf "$dir_swapped"

    if [[ $? -ne 0 ]]; then
      echo >&2
      echo "Error in $BASH_SOURCE line $LINENO: failed to remove ASC core dir '$dir_swapped'." >&2
      echo "-> Aborting (2)." >&2
      echo >&2
      exit 2
    fi
  fi

  # Replace them with the new ones.
  cp -r "$tmp_dir/$dir_swapped" "$dir_swapped"

  if [[ $? -ne 0 || ! -d "$dir_swapped" ]]; then
    echo >&2
    echo "Error in $BASH_SOURCE line $LINENO: unable to copy the new sources from '$tmp_dir/$dir_swapped' to '$dir_swapped'." >&2
    echo "-> Aborting (3)." >&2
    echo >&2
    exit 3
  fi
done

# Shared agent instructions. The instance owns its root AGENTS.md.
cp -f "$tmp_dir/AGENTS.asc.md" 'AGENTS.asc.md'

if [[ $? -ne 0 || ! -f 'AGENTS.asc.md' ]]; then
  echo >&2
  echo "Error in $BASH_SOURCE line $LINENO: unable to copy '$tmp_dir/AGENTS.asc.md' to 'AGENTS.asc.md'." >&2
  echo "-> Aborting (5)." >&2
  echo >&2
  exit 5
fi

# For newly created project instances, we need an initial AGENTS.md.
if [[ ! -f 'AGENTS.md' ]]; then
  cp "$tmp_dir/AGENTS.md" 'AGENTS.md'
fi

# Claude discovers and invokes project skills from .claude/skills/<name>/SKILL.md.
# One directory symlink is that tree. It is not a second copy of the skill files.
# TODO [wip] postponed, let's come back to it later on.
# mkdir -p '.claude'

# ln -sfn '.agents/skills' '.claude/skills'

# if [[ $? -ne 0 || ! -L '.claude/skills' ]]; then
#   echo >&2
#   echo "Error in $BASH_SOURCE line $LINENO: unable to link '.claude/skills' to '.agents/skills'." >&2
#   echo "-> Aborting (6)." >&2
#   echo >&2
#   exit 6
# fi

# Clean up temporary folder, unless prevented in arg 2 (pass 'k').
if [[ "$2" != 'k' ]]; then
  rm -rf "$tmp_dir"
fi

echo "Upgrading ASC core from upstream repo : done."
echo
