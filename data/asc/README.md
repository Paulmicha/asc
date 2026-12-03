# Generated ASC state

ASC generates the files described here for the local instance. They are
Git-ignored in the mother checkout. Edit their source configuration and
regenerate them.

## Initialization and discovery

- `globals.sh` contains the instance's generated global values. Bootstrap
  sources it by default when present. Active `global.vars.sh` files are inputs.
- `pivots.mk` defines Make shortcuts for discovered actions and test cases.
- `cache/` holds rebuildable artifacts, including the discovery inventory
  and stamp under `core/`, hook lookups under `hook/`, `pivots.sh`, and
  `test-cases.sh`.

See [instance initialization](../../asc/instance/instance.inc.sh) and the
[README's cache section](../../README.md#asc-cache--dataasccache).

## Tree snapshots

From an initialized instance, run `make tree-write`. The direct action is
[`asc/instance/tree/write.sh`](../../asc/instance/tree/write.sh).

- `cache/not-gitignored.tree.txt` lists existing tracked files and untracked
  files visible to Git under its standard exclusions.
- `active.tree.txt` starts from the same inventory, applies the selected
  ASC extension ignore file, drops `.asc_subjects_ignore` files and root
  `.vscode/`, and includes existing standard Git hooks under `.git/hooks/`.

These are indented text snapshots of paths. At each level, directories come
before files, and dot-prefixed names come first within each group. Names are
sorted case-insensitively, with byte order breaking ties. The active snapshot uses
extension-level filtering and is distinct from the bootstrap's discovered
actions and hooks. YAML encoding, tree diffs, and synchronization remain
proposals in the [README](../../README.md#yaml-codec-for-state--tree-cache-diff).
