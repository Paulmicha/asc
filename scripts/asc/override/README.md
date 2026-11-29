# Overrides

Overrides substitute a file after ASC has selected its original path. See
the [README definition](../../../README.md#overrides).

## Paths in this checkout

The following paths apply to counterparts of files under `asc/`.

| Caller | Where it looks for a counterpart |
|---|---|
| `hook` and hook-local optional includes using `f_hook_resolve_source_path` | `scripts/asc/override/` |
| Bootstrap include loading and `hook_ms` hook-body lookup using `f_autoload_override` | `scripts/overrides/` |

The two resolvers disagree on the base directory. A single override path
for both mechanisms remains unresolved.
[`f_hook_resolve_source_path`](../../../asc/core/hook.manual-inc.sh),
[`f_autoload_override`](../../../asc/core/autoload.manual-inc.sh).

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
