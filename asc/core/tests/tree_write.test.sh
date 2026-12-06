#!/usr/bin/env bash

##
# Checks ordering of generated file tree snapshots.
#
# @requires asc/vendor/shunit2
# @see asc/instance/tree/write.sh
#
# @example
#   asc/core/tests/tree_write.test.sh
#

. asc/bootstrap.sh

test_tree_write_sorts_directories_and_files() {
  local dir expected actual snapshot

  dir=$(mktemp -d)
  cp -a asc "$dir/asc"
  git -C "$dir" init -q
  mkdir -p "$dir/sort-check/.hidden" "$dir/sort-check/alpha" "$dir/sort-check/Zulu"
  touch "$dir/sort-check/.hidden/item" "$dir/sort-check/alpha/item" \
    "$dir/sort-check/Zulu/item" "$dir/sort-check/.dot" \
    "$dir/sort-check/beta" "$dir/sort-check/Zoo" "$dir/.git/hooks/pre-commit"

  (cd "$dir" && ASC_BS_SKIP_GLOBALS=1 asc/instance/tree/write.sh) >/dev/null
  assertEquals 'tree writer succeeds' 0 "$?"

  expected=$(printf '%s\n' 'sort-check/' '  .hidden/' '    item' '  alpha/' \
    '    item' '  Zulu/' '    item' '  .dot' '  beta' '  Zoo')

  for snapshot in active.tree.txt cache/not-gitignored.tree.txt; do
    actual=$(awk '/^sort-check\/$/{found=1; print; next} found && /^  /{print; next} found{exit}' "$dir/data/asc/$snapshot")

    assertEquals "$snapshot sorts each group" "$expected" "$actual"
  done

  assertTrue 'Git hooks are sorted among root directories' \
    "head -n 1 '$dir/data/asc/active.tree.txt' | grep -qx '.git/'"

  rm -rf "$dir"
}

. asc/vendor/shunit2/shunit2
