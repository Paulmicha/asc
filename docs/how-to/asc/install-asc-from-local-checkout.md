# Install ASC from a local checkout

From the source ASC project root, pass the path to an existing target directory.
The installer replaces shared ASC files in that directory. For a cold target it
runs **setup**, including service startup and setup hooks. If initialization
outputs already exist, including in a partially initialized target, it runs
**reinit** to refresh generated state without rerunning setup hooks.

A successful install therefore writes (or refreshes) instance generated files
such as `.env`, `data/asc/globals.sh`, and `data/asc/pivots.mk`. Without those
Make pivots, entry points such as `gacp` fall through the Makefile catch-all and
become silent no-ops. If initialization fails after the file copy, the installer
exits with status **9**, names the failure, and leaves the partial tree for
inspection — it does not report success.

This can run from any ASC project instance. It uses the local state of ASC core
files in the git work tree as the source for a hardcoded list of directories and
files in the given path.

## Arguments

| Position | Global | When omitted |
| --- | --- | --- |
| 1 (required) | target path | — (must already exist as a directory) |
| 2 | `DNA` | Existing `.env` value if the target is already initialized; otherwise the init default `instance` |
| 3 | `STACK_VERSION` | Existing `.env` value, else `v1` |
| 4 | `INSTANCE_TYPE` | Existing `.env` value, else `dev` |
| 5 | `HOST_TYPE` | Existing `.env` value, else `local` |

Argument order matches the default `DEFAULT_VARIANTS` list:
`DNA STACK_VERSION INSTANCE_TYPE HOST_TYPE`. These arguments set the **global
values**, not merely the list of variant names.

On an already initialized target, omitted variant arguments also keep
`PROVISION_USING` and `ASC_APPS` from `.env`, so a reinstall or
`core-upgrade` path does not silently reset them. Supplied values override the
corresponding existing globals. Instance-owned files the installer already
protects (`AGENTS.md`, existing `Makefile` / `.gitignore` /
`.asc_extensions_ignore`, local skills, evidence sidecars, and so on) stay
protected.

If the target is not already a Git work tree, the installer runs `git init`
there before instance init so core's default `ASC_GIT_HOOKS_WIRED` hook wiring
has a `.git/hooks` directory. An existing `.git` without hooks only gets that
hooks directory created.

Paths that contain spaces work from the script directly. From Make, use the
usual escaped form so the path stays one argument.

```sh
# Synchronize (replace) another project instance from the current local
# ASC source tree, then initialize it.
make core-install path/to/folder
# Or :
asc/core/install.sh path/to/folder

# Explicit variant globals (DNA, STACK_VERSION, INSTANCE_TYPE, HOST_TYPE) :
make core-install path/to/folder home v2 prod local
# Or :
asc/core/install.sh path/to/folder home v2 prod local

# Path containing spaces :
make core-install "'path/with spaces'"
# Or :
asc/core/install.sh 'path/with spaces'
```

To use the public upstream repository as the source, see
[Upgrade ASC from upstream](upgrade-asc-from-upstream.md).
