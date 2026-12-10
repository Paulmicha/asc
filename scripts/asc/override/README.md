# ASC file overrides

`scripts/asc/override/` is the only directory ASC checks for file overrides.
To replace a hook or autoloaded include, copy the original and replace the
its relative path with `scripts/asc/override/` - as in the following examples :

| Original | Override |
| --- | --- |
| `asc/git/init.hook.sh` | `scripts/asc/override/asc/git/init.hook.sh` |
| `asc/extensions/compose/compose.inc.sh` | `scripts/asc/override/asc/extensions/compose/compose.inc.sh` |

`hook` replaces each matched implementation, while `hook_ms` replaces the
winner after ranking. Lookup-only calls show the original candidates.
Bootstrap also checks for counterparts when loading eager and optional
includes. Global declarations under `asc/` follow the same convention.

Move any local counterparts from the retired `scripts/overrides/` directory
into `scripts/asc/override/`, preserving their relative paths. Run `make cc`
after adding, moving, or removing overrides so ASC rebuilds the hook cache.

`make core-upgrade` preserves this directory and installs the resolver from the
selected upstream version. Use an upstream version that supports this layout.

Use `scripts/asc/extend/` for project actions and normal hook implementations.
Keep `.env-local*.yml` and `.asc_extensions_ignore` in the project root.
Use instance-owned paths for local documentation.
