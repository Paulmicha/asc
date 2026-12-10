# YAML declaration semicolon safety and notice call-local env

**Date:** 2026-12-01  
**Status:** Implemented (focused tests PASS; full `make core-test` not run)  
**Scope:** mother (`asc/`)  
**Authorization:** review follow-up on dump-path alias + shell notice leakage

Generic remediation for two runtime regressions found after the dump-path alias landed. No client identifiers.

## Goal

1. Keep quoted YAML global values intact when `f_instance_yaml_alias_db_dumps_paths` rewrites declarations (do not split on semicolons inside values).
2. Keep `notice` defaults (`LV`, `HANDLER`, `DEFAULT_VARIANTS`, `ARGS`) call-local so a later `throw` still gets its own defaults.

## What was done

- **YAML alias:** quote-aware split on the declaration separator ` ; ` in `f_instance_yaml_alias_db_dumps_paths` (`asc/instance/instance.inc.sh`). Unrelated values such as `https://example.test/a;b=c` stay intact through parse + alias.
- **notice:** `local` + export for `ARGS` / `LV` / `HANDLER` / `DEFAULT_VARIANTS` in `asc/core/utils/shell.manual-inc.sh` so caller unset/existing values survive return.
- **Tests:** `asc/core/tests/db_dumps_alias.test.sh` (semicolon through YAML load path); `asc/core/tests/shell.test.sh` (notice unset + existing caller values). Focused suites PASS on mother.

## Verification

```bash
bash asc/core/tests/db_dumps_alias.test.sh
bash asc/core/tests/shell.test.sh
```

Full `make core-test` not run in this pass.

## Privacy

Diff scanned for client-identifying strings (exclude `asc/vendor/**`): clean.
