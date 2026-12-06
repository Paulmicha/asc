# Overrides

Overrides substitute a file after ASC has selected its original path. See
the [README definition](../../../README.md#overrides).

## Paths in this checkout

Replace the leading `asc/` of the selected file with `scripts/asc/override/`.
Bootstrap includes, hook-local optional includes, `hook`, `hook_ms`, and
aggregated global declarations use this directory. Lookup-only hook calls
return the original path.

Run `asc/core/cache_clear.sh` after adding or removing a counterpart to refresh
cached hook selections.

## Example using `hook`

To replace `asc/git/init.hook.sh` when `hook` selects it, create the
following counterpart.

```txt
scripts/asc/override/git/init.hook.sh
```

The same resolver applies to a hook-local optional include.

```txt
asc/test/test.opt-inc.sh
-> scripts/asc/override/test/test.opt-inc.sh
```
