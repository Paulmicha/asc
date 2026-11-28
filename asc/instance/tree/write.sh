#!/usr/bin/env bash

##
# Writes Git-visible and enabled-extension trees for this instance.
#
# The active tree uses the extension ignore file selected by ASC bootstrap.
# Git-tracked files remain visible even when they match Git ignore rules.
#
# @example
#   asc/instance/tree/write.sh
#

. asc/bootstrap.sh

set -o pipefail

mkdir -p data/asc/cache || throw \
  "Error in $BASH_SOURCE line $LINENO: mkdir failed."

git ls-files --cached --others --exclude-standard |
  LC_ALL=C sort -u |
  awk -F/ '{
    path = ""
    for (i = 1; i <= NF; i++) {
      path = path (i > 1 ? "/" : "") $i
      if (!seen[path]++) {
        for (j = 1; j < i; j++) {
          printf "  "
        }
        print $i (i < NF ? "/" : "")
      }
    }
  }' > data/asc/cache/not-gitignored.tree.txt \
  || throw "Error in $BASH_SOURCE line $LINENO: git ls-files failed to write 'data/asc/cache/not-gitignored.tree.txt'"

extensions_ignore_arr=()
f_asc_extensions_ignore_load

awk '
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
    line = $0
    depth = 0
    while (substr(line, 1, 2) == "  ") {
      line = substr(line, 3)
      depth++
    }
    sub(/\/$/, "", line)
    parts[depth] = line
    path = parts[0]
    for (i = 1; i <= depth; i++) {
      path = path "/" parts[i]
    }
    if (skip && depth <= skip_depth) {
      skip = 0
    }
    if (!skip && ignored[path]) {
      skip = 1
      skip_depth = depth
    }
    if (!skip) {
      print
    }
  }
' <( printf '%s\n' "${extensions_ignore_arr[@]}" ) \
  data/asc/cache/not-gitignored.tree.txt > data/asc/active.tree.txt \
  || throw "Error in $BASH_SOURCE line $LINENO: failed to write 'data/asc/active.tree.txt'."

# TODO now do a post-processing phase where files like :
# asc/.asc_subjects_ignore
# are also filtered out from the active tree.

# Finally, things like the following can be excluded as they have their place in
# this repo, but not for the use cases the "active tree" will have :
#   .vscode

# On the contrary, files like :
# .git/hooks/pre-commit
# must be in the active tree.
