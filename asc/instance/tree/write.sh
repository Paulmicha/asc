#!/usr/bin/env bash

##
# Writes Git-visible and enabled-extension trees for this instance.
#
# The active tree uses the selected extension ignore file, omits subject-ignore
# files and root editor settings, and includes existing Git hooks under a
# logical .git/hooks branch. Git-tracked files remain visible when ignored.
# Within each directory, dot-prefixed directories come first, then other
# directories, then dot-prefixed files and other files. Names are sorted
# case-insensitively within each group, with byte order breaking ties.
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

# Sort the complete trees after adding the logical Git hooks branch. The
# indentation already identifies each entry's parent, including escaped names.
for tree in data/asc/active.tree.txt data/asc/cache/not-gitignored.tree.txt; do
  sorted_tree=$(mktemp "${tree}.XXXXXX") || throw \
    "Error in $BASH_SOURCE line $LINENO: failed to create sorted tree."

  if ! LC_ALL=C awk '
    function render(parent, depth,    i, j, current, previous, indent) {
      for (i = 2; i <= count[parent]; i++) {
        current = child[parent, i]
        j = i - 1
        while (j > 0) {
          previous = child[parent, j]
          if (group[previous] < group[current] ||
              (group[previous] == group[current] && key[previous] < key[current]) ||
              (group[previous] == group[current] && key[previous] == key[current] && name[previous] <= name[current])) {
            break
          }
          child[parent, j + 1] = previous
          j--
        }
        child[parent, j + 1] = current
      }
      indent = ""
      for (i = 0; i < depth; i++) indent = indent "  "
      for (i = 1; i <= count[parent]; i++) {
        current = child[parent, i]
        print indent name[current]
        render(current, depth + 1)
      }
    }
    {
      match($0, /^ */)
      depth = RLENGTH / 2
      entry = substr($0, RLENGTH + 1)
      id = NR
      parent = depth ? stack[depth - 1] : 0
      stack[depth] = id
      name[id] = entry
      key[id] = tolower(entry)
      directory = entry ~ /\/$/
      hidden = substr(entry, 1, 1) == "."
      group[id] = (directory ? 0 : 2) + (hidden ? 0 : 1)
      child[parent, ++count[parent]] = id
    }
    END { render(0, 0) }
  ' "$tree" > "$sorted_tree"; then
    rm -f "$sorted_tree"
    throw "Error in $BASH_SOURCE line $LINENO: failed to sort $tree."
  fi

  chmod --reference="$tree" "$sorted_tree" || throw \
    "Error in $BASH_SOURCE line $LINENO: failed to preserve permissions for $tree."
  mv "$sorted_tree" "$tree" || throw \
    "Error in $BASH_SOURCE line $LINENO: failed to replace $tree."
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
