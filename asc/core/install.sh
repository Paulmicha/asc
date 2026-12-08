#!/usr/bin/env bash

##
# Turns the given folder path into an ASC project instance.
#
# Same as running "make core-upgrade" if path is already an ASC project instance.
#
# @param 1 String : new instance folder path.
#
# @example
#   make core-install path/to/folder
#   # Or :
#   asc/core/install.sh path/to/folder
#

. asc/bootstrap.sh

p_instance_path="$1"

[[ -z "$p_instance_path" ]] && throw \
  "Error in $BASH_SOURCE line $LINENO: new instance folder path required."

[[ ! -d "$p_instance_path" ]] && throw \
  "Error in $BASH_SOURCE line $LINENO: new instance folder path does not exist." 2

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

# Do a final fix-perms over there.
cd "$p_instance_path" && make fix-perms || throw \
  "Error in $BASH_SOURCE line $LINENO: fix-perms failed."

cd -
