# Lean `core-test` heartbeat and subject test fan-out

| Field | Value |
|---|---|
| **Date** | 2026-12-10 |
| **Status** | draft (finalized for implementation-readiness sign-off with Decisions 1–10, archive overwrite timeline, ledger-mapped case/assertion wave gate, and end-to-end config verification gate) — **no production code edits, suite moves, live instance regenerations, or Git commits authorized yet** |
| **Scope** | Public ASC mother checkout — define the `make core-test` heartbeat contract (new `asc/core/test/` archive identity), audit all suites at case level, design the fail-closed continue-and-report `make test-selected` aggregate with explicit override/upgrade semantics, and sequence atomic, duplicate-free migration and isolated disposable measurement |
| **Source idea** | [Lean `make core-test` heartbeat and subject test fan-out](../../../ideas/2026/12/10-core-test-lean-heartbeat.md) |
| **Earlier idea** | [Place tests near the subjects they exercise](../../../ideas/2026/12/03-tests-near-owned-subjects.md) |
| **Earlier plan & records (historical)** | [Coverage and reliability review](03-tests-near-owned-subjects.md) · [Coverage ledger (2026-12-03 snapshot)](03-tests-near-owned-subjects-ledger.md) · [Disposable measurement](03-tests-near-owned-subjects-measurement.md) |
| **Contracts & guides** | [Test archive spec](../../../specs/asc/test-archive.md) · [Documentation spec](../../../specs/asc/documentation.md) · [Test refactor](01-test-refactor.md) · [Test simplification](01-test-simplification.md) · [Test partial reruns](01-test-partial-reruns.md) · [Tests anti-pattern](../../../anti-patterns/asc/tests.md) · [Abstract subject names](../../../anti-patterns/asc/abstract_subject_names.md) · [Migrate a shared contract](../../../how-to/asc/migrate-a-shared-contract.md) · [Upgrade ASC from upstream](../../../how-to/asc/upgrade-asc-from-upstream.md) |

---

## Grounding, authority, and status labels

Every technical statement in this plan is classified into one of four categories:

- **Observed in source** — verified directly in tracked/live files of the mother checkout on 2026-12-10 (exact file paths, functions, and line references).
- **Agent disposable check (to reproduce during implementation)** — observed in an isolated `/tmp` disposable copy (`git archive HEAD` + isolated `HOME`/`TMPDIR`/`XDG_*`) during 2026-12-10 planning review; not yet independently rerun by the user, and retained as verification checks to reproduce during implementation.
- **Recorded decision** — carried forward from earlier ratified specs/Stage 0 direction or explicitly selected by the user in Decisions 1–10 (§ 9). Historical 2026-12-03 records remain untouched as historical snapshots.
- **Pending confirmation** — the explicit `ASC_TEST_SELECTED_ACTIONS` override/upgrade semantics (§ 6) and any detail marked for final sign-off before Step 0 begins.

**Authority guard:** This plan authorizes **no** production code edits, suite moves, live instance regenerations, `README.md` edits, historical record edits, or Git commits until Step 0 is explicitly authorized. `README.md` remains authoritative human-authored intent; any future `README.md` updates must use escaped `&lt;proposal-YYYY-MM-DD&gt;` blocks per `asc-author-docs` only when authorized.

---

## 1. Revalidation summary and inconsistencies found

### Observed in source (verified 2026-12-10)

- **Core entry point & batch:** [`asc/core/test.sh`](../../../../asc/core/test.sh) registers as Make pivot `core-test`, sets `ASC_TEST_SCOPE='core/test'` and default `ASC_TEST_SUT='local'` (when unset), and triggers `hook -s 'test' -a 'core' -v 'PROVISION_USING HOST_TYPE HOST_OS'`. [`asc/test/core.hook.sh`](../../../../asc/test/core.hook.sh) runs `f_test_batch_exec 'asc/core/tests' || exit $?`.
- **Suite inventory on disk:** **46** `*.test.sh` files exist across the repository:
  - **32** under `asc/core/tests/` (plus helper fixture [`asc/core/tests/dsl_probe.fixture.sh`](../../../../asc/core/tests/dsl_probe.fixture.sh) and inactive WIP file [`asc/core/tests/clone_hook.test.sh-wip.txt`](../../../../asc/core/tests/clone_hook.test.sh-wip.txt)).
  - **1** under `asc/yml/test/` (`parser.test.sh`, invoked by [`asc/yml/test.sh`](../../../../asc/yml/test.sh) → `make yml-test`).
  - **4** under `asc/doc/pdf/tests/` (`core`, `diagram`, `formula`, `paging`, with `common.manual-inc.sh`; direct-only, no public test action).
  - **3** under `asc/extensions/*/test/core/` (`builder`, `compose`, `remote`).
  - **5** under `scripts/asc/contrib/asc/*/test/` (`drupalwt` ×2, `drush` ×1, `mysql` ×1, `pgsql` ×1).
  - **1** under `scripts/asc/contrib/asc/transcription/transcribe/asc/` (`transcribe.test.sh`; direct-only, broken).
- **Enabled extensions on mother:** From [`.asc_extensions_ignore`](../../../../.asc_extensions_ignore) and `data/asc/active.sh`, enabled extensions are `builder`, `file_registry`, and `extend`. All other core and contrib extensions (`compose`, `remote`, `remote_asc`, `remote_db`, `cron`, `db`, `software`, `agent`, `asc/drupalwt`, `asc/drush`, `asc/mysql`, `asc/pgsql`, `asc/transcription`, etc.) are ignored.
- **Live generated state:** `data/asc/pivots.mk` lists `core-test`, `yml-test`, all **32** `core-test-$stem` targets, and `yml-test-parser`. However, `data/asc/cache/test-cases.sh` and `data/asc/cache/pivots.sh` are **absent** on disk (wiped by `bootstrap.test.sh`), so all 33 generated individual targets currently fail immediately on missing `test-cases.sh`.
- **Latest live archive evidence:** `data/test/result/local/core/test/tests-b7c375db507b9d28f59368ec694e1e3167d4464c463c98a24365da3413e50b89/summary.yml` (2026-12-10) shows `dsl` passing (9 suites passed alphabetically through `extensions`), then fail-fast termination at `file_registry` (`test_file_registry_mkdir_failure_throws_code_2: FAIL`). The remaining 22 core suites and the enabled `builder` hook never executed.
- **Active side-effect leak on disk:** `data/asc/registry/` contains 24 orphaned `.shunit_basic_auth_*.reg` files leaked by `test_f_str_basic_auth_credentials` in [`asc/core/tests/utilities.test.sh`](../../../../asc/core/tests/utilities.test.sh).
- **ASC configuration & installer mechanics (observed in source):**
  - [`asc/core/global.manual-inc.sh`](../../../../asc/core/global.manual-inc.sh) lines 503–507: any variable set via `env.yml` / `.env-local.yml` sets `globals_skip_yaml=1` and causes `global()` to **skip all `global.vars.sh` declarations** for that variable (full replacement, not merge).
  - `asc/core/global.manual-inc.sh` lines 111–120 & 598–612: `global VAR "[append]='...'"` accumulates values across `asc/$subject/global.vars.sh` and extension root files `$ext_path/$extension/global.vars.sh` — including `scripts/asc/extend/global.vars.sh` (because `extend` is always enabled). [`asc/instance/reinit.sh`](../../../../asc/instance/reinit.sh) lines 125–130 runs `env -i ... asc/instance/init.sh` so `[append]` globals do not pile up across reinits.
  - [`asc/core/install.sh`](../../../../asc/core/install.sh) replaces `asc/`, `docs/specs/asc/`, `docs/anti-patterns/{asc,general,python}`, `scripts/asc/contrib/asc/`, and shared `.agents/skills/asc-*`, preserves instance `AGENTS.md`, `.env`, and `scripts/asc/extend/`, and automatically runs `reinit` (or `setup` when cold).

### Agent disposable checks (2026-12-10 planning — to reproduce during implementation)

- `Makefile` lines 29–32 define `%:\n\t@:`; `make --no-print-directory nonexistent-action` exited `0` (empty stdout), and on a cold checkout (`data/asc/pivots.mk` absent), `make --no-print-directory slug Hello_ASC` also exited `0` (empty stdout).
- On an initialized checkout, `make --no-print-directory slug 'Hello, ASC!'` output **`hello`** (not `hello-asc`: unquoted `$(MAKECMDGOALS)` splits into `$1=Hello,` and `$2=ASC!`, which `f_str_slug` treats as its separator argument). Single non-reserved token `make --no-print-directory slug Hello_ASC` output exact **`hello-asc`** (`rc=0`); direct `bash asc/instance/slug.sh 'Hello, ASC!'` output `hello-asc` (`rc=0`) in both cold and initialized checkouts.
- `asc/instance/init.sh -y` exited `1` without `.git` and `0` with `.git`, writing `readonly FILE_REGISTRY_HOST_LEVEL_PATH="$SANDBOX/home/.local/state/asc/registry"` when `HOME="$SANDBOX/home"` was set.
- Wrapping shUnit2 `assertEquals` inside `( ... )` broke parent assertion counts and emitted duplicate `event-v1` `seq` numbers (`v1 8 assertion` + `v1 8 phase_end`) because Bash keeps parent `$$` inside subshells.
- Stubbing 35 candidate action paths and calling `f_make_list_entry_points()` confirmed `asc/instance/test.sh` → `make test`, extension-root `test.sh` ignored, `registry` → `reg` synonym rewrite, and an `sp_pair` scope-collision trap when an extension reuses a core subject (`file_registry/host/test.sh` → pivot `file-reg-host-test` but `sp_pair=host/test`).
- Direct standalone runs under default `.asc_extensions_ignore`: `db_thin_opt_inc`, `remote_lifecycle`, `drupalwt` (×2), and `drush/doc_paths` passed (`rc=0`), while `transcription/transcribe.test.sh` failed 9/9 (`rc=1`).

### Inconsistencies between source contracts, existing records, and actual code

| # | Area | Contract / existing record | Observed implementation (2026-12-10) | Impact on this plan |
|---|---|---|---|---|
| 1 | **Core pivot & scope naming** | 2026-12-03 records and `abstract_subject_names.md` still say `test-core` / `test-core-$stem` / `test/core`. | `asc/core/test.sh` uses `core-test` and `ASC_TEST_SCOPE='core/test'`; ratified [`test-archive.md`](../../../specs/asc/test-archive.md) records the rename. | Standardize on `core-test` / `core/test`; keep legacy `test/core` read-only compatibility. |
| 2 | **Suite count & omissions** | 2026-12-03 ledger lists **26** core suites (25 pivots). 2026-12-10 idea prose says 32, table lists **31** (omits `make_generate_notice.test.sh`). | **32** suites in `asc/core/tests/` (all 32 have pivots) + **14** outside = **46** total (`file_registry`, `host_registry`, `instance_lifecycle`, `log_rotate`, `make_call_wrap`, `make_generate_notice`, `drush/doc_paths`, `doc/pdf/*`, `transcription` missing from 2026-12-03 ledger). | Reconcile all **46** suites + case-level splits in § 5 and update the living ledger per wave. |
| 3 | **`instance-test` Make name** | 2026-12-10 idea assumes `asc/instance/test.sh` → `make instance-test`. | `f_make_list_entry_points()` strips leading `instance-`, mapping `asc/instance/test.sh` to **`make test`** (`scope=instance/test`). | Use `asc/test/instance.sh` → `make test-instance` (Decision #5). |
| 4 | **Extension-root `test.sh`** | 2026-12-10 idea suggests `asc/extensions/$ext/test.sh`. | `f_asc_extend()` ignores `$ext_path/$ext/test.sh` completely. | Every extension test action lives under a depth-1 subject dir (`$ext_path/$ext/$subject/$action.sh`). |
| 5 | **Non-existent subjects, `ASC_SYNONYMS`, & `sp_pair` collisions** | 2026-12-10 idea proposes `dsl-test`, `wrap-test`, `fs-test`, `db-test`, `cron-test`, and `file_registry` under `fs-test`. | Core `ASC_SUBJECTS` lacks `dsl`, `wrap`, `fs`, `db`, `cron`. `ASC_SYNONYMS` rewrites `registry` → `reg` in `f_make_task_name()` (not `f_test_case_make_target()`). Colliding extension subjects keep unprefixed `sp_pair` (scope collision). | Use non-colliding owner paths (Decision #5) and enforce `($scope, $batch_dir)` collision checks in `test-selected`. |
| 6 | **Heartbeat candidate safety & live `cache_clear`** | 2026-12-10 idea treats `hook`, `primitives`, `shell`, `caller_opt_inc`, `global`, `utilities` as lean candidates and implies moving `bootstrap.test.sh` avoids cache clearing. | All six mutate live `asc/`, `data/asc/cache/hook/`, or `data/asc/registry/` without safe traps. Moving `bootstrap.test.sh` still executes `rm -rf data/asc/cache`, wiping `test-cases.sh` and `pivots.sh` under any action. | Require Step 2 child-fixture isolation before any suite enters the heartbeat or moves (§ 3). |
| 7 | **Fail-fast & hook exit-code swallowing** | 2026-12-10 idea implies `make core-test` runs all 32 suites + enabled extension hooks. | `f_test_batch_exec()` breaks on first failure; `asc/test/core.hook.sh` uses `|| exit $?`. Conversely, `builder`, `compose`, `remote`, `mysql`, `pgsql` hooks omit `|| exit $?`, and `hook()` ends cold cache runs with `cat > "$hook_cache_file"` (exit `0`), while 14 non-test `*.hook.sh` files end in `fi`/`done`/`esac`. | Keep generic `hook()` and `builder/test/core.hook.sh` unchanged (Decision #10); harden non-builder hooks or move to subject actions; document actual boundary honestly. |
| 8 | **Broken contrib hook/script paths** | `mysql`/`pgsql` docblocks claim `test/core`; `transcription` calls `asc/extensions/transcription/...`. | `mysql`/`pgsql` files are named `asc.hook.sh` (never matched by `test/core`) and point to nonexistent `asc/extensions/{mysql,pgsql}/test/asc`. `transcription` fails 9/9 directly while ignored and uses stale paths. | Keep out of heartbeat; repair during owning-extension Wave 4c. |
| 9 | **Hardcoded `ds` vs `dsl` drift** | 2026-12-03 diagnosis noted `dsl.test.sh` failures. | `default.mk` (`dsl:`) and `dsl.test.sh` pass, but `f_make_list_hardcoded()` line 317 still registers `'ds'` → `'asc/dsl.sh'`. | Out of scope; track as separate Make/DSL cleanup. |
| 10 | **Public-action override gap** | Override guidance may imply `scripts/asc/override/` overrides any action script under `asc/`. | `asc/make/call_wrap.make.sh` runs `eval "$p_real_script $escaped_args"` without `f_hook_resolve_source_path()`. | Overrides apply to includes, opt-incs, `global.vars.sh`, and hooks — not directly to Make-invoked action scripts. |
| 11 | **Core hook variants, sibling dir, & `test_group.tpl.sh`** | `asc/core/test.sh` passes `-v 'PROVISION_USING HOST_TYPE HOST_OS'`; `f_test_batch_dir_from_script()` prefers singular `asc/core/test` over plural `asc/core/tests`. | Hook docblocks and `core.hook.tpl.sh` say `-v 'HOST_TYPE PROVISION_USING'`. `asc/extensions/builder/subject/test_group.tpl.sh` line 25 omits `|| exit $?` on `f_test_batch_exec`. | Atomically rename `asc/core/tests/` → `asc/core/test/` and update `asc/test/core.hook.sh` in Step 5 so both dirs never coexist; review templates in Step 6. |
| 12 | **Hook cache path typo, trap clobber, & `README.md` upgrade note** | `file_registry`, `instance_lifecycle`, `log_rotate` tests attempt hook-cache cleanup; `README.md:418` says `upgrade.sh` overwrites `AGENTS.md`. | Those tests check nonexistent `f_cache_clear` and delete plural `data/asc/cache/hooks/`; `file_registry.test.sh` and `wrap.test.sh` overwrite shUnit2's `EXIT` trap. Live `asc/core/upgrade.sh` + `install.test.sh:205` **preserve** `AGENTS.md` and auto-reinit generated state. | Fix typos/traps in Step 2; align upgrade docs in Step 6 without modifying `README.md` unless authorized. |

---

## 2. Heartbeat contract (Area 1)

### Recorded decisions (Decisions #1–#4, #10)
- Make `make core-test` a fast, lean, kernel-level heartbeat with a warm-run engineering aim of **under 30 seconds** (**15 seconds** stretch goal) measured on a documented reference configuration; no hard cross-host timing gate until empirical data supports one (Decision #1).
- Rename the heartbeat batch directory from `asc/core/tests/` to **`asc/core/test/`**, producing a **new batch archive identity** (`data/test/result/$sut/core/test/test-<new-hash>/`) (Decision #4).
- Keep `asc/extensions/builder/test/core/template.test.sh` via `asc/extensions/builder/test/core.hook.sh` untouched (Decision #10).

### What a green `make core-test` establishes

A passing `make core-test` establishes four bounded runtime guarantees on the current host and **initialized** instance configuration:

1. **Host prerequisites (derived from the agreed heartbeat and archive path — Decision #3):**
   Exact source audit of `asc/bootstrap.sh`, `asc/core/{core,hook,autoload,utils}.manual-inc.sh`, `asc/core/test.sh`, `asc/test/{core.hook.sh,test.opt-inc.sh,test_results.opt-inc.sh,shunit2_result_adapter.inc.sh}`, `asc/vendor/shunit2/shunit2`, `asc/make/call_wrap.make.sh`, and `asc/instance/slug.sh` shows what binaries are actually invoked (notably, **`awk` is NOT invoked** by the heartbeat or archive path and is excluded):
   - **Always checked (archive-enabled and archive-disabled):**
     - Existing core base-stack prerequisites: `nohup git tar`
     - Heartbeat + Make dispatch + shUnit2 binaries actually invoked: `make` (pivot dispatch), `stat` (`f_asc_cache_stamp_compute` in `core.manual-inc.sh`), `mktemp` (`shunit2` + `test.opt-inc.sh`), `sed`, `grep`, `cut`, `expr`, `date`, `cat`, `mkdir`, `rm`, `chmod` (`shunit2`, `bootstrap.sh`, `hook.manual-inc.sh`). (`tput` in shUnit2 is optional and guarded.)
   - **Checked only when archiving is enabled (`[[ "${ASC_TEST_RESULTS:-1}" != '0' ]]`):**
     - Default archive-path binaries actually invoked by `test.opt-inc.sh`, `test_results.opt-inc.sh`, and `shunit2_result_adapter.inc.sh`: **`flock`**, **`sha256sum`**, **`tee`**, `find`, `sort`, `wc`, `mv`, `tr`.
   - When `ASC_TEST_RESULTS=0`, the archive-only check is skipped (gated on `f_test_results_enabled`) so archive-disabled runs do not fail on archive-only tools (`flock`, `sha256sum`, `tee`).
2. **Bootstrap & essential context:** `. asc/bootstrap.sh` completes cleanly, loads kernel includes (`utils`, `core`, `hook`, `autoload`, `dsl`) and configured `ASC_INC`, honors `data/asc/globals.sh` when present, and populates non-empty `ASC_SUBJECTS`, `ASC_ACTIONS`, and `ASC_INC` (using repaired assertions, not broken `[ -e $VAR ]`).
3. **Core autoload & real hook invocation:** Representative pure autoload checks pass, **and** a minimal isolated hook **actually executes** (not a dry-run lookup) inside a disposable child working directory under `$SHUNIT_TMPDIR`, proving hook discovery + opt-inc seeding + sourcing + execution without writing into live `asc/` or live `data/asc/cache/hook/`.
4. **Representative public-action dispatch (Decision #2):** Both the initialized Make pivot path and direct script execution succeed on a pure core action (`asc/instance/slug.sh`), failing clearly if generated pivots are missing.

### Concrete representative public-action dispatch smoke (Decision #2)

| Case | Command | Precondition & expected result | What it proves & fails on |
|---|---|---|---|
| `test_public_action_dispatch_via_make` | `make --no-print-directory slug Hello_ASC` | **Initialized instance required:** assert `[ -f data/asc/pivots.mk ]` with a clear diagnostic (`missing data/asc/pivots.mk; run make init`) before invoking Make; assert `rc == 0`, exact stdout `hello-asc`, empty stderr. | Exercises `Makefile` → `data/asc/pivots.mk` → `asc/make/call_wrap.make.sh` → `asc/bootstrap.sh` → `asc/instance/slug.sh` → `f_str_slug`. Single whitespace-free, non-reserved token avoids `$(MAKECMDGOALS)` word splitting (`Hello, ASC!` splits into `$1=Hello,` + `$2=ASC!`). Fails clearly on missing `pivots.mk` rather than silently exiting `0` under `Makefile`'s `%:` rule. |
| `test_public_action_dispatch_direct` | `bash asc/instance/slug.sh 'Hello, ASC!'` | Works in both cold and initialized checkouts; assert `rc == 0`, exact stdout `hello-asc`, empty stderr. | Exercises direct action execution and multi-word quoting without Make. |

- **Cold-checkout scope:** Cold/uninitialized Make dispatch is explicitly **out of scope** for `make core-test` (which itself requires `data/asc/pivots.mk`) and fails clearly with a diagnostic rather than silently passing under `%:`!
- **Limits:** Proves one pure action dispatches cleanly through Make and directly. Does **not** prove every generated pivot, `data/asc/cache/test-cases.sh`, extension actions, side-effecting hooks, or remote/container stacks.

### Concrete distinction: hook lookup vs hook invocation smoke

A dry-run lookup (`hook -t` or `hook_ms 'dry-run'`) verifies **path discovery and ranking only** — it never executes a hook body and **must not** be described as proof of hook invocation. The heartbeat hook smoke must execute a real hook body in a child bash process rooted in a disposable working directory under `$SHUNIT_TMPDIR`, assert the hook body's observed output and exit `0` in the parent shUnit2 test, and leave zero files in live `asc/` or live `data/asc/cache/hook/`.

### Permitted vs forbidden side effects of `make core-test`

Calling `make core-test` "read-only" is inaccurate because bootstrap and result archiving maintain generated sidecars. The contract defines an explicit allowlist:

| Category | Permitted side effects | Forbidden side effects |
|---|---|---|
| **Bootstrap & discovery caches** | Reading or refreshing `data/asc/active.sh` and `data/asc/cache/core/stamp` when cold/stale; writing `data/asc/cache/hook/` entries for hooks actually invoked during the heartbeat (`test/core`, `test/result`, `asc/*bootstrap`). | Calling `asc/core/cache_clear.sh` (`rm -rf data/asc/cache`), deleting `data/asc/cache/test-cases.sh` or `data/asc/cache/pivots.sh`, touching `.asc_extensions_ignore`, or backdating `data/asc/active.sh`. |
| **Test archives** | When `ASC_TEST_RESULTS!=0`, creating/updating the new heartbeat archive identity `data/test/result/$sut/core/test/test-<new-hash>/` (`lock`, `batch.yml`, `summary.yml`, `output.txt`, `state/$suite`, `attempts/$run_id/...`) and ensuring `data/test/report/` exists, per [`test-archive.md`](../../../specs/asc/test-archive.md). | Writing to `data/test/frozen/`, altering the old `data/test/result/$sut/core/test/tests-<old-hash>/` live tree, altering any other `$scope`/`$batch`, or modifying existing `data/test/report/` files. |
| **Ephemeral scratch** | Creating temporary dirs/files strictly under `$SHUNIT_TMPDIR` (or `${TMPDIR:-/tmp}`) and removing them before return or on `SIGINT`/`SIGTERM`. | Creating, appending to, renaming, or `chmod`-ing files in `asc/`, `asc/extensions/`, `scripts/asc/`, checkout root (`_asc_dir_test`, `NEXT_STEPS.*`, `gates.*`), `data/asc/registry/`, `data/log/`, `data/thread/`, or host paths (`$HOME/.local/state/asc/registry`, `$HOME/.bashrc`, etc.). |

---

## 3. Safe candidate selection and shUnit2 isolation rules (Area 2)

### Safe shUnit2 fixture isolation pattern (protects failure counts, teardown, and `event-v1`)

#### Why naive subshells and top-level `EXIT` traps break shUnit2

1. **Wrapping `assert*` inside `( ... )` breaks failure reporting and `event-v1`:** shUnit2 tracks `__shunit_assertsPassed`, `__shunit_assertsFailed`, `__shunit_assertsTotal`, `__shunit_testSuccess`, and `__shunit_testsFailed` in parent shell variables, and `asc/test/shunit2_result_adapter.inc.sh` tracks `_asc_seq_` in the parent shell while matching `$$ = ASC_TEST_CAPTURE_PID`. In Bash, `$$` inside `( ... )` remains the **parent PID**, so running `assertEquals` inside `( ... )` fails to update parent counters and emits duplicate `event-v1` `seq` numbers (triggering `mark_stream_invalid` in `f_test_results_consume_event_file()`, observed in agent disposable check — reproduce in Step 2 verification).
2. **Setting `trap '...' EXIT` inside a test function clobbers shUnit2:** shUnit2 installs `trap '_shunit_cleanup EXIT' 0`, `trap '_shunit_cleanup INT' 2`, and `trap '_shunit_cleanup TERM' 15` (`asc/vendor/shunit2/shunit2:1157-1159`). Top-level `trap '...' EXIT` / `trap - EXIT` (currently in `file_registry.test.sh` and `wrap.test.sh`) overwrites shUnit2's handler.

#### Mandatory isolation pattern for all hardened suites

1. **Keep every `assert*` call in the parent shUnit2 test function.** Never invoke shUnit2 `assert*` helpers inside a subshell or child process.
2. **Run only mutating SUT work inside an isolated child `bash` process** (`bash -c ...` with clean `env` — a new PID cleanly disables inherited `ASC_TEST_CAPTURE_PID` and allows `env -u FILE_REGISTRY_HOST_LEVEL_PATH HOME=...` isolation), writing stdout, stderr, probe logs, and exit status to files under `$SHUNIT_TMPDIR`.
3. **Install signal-propagating cleanup traps inside the child process** so `SIGINT`/`SIGTERM` restores permissions, removes the disposable fixture, and terminates with the signal (never exiting `0`):
   ```bash
   # Inside the child bash process ONLY (never in the parent shUnit2 test function):
   _child_cleanup() {
     chmod -R u+w -- "$fixture_dir" "$fixture_home" 2>/dev/null || true
     rm -rf -- "$fixture_dir" "$fixture_home"
   }
   trap '_child_cleanup' EXIT
   trap '_child_cleanup; trap - INT EXIT; kill -INT $$' INT
   trap '_child_cleanup; trap - TERM EXIT; kill -TERM $$' TERM
   ```
4. **Never call `trap ... EXIT|INT|TERM` or `trap - EXIT` in the parent shUnit2 shell.** Use `tearDown()` and `oneTimeTearDown()` for suite-owned temp paths (rooted inside `$SHUNIT_TMPDIR` so shUnit2's `_shunit_cleanup` removes them on `EXIT`/`INT`/`TERM`, with `chmod -R u+w` handled inside the child trap before any permission lock can outlive the child).

### Detailed case-level audit: `asc/core/tests/hook.test.sh` (16 cases — observed in source)

`hook.test.sh` **cannot** enter the heartbeat as-is. Its `oneTimeSetUp()` writes `asc/$s/nftaschhnc_dry_run.hook.sh` into every core subject dir under `asc/`, creates `asc/extensions/nftaschdehnc/` (11 files, invalidating `asc/extensions` mtime), deletes `data/asc/cache/hook/*nftaschhnc*`, and has no signal cleanup.

| Case(s) in `hook.test.sh` | Observed side effects | Heartbeat suitability | Required remediation |
|---|---|---|---|
| `test_f_hook_cache_key_canonical`, `test_f_hook_cache_key_flags`, `test_f_provision_using_lookup_values`, `test_f_hook_variant_values_add`, `test_hook_ms_rung_order` (5 cases) | Pure in-memory Bash; zero filesystem or cache writes. | Move to `core-test-full` (too narrow alone for live hook invocation). | Keep assertions in parent; no fixture isolation needed. |
| `test_asc_hook_single_action`, `test_asc_hook_subject`, `test_asc_hook_combinatory_variants`, `test_asc_hook_prefix`, `test_asc_hook_prefix_variants`, `test_asc_hook_prefix_combinatory_variants`, `test_hook_cache_debug_and_warmup_share_file` (7 cases) | Depend on `oneTimeSetUp()` files in live `asc/*/` and `asc/extensions/nftaschdehnc/`; each deletes `data/asc/cache/hook/*nftaschhnc*`. | **Exclude from heartbeat.** | Run hook calls in child `bash` process rooted in disposable ASC fixture under `$SHUNIT_TMPDIR` (with child `EXIT`/`INT`/`TERM` traps); assert captured outputs in parent. |
| `test_hook_cache_warmup_hit_skips_body` (1 case) | Creates live `asc/test/nftaschw.hook.sh` and `data/asc/nftaschw_marker.txt`; deletes `data/asc/cache/hook/*nftaschw*`. | **Exclude from heartbeat.** | Same child disposable fixture + parent assertions. |
| `test_hook_lookup_repeated_filters_keep_direct_candidates` (1 case) | Creates live `asc/test/nftasclook.hook.sh` and `data/asc/nftasclook-dbg.txt`; deletes `data/asc/cache/hook/*nftasclook*`. | **Exclude from heartbeat.** | Same child disposable fixture + parent assertions. |
| `test_f_hook_opt_inc_append_candidates` (1 case) | Touches files in live `asc/extensions/nftaschdehnc/test/`. | **Exclude from heartbeat.** | Child disposable dir under `$SHUNIT_TMPDIR` + parent assertions. |
| `test_hook_ms_extend_beats_contrib` (1 case) | Creates dirs/files under live `scripts/asc/contrib/asc/zzscorea/`, `scripts/asc/contrib/zzvendor/zzscorev/`, `scripts/asc/extend/zzscore/`; deletes `data/asc/cache/hook/*zzscore*`. | **Exclude from heartbeat.** | Child disposable ASC fixture + parent assertions. |

### Detailed case-level audit: `asc/core/tests/bootstrap.test.sh` (14 cases — observed in source)

**Critical finding:** Moving `bootstrap.test.sh` to another action **does not make it safe**. `test_asc_cache_clear_keeps_globals_and_rebuilds_core` runs `asc/core/cache_clear.sh` (`rm -rf data/asc/cache`) in the live checkout, deleting `data/asc/cache/test-cases.sh` and `data/asc/cache/pivots.sh` and breaking every generated individual Make target regardless of which action runs it.

| Case(s) in `bootstrap.test.sh` | Observed side effects & defects | Heartbeat suitability | Required remediation |
|---|---|---|---|
| `test_asc_has_essential_globals` (1 case) | Read-only, **but broken**: tests `[ -e $ASC_SUBJECTS ]` (file existence on a word list). | **Heartbeat smoke after repair.** | Repair assertions to verify non-empty `ASC_SUBJECTS`, `ASC_ACTIONS`, `ASC_INC` and required core tokens (`core`, `core/test`). |
| `test_asc_yml_inc_not_in_kernel_includes`, `test_asc_utils_inc_is_kernel_include`, `test_asc_core_manual_inc_is_kernel_not_on_asc_inc`, `test_asc_global_inc_not_in_kernel_includes`, `test_asc_yml_inc_on_asc_inc_defines_parse`, `test_asc_test_inc_not_on_asc_inc`, `test_git_helpers_absent_from_bare_bootstrap` (7 cases) | Read-only child `bash -c '. asc/bootstrap.sh ...'` checks. | Move to `core-test-full`. | Measure subshell cost in Step 1. |
| `test_asc_cache_stamp_includes_instance_identity` (1 case) | Pure in-memory `f_asc_cache_stamp_compute`. | Move to `core-test-full`. | None. |
| `test_asc_autoload_override_works` (1 case) | Uses `mktemp -d` + `pushd`/`popd` in parent without signal cleanup. | Move to `core-test-full`. | Run inside child process rooted in `$SHUNIT_TMPDIR` with parent assertions. |
| `test_asc_uninit_purges_active_sh` (1 case) | Copies `asc/` into `data/tmp/uninit-active.XXXXXX` and runs `uninit.sh`; slow; no interrupt cleanup. | **Exclude from heartbeat.** | Run in child process under `$SHUNIT_TMPDIR` with signal-propagating trap + parent assertions. |
| `test_asc_primitives_cache_stamp_match_skips_extend` (1 case) | Backdates live `data/asc/active.sh` mtime. | **Exclude from heartbeat.** | Move into child disposable ASC fixture with parent assertions. |
| `test_asc_primitives_cache_ignore_touch_rebuilds_and_wipes_hooks` (1 case) | Touches tracked `.asc_extensions_ignore`, backdates live `data/asc/active.sh`, wipes live `data/asc/cache/hook/`. | **Exclude from heartbeat.** | **Must** run in child disposable ASC fixture with parent assertions — even after relocation. |
| `test_asc_cache_clear_keeps_globals_and_rebuilds_core` (1 case) | Runs `asc/core/cache_clear.sh` in the **live checkout**, deleting `data/asc/cache/test-cases.sh` and `pivots.sh`. | **Exclude from heartbeat.** | **Must** run in child disposable ASC fixture with parent assertions, plus acceptance check that live `data/asc/cache/test-cases.sh` survives untouched. |

### Case-level audit of remaining candidates & non-heartbeat core suites (observed in source)

| Suite | Cases | Observed side effects / runtime / deps | Verdict & required hardening |
|---|---:|---|---|
| `required_programs.test.sh` | 1 | Read-only check of `nohup`, `git`, `tar`. Fast (~1.3 s proxy). | **Keep in heartbeat.** Expand strictly from heartbeat + archive path (Decision #3; archive-only binaries gated on `ASC_TEST_RESULTS!=0`). |
| `autoload.test.sh` | 4 | 3 pure cases; `test_f_autoload_print_lookup_paths` uses `mktemp -d` under `${TMPDIR:-/tmp}`. | **Keep in heartbeat** after moving temp dir under `$SHUNIT_TMPDIR` + child cleanup. |
| `primitives.test.sh` | 11 | `oneTimeSetUp()` creates live `asc/extensions/nftasoaep/` and clears `data/asc/cache/hook/*nftasoaep*`. | **Exclude from heartbeat.** Child disposable fixture; move to `core-test-full`. |
| `shell.test.sh` | 18 | 11 pure cases; **7 cases** create live `asc/instance/{pre_error,error,post_error}.tmprobe.hook.sh` or `notice.nhprobe`/`error.ehprobe` hooks + cache deletes. | **Exclude from heartbeat.** Child disposable fixture for the 7 probe cases; move to `core-test-full`. |
| `caller_opt_inc.test.sh` | 3 | `oneTimeSetUp()` creates live `asc/extensions/nftcoi/`. | **Exclude from heartbeat.** Child disposable fixture; move to `core-test-full`. |
| `global.test.sh` | 7 | `oneTimeSetUp()` **appends to every tracked `asc/$s/global.vars.sh`**, creates live `asc/extensions/nftascgevdehnc/`, clears hook cache, runs `init.sh -y -r` twice. | **Exclude from heartbeat.** High corruption risk on interrupt; child disposable fixture; move to `core-test-full`. |
| `utilities.test.sh` | 18 | Creates `data/asc/_tmphnc.txt` (order-dependent); `test_f_str_basic_auth_credentials` leaks `data/asc/registry/.shunit_basic_auth_$$.reg` (24 orphans on disk); mixes core, `git`, `test`, and ignored `software`. | **Exclude from heartbeat.** Fix `.reg` leak; isolate compress/extract under `$SHUNIT_TMPDIR`; split by owner at case level (§ 5 Table C). |
| **Live checkout / host mutators** (`extensions`, `file_registry`, `instance_lifecycle`, `log_rotate`, `wrap`, `next_steps`, `file_system`) | 7 suites | Mutate `.asc_extensions_ignore`, `scripts/asc/contrib/`, `asc/instance/*probe*.hook.sh`, `asc/log/write.fs.hook.sh`, `$FILE_REGISTRY_HOST_LEVEL_PATH` (`chmod a-w`!), checkout root (`_asc_dir_test`, `NEXT_STEPS.*`, `gates.*`); `file_registry` & `wrap` clobber shUnit2 `EXIT` trap; 3 suites delete typo path `cache/hooks/` and check nonexistent `f_cache_clear`. | **Exclude from heartbeat.** Step 2 child-process isolation under `$SHUNIT_TMPDIR` + isolated `HOME`/host registry for `file_registry.test.sh` (§ 10) + remove top-level `trap ... EXIT`. |
| **Live `data/` mutators** (`yml`, `logged_wrappers`, `db_dumps_alias`) | 3 suites | Mutate `data/asc/software/apps.manifest.local.yml`, `data/thread/`, `data/log/`, `data/tmp/db-dumps-alias`. | **Exclude from heartbeat.** Isolate into child disposable fixtures under `$SHUNIT_TMPDIR`. |
| **Heavy disposable-root suites** (`cron`, `dsl`, `git_readme_toc`, `host_shell_aliases`, `install`, `remote_db`, `test_results`, `tree_write`, `md_toc`) | 9 suites | Already use temp dirs/disposable copies; heavy runtime or external tool deps (`dsl` ~29 s proxy, `install` copies full trees + `init.sh`). | **Exclude from heartbeat.** Root temp dirs under `$SHUNIT_TMPDIR` or add signal-propagating child traps. |
| **Pure / minimal non-heartbeat suites** (`db_thin_opt_inc`, `host_registry`, `make_call_wrap`, `make_generate_notice`) | 4 suites | Minimal child-shell or stubbed checks; not kernel heartbeat scope. | **Exclude from heartbeat.** Move directly to owning actions in Step 4. |

---

## 4. Current execution, discovery, hook boundary, and extension verification (Area 5)

### Observed execution & fail-fast semantics

1. **Sequential fail-fast inside a single batch:** [`f_test_batch_exec()`](../../../../asc/test/test.opt-inc.sh) sorts `*.test.sh`, pre-invalidates every suite in the batch (`state/$suite = IN_PROGRESS`), runs sequentially, and **breaks on first nonzero `batch_exit`**. Discovering 32 suites does not mean all 32 run after an early failure.
2. **Short-circuiting across `test/core` hooks:** `asc/test/core.hook.sh` ends with `f_test_batch_exec '...' || exit $?`. Because `hook()` sources each matched hook in the current shell, `exit $?` terminates `asc/core/test.sh` before extension `test/core.hook.sh` files run.

### Hook exit-code boundary (Decision #10 — explicit scope & honest limits)

**Observed in [`asc/core/hook.manual-inc.sh`](../../../../asc/core/hook.manual-inc.sh):** On a cold hook cache miss, `hook()` sources matched hooks ignoring return codes and finishes with `cat > "$hook_cache_file"` (exit `0`). On a warm cache hit, `. "$hook_cache_file"; return` returns only the **last** sourced hook's return code. Across `asc/`, **57** `*.hook.sh` files exist, including **14** non-test hooks ending in `fi`/`done`/`esac` without explicit `return 0`, and non-test callers (`f_test_result_event()`, `f_instance_init()`, `asc/bootstrap.sh`) rely on `hook()`.

- **Recorded decision (Decision #10):**
  - Keep generic `hook()` (`asc/core/hook.manual-inc.sh`) **unchanged** for this work (any future change to generic `hook()` return semantics is a separately gated core contract change requiring cold/warm, multi-hook, and non-test caller regression suites).
  - Keep `asc/extensions/builder/test/core.hook.sh` **byte-for-byte untouched** (Stage 0 direction).
  - For **non-builder** retained `test/core.hook.sh` files touched in Wave 4c (`compose`, `remote`, `drupalwt`, `drush`, repaired `mysql`/`pgsql`), either enforce `f_test_batch_exec '...' || exit $?` (matching `asc/test/core.hook.sh` and `asc/extensions/builder/subject/core.hook.tpl.sh`) or move their checks to dedicated `$subject/test.sh` public actions (which exit directly without routing through `hook()`).
- **Honest boundary (do not overclaim):** While `asc/extensions/builder/test/core.hook.sh` remains untouched without `|| exit $?`, this plan **does not claim universal extension-hook failure propagation** on `test/core`. The tested and guaranteed failure-propagation boundary is:
  1. Core `asc/test/core.hook.sh` (`|| exit $?`),
  2. Every public `$subject/test.sh` action (`f_test_batch_exec ... || exit $?`),
  3. Every hardened non-builder retained `test/core.hook.sh` (`|| exit $?`), and
  4. `make test-selected` across all selected public actions.
  `builder/test/core.hook.sh` remains a documented Stage 0 exception.

### Discovery, Make naming, `sp_pair` scope collisions, and opt-in execution rules

| Rule | Observed behavior (2026-12-10) | Design consequence |
|---|---|---|
| **Core action paths** | `asc/$subject/$action.sh` → `$subject-$action`; `asc/$subject/$object/$action.sh` → `$subject-$object-$action`. Double-extension files (`*.test.sh`, `*.hook.sh`, `*.inc.sh`) are skipped. | `asc/$subject/test.sh` works for existing subjects (`yml`, `git`, `doc`, `doc/pdf`, `host`, `log`, `thread`, `make`, `core`). |
| **`instance-` prefix stripping** | `f_make_list_entry_points()` strips leading `instance-` (`asc/instance/test.sh` → `make test`, `scope=instance/test`). | Working choice uses `asc/test/instance.sh` → `make test-instance` (Decision #5). |
| **Extension-root `test.sh` ignored** | `f_asc_extend()` ignores `$ext_path/$ext/test.sh` completely (agent disposable check — reproduce in Wave 4c). | Every extension action lives under a depth-1 subject directory (`$ext_path/$ext/$subject/$action.sh`). |
| **Cross-namespace `sp_pair` trap** | When an extension reuses a core subject (`file_registry/host/test.sh`, `software/host/test.sh`, `remote_db/remote/test.sh`), `f_make_list_entry_points()` prefixes the Make pivot **but keeps unprefixed `sp_pair`** (`host/test`, `remote/test`), causing an `ASC_TEST_SCOPE` collision (agent disposable check). | Always use a non-colliding extension subject (`file_registry/file_registry/test.sh`, `software/software/test.sh`, `remote_asc/remote_asc/test.sh`) and re-verify `pivots_arr` + `sp_pairs_arr` as each action lands. |
| **`ASC_SYNONYMS` rewrites** | `f_make_task_name()` rewrites `registry` → `reg` (`file_registry/test` → `file-reg-test`), while `f_test_case_make_target()` does not rewrite stems. | Expect `make file-reg-test` and `make file-reg-test-file-registry`. |
| **Individual targets vs direct-only / opt-in** | `f_make_generate_test_cases()` generates `make $task-$stem` **only** for suites in the sibling batch dir of a **currently enabled, discovered public action** after `make reinit`. | Enabled public actions have live individual targets on mother; ignored extensions gain individual targets only when enabled + `make reinit`; `builder` (hook-only) and `doc/pdf` (direct-only unless `doc/pdf/test.sh` is added) intentionally have no individual targets. |
| **Direct opt-in execution of ignored extensions** | Agent disposable check under default `.asc_extensions_ignore`: `db_thin_opt_inc`, `remote_lifecycle`, `drupalwt` (×2), and `drush/doc_paths` passed standalone (`rc=0`); `cron` and `remote_db` self-configure disposable fixtures; **`transcription/transcribe.test.sh` failed 9/9 (`rc=1`)** because `hook_ms` skips ignored extensions; `compose`/`mysql`/`pgsql` `required_programs` require host tools or stack aliases. | Every opt-in suite declares its verified opt-in run mode (*direct standalone* vs *enabled-extension disposable run*), reproduced during Wave 4c. |
| **Override boundaries** | `asc/make/call_wrap.make.sh` runs `eval "$p_real_script $escaped_args"` without `f_hook_resolve_source_path()`. | `scripts/asc/override/` applies to includes, opt-incs, `global.vars.sh`, and hooks — not directly to Make-invoked action scripts. |

### Action discovery matrix (working choices from Decisions #4, #5, #7)

All candidate rows checked via agent disposable discovery on 2026-12-10 must be re-verified via `f_make_list_entry_points()` as each action lands.

| Owner | Action path | Discovery status | Expected Make pivot | Expected `sp_pair` (`ASC_TEST_SCOPE`) | Sibling batch dir | Individual targets on mother? | Notes |
|---|---|---|---|---|---|---|---|
| Core heartbeat | `asc/core/test.sh` | **Observed live** (batch dir renames in Step 5) | `core-test` | `core/test` | `asc/core/test/` (after Step 5) | Yes (`core-test-$stem`) | New batch identity `test-<new-hash>` (Decision #4). |
| YAML (`yml`) | `asc/yml/test.sh` | **Observed live** | `yml-test` | `yml/test` | `asc/yml/test/` | Yes (`yml-test-parser`) | Existing pilot. |
| Broader aggregate | `asc/test/selected.sh` | **Agent disposable check** (Decision #7) | `test-selected` | `test/selected` | None (orchestrator) | N/A | Existing `test` subject; avoids `test-all`. |
| Core substantial | `asc/core/test_full.sh` | **Agent disposable check** (Decision #5) | `core-test-full` | `core/test_full` | `asc/core/test_full/` | Yes (`core-test-full-$stem`) | Disjoint from heartbeat `asc/core/test/`. |
| Core DSL | `asc/core/dsl/test.sh` | **Agent disposable check** (Decision #5) | `core-dsl-test` | `core/dsl/test` | `asc/core/dsl/test/` | Yes (`core-dsl-test-$stem`) | Avoids adding new `dsl` core subject. |
| Test harness | `asc/test/harness.sh` | **Agent disposable check** (Decision #5) | `test-harness` | `test/harness` | `asc/test/harness/` | Yes (`test-harness-$stem`) | No collision with assertion scripts. |
| Instance | `asc/test/instance.sh` | **Agent disposable check** (Decision #5) | `test-instance` | `test/instance` | `asc/test/instance/` | Yes (`test-instance-$stem`) | Avoids `asc/instance/test.sh` → `make test`. |
| Core install (opt-in) | `asc/core/install_test.sh` (candidate — **untested**; or keep in `asc/core/test_full/` with explicit opt-in, see § 5) | **Untested candidate** (verify before Wave 4a) | `core-install-test` (verify) | `core/install_test` (verify) | `asc/core/install_test/` | Yes (`core-install-test-install`) | Keeps `install.test.sh` reachable via its own opt-in action outside `test-selected` default (Decision #9). |
| Make / Log / Thread / Doc / Git / Host | `asc/{make,log,thread,doc,git,host}/test.sh` | **Agent disposable check** | `{make,log,thread,doc,git,host}-test` | `{make,log,thread,doc,git,host}/test` | `asc/$subject/test/` | Yes (`$subject-test-$stem`) | Existing core subjects; re-verify per wave. |
| Doc PDF (opt-in) | `asc/doc/pdf/test.sh` (optional) | **Agent disposable check** | `doc-pdf-test` | `doc/pdf/test` | `asc/doc/pdf/tests/` (plural fallback) | Only if action added; else direct-only | Stays outside heartbeat and default aggregate. |
| `file_registry` ext (enabled on mother) | `asc/extensions/file_registry/file_registry/test.sh` | **Agent disposable check** (Decision #5) | `file-reg-test` | `file_registry/test` | `.../file_registry/test/` | Yes (`file-reg-test-$stem`, ext enabled) | Avoids `host/test` scope collision; selected in mother-owned config (Decision #8). |
| `builder` ext (enabled) | Keep `asc/extensions/builder/test/core.hook.sh` | **Observed live (hook-only)** | Via `core-test` | `core/test` | `.../builder/test/core/` | **No (hook-only, intentional)** | Untouched (Decision #10). |
| Ignored core exts (`cron`, `db`, `remote`, `remote_asc`, `compose`, `software`) | `asc/extensions/$ext/$ext/test.sh` | **Agent disposable check** | `$ext-test` (when enabled) | `$ext/test` | Sibling dirs | **Only when enabled** | Non-colliding subjects avoid `host/test` & `remote/test` scope collisions. |
| Ignored contrib exts (`drupalwt`, `drush`, `mysql`, `pgsql`, `transcription`) | `scripts/asc/contrib/asc/{drupalwt/drupalwt,drush/drush,mysql/mysql,pgsql/pgsql,transcription/transcribe}/test.sh` | **Agent disposable check** | `{drupalwt,drush,mysql,pgsql,transcribe}-test` | `{drupalwt,drush,mysql,pgsql,transcribe}/test` | Sibling dirs | **Only when enabled** | Repair `mysql`/`pgsql` hook+path and `transcription` stale paths in Wave 4c. |

---

## 5. Complete coverage accounting, case-level splits, and wave ledger (Area 3)

This section is this plan's reconciled coverage inventory for all **46** `*.test.sh` suites verified on disk (plus `dsl_probe.fixture.sh` and inactive `clone_hook.test.sh-wip.txt`). The 2026-12-03 ledger remains an untouched historical snapshot; during implementation, the living coverage ledger **must be updated in every migration wave (Step 3, Waves 4a–4c, Step 5)**, never deferred to Step 6 alone.

### A. All 32 active suites in `asc/core/tests/` (observed in source)

| # | Current suite in `asc/core/tests/` | Owner & Wave | Reachable entry point & individual target policy | Default / opt-in status | Evidence required before leaving `asc/core/tests/` |
|---:|---|---|---|---|---|
| 1 | `required_programs.test.sh` | Core host readiness (Step 5 moves to `asc/core/test/`) | `make core-test` / `make core-test-required-programs` | **Heartbeat (default)** | Expand strictly from heartbeat + archive path (Decision #3); verify both `ASC_TEST_RESULTS=1` and `ASC_TEST_RESULTS=0`. |
| 2 | `autoload.test.sh` | Core autoload (Step 2 → Step 5 moves to `asc/core/test/`) | `make core-test` / `make core-test-autoload` | **Heartbeat (default)** | Move `tmpdir` under `$SHUNIT_TMPDIR`; verify warm timing + archive under new `test-<new-hash>`. |
| 3 | `bootstrap.test.sh` (split — Table C) | Core bootstrap (Step 2 → Wave 4a / Step 5) | Smoke in `core-test` (`asc/core/test/bootstrap_smoke.test.sh`); 13 cases in `core-test-full` (`core-test-full-bootstrap`) | Smoke: **Heartbeat**; Full: **Shared default aggregate** | Repair `test_asc_has_essential_globals`; isolate 5 mutating cases in child fixtures; verify live `data/asc/cache/test-cases.sh` survives; case-level dedup = 0. |
| 4 | `hook.test.sh` (split — Table C) | Core hook (Step 2 → Wave 4a / Step 5) | New real hook-invocation smoke in `core-test` (`asc/core/test/dispatch_smoke.test.sh`); all 16 existing cases in `core-test-full` (`core-test-full-hook`) | Smoke: **Heartbeat**; Full: **Shared default aggregate** | Move all 11 mutating cases to child fixtures; verify zero checkout/cache mutation + valid `event-v1`; case-level dedup = 0. |
| 5 | `shell.test.sh` (Table C) | Core utils / shell (Step 2 → Wave 4a) | `core-test-full` (`core-test-full-shell`) | **Shared default aggregate** | Move 7 probe-hook cases to child fixtures; verify all 18 cases pass under `core/test_full`. |
| 6 | `caller_opt_inc.test.sh` | Core opt-inc (Step 2 → Wave 4a) | `core-test-full` (`core-test-full-caller-opt-inc`) | **Shared default aggregate** | Move `asc/extensions/nftcoi/` into child fixture; verify `core/test_full` archive + individual target. |
| 7 | `primitives.test.sh` | Core discovery (Step 2 → Wave 4a) | `core-test-full` (`core-test-full-primitives`) | **Shared default aggregate** | Move `asc/extensions/nftasoaep/` into child fixture; verify `core/test_full` archive + individual target. |
| 8 | `global.test.sh` | Core globals (Step 2 → Wave 4a) | `core-test-full` (`core-test-full-global`) | **Shared default aggregate** | Move `asc/$s/global.vars.sh` append + `nftascgevdehnc` into child fixture; verify tracked `global.vars.sh` mtimes/hashes unchanged. |
| 9 | `file_system.test.sh` | Core fs utils (Step 2 → Wave 4a) | `core-test-full` (`core-test-full-file-system`) | **Shared default aggregate** | Move `_asc_dir_test/` into `$SHUNIT_TMPDIR`; verify `core/test_full` archive + individual target. |
| 10 | `utilities.test.sh` (split — Table C) | Split: core, `git`, `test`, `software` (Step 2 → Waves 4a/4b/4c) | Core → `core-test-full`; `git` → `git-test`; `test` → `test-harness`; `software` → `software-test` (opt-in) | Core/`git`/`test`: **Shared default aggregate**; `software`: **Opt-in** | Fix `.shunit_basic_auth_*.reg` leak; isolate compress/extract; verify all 18 cases accounted for with 0 duplicates. |
| 11 | `extensions.test.sh` | Core ext discovery (Step 2 → Wave 4a) | `core-test-full` (`core-test-full-extensions`) | **Shared default aggregate** | Move `.asc_extensions_ignore` + `scripts/asc/contrib/nftascvehnc/` into child fixture; verify tracked mtime unchanged. |
| 12 | `install.test.sh` | Core install / upgrade (Step 2 → Wave 4a) | Dedicated opt-in action `core-install-test` (`asc/core/install_test.sh`, verify discovery in Wave 4a) + direct `bash` | **Opt-in** (outside `test-selected` default, Decision #9) | Root temp fixtures under `$SHUNIT_TMPDIR` with child traps; verify all 16 cases under new scope. |
| 13 | `dsl.test.sh` (+ `dsl_probe.fixture.sh`) | Core DSL (Wave 4a) | `core-dsl-test` (`core-dsl-test-dsl`) | **Shared default aggregate** | Relocate `dsl_probe.fixture.sh` in same change, update line 62 path, verify all 16 cases + direct invocation. |
| 14 | `test_results.test.sh` | `test` harness (Wave 4a) | `test-harness` (`test-harness-test-results`) | **Shared default aggregate** | Verify all 28 cases pass under `test/harness` without self-collision. |
| 15 | `make_call_wrap.test.sh` | `make` (Wave 4b) | `make-test` (`make-test-make-call-wrap`) | **Shared default aggregate** | Verify 3 cases + individual target + `make/test` archive. |
| 16 | `make_generate_notice.test.sh` | `make` (Wave 4b) | `make-test` (`make-test-make-generate-notice`) | **Shared default aggregate** | Explicitly reconciled; verify pass + individual target. |
| 17 | `log_rotate.test.sh` | `log` (Step 2 → Wave 4b) | `log-test` (`log-test-log-rotate`) | **Shared default aggregate** | Child fixture for probe hooks + `data/log/`; fix `cache/hooks/` typo; verify under `log/test`. |
| 18 | `wrap.test.sh` | `log` / `thread` (Step 2 → Wave 4b) | `log-test` (`log-test-wrap`) | **Shared default aggregate** | Child fixture for `write.fs.hook.sh` hide/restore + `data/log/` + `data/thread/`; remove top-level `trap ... EXIT`. |
| 19 | `logged_wrappers.test.sh` | `log` / `instance` (Step 2 → Wave 4b) | `log-test` (`log-test-logged-wrappers`) | **Shared default aggregate** | Isolate `data/log/` writes in child fixture; verify under `log/test`. |
| 20 | `md_toc.test.sh` | `doc` (Step 2 → Wave 4b) | `doc-test` (`doc-test-md-toc`) | **Shared default aggregate** | Move temp dirs under `$SHUNIT_TMPDIR`; verify 4 cases under `doc/test`. |
| 21 | `next_steps.test.sh` | `doc` (Step 2 → Wave 4b) | `doc-test` (`doc-test-next-steps`) | **Shared default aggregate** | Child fixture for docroot `NEXT_STEPS.*` / `gates.*`; verify under `doc/test`. |
| 22 | `git_readme_toc.test.sh` | `git` (Step 2 → Wave 4b) | `git-test` (`git-test-git-readme-toc`) | **Shared default aggregate** | Temp dirs under `$SHUNIT_TMPDIR` + isolated `GIT_CONFIG_*`; verify 17 cases under `git/test`. |
| 23 | `host_registry.test.sh` | `host` (Wave 4b) | `host-test` (`host-test-host-registry`) | **Shared default aggregate** | Verify pass + individual target + `host/test` archive. |
| 24 | `host_shell_aliases.test.sh` | `host` (Step 2 → Wave 4b) | `host-test` (`host-test-host-shell-aliases`) | **Shared default aggregate** | Fake `HOME` under `$SHUNIT_TMPDIR`; verify 10 cases under `host/test`. |
| 25 | `instance_lifecycle.test.sh` | `instance` (Step 2 → Wave 4a) | `test-instance` (`test-instance-instance-lifecycle`) | **Shared default aggregate** | Child fixture for probe hooks; fix `cache/hooks/` typo; verify 8 cases under `test/instance`. |
| 26 | `db_dumps_alias.test.sh` | `instance` init (Step 2 → Wave 4a) | `test-instance` (`test-instance-db-dumps-alias`) | **Shared default aggregate** | Move `data/tmp/db-dumps-alias` under `$SHUNIT_TMPDIR`; keep DB-oriented stem; verify 8 cases. |
| 27 | `tree_write.test.sh` | `instance` tree (Step 2 → Wave 4a) | `test-instance` (`test-instance-tree-write`) | **Shared default aggregate** | Child cleanup under `$SHUNIT_TMPDIR`; verify under `test/instance`. |
| 28 | `yml.test.sh` (split — 7 consumer cases, Table C) | Split by consumer (Step 2 → Waves 4a/4b/4c) | Core → `test-instance` / `thread-test`; ignored exts → owning ext action | Core: **Shared default aggregate**; ignored exts: **Opt-in** | Isolate `apps.manifest.local.yml` & `data/thread/` in child fixtures; move each case atomically only when destination passes; delete `asc/core/tests/yml.test.sh` once empty. |
| 29 | `file_registry.test.sh` | `file_registry` ext (Step 0 → Step 2 → Wave 4c) | `file-reg-test` (`file-reg-test-file-registry`, enabled on mother) | **Mother-selected extension** (added via mother-owned `scripts/asc/extend/global.vars.sh`, NOT shared default — Decision #8) | Fix Step 0 failure; move probe hooks + `chmod a-w` into child fixture with isolated `HOME`/host registry; remove top-level `trap ... EXIT`. |
| 30 | `cron.test.sh` | `cron` ext (Step 2 → Wave 4c) | `cron-test` when enabled; **opt-in mode:** direct standalone (self-enabling disposable fixture) | **Opt-in** | Child trap cleanup; verify direct standalone + enabled disposable `make cron-test`. |
| 31 | `db_thin_opt_inc.test.sh` | `db` ext (Wave 4c) | `db-test` when enabled; **opt-in mode:** direct standalone (sources `db.inc.sh` + `db.opt-inc.sh`) | **Opt-in** | Reproduce direct standalone + enabled disposable `make db-test`. |
| 32 | `remote_db.test.sh` | `remote_asc` / `remote_db` ext (Step 2 → Wave 4c) | `remote-asc-test` when enabled; **opt-in mode:** direct standalone (sources opt-incs + disposable fixture) | **Opt-in** | Child trap cleanup; verify direct standalone + enabled disposable `make remote-asc-test`. |
| — | `clone_hook.test.sh-wip.txt` | `instance` / `git` (Step 6) | Inactive WIP (not a suite) | Inactive | Disposition explicitly (activate or retire with reason); never silently drop. |

### B. All 14 suites outside `asc/core/tests/` (observed in source)

| # | Current path | Owner | Current invocation | Opt-in / individual-target policy | Proposed wave & evidence |
|---:|---|---|---|---|---|
| 33 | `asc/yml/test/parser.test.sh` | `yml` | `make yml-test` / `make yml-test-parser` | **Implemented pilot**; live individual target after `reinit` | **Step 3:** join initial shared default `test-selected` alongside `core-test`. |
| 34–37 | `asc/doc/pdf/tests/{core,diagram,formula,paging}.test.sh` (4 suites) | `doc/pdf` | Direct only | **Direct-only opt-in** (heavy Python/PDF/Mermaid/Graphviz); no individual target unless `doc/pdf/test.sh` is created | Wave 4b optional `doc-pdf-test`; stays outside heartbeat and default aggregate. |
| 38 | `asc/extensions/builder/test/core/template.test.sh` | `builder` (enabled) | `builder/test/core.hook.sh` via `make core-test` | **Hook-only (no individual target, intentional)** | **Keep untouched** (Decision #10). |
| 39 | `asc/extensions/compose/test/core/required_programs.test.sh` | `compose` (ignored) | `compose/test/core.hook.sh` when enabled | **Opt-in** (requires `docker`); individual target only if `compose-test` added & enabled | Wave 4c: add `\|\| exit $?` on retained hook or move to `compose-test`. |
| 40 | `asc/extensions/remote/test/core/remote_lifecycle.test.sh` | `remote` (ignored) | `remote/test/core.hook.sh` when enabled | **Opt-in** (direct standalone checked `rc=0`); individual target when `remote-test` added & enabled | Wave 4c: move substantial lifecycle tests to `remote/remote/test.sh` (`remote-test`). |
| 41–42 | `scripts/asc/contrib/asc/drupalwt/test/core/{fs_perms_set,drupal_settings_tokens}.test.sh` (2 suites) | `asc/drupalwt` (ignored) | `drupalwt/test/core.hook.sh` when enabled | **Opt-in** (direct standalone checked `rc=0`); individual target when `drupalwt-test` added & enabled | Wave 4c: move to `drupalwt/drupalwt/test.sh` (`drupalwt-test`). |
| 43 | `scripts/asc/contrib/asc/drush/test/core/doc_paths.test.sh` | `asc/drush` (ignored) | `drush/test/core.hook.sh` when enabled | **Opt-in** (direct standalone checked `rc=0`); individual target when `drush-test` added & enabled | Wave 4c: record & move to `drush/drush/test.sh` (`drush-test`). |
| 44 | `scripts/asc/contrib/asc/mysql/test/asc/required_programs.test.sh` | `asc/mysql` (ignored) | Broken `mysql/test/asc.hook.sh` | **Opt-in (enabled-ext disposable run)** — requires `mysql`/`mysqldump` or stack aliases | Wave 4c: repair hook/path mismatch; move to `mysql/mysql/test.sh` (`mysql-test`). |
| 45 | `scripts/asc/contrib/asc/pgsql/test/asc/required_programs.test.sh` | `asc/pgsql` (ignored) | Broken `pgsql/test/asc.hook.sh` | **Opt-in (enabled-ext disposable run)** — requires `psql`/`pg_restore`/`dropdb`/`createdb` or stack aliases | Wave 4c: repair hook/path mismatch; move to `pgsql/pgsql/test.sh` (`pgsql-test`). |
| 46 | `scripts/asc/contrib/asc/transcription/transcribe/asc/transcribe.test.sh` | `asc/transcription` (ignored) | Direct only (broken) | **Opt-in (enabled-ext disposable run only)** — direct standalone failed 9/9 while ignored + stale paths | Wave 4c: repair stale paths + isolate live hook-cache deletes; expose via `transcribe/test.sh`. |

### C. Case-level mapping table for splits, repairs, additions, and opt-in moves

Name-only scans cannot prove equivalent coverage when cases are split, repaired, added, or moved to opt-in. Every original `test_*` case in the 5 suites that split across owners or between heartbeat and owner — plus every new heartbeat smoke case — is mapped below with its **change kind** and **resulting case name(s)**. Every `split-case` or `repaired` entry requires a diff review confirming all original assertions are preserved.

| Source suite | Original case(s) | Change kind | Resulting file & exact case name(s) | Tier / Wave | Assertion-review note |
|---|---|---|---|---|---|
| `bootstrap.test.sh` (14 cases) | `test_asc_has_essential_globals` | `repaired` | `asc/core/test/bootstrap_smoke.test.sh` → `test_asc_has_essential_globals` (`core-test`) | **Heartbeat** (Step 2 → Step 5) | Replaces broken `[ -e $VAR ]` with non-empty + core-token checks; review diff. |
| `bootstrap.test.sh` (14 cases) | Remaining 13 cases (`test_asc_yml_inc_not_in_kernel_includes`, `test_asc_utils_inc_is_kernel_include`, `test_asc_core_manual_inc_is_kernel_not_on_asc_inc`, `test_asc_global_inc_not_in_kernel_includes`, `test_asc_yml_inc_on_asc_inc_defines_parse`, `test_asc_test_inc_not_on_asc_inc`, `test_git_helpers_absent_from_bare_bootstrap`, `test_asc_cache_stamp_includes_instance_identity`, `test_asc_autoload_override_works`, `test_asc_uninit_purges_active_sh`, `test_asc_primitives_cache_stamp_match_skips_extend`, `test_asc_primitives_cache_ignore_touch_rebuilds_and_wipes_hooks`, `test_asc_cache_clear_keeps_globals_and_rebuilds_core`) | `moved-unchanged` (5 isolated in Step 2) | `asc/core/test_full/bootstrap.test.sh` → same 13 case names (`core-test-full`) | **Shared default** (Wave 4a) | Review Step 2 isolation diffs for the 5 child-fixture cases to confirm all assertions stay in parent. |
| *(new)* | *(none — new heartbeat smoke)* | `new-addition` | `asc/core/test/dispatch_smoke.test.sh` → `test_hook_invocation_smoke`, `test_public_action_dispatch_via_make`, `test_public_action_dispatch_direct` (`core-test`) | **Heartbeat** (Step 5) | Explicitly recorded as new additions so completeness gate does not confuse them with moved cases. |
| `hook.test.sh` (16 cases) | All 16 existing cases (`test_f_hook_cache_key_*`, `test_f_provision_using_lookup_values`, `test_f_hook_variant_values_add`, `test_hook_ms_rung_order`, `test_asc_hook_*`, `test_hook_cache_*`, `test_hook_lookup_*`, `test_f_hook_opt_inc_append_candidates`, `test_hook_ms_extend_beats_contrib`) | `moved-unchanged` (11 isolated in Step 2) | `asc/core/test_full/hook.test.sh` → same 16 case names (`core-test-full`) | **Shared default** (Wave 4a) | Review Step 2 child-fixture diffs for all 11 isolated cases. |
| `shell.test.sh` (18 cases) | All 18 cases (`test_f_print_current_user`, `test_f_host_os_and_ip_output_vars`, `test_i_am_su`, `test_wait_for`, `test_throw_*`, `test_notice_*`, `test_error_*`) | `moved-unchanged` (7 isolated in Step 2) | `asc/core/test_full/shell.test.sh` → same 18 case names (`core-test-full`) | **Shared default** (Wave 4a) | Review Step 2 child-fixture diffs for the 7 probe-hook cases. |
| `utilities.test.sh` (18 cases) | 16 core utility cases (`test_u_str_sanitize`, `test_u_str_sanitize_var_name`, `test_u_fs_compress_in_place`, `test_u_fs_extract_in_place`, `test_f_in_array_and_add_once`, `test_f_array_add_once_with_index`, `test_f_array_qsort`, `test_f_array_reverse`, `test_f_str_split1`, `test_f_str_convert_tokens_nested`, `test_f_str_convert_tokens_datestamp`, `test_f_str_camel_case`, `test_f_str_case_join_escape_append`, `test_f_str_slug_helpers_absent_from_kernel_bootstrap`, `test_f_str_subsequences_slug_random`, `test_f_str_basic_auth_credentials`) | `moved-unchanged` (compress/extract & `.reg` isolated in Step 2) | `asc/core/test_full/utilities.test.sh` → same 16 case names (`core-test-full`) | **Shared default** (Wave 4a) | Review Step 2 cleanup diffs for compress/extract and basic-auth `.reg` isolation. |
| `utilities.test.sh` (18 cases) | `test_f_git_and_test_helper_output_vars` | `split-case` | `asc/git/test/git_helpers.test.sh` → `test_f_git_helper_output_vars` (`git-test`); `asc/test/harness/test_helpers.test.sh` → `test_f_test_helper_output_vars` (`test-harness`) | **Shared default** (Waves 4a/4b) | **Mandatory assertion-preservation review:** confirm every Git assertion and every `f_test_case_runner_path` / test-helper assertion from the original function is retained across the two resulting cases. |
| `utilities.test.sh` (18 cases) | `test_f_software_status_output_vars` | `opt-in-move` | `asc/extensions/software/software/test/software_status.test.sh` → `test_f_software_status_output_vars` (`software-test`) | **Opt-in** (Wave 4c) | Recorded opt-in move; verified in Wave 4c opt-in run. |
| `yml.test.sh` (7 consumer cases) | `test_f_instance_yaml_config_parse`, `test_f_yaml_parse_reinit_and_monitor_prefixes` | `moved-unchanged` | `asc/test/instance/yml_config.test.sh` → same 2 case names (`test-instance`) | **Shared default** (Wave 4a) | Assertions preserved intact. |
| `yml.test.sh` (7 consumer cases) | `test_f_thread_yml_load` | `moved-unchanged` (isolated in Step 2) | `asc/thread/test/yml_load.test.sh` → `test_f_thread_yml_load` (`thread-test`) | **Shared default** (Wave 4b) | Review Step 2 `data/thread/` isolation diff. |
| `yml.test.sh` (7 consumer cases) | `test_f_crontab_load_base_templates` | `opt-in-move` | `asc/extensions/cron/cron/test/yml_templates.test.sh` → `test_f_crontab_load_base_templates` (`cron-test`) | **Opt-in** (Wave 4c) | Recorded opt-in move; verified in Wave 4c opt-in run. |
| `yml.test.sh` (7 consumer cases) | `test_f_software_load_manifests` | `opt-in-move` (isolated in Step 2) | `asc/extensions/software/software/test/yml_manifests.test.sh` → `test_f_software_load_manifests` (`software-test`) | **Opt-in** (Wave 4c) | Review Step 2 `apps.manifest.local.yml` isolation diff; verified in Wave 4c opt-in run. |
| `yml.test.sh` (7 consumer cases) | `test_f_yaml_parse_remote_instances_pattern` | `opt-in-move` | `asc/extensions/remote/remote/test/yml_instances.test.sh` → `test_f_yaml_parse_remote_instances_pattern` (`remote-test`) | **Opt-in** (Wave 4c) | Recorded opt-in move; verified in Wave 4c opt-in run. |
| `yml.test.sh` (7 consumer cases) | `test_f_yaml_parse_dwt_sites_pattern` | `opt-in-move` | `scripts/asc/contrib/asc/drupalwt/drupalwt/test/yml_sites.test.sh` → `test_f_yaml_parse_dwt_sites_pattern` (`drupalwt-test`) | **Opt-in** (Wave 4c) | Recorded opt-in move; verified in Wave 4c opt-in run. |
| `install.test.sh` (16 cases) | All 16 cases | `opt-in-move` | `asc/core/install_test/install.test.sh` → same 16 case names (`core-install-test`) | **Opt-in** (Wave 4a) | Recorded opt-in reclassification (Decision #9); verified in Wave 4a + Step 6. |

---

## 6. Broader aggregate: `make test-selected` contract, continue-and-report, and override/upgrade semantics (Area 4)

### Recorded decisions (Decisions #7–#9)
- **Action & Make target:** `asc/test/selected.sh` → **`make test-selected`** (Decision #7).
- **Selection configuration:** `ASC_TEST_SELECTED_ACTIONS`, with shared defaults strictly limited to core actions available in **every** installed instance; mother's `file-reg-test` selection lives in mother-owned config (Decision #8).
- **Execution & failure mode:** **Fail-closed preflight** before running any action, followed by **continue-and-report** across all selected actions so independent actions still produce results and archives; return **nonzero** if any selected action fails. Enabled extensions stay explicitly selected (never implicitly auto-added); `install.test.sh` stays opt-in (Decision #9).

### Concrete fail-closed preflight & continue-and-report execution

Because root [`Makefile`](../../../../Makefile) lines 29–32 define `%:\n\t@:`, calling `make "$target"` directly cannot detect unknown, stale, or disabled-extension targets. `asc/test/selected.sh` therefore executes in two distinct phases:

| Phase | Concrete behavior |
|---|---|
| **Phase 1 — Fail-closed preflight (before running ANY action)** | Source `asc/make/make.inc.sh` and call `f_make_list_entry_points` to build live enabled `(pivots_arr, real_scripts_arr, sp_pairs_arr)` respecting active `.asc_extensions_ignore` and `ASC_SYNONYMS`. Validate the entire `ASC_TEST_SELECTED_ACTIONS` list upfront:<br>1. **Empty list check:** reject empty `ASC_TEST_SELECTED_ACTIONS` with nonzero exit.<br>2. **Unknown / stale / disabled check:** every selected target must match an exact entry in `pivots_arr` and satisfy `-f "$real_script"`. Unknown, renamed/stale, or `.asc_extensions_ignore`-disabled targets abort immediately with nonzero exit naming the offending target(s).<br>3. **Duplicate check:** reject if the same target, same `$real_script`, or same resolved batch dir (`f_test_batch_dir_from_script "$real_script"`) appears more than once.<br>4. **Scope/batch collision check:** reject if two distinct selected actions resolve to the same `($scope, $batch_dir)` pair.<br>5. **Generated-pivot drift check (when `data/asc/pivots.mk` exists):** fail closed if any selected target is absent from `data/asc/pivots.mk` (`Run make reinit`). |
| **Phase 2 — Continue-and-report execution** | Iterate through every validated action in declared order (`core-test` first):<br>1. Execute each action in a clean child process: `env -u ASC_TEST_SCOPE bash "$real_script"`. Preserve `ASC_TEST_SUT` faithfully (unset stays unset → `local`; explicit remote id passes through; explicit empty `''` passes through and fails closed in the action). Preserve `ASC_TEST_RESULTS`.<br>2. Record `(target, scope, exit_code)` per action. **Do NOT stop after a failing action** — continue executing the remaining independent selected actions so every selected action produces its own archive under `data/test/result/$sut/$scope/$batch/`.<br>3. After all selected actions finish, print a concise summary table (`PASS`/`FAIL`, target, scope, exit code) and exit **nonzero** (e.g. `1`, or the first nonzero status) if **any** selected action failed, or `0` only if every selected action returned `0`. |

### `ASC_TEST_SELECTED_ACTIONS` override vs replace & upgrade semantics (source-derived design — to prove end-to-end in Step 3)

Direct inspection of [`asc/core/global.manual-inc.sh`](../../../../asc/core/global.manual-inc.sh) (lines 111–120, 503–507, 598–612), [`asc/instance/reinit.sh`](../../../../asc/instance/reinit.sh) (lines 125–130), and [`asc/core/install.sh`](../../../../asc/core/install.sh) indicates how ASC handles list globals without inventing a custom merge mechanism. **This design is treated as a hypothesis to prove end-to-end in Step 3's disposable sandbox before Wave 4a begins — not accepted on source inspection alone:**

| Configuration layer | Mechanism (existing ASC behavior) | Effect on `ASC_TEST_SELECTED_ACTIONS` | Survives `make core-upgrade` / `make reinit`? |
|---|---|---|---|
| **Shared defaults (`asc/test/global.vars.sh`)** | One `global ASC_TEST_SELECTED_ACTIONS "[append]='<target>'"` per core action present in **every** installed instance (starts with `core-test` and `yml-test` in Step 3; Wave 4a/4b add core subject actions). Also declares a reference copy `global ASC_TEST_DEFAULT_SELECTED_ACTIONS "[append]='...'"` (or read-only default list) for upgrade-drift visibility. | Seeds the base list for every installed instance. | Replaced wholesale with `asc/` on `core-upgrade`; re-evaluated cleanly on `reinit` (because `reinit.sh` runs `env -i` before `init.sh`, preventing `[append]` pile-ups). |
| **Instance additive extension (`scripts/asc/extend/global.vars.sh`)** — **Recommended for adding enabled extensions (including mother's `file-reg-test`)** | Declares `global ASC_TEST_SELECTED_ACTIONS "[append]='file-reg-test'"` (exact same `[append]` pattern used by `ASC_SYNONYMS`, `ASC_MAKE_INC`, `EXECUTABLE_FILES`, and `ASC_GIT_HOOKS_WIRED`). `f_global_lookup_paths()` lines 111–120 always loads `$ext_path/$extension/global.vars.sh`, and `extend` is always enabled. | **Extends** the shared defaults automatically (explicit, reviewable file; zero custom merge code). | **Yes — and inherits new upstream defaults automatically!** `asc/core/install.sh` never copies or overwrites `scripts/asc/extend/`, so mother's `scripts/asc/extend/global.vars.sh` stays mother-owned (never leaks `file-reg-test` into client instances), and every client instance extending via `scripts/asc/extend/global.vars.sh` receives newly added wave actions in `asc/test/global.vars.sh` automatically on `core-upgrade` / `reinit`. |
| **Instance full replacement (`env.yml` or `.env-local.yml`)** | Setting `asc_test_selected_actions: "core-test yml-test ..."` in `env.yml` or `.env-local.yml`. `f_instance_yaml_config_parse()` emits `global ASC_TEST_SELECTED_ACTIONS '...'` and `f_global_aggregate()` sets `globals_skip_yaml=1` (`global.manual-inc.sh:503-507`), which **skips all `global.vars.sh` declarations** for `ASC_TEST_SELECTED_ACTIONS`. | **Completely replaces** the shared defaults (does **not** extend or merge). Use only when an instance intentionally wants an exact custom list or wants to exclude a shared default. | **Preserved verbatim on upgrade — does NOT auto-add new shared defaults.** |

#### How upgrades keep intended coverage from silently disappearing

1. **No silent stale targets:** If an upstream upgrade renames, removes, or disables an action still present in an instance's `ASC_TEST_SELECTED_ACTIONS`, Phase 1 preflight fails closed immediately before running any action.
2. **No silent dropped new defaults for additive instances:** Instances adding enabled extensions via `scripts/asc/extend/global.vars.sh` (`[append]`) automatically receive every new shared core action added to `asc/test/global.vars.sh` on `core-upgrade` / `reinit`.
3. **Explicit visibility for full-replacement (`env.yml`) instances:** Because `env.yml` replaces `ASC_TEST_SELECTED_ACTIONS` wholesale, `asc/test/selected.sh` compares the effective `ASC_TEST_SELECTED_ACTIONS` against the shared defaults (`ASC_TEST_DEFAULT_SELECTED_ACTIONS` — never overridden in `env.yml`, or read from `asc/test/global.vars.sh`) and prints a clear non-fatal notice whenever a shared default action is absent from the active selection (e.g. `Notice: shared default test action(s) omitted by instance override: make-test log-test`). Combined with a documented post-`core-upgrade` review check in `docs/how-to/asc/upgrade-asc-from-upstream.md`, an intentional exclusion stays allowed while newly added wave defaults can never disappear silently!
4. **Mandatory Step 3 end-to-end proof gate (blocks Wave 4a):** Do not rely on source inspection alone — prove all three flows end-to-end in an isolated disposable sandbox before Wave 4a begins: (a) fresh `core-install` default (`core-test yml-test` only, no `file-reg-test`), (b) additive `scripts/asc/extend/global.vars.sh` + simulated upstream addition to `asc/test/global.vars.sh` + `core-install`/`reinit` (proving both the new shared default and extension action run with zero `[append]` pile-up, and confirming `scripts/asc/extend/global.vars.sh` does not leak into freshly installed target instances), and (c) `env.yml` full replacement + simulated upstream addition + `reinit` (proving exact replacement and visible omitted-default notice). If any ASC `global()` / `f_global_lookup_paths()` / `reinit.sh` behavior diverges in practice, stop and revise the configuration design before Wave 4a.

---

## 7. Migration, new heartbeat archive identity, old-to-new mapping, and installed guidance (Area 6)

### New heartbeat archive identity & overwrite timeline (`asc/core/test/`, Decision #4)

**Observed in [`asc/test/test_results.opt-inc.sh`](../../../../asc/test/test_results.opt-inc.sh) lines 117–126:** A full batch run (`partial=0`) truncates `output.txt` and `rm -rf`s `attempts/`, `state/`, and `suites/` under that `($sut, $scope, $batch)` directory.

Because `asc/core/tests/` (`tests-<old-hash>`) remains the active heartbeat batch directory until Step 5 renames it to `asc/core/test/` (`test-<new-hash>`), preserving the **original pre-migration 32-suite live archive** depends on **when and where** tests run:

| Point in time / context | Which identity receives `make core-test` writes? | Effect on the original pre-migration `tests-<old-hash>/` live result |
|---|---|---|
| **1. Development in disposable sandboxes (Steps 0–4)** | Disposable `$SANDBOX/worktree/.../tests-<old-hash>/` only | **Live mother checkout is untouched.** Every Steps 0–4 test run executes exclusively in an isolated disposable sandbox, never against the live mother checkout. |
| **2. Any live checkout running intermediate pre-Step-5 commits (Steps 1–4)** | Live `data/test/result/$sut/core/test/tests-<old-hash>/` | **Overwrites the old live result!** Steps 1, 3, and 4 still run `asc/core/tests/` (`tests-<old-hash>`), so running `make core-test` or `make test-selected` on a live checkout before Step 5 replaces `tests-<old-hash>/` with the intermediate subset. **Prerequisite if original pre-migration live results matter:** explicitly **snapshot or freeze** `data/test/result/$sut/core/test/tests-<old-hash>/` (e.g. copy to `data/test/frozen/$sut/core/test/tests-<old-hash>/` or a dated backup outside `result/`) **before the first live migration run**. |
| **3. At Step 5 cutover & direct pre-migration → post-Step-5 upgrades** | **New identity:** `data/test/result/$sut/core/test/test-<new-hash>/` | **Preserves whatever `tests-<old-hash>/` tree was present at cutover** (which equals the original 32-suite live result for any instance upgrading directly from pre-migration to post-Step-5 without running intermediate pre-Step-5 commits). Post-cutover `make core-test` never writes to or truncates `tests-<old-hash>/`. |
| **`data/test/frozen/$sut/core/test/tests-<old-hash>/` & legacy `test/core/...`** | Never written by `core-test` | **Completely preserved read-only with zero fallback ambiguity.** Because `$batch` changes from `tests-<old-hash>` to `test-<new-hash>`, `f_test_results_case_status()` against the new heartbeat identity can never accidentally read or revive frozen evidence from the former broad 32-suite batch. |
| **Moved subject scopes (`data/test/result/$sut/$subject/test/test-<hash>/`)** | New owner `$scope/$batch` | Each migrated suite writes under its owner's new identity; never trusts old `core/test` frozen trees. |

- **Documented continuity trade-off:** Retained smoke cases (`required_programs`, `autoload`) deliberately break archive/frozen continuity across the `tests-<old-hash>` → `test-<new-hash>` boundary. Instances that maintain frozen heartbeat evidence must explicitly re-freeze under the new `core/test/test-<new-hash>` identity after upgrade; old frozen trees stay untouched unless a separately authorized cleanup/migration is approved.
- **Upgrade guidance note (Step 6):** Document both paths clearly for upgrading instances: (a) an instance upgrading directly from pre-migration to the completed Step 5 cutover automatically preserves its pre-upgrade live `tests-<old-hash>/` archive on disk, whereas (b) any instance pulling and testing intermediate pre-Step-5 commits must snapshot or freeze `tests-<old-hash>/` before its first intermediate test run if that pre-migration live result needs to be retained.
- **Atomic Step 5 switchover rule:** Because `f_test_batch_dir_from_script()` prefers singular `asc/core/test` over plural `asc/core/tests`, Step 5 must atomically move the final heartbeat suites into `asc/core/test/`, remove `asc/core/tests/`, update `asc/test/core.hook.sh` to `f_test_batch_exec 'asc/core/test' || exit $?`, and run `make reinit` in the same change so `asc/core/test/` and `asc/core/tests/` never coexist. (Retain the generic plural fallback in `f_test_batch_dir_from_script()` only if needed for `asc/doc/pdf/tests/`, or remove the stale core-exception comment once `asc/core/tests/` is gone.)

### Old `core-test-$stem` target retirement & old-to-new mapping (Decision #6)

- **Policy:** Drop moved `make core-test-$stem` targets cleanly on `make reinit` / `make core-upgrade` (Decision #6). Add temporary aliases only if a pre-cutover inventory identifies important external scripts or workflows depending on specific old targets.
- **Duplicate stem guard:** Every wave asserts `count(discovered *.test.sh across enabled public actions) == count(entries in data/asc/cache/test-cases.sh)` so `f_make_generate_test_cases()` never silently drops a normalized stem collision.
- **Old-to-new individual target mapping (to include in upgrade documentation):**

| Former `make core-test-$stem` | New target (when owner enabled) | New scope / tier |
|---|---|---|
| `core-test-required-programs`, `core-test-autoload` | Unchanged target names (new `test-<new-hash>` batch) | `core/test` (heartbeat) |
| `core-test-bootstrap` | `core-test-bootstrap-smoke` (heartbeat) + `core-test-full-bootstrap` | `core/test` + `core/test_full` |
| `core-test-hook` | `core-test-dispatch-smoke` (heartbeat) + `core-test-full-hook` | `core/test` + `core/test_full` |
| `core-test-{shell,caller-opt-inc,primitives,global,file-system,extensions}` | `core-test-full-{shell,caller-opt-inc,primitives,global,file-system,extensions}` | `core/test_full` |
| `core-test-utilities` | `core-test-full-utilities` + `git-test-git-helpers` + `test-harness-test-helpers` + `software-test-software-status` (opt-in) | Split by owner |
| `core-test-install` | `core-install-test-install` (or direct `bash`) | Opt-in (`core/install_test`) |
| `core-test-dsl` | `core-dsl-test-dsl` (with relocated `dsl_probe.fixture.sh`) | `core/dsl/test` |
| `core-test-test-results` | `test-harness-test-results` | `test/harness` |
| `core-test-{instance-lifecycle,db-dumps-alias,tree-write}` | `test-instance-{instance-lifecycle,db-dumps-alias,tree-write}` | `test/instance` |
| `core-test-{make-call-wrap,make-generate-notice}` | `make-test-{make-call-wrap,make-generate-notice}` | `make/test` |
| `core-test-{log-rotate,wrap,logged-wrappers}` | `log-test-{log-rotate,wrap,logged-wrappers}` | `log/test` |
| `core-test-{md-toc,next-steps}` | `doc-test-{md-toc,next-steps}` | `doc/test` |
| `core-test-git-readme-toc` | `git-test-git-readme-toc` | `git/test` |
| `core-test-{host-registry,host-shell-aliases}` | `host-test-{host-registry,host-shell-aliases}` | `host/test` |
| `core-test-yml` | Split: `test-instance-yml-config`, `thread-test-yml-load`, plus ignored-ext opt-in targets (`cron`, `software`, `remote`, `drupalwt`) | Split by consumer |
| `core-test-file-registry` | `file-reg-test-file-registry` | `file_registry/test` (mother-selected ext) |
| `core-test-{cron,db-thin-opt-inc,remote-db}` | `{cron-test-cron,db-test-db-thin-opt-inc,remote-asc-test-remote-db}` (when enabled) or direct standalone | Opt-in (ignored exts) |

### Installed guidance, builder templates, and upgrade behavior

- **Installed guidance (`asc/core/install.sh`, `install.test.sh`):** Shared trees are replaced, instance `AGENTS.md`, `.env`, and `scripts/asc/extend/` are preserved, `docs/plans/` and `docs/ideas/` are never installed, and `install.test.sh` enforces zero mother-only `docs/plans/` links inside installed docs/skills/sidecar READMEs.
- **Upgrade behavior (`asc/core/upgrade.sh`):** Delegates to `asc/core/install.sh`, which automatically runs `reinit` (refreshing `data/asc/pivots.mk`, `pivots.sh`, `test-cases.sh`, and `globals.sh`). Instances updating via `git pull` must run `make reinit`. Upgrade docs must note: (1) old-to-new target mapping, (2) new `core/test/test-<new-hash>` identity (re-freeze if needed), and (3) reviewing `ASC_TEST_SELECTED_ACTIONS` if the instance uses `env.yml` full replacement.
- **Builder templates (`asc/extensions/builder/subject/`):** Step 6 reviews `test_group.tpl.sh` (missing `|| exit $?` on line 25) and `core.hook.tpl.sh` (variant docblock drift + guidance favoring `$subject/test.sh` for substantial suites).

---

## 8. Ordered, non-circular execution sequence

### Explicit intermediate states (zero circularity, zero double execution)

| State | After step | `core-test` contents | `test-selected` (`ASC_TEST_SELECTED_ACTIONS`) | Total coverage & duplicate invariant |
|---|---|---|---|---|
| **State A** | Steps 0–2 | All 32 hardened core suites in `asc/core/tests/` + untouched `builder` | Not yet created (`yml-test` standalone) | 32 core suites in `core-test`; `parser.test.sh` in `yml-test`; 0 duplicates. |
| **State B** | **Step 3** | All 32 hardened core suites in `asc/core/tests/` + untouched `builder` | **Shared default: `core-test yml-test`** (verified fail-closed + continue-and-report + override/upgrade checks) | 33 suites in one command; **0 duplicates** (`asc/core/tests/` ∩ `asc/yml/test/` = ∅). |
| **State C** | **Step 4** (Waves 4a, 4b, 4c) | Shrinks monotonically per wave as suites **move** (never copied) out of `asc/core/tests/` (still `tests-<old-hash>` inside disposable sandboxes; live checkout not run until Step 5, or snapshot/freeze first) | Shared `asc/test/global.vars.sh` adds each wave's core actions atomically; Wave 4c adds `file-reg-test` to mother-owned `scripts/asc/extend/global.vars.sh` | Every original case mapped in the living ledger (`moved-unchanged`, `split-case`, `repaired`, or `opt-in-move`) with assertion-preservation review on splits/repairs; pairwise duplicate execution across `test-selected` = **∅** at every commit. |
| **State D** | **Step 5** | Batch renamed atomically to **`asc/core/test/`** (`test-<new-hash>`): `required_programs` (derived list), `autoload`, `bootstrap_smoke`, `dispatch_smoke` (real hook + Make/direct slug) + untouched `builder` | `core-test` + all migrated shared core actions (+ mother's `file-reg-test` via `scripts/asc/extend/global.vars.sh`) | Lean heartbeat under new archive identity; live `tests-<old-hash>` present at cutover & frozen trees untouched (original pre-migration live tree preserved on direct upgrades or via pre-Step-1 snapshot/freeze); complete coverage via `test-selected` + documented opt-in runs. |
| **State E** | **Step 6** | Unchanged from State D | Unchanged from State D | Builder templates, upgrade docs + old-to-new mapping, WIP disposition, and optional escaped `README.md` proposals aligned. |

---

### Step 0 — Final readiness confirmation, optional pre-migration archive snapshot, & isolated `file_registry` bugfix gate

- **Scope:** Confirm § 6's `ASC_TEST_SELECTED_ACTIONS` override/upgrade design (to be proved end-to-end in Step 3) and authorize start of implementation. If preserving the live mother checkout's pre-migration `data/test/result/local/core/test/tests-<old-hash>/` tree matters beyond disposable-only isolation (for instance, if any intermediate pre-Step-5 commit will ever be run directly in the live checkout), explicitly snapshot or freeze it before any live test run. In a separate, narrowly scoped bugfix gate owned by `file_registry`, investigate and fix `test_file_registry_mkdir_failure_throws_code_2` using the **isolated sandbox wrapper** in § 10 (never touching live `$HOME/.local/state/asc/registry`).
- **Dependencies:** Final user sign-off on § 6 override/upgrade semantics and Step 0 start.
- **Expected outcomes:** Clean green `file_registry.test.sh` inside an isolated sandbox; live host and mother checkout untouched.
- **Verification:** Pre-run guard asserts `data/asc/globals.sh` inside `$SANDBOX/worktree` sets `FILE_REGISTRY_HOST_LEVEL_PATH="$SANDBOX/home/.local/state/asc/registry"`; live host registry snapshot identical before/after.

### Step 1 — Fully isolated disposable per-suite proxy timing pass

- **Scope:** In a fresh isolated disposable sandbox (`$SANDBOX/worktree` with `.git` present, `$SANDBOX/home`, `$SANDBOX/tmp`, and isolated env per § 10), run `asc/instance/init.sh -y`, verify the `FILE_REGISTRY_HOST_LEVEL_PATH` sandbox guard, then time all 32 `asc/core/tests/*.test.sh` suites individually (cold + warm, `ASC_TEST_RESULTS=1`) plus full `make core-test` and `make yml-test`. Run `make reinit` inside `$SANDBOX/worktree` after `bootstrap.test.sh` (or time `bootstrap.test.sh` last). Label all timings **proxies**.
- **Dependencies:** Step 0.
- **Expected outcomes:** Empirical duration ranking of all 32 suites on the documented reference configuration.
- **Verification:** Conditions logged per § 10; live mother checkout and live host registry snapshots unchanged; `$SANDBOX` removed cleanly.

### Step 2 — Reliability & isolation hardening (in place, before any moves)

- **Scope:** Harden every checkout-, cache-, sidecar-, or host-mutating suite in `asc/core/tests/` using the safe child-`bash` + parent-assertion pattern (§ 3):
  1. `bootstrap.test.sh`: repair `test_asc_has_essential_globals`; isolate `cache_clear`, `ignore_touch`, `stamp_match`, `uninit`, `autoload_override` in child fixtures.
  2. `hook.test.sh`, `primitives.test.sh`, `caller_opt_inc.test.sh`, `shell.test.sh` (7 probe cases), `global.test.sh`, `extensions.test.sh`: move live `asc/`, `scripts/asc/`, `.asc_extensions_ignore`, and `data/asc/cache/hook/` mutations into child fixtures.
  3. `utilities.test.sh`: fix `.shunit_basic_auth_*.reg` leak; isolate compress/extract under `$SHUNIT_TMPDIR`.
  4. `file_registry.test.sh`: run `f_file_registry_get_path` + `chmod a-w` + probe hooks inside a child `bash` process with isolated `HOME="$fixture_home"` and `env -u FILE_REGISTRY_HOST_LEVEL_PATH`; remove top-level `trap ... EXIT`; fix `cache/hooks/` typo.
  5. `instance_lifecycle.test.sh`, `log_rotate.test.sh`, `wrap.test.sh` (remove top-level `trap ... EXIT`), `next_steps.test.sh`, `file_system.test.sh`, `yml.test.sh`, `logged_wrappers.test.sh`, `db_dumps_alias.test.sh`: isolate live `asc/`, root, and `data/` mutations in child fixtures; fix `cache/hooks/` typos.
  6. Heavy disposable suites (`autoload`, `cron`, `git_readme_toc`, `host_shell_aliases`, `install`, `md_toc`, `remote_db`, `tree_write`): root temp dirs under `$SHUNIT_TMPDIR` or add signal-propagating child traps.
  7. Keep generic `hook()` (`asc/core/hook.manual-inc.sh`) and `asc/extensions/builder/test/core.hook.sh` **untouched** (Decision #10).
- **Dependencies:** Step 0; optional Step 1 rankings.
- **Expected outcomes:** State A hardened: every suite passes cleanly, preserves `test-cases.sh` and `pivots.sh`, preserves shUnit2 failure counts + `event-v1` streams, and recovers cleanly from `SIGINT`/`SIGTERM`.
- **Verification:** Reproduce shUnit2 failure-injection and `SIGINT`/`SIGTERM` interruption checks (including `file_registry.test.sh` under `chmod a-w`) + 4-surface snapshot-and-compare (§ 10) in a disposable sandbox.

### Step 3 — Implement & verify `make test-selected` over existing disjoint actions

- **Scope:** Implement `asc/test/selected.sh` (`make test-selected`) and `asc/test/global.vars.sh` declaring shared default `ASC_TEST_SELECTED_ACTIONS` (`[append]='core-test'`, `[append]='yml-test'`) plus `ASC_TEST_DEFAULT_SELECTED_ACTIONS`, implementing Phase 1 fail-closed preflight, Phase 2 continue-and-report execution (`env -u ASC_TEST_SCOPE`, faithful `ASC_TEST_SUT`/`ASC_TEST_RESULTS` propagation), and omitted-default visibility notice (§ 6). Update the living coverage ledger.
- **Dependencies:** Step 2 complete.
- **Expected outcomes:** State B achieved: `make test-selected` runs `core-test` + `yml-test` with zero overlap, fail-closed preflight, continue-and-report on test failure, and verified override/upgrade behavior before any suite leaves `asc/core/tests/`.
- **Verification (in disposable sandbox):**
  1. Green run of `make test-selected`.
  2. Preflight fail-closed checks (zero actions executed): unknown, stale, disabled/ignored-extension, colliding `($scope, $batch_dir)`, duplicate, and empty selections.
  3. **Continue-and-report check:** inject a failing assertion in the first selected action (`core-test`) → confirm the second selected action (`yml-test`) **still executes and writes its archive**, summary reports `core-test: FAIL` and `yml-test: PASS`, and `make test-selected` exits **nonzero**.
  4. Scope & SUT propagation checks (poisoned caller `ASC_TEST_SCOPE`; `ASC_TEST_SUT` unset / explicit id / empty `''`).
  5. **Override & upgrade checks:** fresh `core-install` default (works with no extensions enabled), additive `scripts/asc/extend/global.vars.sh` + simulated upstream default addition + `reinit` (inherits new default, zero pile-up), and `env.yml` full replacement + simulated upstream default addition + `reinit` (replaces list and emits omitted-default notice).

### Step 4 — Atomic per-wave fan-out to owners (move, never duplicate)

Each wave atomically: (1) adds owner action(s) and re-verifies exact Make pivot + `sp_pair` via `f_make_list_entry_points()`, (2) **moves** suites/cases out of `asc/core/tests/` (splitting per § 5 Table C so every `test_*` case lives in exactly one file), (3) updates `asc/test/global.vars.sh` for new shared core actions (or mother-owned `scripts/asc/extend/global.vars.sh` for `file-reg-test`), and (4) updates the living coverage ledger **in the same wave**:

- **Wave 4a (heavy core, DSL, harness, instance, opt-in install):**
  - `asc/core/dsl/test.sh` (`core-dsl-test`) ← `dsl.test.sh` + `dsl_probe.fixture.sh` (update line 62 path).
  - `asc/test/harness.sh` (`test-harness`) ← `test_results.test.sh` + test-helper half of `utilities.test.sh`.
  - `asc/test/instance.sh` (`test-instance`) ← `instance_lifecycle.test.sh`, `db_dumps_alias.test.sh`, `tree_write.test.sh`, plus `yml.test.sh` instance cases.
  - `asc/core/test_full.sh` (`core-test-full`) ← `bootstrap.test.sh` (13 non-smoke cases), `hook.test.sh` (all 16 cases), `shell.test.sh`, `caller_opt_inc.test.sh`, `primitives.test.sh`, `global.test.sh`, `file_system.test.sh`, core 16 cases of `utilities.test.sh`, `extensions.test.sh`.
  - `asc/core/install_test.sh` (`core-install-test`, verify discovery first; **opt-in**, NOT added to `ASC_TEST_SELECTED_ACTIONS`) ← `install.test.sh`.
- **Wave 4b (core domain subjects):**
  - `asc/make/test.sh` (`make-test`) ← `make_call_wrap.test.sh`, `make_generate_notice.test.sh`.
  - `asc/log/test.sh` (`log-test`) ← `log_rotate.test.sh`, `wrap.test.sh`, `logged_wrappers.test.sh`.
  - `asc/thread/test.sh` (`thread-test`) ← `yml.test.sh` thread case.
  - `asc/doc/test.sh` (`doc-test`) ← `md_toc.test.sh`, `next_steps.test.sh` (optional `asc/doc/pdf/test.sh` opt-in).
  - `asc/git/test.sh` (`git-test`) ← `git_readme_toc.test.sh` + Git half of `utilities.test.sh`.
  - `asc/host/test.sh` (`host-test`) ← `host_registry.test.sh`, `host_shell_aliases.test.sh`.
- **Wave 4c (extensions & remaining `yml.test.sh` consumers):**
  - Enabled `file_registry`: `asc/extensions/file_registry/file_registry/test.sh` (`file-reg-test`) ← `file_registry.test.sh`; add `global ASC_TEST_SELECTED_ACTIONS "[append]='file-reg-test'"` to mother-owned `scripts/asc/extend/global.vars.sh` (NEVER to shared `asc/test/global.vars.sh`).
  - Ignored extensions (opt-in on mother; verify direct standalone vs enabled-ext disposable runs): `cron-test` ← `cron.test.sh` + `yml` cron case; `db-test` ← `db_thin_opt_inc.test.sh`; `remote-asc-test` ← `remote_db.test.sh`; `remote-test` ← `remote_lifecycle.test.sh` + `yml` remote case; `software-test` ← `utilities` software case + `yml` software case; `drupalwt-test` ← `drupalwt` (×2) + `yml` dwt case; `drush-test` ← `drush/doc_paths.test.sh`; `compose-test` (or `|| exit $?` on retained hook); repaired `mysql-test`, `pgsql-test`, `transcribe-test`. Delete now-empty `asc/core/tests/yml.test.sh` and `asc/core/tests/utilities.test.sh`.
- **Dependencies:** Steps 2 and 3 complete.
- **Verification (mandatory at the end of EVERY wave in a disposable sandbox):**
  1. `make reinit` succeeds; `f_make_list_entry_points` confirms expected pivots and scopes; `test-cases.sh` entry count equals discovered enabled suite count (zero stem collisions).
  2. **Ledger-mapped case completeness, duplicate, & assertion-preservation gate:**
     - **Duplicate check (automated):** scan `(file, test_case)` across all suites in all selected `test-selected` actions and assert **0 duplicate executions** and no overlap between `asc/core/tests/` and any moved destination.
     - **Ledger-mapped completeness check (automated against § 5 Table C / living ledger):** verify every pre-wave original case maps explicitly to one of `{moved-unchanged, split-case → explicit target case(s), repaired, opt-in-move}`, every mapped destination case exists on disk and runs in its wave (or opt-in verification run), and every newly created case is explicitly recorded as `new-addition` or a `split-case` target (never relying on raw name equality that would misflag intentional splits or additions).
     - **Assertion-preservation review (human/reviewer diff check):** for every `split-case` (e.g. `test_f_git_and_test_helper_output_vars` → `test_f_git_helper_output_vars` + `test_f_test_helper_output_vars`), `repaired` case (`test_asc_has_essential_globals`), or Step 2 child-fixture refactor, review the diff to confirm all original assertions and failure checks are preserved rather than silently dropped.
  3. Each new action passes full run, representative individual target, partial rerun, direct invocation (`bash <new-path>/<suite>.test.sh`), failure propagation, and archive under its own `$scope/$batch`.
  4. `make test-selected` passes end-to-end; 4-surface snapshot-and-compare (§ 10) confirms zero forbidden mutations.
  5. Living coverage ledger updated in the same wave.

### Step 5 — Heartbeat cutover to `asc/core/test/`, dispatch smoke, and acceptance verification

- **Scope:** Atomically replace `asc/core/tests/` with **`asc/core/test/`** (Decision #4) and update `asc/test/core.hook.sh` to `f_test_batch_exec 'asc/core/test' || exit $?`, containing:
  - `required_programs.test.sh` (derived heartbeat + conditional archive-enabled tool list per Decision #3)
  - `autoload.test.sh`
  - `bootstrap_smoke.test.sh` (repaired `test_asc_has_essential_globals`)
  - `dispatch_smoke.test.sh` (real isolated hook invocation in child fixture under `$SHUNIT_TMPDIR` + `test_public_action_dispatch_via_make` using `make --no-print-directory slug Hello_ASC` with explicit `data/asc/pivots.mk` check + `test_public_action_dispatch_direct` using `bash asc/instance/slug.sh 'Hello, ASC!'`)
  - Untouched `asc/extensions/builder/test/core/template.test.sh` via `asc/extensions/builder/test/core.hook.sh`
  Remove `asc/core/tests/`, run `make reinit` (dropping stale `core-test-$stem` targets per Decision #6), and update the living coverage ledger to State D.
- **Dependencies:** Waves 4a–4c complete.
- **Expected outcomes:** State D achieved: lean `make core-test` heartbeat archiving under new `core/test/test-<new-hash>`, `tests-<old-hash>` live tree present at cutover and frozen trees untouched (original pre-migration live tree preserved on direct upgrades or via Step 0 snapshot/freeze), and green `make test-selected`.
- **Verification:** Execute the complete disposable acceptance matrix and cold/warm timing protocol in § 10 (reproducing all prior agent checks and replacing proxy timings with measured heartbeat timings on the documented reference configuration).

### Step 6 — Builder templates, upgrade docs, WIP disposition, and optional `README.md` proposals

- **Scope:**
  1. Audit the wave-updated coverage ledger against all `*.test.sh` files on disk (100% match).
  2. Review/update builder templates (`asc/extensions/builder/subject/test_group.tpl.sh` missing `|| exit $?`; `core.hook.tpl.sh` variant docblock and guidance favoring `$subject/test.sh` for substantial suites).
  3. Update instance upgrade guidance (`docs/how-to/asc/upgrade-asc-from-upstream.md` / reinit note) with: (a) old-to-new `core-test-$stem` mapping table (§ 7), (b) new `core/test/test-<new-hash>` identity, re-freeze note, and archive overwrite timeline (direct pre-migration → post-Step-5 upgrades preserve pre-upgrade live `tests-<old-hash>/` automatically, while testing intermediate pre-Step-5 commits overwrites `tests-<old-hash>/` unless snapshotted/frozen first), (c) `ASC_TEST_SELECTED_ACTIONS` additive (`scripts/asc/extend/global.vars.sh`) vs replacement (`env.yml`) upgrade check, and (d) explicit hook failure-propagation boundary (builder exception).
  4. Disposition `asc/core/tests/clone_hook.test.sh-wip.txt` (activate under owner or retire with reason — move out before Step 5 deletes `asc/core/tests/` or resolve in Wave 4a/Step 5).
  5. Draft escaped `&lt;proposal-YYYY-MM-DD&gt;` wording for `README.md` **only if explicitly requested by the user**.
- **Dependencies:** Step 5 verified green.
- **Verification:** Run `install.test.sh` in a disposable sandbox (confirming zero mother-only `docs/plans/` links in installed docs/skills/sidecar READMEs, `AGENTS.md` preservation, and clean fresh-install `make test-selected`) + mother-guard privacy check.

---

## 9. Decision record (Decisions 1–10 locked by user review)

| # | Decision | Recorded user choice | Status | First affected step |
|---:|---|---|---|---|
| 1 | **Heartbeat wall-clock budget** | Engineering aim **<30 s warm** (**<15 s** stretch goal) on a documented reference configuration; no hard cross-host timing gate until sufficient data exists. | **Decided** | Step 1 / Step 5 |
| 2 | **Representative dispatch smoke** | Initialized Make smoke (`make --no-print-directory slug Hello_ASC` → `hello-asc`, failing clearly if `data/asc/pivots.mk` is missing) + direct check (`bash asc/instance/slug.sh 'Hello, ASC!'`). | **Decided** | Step 5 |
| 3 | **Required programs** | Expand strictly from the **agreed heartbeat and default archive path** (`nohup git tar` + heartbeat/Make/shUnit2 tools always; `flock sha256sum tee find sort wc mv tr` only when `ASC_TEST_RESULTS!=0`; drop unused `awk`). | **Decided** | Step 5 |
| 4 | **Heartbeat archive identity** | Rename batch directory to **`asc/core/test/`**, producing a **new batch identity** (`test-<new-hash>`), preserving old live `tests-<old-hash>` and avoiding frozen-evidence ambiguity; document continuity break for retained smokes. | **Decided** | Step 5 |
| 5 | **Owner action paths** | Working choice: `core-test-full`, `core-dsl-test`, `test-harness`, `test-instance`, `file-reg-test` (plus standard `$subject-test`); re-verify final names and scopes as each action lands. | **Decided (working choice)** | Step 4 (Wave 4a) |
| 6 | **Old `core-test-$stem` targets** | Drop cleanly on regeneration (`make reinit` / `make core-upgrade`) and document a clear old-to-new mapping; add aliases only if an inventory shows important script/user dependencies. | **Decided** | Step 4 / Step 5 |
| 7 | **Broader aggregate name** | **`test-selected`** (`asc/test/selected.sh`). | **Decided** | Step 3 |
| 8 | **Aggregate selection & override/upgrade rules** | Configurable `ASC_TEST_SELECTED_ACTIONS`; shared defaults in `asc/test/global.vars.sh` work in **every installed instance**; mother's `file-reg-test` lives in mother-owned `scripts/asc/extend/global.vars.sh` (`[append]` extends shared defaults on upgrade); `env.yml` replaces shared defaults completely with visible omitted-default notice + upgrade check (§ 6, **proved end-to-end in Step 3 disposable sandbox before Wave 4a**). | **Decided (end-to-end Step 3 proof gate)** | Step 3 |
| 9 | **Aggregate failure mode & boundaries** | **Continue and report** after test failures, returning nonzero if any selected action fails; **preflight stays fail-closed** before execution; extensions explicitly selected; `install.test.sh` stays opt-in. | **Decided** | Step 3 / Wave 4a |
| 10 | **Hook propagation & builder** | Keep generic `hook()` and `builder/test/core.hook.sh` unchanged for this work; harden non-builder retained test hooks or move to subject actions; document and test the actual boundary (do not claim universal extension-hook propagation while the builder exception remains). | **Decided** | Step 2 / Wave 4c |

---

## 10. Isolated disposable measurement, snapshot protocol, and acceptance criteria (Area 7)

### Genuinely isolated disposable sandbox protocol (mandatory for Steps 0–5)

A bare Git worktree does **not** isolate host-level paths because `asc/instance/init.sh` bakes `readonly FILE_REGISTRY_HOST_LEVEL_PATH="$HOME/.local/state/asc/registry"` into `data/asc/globals.sh` and `file_registry.test.sh` runs `chmod a-w` on that directory. Every disposable timing, bugfix, or verification run **must** use the following isolated wrapper:

1. **Sandbox creation:**
   - Create `SANDBOX="$(mktemp -d /tmp/asc-disposable.XXXXXX)"` with `SANDBOX/worktree` (detached Git worktree or cloned checkout with `.git` present so `init.sh` exits `0`), `SANDBOX/home/.local/state/asc/registry`, and `SANDBOX/tmp`.
   - Install a cleanup trap that restores permissions (`chmod -R u+w -- "$SANDBOX" 2>/dev/null || true`) before removing `$SANDBOX` (and `git worktree remove --force` if using a worktree).
2. **Isolated child environment (used for `init.sh`, `reinit`, and every test/timing command):**
   ```bash
   env -u FILE_REGISTRY_HOST_LEVEL_PATH \
     HOME="$SANDBOX/home" \
     TMPDIR="$SANDBOX/tmp" \
     XDG_STATE_HOME="$SANDBOX/home/.local/state" \
     XDG_CONFIG_HOME="$SANDBOX/home/.config" \
     XDG_CACHE_HOME="$SANDBOX/home/.cache" \
     GIT_CONFIG_GLOBAL="$SANDBOX/home/.gitconfig" \
     GIT_CONFIG_NOSYSTEM=1 \
     ...
   ```
3. **Pre-run host-isolation guard (fail closed before running any test):**
   - Assert `grep -Fx "readonly FILE_REGISTRY_HOST_LEVEL_PATH='${SANDBOX}/home/.local/state/asc/registry'" "$SANDBOX/worktree/data/asc/globals.sh"` succeeds. Abort immediately if it points anywhere outside `$SANDBOX`.
4. **Required recorded conditions for every measurement row:**
   - Commit SHA + clean/patch state; generic host CPU/core/OS profile (no private hostnames or user paths).
   - Instance config (`DNA`, `INSTANCE_TYPE`, `HOST_TYPE`, `PROVISION_USING`, `STACK_VERSION`).
   - Exact `.asc_extensions_ignore` / enabled extension list.
   - `ASC_TEST_RESULTS` (`1` default vs `0`) and `ASC_TEST_SUT` (`local`).
   - **Cold** (first run after `init` or disposable cache clear) vs **warm** (immediate repeat with populated `data/asc/active.sh` and `data/asc/cache/hook/`).
5. **Proxy labeling rule:** Until Step 5's lean heartbeat exists and is measured end-to-end as `make core-test`, all prior timings — including the 2026-12-03 abort-truncated `make core-test` (~64 s), `required_programs` (~1.3 s), `bootstrap` (~6.0 s), `dsl` (~29.4 s), and `yml-test` (~2.5 s) in [03-tests-near-owned-subjects-measurement.md](03-tests-near-owned-subjects-measurement.md) — remain labeled **proxies**.

### "Clean" vs "unchanged" snapshot-and-compare protocol (beyond `git status`)

Because `git status` cannot detect gitignored sidecars, tracked file `mtime` bumps (which invalidate `data/asc/cache/core/stamp`), host-level writes, or pre-existing unrelated modifications, acceptance checks must snapshot and diff **four concrete surfaces** before and after each run (normal and interrupted):

1. **Tracked tree manifest:** `git status --porcelain` + `(path, mode, mtime_ns, sha256)` for `.asc_extensions_ignore`, `asc/`, and `scripts/asc/` — must be **100% identical** before and after.
2. **Protected sidecar manifest:** existence + `sha256` of `data/asc/cache/test-cases.sh`, `data/asc/cache/pivots.sh`, `data/asc/globals.sh`; complete file list + `sha256` of `data/asc/registry/`, `data/log/`, `data/thread/`, `data/test/frozen/`, `data/test/report/`, pre-cutover `data/test/result/$sut/core/test/tests-<old-hash>/`, and checkout-root untracked files (`_asc_dir_test`, `NEXT_STEPS.*`, `gates.*`) — must be **100% identical** before and after.
3. **Allowed-change allowlist:** Only `data/asc/active.sh`, `data/asc/cache/core/stamp`, `data/asc/cache/hook/*` (for hooks genuinely invoked by the run), and the active target's `data/test/result/$sut/$scope/$batch/` may differ. Any change outside this allowlist fails acceptance.
4. **Host & external manifest:** `(path, mode, mtime_ns, sha256)` of the real host `$HOME/.local/state/asc/registry` (must be **100% identical** before and after both normal and interrupted runs), plus post-run check that `$SANDBOX/tmp` and `$SHUNIT_TMPDIR` contain zero leaked fixtures or locked (`a-w`) directories.

### Measurable acceptance criteria

| # | Criterion | How to verify (in isolated disposable sandbox) | Pass condition |
|---:|---|---|---|
| 1 | **Heartbeat contract, derived tools, & duration** | Run cold and warm `make core-test` with `ASC_TEST_RESULTS=1` and `ASC_TEST_RESULTS=0` under mother config (`builder`, `file_registry` enabled), and test `dispatch_smoke.test.sh` with `data/asc/pivots.mk` temporarily absent. | Exit `0`; proves derived prerequisites (archive-only tools skipped when `ASC_TEST_RESULTS=0`), repaired bootstrap context, autoload, **real isolated hook invocation** (not dry-run), Make (`slug Hello_ASC` → `hello-asc`) + direct (`slug.sh 'Hello, ASC!'` → `hello-asc`) dispatch, clear failure when `pivots.mk` is missing, and untouched `builder` placeholder; warm wall clock recorded against `<30 s` aim (`<15 s` stretch). |
| 2 | **Snapshot-verified zero forbidden side effects (normal & interrupted)** | Run the 4-surface snapshot-and-compare protocol before/after `make core-test`, `make test-selected`, `make file-reg-test`, and `make core-test-full`, plus `SIGINT`/`SIGTERM` interruption mid-run (including while `file_registry.test.sh` holds `chmod a-w` on its disposable host root). | Zero diffs in surfaces 1, 2, and 4; all changes strictly within allowlist surface 3; `test-cases.sh` and `pivots.sh` intact; interrupted child exits with signal status (`130`/`143`), restores `u+w`, removes fixture, and leaves live host registry untouched. |
| 3 | **shUnit2 failure reporting & `event-v1` integrity** | Inject a deliberately failing `assertEquals` in the parent of a hardened child-fixture test (e.g. `hook` or `file_registry`), and separately send `SIGINT`/`SIGTERM` mid-case. | Failing assertion exits nonzero, increments `__shunit_assertsFailed`, runs `tearDown`/`oneTimeTearDown`, and produces a valid `event-v1` stream (`status: COMPLETE`, `outcome: FAIL`, strictly monotonic `seq`, `capture_ok: 1`). Interrupted case exits with signal status and archives `INCOMPLETE`/`UNKNOWN` (never `PASS`). |
| 4 | **Individual targets & opt-in/direct-only policy** | Run `make reinit`; verify `test-cases.sh` count matches enabled public suites (zero stem collisions); run representative `make $task-$stem` targets (`core-test-required-programs`, `yml-test-parser`, `make-test-make-generate-notice`, `git-test-git-readme-toc`, `core-dsl-test-dsl`, `file-reg-test-file-registry`, `core-install-test-install`). Verify `builder` (hook-only), `doc/pdf` (direct-only unless promoted), and ignored extensions match policy. | All enabled individual targets exit `0` with accurate `(batch_dir, $scope)` in `test-cases.sh`; ignored-extension individual targets remain absent under default mother `.asc_extensions_ignore` and appear when enabled + `make reinit`; direct-standalone opt-in suites pass directly while enabled-ext opt-in suites pass in an enabled disposable tree. |
| 5 | **`make test-selected` preflight fail-closed, continue-and-report, & override/upgrade checks** | Test `make test-selected` with: (a) unknown, stale, disabled/ignored-extension, colliding `($scope, $batch_dir)`, duplicate, and empty selections; (b) injected failure in the first selected action (`core-test`) while subsequent actions pass; (c) poisoned caller `ASC_TEST_SCOPE=stale/scope`; (d) `ASC_TEST_SUT` unset vs `staging` vs empty `''`; (e) fresh `core-install` default, additive `scripts/asc/extend/global.vars.sh` + upgrade, and `env.yml` full replacement + upgrade. | (a) All invalid selections fail closed **before running any action** (never swallowed by `Makefile` `%:`!). (b) **All remaining independent selected actions still run and write their archives**, summary reports per-action status, and aggregate exits **nonzero**. (c) Each action archives under its own `$scope`. (d) Unset → `local`, `staging` → `data/test/result/staging/...`, empty `''` → fail closed. (e) Fresh install succeeds with core-only defaults (no `file-reg-test`); additive `[append]` inherits new upstream defaults with zero pile-up; `env.yml` replaces cleanly and emits visible omitted-default notice. |
| 6 | **Per-wave duplicate, ledger-mapped completeness, & assertion-preservation gate** | After Step 3 and every Wave 4a/4b/4c, run automated duplicate scan across all selected actions, verify every original case against its § 5 Table C / living-ledger mapping (`moved-unchanged`, `split-case`, `repaired`, `opt-in-move`, `new-addition`), and perform diff review on all `split-case` and `repaired` cases. | Zero duplicate executions across selected actions; 100% of 46 suites and all mapped original cases accounted for with verified target case(s) and default/opt-in runs; reviewer diff check confirms all original assertions are preserved across splits and repairs. |
| 7 | **New heartbeat archive identity, overwrite timeline, & partial reruns** | Seed read-only legacy `test/core/...`, pre-cutover `data/test/result/local/core/test/tests-<old-hash>/`, and `data/test/frozen/local/core/test/tests-<old-hash>/` in a disposable sandbox representing a direct pre-migration → post-Step-5 upgrade; execute post-cutover full `make core-test`, full `make make-test`, passing partial rerun `make make-test-make-generate-notice`, and failing partial rerun. Separately verify upgrade docs note that running intermediate pre-Step-5 commits in a live checkout overwrites `tests-<old-hash>/` unless frozen/snapshotted first. | Post-cutover `make core-test` writes strictly to **`data/test/result/local/core/test/test-<new-hash>/`**; seeded `tests-<old-hash>/` present at cutover, seeded `data/test/frozen/**`, and legacy `test/core/...` remain byte-identical; new heartbeat identity never reads pre-cutover `tests-<old-hash>` frozen `PASS`; partial reruns update/invalidate only the attempted suite while preserving siblings. |
| 8 | **Hook failure-propagation boundary, direct execution, & installed-docs guard** | Verify failure propagation on `asc/test/core.hook.sh`, public `$subject/test.sh` actions, and hardened non-builder Wave 4c hooks (cold & warm cache), while confirming `asc/extensions/builder/test/core.hook.sh` is byte-identical to pre-work HEAD. Run relocated suites directly (incl. `dsl.test.sh` + `dsl_probe.fixture.sh`) and run `install.test.sh` in a disposable sandbox. | Guaranteed boundary propagates nonzero exit in cold and warm cache; `builder/test/core.hook.sh` untouched; direct invocations exit `0` with zero stale `asc/core/tests/` references; installed docs/skills/sidecar READMEs have zero mother-only `docs/plans/` links and preserve instance `AGENTS.md`. |

---

## 11. Mother-guard and verification notes

- **Mother-guard check:** Strictly generic to the public ASC mother repository; zero private hostnames, personal paths, client identifiers, or secrets.
- **Verification performed for this revision (2026-12-10):**
  - Verified ASC configuration & upgrade mechanics directly in `asc/core/global.manual-inc.sh`, `asc/core/global.vars.sh`, `asc/instance/instance.inc.sh`, `asc/instance/reinit.sh`, and `asc/core/install.sh` (confirming `scripts/asc/extend/global.vars.sh` `[append]` extends shared defaults across upgrades while `env.yml` replaces them via `globals_skip_yaml=1`).
  - Audited external binaries directly across `asc/bootstrap.sh`, `asc/core/{core,hook,autoload,utils}.manual-inc.sh`, `asc/core/test.sh`, `asc/test/{core.hook.sh,test.opt-inc.sh,test_results.opt-inc.sh,shunit2_result_adapter.inc.sh}`, `asc/vendor/shunit2/shunit2`, `asc/make/call_wrap.make.sh`, and `asc/instance/slug.sh` (confirming `awk` is unused and separating archive-enabled tools `flock`, `sha256sum`, `tee`, `find`, `sort`, `wc`, `mv`, `tr` from always-on heartbeat tools).
  - Retained earlier agent disposable checks with explicit attribution so each is reproduced during implementation verification.
  - Zero production files, tests, live caches, live archives, host registry paths, or historical 2026-12-03 records were modified.
