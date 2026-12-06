# Disposable baseline measurement — tests near owned subjects

| Field | Value |
|---|---|
| **Date** | 2026-12-03 |
| **Status** | recorded — baseline / **proxy** timings + YAML parser pilot disposable verify |
| **Plan** | [03-tests-near-owned-subjects.md](03-tests-near-owned-subjects.md) |
| **Pilot** | YAML parser subset **implemented**; disposable E2E results appended below |

## Method

1. Detached git worktree from mother `HEAD` at
   `/tmp/asc-measure-2026-12-03-231976` (commit `9d6300f3`).
2. Disposable `make init` inside that tree only (generated `pivots.mk` +
   `data/asc/cache/test-cases.sh`). Live mother was **not** reinit’d and was
   **not** the mutation target.
3. Timed `make core-test` with `ASC_TEST_RESULTS` unset (archives default **ON**,
   `ASC_TEST_RESULTS:-1`).
4. Timed two **PROXY** individual suites after a fresh disposable reinit
   (registry present). These are **not** the proposed smoke set / heartbeat.
5. Removed the disposable worktree after recording (see Cleanup).

Mother `git pull` failed (SSH publickey). Local mother was already level with
`origin/main` and clean; that failure did not block measurement.

## Conditions

| Item | Value |
|---|---|
| Machine | hostname `debian`; Linux 6.12.118+deb13-amd64; Intel Core i7-4700HQ @ 2.40GHz; 8 threads (4c/2t) |
| Disposable path | `/tmp/asc-measure-2026-12-03-231976` |
| Commit | `9d6300f3` (detached) |
| DNA / instance | `DNA=instance`, `INSTANCE_TYPE=dev`, `HOST_TYPE=local`, `PROVISION_USING=asc` |
| Enabled extensions | **builder**, **file_registry** (all other listed extensions ignored via `.asc_extensions_ignore`) |
| Archives | **ON** (default; `ASC_TEST_RESULTS` unset) |
| SUT | `local` (default from `asc/core/test.sh`) |
| Live mother registry | `data/asc/cache/test-cases.sh` **absent** (unchanged) |
| Disposable registry | present after `make init`; **cleared** by `bootstrap.test.sh` cache-clear case |

## Aggregate `make core-test` (incomplete — fail-fast)

| Run | Wall clock | Exit | Notes |
|---|---|---|---|
| **Cold** | **64.589 s** | 2 | First full `make core-test` after disposable `make init` |
| **Warm** | **63.643 s** | 2 | Immediate second run |

Both runs aborted in `asc/core/tests/dsl.test.sh` (`FAILED`, 24 assertions;
Make `ds` carrier reported `Nothing to be done for 'ds'`). Suites completed
before abort: `autoload`, `bootstrap`, `caller_opt_inc`, `cron`,
`db_dumps_alias`, `db_thin_opt_inc`, then `dsl` (failed). Remaining core
suites and the builder `test/core` contribution were **not** reached.

**Interpretation:** these numbers are abort-truncated wall clocks for the
**current** core batch under fail-fast — **not** a full green baseline and
**not** a proposed-heartbeat duration. A proposed smoke set does not exist yet.

Archive evidence was written under
`data/test/result/local/test/core/core-<batch-hash>/` (summary present).

## PROXY individual suites (not heartbeat)

Timed only after disposable reinit restored `test-cases.sh`. Label: **PROXY**.

| Proxy target | Wall clock | Exit | Notes |
|---|---|---|---|
| `make core-test-required-programs` | **1.267 s** | 0 | 1 case OK |
| `make core-test-bootstrap` | **6.007 s** | 0 | 14 cases OK; cache-clear removes `data/asc/cache/test-cases.sh` |

Same Make targets **fail immediately** when the registry is missing (live mother
today, and disposable after bootstrap cache-clear):

```text
Error in f_test_run_case_by_target() - missing data/asc/cache/test-cases.sh.
-> Run make reinit to regenerate test-case targets.
```

Observed wall clock for that failure mode: ~0.09–0.10 s (not a suite duration).

## Learnings

- Disposable worktree alone is insufficient: gitignored `data/asc/pivots.mk`
  must be generated (`make init`) or `make core-test` is a no-op.
- Live mother currently has `pivots.mk` but **no** `test-cases.sh`; individual
  `test-core-*` targets are **generated** yet **non-functional** until reinit.
- `bootstrap.test.sh` clears `data/asc/cache/`, so individual targets stop
  working after that suite unless the registry is regenerated.
- Fail-fast on `dsl.test.sh` prevents a complete current-baseline duration in
  this disposable configuration.

## Cleanup (baseline measurement)

Disposable worktree path noted above; remove with
`git -C "$HOME/Documents/asc" worktree remove --force /tmp/asc-measure-2026-12-03-231976`
(and delete the directory if needed) after this note is linked from the plan.

---

## YAML parser pilot — disposable E2E (2026-12-03)

| Item | Value |
|---|---|
| Disposable path | `/tmp/asc-yml-pilot-20261203-295292` |
| Base commit | `9d6300f3` (detached) + synced uncommitted pilot sources from mother WIP |
| Init | `make init` regenerated `data/asc/pivots.mk` + `data/asc/cache/test-cases.sh` |
| Archives | **ON** (default) |
| Enabled extensions | builder, file_registry (same ignore set as mother) |

| Check | Result | Wall | Notes |
|---|---|---|---|
| Discovery / pivot | **OK** | — | `yml-test` + `yml-test-parser` in pivots; registry scope `yml/test`, batch `asc/yml/test` |
| `make yml-test` | **OK** (exit 0) | **2.520 s** | 6 parser cases |
| `make yml-test-parser` | **OK** (exit 0) | **2.114 s** | Individual target after registry present |
| `make core-test-yml` | **OK** (exit 0) | **2.284 s** | 7 **consumer** cases only — no parser double-run |
| Failure propagation | **OK** (make exit 2) | **2.101 s** | Disposable-only `test_yml_pilot_fail_probe`; restored; mother never had probe |
| Archive scope | **OK** | — | `data/test/result/local/yml/test/test-79dd3fb23982a1bdeb9d054638cfcbdeb1048251ba8ca45e3f1cdb8f5545e440/` (+ `summary.yml`) |

**Not run in this pilot:** aggregate wiring, heartbeat cutover, live-mother `make reinit`, commits.

### Cleanup (pilot disposable)

```bash
git -C "$HOME/Documents/asc" worktree remove --force /tmp/asc-yml-pilot-20261203-295292
```

---

## Diagnosis — DSL fail-fast + bootstrap cache clear (2026-12-03)

| Item | Value |
|---|---|
| Disposable path | `/tmp/asc-diag-2026-12-03-329865` |
| Base commit | `9d6300f3` (detached) |
| Machine | hostname `debian`; Linux 6.12.118+deb13-amd64; Intel Core i7-4700HQ @ 2.40GHz; 8 threads |
| Enabled extensions | builder, file_registry (same `.asc_extensions_ignore` as mother) |
| Archives | **ON** (default) |
| DNA | `DNA=instance`, `INSTANCE_TYPE=dev`, `HOST_TYPE=local`, `PROVISION_USING=asc` |
| Init | disposable `make init` only |

### Repro evidence

| Check | Result | Wall | Notes |
|---|---|---|---|
| `make core-test` after init | exit 2 | **81.3 s** | Fail-fast in `dsl.test.sh` (24 ASSERTs). Suites before abort: autoload → bootstrap → caller_opt_inc → cron → db_dumps_alias → db_thin_opt_inc → **dsl FAILED**. |
| `make core-test-dsl` alone | exit 2 | **29.4 s** | Same 24 ASSERTs; direct `asc/dsl.sh` cases OK; Make-carrier cases fail. |
| Smoking gun | — | — | stdout/err: `make[1]: Nothing to be done for 'ds'.` |
| Disposable probe: suite Make goals `ds`→`dsl` only | exit 2 | **27.7 s** | Failures drop **24 → 5**; remaining all in `test_make_ds_collision_goals_no_shell`. Probe restored; mother untouched. |
| `make dsl` (carrier) in disposable | exit 0 | — | `E='slug(foobar)' make dsl` prints `foobar`. |
| `make ds` in disposable | exit 0 | — | Phony empty target: `Nothing to be done for 'ds'.` |
| `make core-test-bootstrap` | exit 0 | **6.8 s** | 14 OK; prints `Cleared local data/asc/cache dir.` |
| Registry after bootstrap | **ABSENT** | — | `data/asc/cache/test-cases.sh` gone; `core/` + `hook/` rebuilt by `f_asc_primitives_cache_ensure`. |
| `make core-test-required-programs` after bootstrap | exit 2 | ~0.1 s | `missing data/asc/cache/test-cases.sh` → “Run make reinit…”. |
| Registry after full `test-core` abort | **ABSENT** | — | Bootstrap ran early in the batch and wiped the registry before DSL abort. |

### Root cause 1 — DSL (incomplete `ds` → `dsl` rename)

Commit `9e68893` renamed the Make recipe `ds:` → `dsl:`, carrier `ds.make.sh` → `dsl.make.sh`, and env `ASC_DS_EXPR` → `E`, and **deleted** the makefile companion-goal refusal block (`ifneq ($(filter ds,$(MAKECMDGOALS)),) … $(error make ds: do not combine…)`).

Left inconsistent:

| Location | Still says / expects | Actual |
|---|---|---|
| `asc/make/default.mk` `.PHONY` | `ds` | recipe is `dsl:` — orphan phony `ds` has **no recipe** |
| `asc/make/make.inc.sh` `f_make_list_hardcoded` | pivot `'ds'` → `asc/dsl.sh` | Make goal is `dsl` |
| `asc/core/tests/dsl.test.sh` Make invocations | `"${DSL_MAKE[@]}" ds` / `make … ds` (e.g. lines ~415–810) | carrier only runs under `dsl` |
| Collision assertions (~493–509) | message `do not combine with other Make goals` / `refusing` | refusal code **removed** from `default.mk` in the same rename |

Direct interpreter coverage (`asc/dsl.sh`, resolve/reject/argv/file/snapshot cases) passes. Failures are Make-carrier delivery, missing-`E`, literal-passthrough-via-Make, and companion-goal refusal.

Not a disposable-init gap, missing dep, or fixture symlink bug: `make dsl` works in the same disposable tree; tests call the old goal name.

### Root cause 2 — bootstrap clears `data/asc/cache/` (incl. `test-cases.sh`)

**Intentional product + suite behavior**, not a stray rm:

1. `test_asc_cache_clear_keeps_globals_and_rebuilds_core` in `asc/core/tests/bootstrap.test.sh` (~109–124) sources `asc/core/cache_clear.sh` **against the live checkout**.
2. `cache_clear.sh` does `rm -rf data/asc/cache` (entire tree, including `test-cases.sh` and `pivots.sh`).
3. Suite asserts cache is gone, then calls `f_asc_primitives_cache_ensure`, which recreates `data/asc/active.sh` + `data/asc/cache/core/stamp` (and later hook lookups) — **not** the test-case registry (written only by init / pivots generation).

Contrast: `test_asc_uninit_purges_active_sh` already uses an isolated fixture under `data/tmp/`. Cache-clear does not.

**Workflow impact:** any run of the bootstrap suite (batch or `make core-test-bootstrap`) invalidates generated individual `test-core-*` targets until `make reinit` / `make init`. Using bootstrap as a heartbeat/proxy timing subject therefore (a) mutates generated state and (b) breaks subsequent individual-target runs in the same tree.

### In-scope for this tests-near-owned-subjects refactor?

| Finding | In this refactor? | Why |
|---|---|---|
| DSL `ds`/`dsl` mismatch + dropped companion refusal | **No** — separate Make/DSL bugfix | Blocks a green full `test-core` baseline, but is carrier/suite drift from rename `9e68893`, not suite relocation or aggregate design. |
| Bootstrap live `cache_clear` wiping `test-cases.sh` | **Partially** — disposition / heartbeat design, not “move bootstrap beside owner” | Plan already flags live-checkout mutation as a reliability defect. Heartbeat/proxy must not include this case as-is; isolating the case (like uninit) or documenting reinit-after is a small reliability fix adjacent to measurement, not the owned-subjects move wave. |

Do **not** fold a silent full DSL rename repair into the relocation wave unless separately authorized. Prefer a dedicated fix so baseline measurement can complete.

### Recommended next steps

1. **Separate bugfix (DSL Make carrier):** align `.PHONY` + recipe name (`dsl`), `f_make_list_hardcoded` pivot (`dsl`), and `dsl.test.sh` Make goals; restore companion-goal refusal for `dsl` (or consciously drop those assertions and update `docs/specs/asc/dsl.md`). Then re-run disposable `make core-test` for a complete baseline.
2. **Bootstrap / registry:** either isolate `test_asc_cache_clear_*` into a disposable fixture (pattern already used for uninit), or keep it out of any proposed heartbeat/proxy set and treat “reinit after bootstrap / `make cc`” as operator contract. Optional: have `cache_clear` preserve or regenerate `test-cases.sh` — product decision, not required for the relocation plan.
3. **Measurement:** after (1), re-record full cold/warm `test-core` walls; keep PROXY timings labeled non-heartbeat; do not treat bootstrap wall alone as smoke duration.

### Cleanup (diagnosis disposable)

```bash
git -C "$HOME/Documents/asc" worktree remove --force /tmp/asc-diag-2026-12-03-329865
```
