#!/usr/bin/env bash

##
# TODO
#

. asc/bootstrap.sh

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

# TODO now write :
# data/asc/active.tree.txt
# which is a copy of data/asc/cache/not-gitignored.tree.txt
# but filtered with project docroot's .asc_extensions_ignore
