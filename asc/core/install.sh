#!/usr/bin/env bash

##
# Turns the given folder path into an ASC project instance.
#
# Copies shared ASC files from the current source checkout into the target
# directory, then initializes that target so generated state (including
# data/asc/pivots.mk) exists before reporting success. core-upgrade runs this
# installer against an existing instance after selecting an upstream tree.
#
# Optional positional arguments after the target path set the default DEFAULT_VARIANTS
# globals in that list order: DNA, STACK_VERSION, INSTANCE_TYPE, HOST_TYPE.
# Trailing omitted values keep existing .env values when the target is already
# initialized; otherwise instance init applies the usual global defaults with
# -y (DNA=instance, STACK_VERSION=v1, INSTANCE_TYPE=dev, HOST_TYPE=local).
# Supplied values override both existing configuration and those defaults.
# Instance-owned files already protected by this installer stay protected.
# On an existing instance, omitted variant args also preserve PROVISION_USING
# and ASC_APPS from .env so an upgrade does not silently reset them.
#
# @param 1 String : target instance folder path (must already exist).
# @param 2 [optional] String : DNA global value.
#   Defaults to existing .env value when present, else global default
#   'instance' via non-interactive init.
# @param 3 [optional] String : STACK_VERSION global value.
#   Defaults to existing .env value when present, else global default 'v1'.
# @param 4 [optional] String : INSTANCE_TYPE global value.
#   Defaults to existing .env value when present, else global default 'dev'.
# @param 5 [optional] String : HOST_TYPE global value.
#   Defaults to existing .env value when present, else global default 'local'.
#
# @return
#   0 : shared files copied and target initialized
#   1 : target path argument missing (or other throw default)
#   2 : target path does not exist
#   5 : failed to remove a replaced shared directory
#   6 : failed to copy a replaced shared directory
#   7 : failed to install AGENTS.asc.md
#   8 : failed to install .asc_extensions_ignore
#   9 : shared files were installed but target initialization failed
#
# @example
#   make core-install path/to/folder
#   # Or :
#   asc/core/install.sh path/to/folder
#
#   # Fresh install with explicit variant globals (DEFAULT_VARIANTS order) :
#   make core-install path/to/folder home v2 prod local
#   # Or :
#   asc/core/install.sh path/to/folder home v2 prod local
#
#   # Path containing spaces (Make escape convention) :
#   make core-install "'path/with spaces'"
#

. asc/bootstrap.sh

p_instance_path="$1"
p_dna=''
p_stack_version=''
p_instance_type=''
p_host_type=''
p_dna_set=0
p_stack_version_set=0
p_instance_type_set=0
p_host_type_set=0

[[ -z "$p_instance_path" ]] && throw \
  "Error in $BASH_SOURCE line $LINENO: new instance folder path required."

[[ ! -d "$p_instance_path" ]] && throw \
  "Error in $BASH_SOURCE line $LINENO: new instance folder path does not exist." 2

shift
if [[ $# -gt 0 ]]; then
  p_dna="$1"
  p_dna_set=1
  shift
fi
if [[ $# -gt 0 ]]; then
  p_stack_version="$1"
  p_stack_version_set=1
  shift
fi
if [[ $# -gt 0 ]]; then
  p_instance_type="$1"
  p_instance_type_set=1
  shift
fi
if [[ $# -gt 0 ]]; then
  p_host_type="$1"
  p_host_type_set=1
  shift
fi

echo "Copy ASC core files ..."

# Consolidated synchronizing of entire folders.
# TODO an opt-out thing for project instances modifications to be preserved,
# e.g. in situations like docs/anti-patterns/general
# or just target file by file, not dirs.
dirs=()
dirs+=('asc')
dirs+=('docs/specs/asc')
dirs+=('docs/anti-patterns/asc')
dirs+=('docs/anti-patterns/general')
dirs+=('docs/anti-patterns/python')
dirs+=('scripts/asc/contrib/asc')
dirs+=('.agents/skills/asc-actions-priority')
dirs+=('.agents/skills/asc-author-code')
dirs+=('.agents/skills/asc-author-docs')
dirs+=('.agents/skills/asc-mother-guard')
dirs+=('.agents/skills/asc-upstream-sync')
dirs+=('.agents/skills/asc-builder-agent-role')
dirs+=('.agents/skills/asc-data')
dirs+=('.agents/skills/asc-docs')
dirs+=('.agents/skills/asc-reviewer-agent-role')
dirs+=('.agents/skills/asc-state')
dirs+=('.agents/skills/asc-sync')

# Ensure the parent folders of every path that needs replacing already exists.
mkdir -p "$p_instance_path/docs/specs"
mkdir -p "$p_instance_path/docs/anti-patterns"
mkdir -p "$p_instance_path/scripts/asc/contrib"
mkdir -p "$p_instance_path/.agents/skills"

# Delete the paths whose contents are to be entirely replaced (= swapped), then
# copy the new ones in their place.
for dir in "${dirs[@]}"; do
  target_dir="$p_instance_path/$dir"

  if [[ -d "$target_dir" ]]; then
    rm -rf "$target_dir" || throw \
      "Error in $BASH_SOURCE line $LINENO: failed to remove ASC core dir '$target_dir'." 5
  fi

  # Replace them with the new ones.
  cp -r "$dir" "$target_dir" || throw \
    "Error in $BASH_SOURCE line $LINENO: unable to copy the new sources from '$dir' to '$target_dir'." 6

  [[ -d "$target_dir" ]] || throw \
    "Error in $BASH_SOURCE line $LINENO: unable to copy the new sources from '$dir' to '$target_dir'." 6
done

# Refresh the shared migration guide without replacing instance-owned how-tos.
mkdir -p "$p_instance_path/docs/how-to/asc" || throw \
  "Error in $BASH_SOURCE line $LINENO: unable to create shared how-to directory."

cp -f docs/how-to/asc/migrate-a-shared-contract.md "$p_instance_path/docs/how-to/asc/migrate-a-shared-contract.md" || throw \
  "Error in $BASH_SOURCE line $LINENO: unable to copy shared migration guide."

# Supply missing shared PDF fonts without replacing instance-owned files.
# Only paths listed in data/doc/fonts/SHARED.manifest are copied (never a full
# recursive dump of the source instance's fonts tree).
mkdir -p "$p_instance_path/data/doc/fonts" || throw \
  "Error in $BASH_SOURCE line $LINENO: mkdir -p '$p_instance_path/data/doc/fonts' failed."

[[ -f data/doc/fonts/SHARED.manifest ]] || throw \
  "Error in $BASH_SOURCE line $LINENO: missing 'data/doc/fonts/SHARED.manifest'."

while IFS= read -r font_rel || [[ -n "$font_rel" ]]; do
  [[ -z "$font_rel" || "$font_rel" == \#* ]] && continue

  case "$font_rel" in /*|*..*)
    throw "Error in $BASH_SOURCE line $LINENO: invalid font manifest path '$font_rel'."
  esac

  font_src="data/doc/fonts/$font_rel"

  [[ -f "$font_src" ]] || throw \
    "Error in $BASH_SOURCE line $LINENO: font manifest entry missing at '$font_src'."

  if [[ "$font_rel" == */* ]]; then
    mkdir -p "$p_instance_path/data/doc/fonts/${font_rel%/*}" || throw \
      "Error in $BASH_SOURCE line $LINENO: unable to create parent for font '$font_rel'."
  fi

  cp -n "$font_src" "$p_instance_path/data/doc/fonts/$font_rel" || throw \
    "Error in $BASH_SOURCE line $LINENO: unable to copy font '$font_rel'."
done < data/doc/fonts/SHARED.manifest

# Also install the manifest itself when missing (cp -n).
cp -n data/doc/fonts/SHARED.manifest "$p_instance_path/data/doc/fonts/SHARED.manifest" || throw \
  "Error in $BASH_SOURCE line $LINENO: unable to copy SHARED.manifest."

# Supply ASC sidecars without copying instance-generated data or replacing
# files already owned by the target instance. Some source instances may not
# contain every sidecar.
sidecars=(
  data/asc/README.md
  data/build/pattern/README.md
  data/build/tpl/README.md
  data/cron/README.md
  data/db/dumps/local/README.md
  data/host/local/README.md
  data/instance/local/README.md
  data/lock/README.md
  data/log/README.md
  data/test/frozen/local/README.md
  data/test/report/local/README.md
  data/test/result/local/README.md
  data/thread/README.md
  data/doc/fixtures/graphviz-er.md
  data/doc/fixtures/graphviz-er.pdf
  data/doc/fixtures/katex-delimiters.md
  data/doc/fixtures/katex-delimiters.pdf
  data/doc/fixtures/long-code.md
  data/doc/fixtures/long-code.pdf
  data/doc/fixtures/mermaid-dense.md
  data/doc/fixtures/mermaid-dense.pdf
  data/doc/fixtures/orphan-heading-stack.md
  data/doc/fixtures/orphan-heading-stack.pdf
  data/doc/fixtures/orphan-heading.md
  data/doc/fixtures/orphan-heading.pdf
  data/doc/fixtures/para-gap.md
  data/doc/fixtures/para-gap.pdf
  data/doc/fixtures/widow-table.md
  data/doc/fixtures/widow-table.pdf
  scripts/asc/local/README.md
  scripts/asc/override/README.md
)

for file in "${sidecars[@]}"; do
  [[ -f "$file" ]] || continue

  mkdir -p "$p_instance_path/${file%/*}" || throw \
    "Error in $BASH_SOURCE line $LINENO: unable to create parent directory for '$p_instance_path/$file'."

  cp -n "$file" "$p_instance_path/$file" || throw \
    "Error in $BASH_SOURCE line $LINENO: unable to copy '$file' to '$p_instance_path/$file'."
done

# Shared agent instructions. The instance owns its root AGENTS.md.
cp -f "AGENTS.asc.md" "$p_instance_path/AGENTS.asc.md" || throw \
  "Error in $BASH_SOURCE line $LINENO: unable to (over)write '$p_instance_path/AGENTS.asc.md'." 7

[[ -f "$p_instance_path/AGENTS.asc.md" ]] || throw \
  "Error in $BASH_SOURCE line $LINENO: unable to copy 'AGENTS.asc.md' to '$p_instance_path/AGENTS.asc.md'." 7

# For newly created project instances, we need an initial AGENTS.md.
if [[ ! -f "$p_instance_path/AGENTS.md" ]]; then
  cp "AGENTS.md" "$p_instance_path/AGENTS.md"
fi

# Initialize extension settings without replacing instance configuration.
if [[ ! -f "$p_instance_path/.asc_extensions_ignore" ]]; then
  cp ".asc_extensions_ignore" "$p_instance_path/.asc_extensions_ignore" || throw \
    "Error in $BASH_SOURCE line $LINENO: unable to copy '.asc_extensions_ignore' to '$p_instance_path/.asc_extensions_ignore'." 8
else
  cp -f ".asc_extensions_ignore" "$p_instance_path/.asc_extensions_ignore.asc-upstream-copy"
  echo "TODO : '.asc_extensions_ignore' needs manual review."
  echo "  -> compare with upstream temporary copy : '$p_instance_path/.asc_extensions_ignore.asc-upstream-copy'."
fi

# Gitignore needs attention.
if [[ ! -f "$p_instance_path/.gitignore" ]]; then
  cp ".gitignore" "$p_instance_path/.gitignore"
else
  cp -f ".gitignore" "$p_instance_path/.gitignore.asc-upstream-copy"
  echo "TODO : '$p_instance_path/.gitignore' needs manual review."
  echo "  -> compare with upstream temporary copy : '$p_instance_path/.gitignore.asc-upstream-copy'."
fi

# Default Makefile too.
if [[ ! -f "$p_instance_path/Makefile" ]]; then
  cp "Makefile" "$p_instance_path/Makefile"
else
  cp -f "Makefile" "$p_instance_path/Makefile.asc-upstream-copy"
  echo "TODO : '$p_instance_path/Makefile' needs manual review."
  echo "  -> compare with upstream temporary copy : '$p_instance_path/Makefile.asc-upstream-copy'."
fi

# Maintain a local copy of ASC upstream README in each synced instance.
cp -f "README.asc.md" "$p_instance_path/README.asc.md"

echo "Copy ASC core files : done."
echo

# Preserve existing instance globals when variant args are omitted (upgrade /
# reinstall). Also keep PROVISION_USING and ASC_APPS so init does not reset them.
existing_dna=''
existing_stack_version=''
existing_instance_type=''
existing_host_type=''
existing_provision_using=''
existing_asc_apps=''
existing_asc_ssh_pubkey=''

if [[ -f "$p_instance_path/.env" ]]; then
  # Parse into locals only: bootstrap may have already loaded readonly globals.
  while IFS= read -r line _; do
    case "$line" in
      'DNA='*)
        eval "existing_dna=${line#DNA=}"
        ;;
      'STACK_VERSION='*)
        eval "existing_stack_version=${line#STACK_VERSION=}"
        ;;
      'INSTANCE_TYPE='*)
        eval "existing_instance_type=${line#INSTANCE_TYPE=}"
        ;;
      'HOST_TYPE='*)
        eval "existing_host_type=${line#HOST_TYPE=}"
        ;;
      'PROVISION_USING='*)
        eval "existing_provision_using=${line#PROVISION_USING=}"
        ;;
      'ASC_APPS='*)
        eval "existing_asc_apps=${line#ASC_APPS=}"
        ;;
      'ASC_SSH_PUBKEY='*)
        eval "existing_asc_ssh_pubkey=${line#ASC_SSH_PUBKEY=}"
        ;;
    esac
  done < "$p_instance_path/.env"
fi

# TODO 2026-12-10 Here, instead, just use either :
#   1. setup if target path is cold (initial state)
#   2. reinit if target path is warm or stale (initialized or "out of sync" state)
[[ $p_dna_set -eq 0 && -n "$existing_dna" ]] && p_dna="$existing_dna"
[[ $p_stack_version_set -eq 0 && -n "$existing_stack_version" ]] && p_stack_version="$existing_stack_version"
[[ $p_instance_type_set -eq 0 && -n "$existing_instance_type" ]] && p_instance_type="$existing_instance_type"
[[ $p_host_type_set -eq 0 && -n "$existing_host_type" ]] && p_host_type="$existing_host_type"

init_args=(-y)
[[ -n "$p_dna" ]] && init_args+=(-n "$p_dna")
[[ -n "$p_stack_version" ]] && init_args+=(-s "$p_stack_version")
[[ -n "$p_instance_type" ]] && init_args+=(-t "$p_instance_type")
[[ -n "$p_host_type" ]] && init_args+=(-h "$p_host_type")
[[ -n "$existing_provision_using" ]] && init_args+=(-p "$existing_provision_using")
[[ -n "$existing_asc_apps" ]] && init_args+=(-a "$existing_asc_apps")

# Core appends pre-commit to ASC_GIT_HOOKS_WIRED, so instance init requires a
# Git hooks directory. Create one when the target is not yet a work tree.
if [[ ! -d "$p_instance_path/.git/hooks" ]]; then
  if [[ -d "$p_instance_path/.git" ]]; then
    mkdir -p "$p_instance_path/.git/hooks" || throw \
      "Error in $BASH_SOURCE line $LINENO: unable to create '$p_instance_path/.git/hooks' required for initialization." \
      9
  else
    git -C "$p_instance_path" init -q || throw \
      "Error in $BASH_SOURCE line $LINENO: unable to git-init '$p_instance_path' (required for initialization hook wiring)." \
      9
  fi
fi

echo "Initialize ASC instance at '$p_instance_path' ..."

(
  cd "$p_instance_path" || exit 9
  env -i \
    ASC_SSH_PUBKEY="$existing_asc_ssh_pubkey" \
    ASC_APPS="$existing_asc_apps" \
    HOME="$HOME" \
    LC_CTYPE="${LC_ALL:-${LC_CTYPE:-$LANG}}" \
    PATH="$PATH" \
    USER="$USER" \
    bash asc/instance/init.sh "${init_args[@]}"
) || throw \
  "Error in $BASH_SOURCE line $LINENO: shared files were installed under '$p_instance_path' but initialization failed. Generated state such as data/asc/pivots.mk may be missing or incomplete; fix the init failure before treating the install as successful." \
  9

echo "Initialize ASC instance : done."
echo
