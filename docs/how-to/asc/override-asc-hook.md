# Override a regular ASC hook

To replace the Git init hook for one project, copy `asc/git/init.hook.sh` to `scripts/asc/override/git/init.hook.sh` and edit the copy. The regular `hook` resolver uses that counterpart when the Git init hook runs.

## Original path examples

Examples :

- if we want to *override* `asc/git/init.hook.sh` = **swap** it with our own copy of that file, we'll place it at that path : `scripts/asc/override/git/init.hook.sh` ;
- `asc/extensions/compose/docker-compose.inc.sh` → `scripts/asc/override/extensions/compose/docker-compose.inc.sh` ;
- etc.

The Compose include example above uses a historical filename. The current eager include is `asc/extensions/compose/compose.inc.sh`. Its autoload resolver uses `scripts/overrides/extensions/compose/compose.inc.sh`. `hook_ms` also uses the autoload resolver.
