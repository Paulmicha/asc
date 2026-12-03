# Coverage ledger — tests near owned subjects

| Field | Value |
|---|---|
| **Date** | 2026-12-03 |
| **Status** | draft seed — inventory from mother checkout; no moves authorized |
| **Plan** | [03-tests-near-owned-subjects.md](03-tests-near-owned-subjects.md) |
| **Idea** | [03-tests-near-owned-subjects.md](../../../ideas/2026/12/03-tests-near-owned-subjects.md) |

## How to read this ledger

Columns:

| Column | Meaning |
|---|---|
| **Suite / path** | Current on-disk suite (or hook batch) |
| **Owner (proposal)** | Proposed owner until discovery/wave confirms |
| **How to run (today)** | Current public entry / hook path |
| **Default vs opt-in** | Whether it runs under this mother’s default `test-core` / would belong in a broader default selection |
| **Disposition** | keep / move / consolidate / repair / retire / pending (see plan vocabulary) |
| **Notes / selection** | Conditions, mismatches, intentional absences |

**Preserve complete coverage** here means every row has owner + how-to-run +
default/opt-in status — not that every row must stay in default `test-core` or
in provisional `asc-test`. Moving a suite to an opt-in extension entry is an
intentional selection change.

Mother configuration snapshot (2026-12-03, verified from
`.asc_extensions_ignore` + `asc/extensions/`): enabled extensions include
**builder** and **file_registry**; compose, remote, cron, db, agent, mysql,
pgsql, drupalwt, and many other contribs are **ignored**.

No timings. Suites not executed in this seed pass.

---

## Core batch — `asc/test/core/` (via `make test-core` / `asc/test/core.sh`)

| Suite / path | Owner (proposal) | How to run (today) | Default vs opt-in | Disposition | Notes / selection |
|---|---|---|---|---|---|
| `required_programs.test.sh` | core / host readiness | `make test-core` · `make test-core-required-programs` | **default** (heartbeat candidate) | keep (H) | Lean heartbeat include |
| `bootstrap.test.sh` | core / bootstrap | `make test-core` · `test-core-bootstrap` | **default** (full); H smoke proposed | repair + H smoke / move full | Repair essential-globals (~L22) before H credit |
| `autoload.test.sh` | core autoload | `make test-core` · `test-core-autoload` | **default**; H smoke proposed | H smoke / move full | Focused smoke, not whole file |
| `hook.test.sh` | core hook | `make test-core` · `test-core-hook` | **default**; H smoke proposed | H smoke / move full | Isolated minimal check for H |
| `shell.test.sh` | core utils | `make test-core` · `test-core-shell` | **default** today → subject later | move | Not automatic H; measure before any H add |
| `caller_opt_inc.test.sh` | bootstrap / include rules | `make test-core` · `test-core-caller-opt-inc` | **default** today → subject later | move | Measure before any H add |
| `db_thin_opt_inc.test.sh` | `db` extension (likely) | `make test-core` · `test-core-db-thin-opt-inc` | **default** today; `db` ignored on mother | move | Ownership likely `db`; opt-in when ext ignored |
| `tree_write.test.sh` | instance / tree (likely) | On disk; **no** `test-core-tree-write` pivot | absent from individual pivots | move / repair framing | Outside heartbeat; case count ≠ H |
| `wrap.test.sh` | `log` / `thread` | `make test-core` · `test-core-wrap` | **default** today → subject later | pending | Case-level review in wave |
| `md_toc.test.sh` | `doc` | `make test-core` · `test-core-md-toc` | **default** today → subject later | pending | |
| `logged_wrappers.test.sh` | `log` | `make test-core` · `test-core-logged-wrappers` | **default** today → subject later | pending | |
| `host_shell_aliases.test.sh` | `host` | `make test-core` · `test-core-host-shell-aliases` | **default** today → subject later | pending | |
| `next_steps.test.sh` | `doc` | `make test-core` · `test-core-next-steps` | **default** today → subject later | pending | |
| `extensions.test.sh` | core extension discovery | `make test-core` · `test-core-extensions` | **default** today → subject later | repair then move | Mutates `.asc_extensions_ignore` + contrib files — disposable instance |
| `file_system.test.sh` | core utils / fs | `make test-core` · `test-core-file-system` | **default** today → subject later | move / consolidate candidate | Overlap w/ utilities compression — not proven redundant |
| `primitives.test.sh` | core discovery | `make test-core` · `test-core-primitives` | **default** today → subject later | pending | |
| `yml.test.sh` (parser subset) | `yml` | `make test-core` · `test-core-yml` | **default** today → proposed `yml-test` | move (pilot) | Pilot under provisional `yml-test` |
| `yml.test.sh` (consumers) | split — instance/thread/cron/software/remote/dwt/… | same file today | **default** today until split | pending ownership | Stay on ledger until dispositioned; not auto-moved with filename |
| `db_dumps_alias.test.sh` | instance initialization | `make test-core` · `test-core-db-dumps-alias` | **default** today → subject later | move | Keep DB-oriented suite name |
| `install.test.sh` | core install | `make test-core` · `test-core-install` | **default** today → subject later | pending | Heavy fixture |
| `remote_db.test.sh` | `remote_db` / `remote_asc` | `make test-core` · `test-core-remote-db` | **default** today; remote stack ignored | move | Opt-in with owning ext when ignored |
| `global.test.sh` | core global | `make test-core` · `test-core-global` | **default** today → subject later | pending | Fixture-heavy |
| `utilities.test.sh` | mixed by contract | `make test-core` · `test-core-utilities` | **default** today → split | consolidate / move / repair | Split Git+test helpers; isolate in-place compress |
| `cron.test.sh` | `cron` extension | `make test-core` · `test-core-cron` | **default** today; `cron` ignored | move | Disposable clone; opt-in when ext ignored |
| `git_readme_toc.test.sh` | `git` | `make test-core` · `test-core-git-readme-toc` | **default** today → subject later | pending | |
| `dsl.test.sh` + `dsl_probe.fixture.sh` | core DSL | `make test-core` · `test-core-dsl` | **default** today → subject later | move | Relocate fixture with suite **after** YAML pilot |
| `test_results.test.sh` | `test` harness | `make test-core` · `test-core-test-results` | **default** today → harness entry | move / optional split | Retain trust/failure cases |
| `clone_hook.test.sh-wip.txt` | — | not an active suite | n/a | pending | WIP artifact; not in pivots |

---

## Extension / contrib contributors

| Suite / path | Owner (proposal) | How to run (today) | Default vs opt-in | Disposition | Notes / selection |
|---|---|---|---|---|---|
| `asc/extensions/builder/test/core/template.test.sh` | builder | `test/core` hook when builder enabled → `make test-core` | **default** on this mother (builder enabled) | **keep unchanged** | Stage 0: leave placeholder + contribution untouched; empty TODO (source inspection) |
| `asc/extensions/compose/test/core/required_programs.test.sh` | compose | `compose` `test/core` hook when enabled | **opt-in** — compose ignored | move (or H smoke only if measured essential) | Intentional absence from default/broader while ignored |
| `asc/extensions/remote/test/core/remote_lifecycle.test.sh` | remote | `remote` `test/core` hook when enabled | **opt-in** — remote ignored | move | Intentional absence while ignored |
| `scripts/asc/contrib/asc/drupalwt/test/core/fs_perms_set.test.sh` | drupalwt | drupalwt `test/core` hook when enabled | **opt-in** — `asc/drupalwt` ignored | move | Intentional absence while ignored |
| `scripts/asc/contrib/asc/drupalwt/test/core/drupal_settings_tokens.test.sh` | drupalwt | same | **opt-in** | move | Intentional absence while ignored |
| `scripts/asc/contrib/asc/mysql/test/asc/required_programs.test.sh` | mysql | hook `…/mysql/test/asc.hook.sh` calls `asc/extensions/mysql/test/asc` | **opt-in** — `asc/mysql` ignored; **path mismatch** | repair then move | Hook/path mismatch vs actual contrib tree; never H-wire unexamined |
| `scripts/asc/contrib/asc/pgsql/test/asc/required_programs.test.sh` | pgsql | same pattern as mysql | **opt-in** — `asc/pgsql` ignored; **path mismatch** | repair then move | Same mismatch class |
| `asc/extensions/agent/test/core/` (empty) | agent | none | n/a | pending cleanup | No suite files; agent ignored |

---

## Provisional public entry points (proposals — not implemented)

| Entry (proposal) | Role | Default vs opt-in | Discovery status |
|---|---|---|---|
| `make test-core` / `asc/test/core.sh` | Heartbeat (established exception) | default lean set (proposed) | Verified existing |
| `make yml-test` / `asc/yml/test.sh` + `asc/yml/test/` | YAML parser pilot batch | subject default when present; not assumed in aggregate until selected | **Feasible** — no pivot collision; sibling batch pattern matches `test/core` |
| `make asc-test` / path TBD (`asc/asc/test.sh` proposal) | Broader aggregate by **selected configuration** | configuration-defined; not “all extensions” | Name free; subject `asc` absent today — proposal until chosen |
| Other `$subject-test` | Per-owner substantial batches | subject/ext selection | Pending per-wave discovery |

---

## Completeness

| Area | State |
|---|---|
| Core `*.test.sh` under `asc/test/core/` | **Seeded** (26 suites + WIP note + fixture called out with DSL) |
| Known extension/contrib `test/core` (or mismatched) suites | **Seeded** |
| Case-level rows for mixed suites | **Partial** — see plan seeded dispositions (utilities, yml consumers, bootstrap, extensions, tree_write, test_results, builder) |
| Future subject-owned paths after moves | **Pending** — update when waves land |
| Aggregate selected-configuration inventory | **Pending** — wait for chosen action names |
| Timings | **None** — disposable measurement not run |

Update this file when dispositions land or selection rules change. Do not treat
opt-in absence as a ledger gap when the Notes column records it as intentional.
