# Override a regular ASC hook

To replace the Git init hook for one project, copy `asc/git/init.hook.sh` to `scripts/asc/override/asc/git/init.hook.sh` and edit the copy. The regular `hook` resolver uses that counterpart when the Git init hook runs.

## Original path examples

The same path rule applies to `hook_ms` and autoloaded includes. For example,
copy `asc/extensions/compose/compose.inc.sh` to
`scripts/asc/override/asc/extensions/compose/compose.inc.sh` to replace that eager
include.
