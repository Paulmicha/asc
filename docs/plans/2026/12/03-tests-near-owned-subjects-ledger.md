# Coverage ledger — tests near owned subjects

| Field | Value |
|---|---|
| **Date** | 2026-12-03 |
| **Status** | draft seed — YAML **parser** pilot moved; other ownership / selection / disposition remain proposals unless noted verified |
| **Plan** | [03-tests-near-owned-subjects.md](03-tests-near-owned-subjects.md) |
| **Measurement** | [03-tests-near-owned-subjects-measurement.md](03-tests-near-owned-subjects-measurement.md) |
| **Idea** | [03-tests-near-owned-subjects.md](../../../ideas/2026/12/03-tests-near-owned-subjects.md) |

## How to read this ledger

Columns:

| Column | Meaning |
|---|---|
| **Suite / path** | Current on-disk suite (or hook batch) |
| **Owner (proposal)** | Proposed owner until discovery/wave confirms — **not** verified placement |
| **How to run (today)** | Distinguishes **generated** Make targets (in `data/asc/pivots.mk`) from targets that **actually work** given live mother state |
| **Default vs opt-in (proposal)** | Whether it runs under this mother’s default `test-core` today, and proposed future selection |
| **Disposition (proposal)** | keep / move / consolidate / repair / retire / pending (see plan vocabulary) |
| **Notes / selection** | Conditions, mismatches, intentional absences, registry caveats |

### How to run (today) — generated vs working

Live mother snapshot (2026-12-03):

| Artifact | Live mother | Notes |
|---|---|---|
| `data/asc/pivots.mk` | **present** | Lists aggregate `test-core` and **25** `test-core-$stem` targets (`tree_write` absent) |
| `data/asc/cache/test-cases.sh` | **absent** | Required by `asc/test/single_case.make.sh` / `f_test_run_case_by_target` |

Therefore:

| Entry style | Generated? | Works on live mother today? |
|---|---|---|
| `make core-test` → `asc/core/test.sh` (batch via `test/core` hook) | yes (pivot) | **Yes** (batch path; does not need the registry) |
| `make core-test-$stem` → `asc/test/single_case.make.sh` | yes (pivot) | **No** — fails with missing `data/asc/cache/test-cases.sh` until `make reinit` (or equivalent) regenerates the registry |
| Extension `test/core` hooks when enabled | hook discovery | Only for **enabled** extensions (builder yes; compose/remote/… ignored) |

Disposable measurement after `make init` temporarily had a working registry; `bootstrap.test.sh` cache-clear removes it again. See measurement note.

**Preserve complete coverage** here means every row has proposed owner + how-to-run +
default/opt-in status — not that every row must stay in default `test-core` or
in a broader aggregate’s default selection.

Mother configuration snapshot (verified from `.asc_extensions_ignore` +
`asc/extensions/`): enabled extensions **builder**, **file_registry**; compose,
remote, cron, db, agent, mysql, pgsql, drupalwt, and many other contribs are
**ignored**.

---

## Core batch — `asc/core/tests/` (via `make core-test` / `asc/core/test.sh`)

| Suite / path | Owner (proposal) | How to run (today) | Default vs opt-in (proposal) | Disposition (proposal) | Notes / selection |
|---|---|---|---|---|---|
| `required_programs.test.sh` | core / host readiness | **Batch:** `make core-test` works. **Individual:** pivot `test-core-required-programs` **generated**; **broken** on live mother (no registry). PROXY ≈1.3s after disposable reinit | **default** today; heartbeat candidate (proposal) | keep (H) | Lean heartbeat include (proposal) |
| `bootstrap.test.sh` | core / bootstrap | Batch works; individual pivot generated / **broken** without registry. PROXY ≈6.0s after disposable reinit; clears cache (incl. registry) | **default** (full); H smoke proposed | repair + H smoke / move full | Repair essential-globals (~L22) before H credit |
| `autoload.test.sh` | core autoload | Batch works; individual generated / **broken** without registry | **default**; H smoke proposed | H smoke / move full | Focused smoke, not whole file |
| `hook.test.sh` | core hook | Batch works; individual generated / **broken** without registry | **default**; H smoke proposed | H smoke / move full | Isolated minimal check for H |
| `shell.test.sh` | core utils | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | move | Not automatic H |
| `caller_opt_inc.test.sh` | bootstrap / include rules | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | move | Measure before any H add |
| `db_thin_opt_inc.test.sh` | `db` extension (likely) | Batch works; individual generated / **broken** without registry | **default** today; `db` ignored on mother → **proposed opt-in** when owned by ignored ext | move | Ownership likely `db` |
| `tree_write.test.sh` | instance / tree (likely) | On disk; **no** individual pivot generated | absent from individual pivots; still in batch dir for `test-core` | move / repair framing | Outside heartbeat; case count ≠ H |
| `wrap.test.sh` | `log` / `thread` | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | pending | Case-level review in wave |
| `md_toc.test.sh` | `doc` | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | pending | |
| `logged_wrappers.test.sh` | `log` | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | pending | |
| `host_shell_aliases.test.sh` | `host` | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | pending | |
| `next_steps.test.sh` | `doc` | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | pending | |
| `extensions.test.sh` | core extension discovery | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | repair then move | Mutates `.asc_extensions_ignore` — disposable instance |
| `file_system.test.sh` | core utils / fs | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | move / consolidate candidate | Overlap w/ utilities — not proven redundant |
| `primitives.test.sh` | core discovery | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | pending | |
| `asc/yml/test/parser.test.sh` (parser subset) | `yml` | **Moved:** `make yml-test` / `asc/yml/test.sh` (after instance reinit). Individual: `yml-test-parser` once registry present | **subject entry** `yml-test` (opt-in vs heartbeat; not in aggregate until selected) | **moved** (pilot 2026-12-03) | Scope `yml/test`; fixtures `data/tmp/nftascymlparser`; not run by `test-core` |
| `asc/core/tests/yml.test.sh` (consumers) | split — instance/thread/cron/software/remote/dwt/… (proposals) | Batch: `make core-test` still runs this file; individual `test-core-yml` after reinit | **default** today until owned elsewhere → **proposed opt-in** per owning subject/ext | pending ownership | Parser cases **removed** from this file; consumers retained |
| `db_dumps_alias.test.sh` | instance initialization | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | move | Keep DB-oriented suite name |
| `install.test.sh` | core install | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | pending | Heavy fixture |
| `remote_db.test.sh` | `remote_db` / `remote_asc` | Batch works; individual generated / **broken** without registry | **default** today; remote stack ignored → **proposed opt-in** with owning ext | move | |
| `global.test.sh` | core global | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | pending | Fixture-heavy |
| `utilities.test.sh` | mixed by contract | Batch works; individual generated / **broken** without registry | **default** today → split (proposal) | consolidate / move / repair | Split Git+test helpers; isolate in-place compress |
| `cron.test.sh` | `cron` extension | Batch works; individual generated / **broken** without registry | **default** today; `cron` ignored → **proposed opt-in** when owned by ignored ext | move | Disposable clone |
| `git_readme_toc.test.sh` | `git` | Batch works; individual generated / **broken** without registry | **default** today → subject later (proposal) | pending | |
| `dsl.test.sh` + `dsl_probe.fixture.sh` | core DSL | Batch works; individual generated / **broken** without registry. Disposable measurement: fail-fast abort here (24 failures) | **default** today → subject later (proposal) | move | Relocate fixture with suite **after** YAML pilot |
| `test_results.test.sh` | `test` harness | Batch works; individual generated / **broken** without registry | **default** today → harness entry (proposal) | move / optional split | Retain trust/failure cases |
| `clone_hook.test.sh-wip.txt` | — | not an active suite | n/a | pending | WIP artifact; not in pivots |

---

## Extension / contrib contributors

| Suite / path | Owner (proposal) | How to run (today) | Default vs opt-in (proposal) | Disposition (proposal) | Notes / selection |
|---|---|---|---|---|---|
| `asc/extensions/builder/test/core/template.test.sh` | builder | `test/core` hook when builder enabled → runs with `make core-test` (batch hook; no individual pivot from hook path alone) | **default** on this mother (builder enabled) | **keep unchanged** | Stage 0: leave placeholder + contribution untouched; empty TODO (source inspection) |
| `asc/extensions/compose/test/core/required_programs.test.sh` | compose | compose `test/core` hook **only when enabled** | **opt-in** — compose ignored (**intentional**) | move (or H smoke only if measured essential) | Proposed opt-in while ignored |
| `asc/extensions/remote/test/core/remote_lifecycle.test.sh` | remote | remote `test/core` hook when enabled | **opt-in** — remote ignored (**intentional**) | move | Proposed opt-in while ignored |
| `scripts/asc/contrib/asc/drupalwt/test/core/fs_perms_set.test.sh` | drupalwt | drupalwt `test/core` hook when enabled | **opt-in** — `asc/drupalwt` ignored (**intentional**) | move | Proposed opt-in while ignored |
| `scripts/asc/contrib/asc/drupalwt/test/core/drupal_settings_tokens.test.sh` | drupalwt | same | **opt-in** (**intentional**) | move | Proposed opt-in while ignored |
| `scripts/asc/contrib/asc/mysql/test/asc/required_programs.test.sh` | mysql | hook `…/mysql/test/asc.hook.sh` calls `asc/extensions/mysql/test/asc` | **opt-in** — `asc/mysql` ignored; **path mismatch** | repair then move | Never H-wire unexamined |
| `scripts/asc/contrib/asc/pgsql/test/asc/required_programs.test.sh` | pgsql | same pattern as mysql | **opt-in** — `asc/pgsql` ignored; **path mismatch** | repair then move | Same mismatch class |
| `asc/extensions/agent/test/core/` (empty) | agent | none | n/a | pending cleanup | No suite files; agent ignored |

---

## Provisional / accepted public entry points

| Entry | Role | Status | Default vs opt-in (proposal) | Discovery / run notes |
|---|---|---|---|---|
| `make core-test` / `asc/core/test.sh` | Heartbeat (established exception) | **Exists**; works without registry | default lean set (proposal) | Verified existing |
| `make core-test-$stem` | Individual core suites | **Pivots generated**; **do not work** on live mother (missing registry) | same as parent batch today | Need `test-cases.sh` |
| `make yml-test` / `asc/yml/test.sh` + `asc/yml/test/parser.test.sh` | YAML parser pilot batch | **Implemented** (source); pivots/registry after `make init`/`reinit` | subject entry; not assumed in aggregate until selected | Scope `yml/test`; individual `yml-test-parser` |
| Broader aggregate (name TBD) | Orchestrator of an **explicitly selected set** of public test actions | **Proposal** — behavioral [contract drafted in plan](03-tests-near-owned-subjects.md#aggregate-contract-proposal); name/mechanism deferred; do not create `asc` subject solely for `asc-test` | configuration-defined selected set; ignored extensions stay **opt-in** | Avoid “all”-implying names; each selected action once under its own scope; missing/failure → aggregate fails; not required to prove `yml-test` |
| Other `$subject-test` | Per-owner substantial batches | Pending per-wave discovery | subject/ext selection (proposal) | |

---

## Completeness

| Area | State |
|---|---|
| Core `*.test.sh` under `asc/core/tests/` | **Seeded** (26 suites + WIP note + fixture with DSL) — owners/dispositions **proposals** |
| Known extension/contrib suites | **Seeded** — opt-in absences labeled intentional / proposed |
| Case-level rows for mixed suites | **Partial** — see plan seeded dispositions |
| Generated vs working individual targets | **Documented** — pivots present; registry absent on live mother |
| Future subject-owned paths after moves | **Partial** — `asc/yml/test/parser.test.sh` landed; other owners pending |
| Aggregate behavioral contract | **Drafted (proposal)** in plan — selected set; once-each; fail on missing/failure; ignored extensions opt-in |
| Aggregate first inventory + name + mechanism | **Pending** — deferred until real subject actions exist to compose |
| Timings | **Proxy / abort-truncated** recorded in measurement note — not final heartbeat |

Update this file when dispositions land or selection rules change. Do not treat
opt-in absence as a ledger gap when the Notes column records it as intentional
or proposed.
