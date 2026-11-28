#!/usr/bin/env bash

##
# Writes Git-visible and enabled-extension trees for this instance.
#
# The active tree uses the extension ignore file selected by ASC bootstrap,
# omits subject-ignore files and root editor settings, and includes an existing
# local pre-commit hook. Git-tracked files remain visible even when ignored.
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
    if (!skip && (ignored[path] || path == ".vscode")) {
      skip = 1
      skip_depth = depth
    }
    if (!skip && line != ".asc_subjects_ignore") {
      print
    }
  }
' <( printf '%s\n' "${extensions_ignore_arr[@]}" ) \
  data/asc/cache/not-gitignored.tree.txt > data/asc/active.tree.txt \
  || throw "Error in $BASH_SOURCE line $LINENO: failed to write 'data/asc/active.tree.txt'."

# TODO do this for all default commit hooks :
arr=()
arr+=('applypatch-msg')
arr+=('pre-applypatch')
arr+=('post-applypatch')
arr+=('pre-commit')
arr+=('prepare-commit-msg')
arr+=('commit-msg')
arr+=('post-commit')
arr+=('pre-rebase')
arr+=('post-checkout')
arr+=('post-merge')
arr+=('pre-push')
arr+=('pre-receive')
arr+=('update')
arr+=('post-update')
arr+=('post-receive')
arr+=('post-update')
arr+=('push-to-checkout')
arr+=('pre-auto-gc')
arr+=('post-rewrite')
arr+=('rebase')
arr+=('sendemail-validate')
arr+=('fsmonitor-watchman')

for name in "${arr[@]}"; do
  if [[ -f ".git/hooks/$name" ]]; then
    printf ".git/\n  hooks/\n    $name\n" >> data/asc/active.tree.txt \
      || throw "Error in $BASH_SOURCE line $LINENO: failed to append the pre-commit hook to 'data/asc/active.tree.txt'."
  fi
done
