#!/usr/bin/env bash

##
# Writes Git-visible and enabled-extension trees for this instance.
#
# The active tree uses the selected extension ignore file, omits subject-ignore
# files and root editor settings, and includes existing Git hooks under a
# logical .git/hooks branch. Git-tracked files remain visible when ignored.
#
# Writes :
# - data/asc/active.tree.txt
# - data/asc/cache/not-gitignored.tree.txt
#
# Planned (not written yet — see TODO at end of this file) :
# - data/asc/execution.tree.txt
#
# @example
#   make tree-write
#   # Or :
#   asc/instance/tree/write.sh
#

. asc/bootstrap.sh

set -o pipefail

mkdir -p data/asc/cache || throw \
  "Error in $BASH_SOURCE line $LINENO: mkdir failed."

extensions_ignore_arr=()
f_asc_extensions_ignore_load

git ls-files --cached --others --exclude-standard -z |
  LC_ALL=C sort -zu |
  while IFS= read -r -d '' path; do
    if [[ -e "$path" || -L "$path" ]]; then
      printf '%s\0' "$path"
    fi
  done |
  LC_ALL=C awk \
    -v all_tree='data/asc/cache/not-gitignored.tree.txt' \
    -v active_tree='data/asc/active.tree.txt' '
    BEGIN {
      RS = "\0"
      printf "%s", "" > all_tree
      printf "%s", "" > active_tree
    }
    FILENAME == ARGV[1] {
      if ($0 != "" && $0 != "extend") {
        if (index($0, "/")) {
          ignored["scripts/asc/contrib/" $0] = 1
        } else {
          ignored["asc/extensions/" $0] = 1
        }
      }
      next
    }
    {
      count = split($0, parts, "/")
      path = ""
      disabled = 0
      for (i = 1; i <= count; i++) {
        path = path (i > 1 ? "/" : "") parts[i]
        if (ignored[path] || path == ".vscode") {
          disabled = 1
        }
        name = parts[i]
        gsub(/\\/, "\\\\", name)
        gsub(/\n/, "\\n", name)
        gsub(/\r/, "\\r", name)
        gsub(/\t/, "\\t", name)
        if (substr(name, 1, 1) == " ") {
          name = "\\" name
        }
        indent = ""
        for (j = 1; j < i; j++) {
          indent = indent "  "
        }
        suffix = i < count ? "/" : ""
        if (!seen_all[path]++) {
          print indent name suffix > all_tree
        }
        if (!disabled && parts[i] != ".asc_subjects_ignore" && !seen_active[path]++) {
          print indent name suffix > active_tree
        }
      }
    }
  ' <( printf '%s\0' "${extensions_ignore_arr[@]}" ) - \
  || throw "Error in $BASH_SOURCE line $LINENO: failed to write instance trees."

hooks_path=$(git rev-parse --git-path hooks) || throw \
  "Error in $BASH_SOURCE line $LINENO: failed to resolve Git hooks directory."

hooks=(
  applypatch-msg pre-applypatch post-applypatch pre-commit prepare-commit-msg
  commit-msg post-commit pre-rebase post-checkout post-merge pre-push
  pre-receive update post-update post-receive push-to-checkout pre-auto-gc
  post-rewrite rebase sendemail-validate fsmonitor-watchman
)
hooks_header_written=0

for name in "${hooks[@]}"; do
  if [[ -f "$hooks_path/$name" ]]; then
    if [[ $hooks_header_written -eq 0 ]]; then
      printf '.git/\n  hooks/\n' >> data/asc/active.tree.txt || throw \
        "Error in $BASH_SOURCE line $LINENO: failed to append Git hooks directory."
      hooks_header_written=1
    fi

    printf '    %s\n' "$name" >> data/asc/active.tree.txt || throw \
      "Error in $BASH_SOURCE line $LINENO: failed to append the $name hook."
  fi
done

# TODO complete with mutable env vars detection.
# Canonical example to follow in terms of docblock syntax is :
# asc/instance/throw.sh
# <extract>
#   #!/usr/bin/env bash
#
#   ##
#   # ASC "exceptions" handling. Exits immediately.
#   #
#   # Mutable scoped env vars :
#   #
#   # @var LV : String : log level.
#   #   Defaults to 'error'.
#   #
# </extract>
# -> We could implement a minimal parser to extract "LV" from the docblock's use
# of substrings like "@var LV".

# TODO This is to be written in a separate, filtered out copy of data/asc/active.tree.txt :
# data/asc/execution.tree.txt

# TODO Another separate, filtered out copy of data/asc/active.tree.txt :
# data/asc/core.tree.txt
# It will be used to determine wether some changes need to be made upstream or
# in local project instances.
