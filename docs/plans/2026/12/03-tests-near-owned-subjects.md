# Coverage and reliability review near owned subjects

| Field | Value |
|---|---|
| **Date** | 2026-12-03 |
| **Status** | draft — design and planning only; no file moves, deletes, implementation, state regen, commits, or deploys authorized |
| **Scope** | Mother checkout — coverage and reliability review of current suites: classify, disposition cases, repair weak assertions, consolidate only after contract review, relocate beside owners where justified; recommend Option A (hybrid) with a documented broader aggregate in migration scope; stage without rewriting the mother README |
| **Source idea** | [Place tests near the subjects they exercise](../../../ideas/2026/12/03-tests-near-owned-subjects.md) |
| **Coverage ledger** | [03-tests-near-owned-subjects-ledger.md](03-tests-near-owned-subjects-ledger.md) |
| **Related** | [Test refactor](01-test-refactor.md) · [Test simplification](01-test-simplification.md) · [Test partial reruns](01-test-partial-reruns.md) · [Test archive](../../../specs/asc/test-archive.md) · [Tests anti-pattern](../../../anti-patterns/asc/tests.md) |

---

## Intent / problem

**Fan things out. Lighter core default suites. More opt-in tests, lighter core
defaults.** Tests belonging to an ignored extension may leave the default and
broader runs for the current configuration and run when that extension is
enabled or its tests are explicitly selected. This is the intended outcome,
not a coverage regression.

**Preserve complete coverage** means ledger completeness plus reachable opt-in
entry points — **not** “everything remains in default `test-core` / `asc-test`.”
The coverage ledger distinguishes (a) where a test is owned, (b) how to run it,
and (c) whether it runs by default. Moving a suite to an opt-in extension is an
intentional selection change, not missing coverage. The ledger must not force
ignored extensions into default runs.

A broader aggregate (provisional **`asc-test`**) is defined by its **selected
configuration**: which public test actions it invokes, and how enabled or
explicitly selected extensions participate. Do **not** assume all extension
tests belong in that aggregate by default. Discovery establishes which public
actions can be invoked and under what selection rules.

`asc/test/core/` concentrates suites for bootstrap, discover, hooks, Git, YAML,
remote DB, install, DSL, and other subjects. That makes the broad `test/core`
category a meeting place for otherwise unrelated work and keeps `make test-core`
from being a quick heartbeat.

The idea asks for a lightweight `test-core` heartbeat, with substantial coverage
relocated beside owning subjects, discoverable as independent entry points, while
preserving archive contracts and existing extension hook/template patterns. A
documented broader aggregate must ship with the migration so CI and operators
can still run a **chosen** heartbeat + substantial subject set without stuffing
everything into `test-core`.

**This plan is a coverage and reliability review first.** File moves are one
outcome of that review, not the whole job. Mixed suites need case-level
disposition (keep, move, consolidate, repair, retire) before wholesale relocate
or delete. Weak assertions that happen to pass are not heartbeat coverage.
Mutating the live checkout for fixtures is a reliability defect even when the
suite is green.

**Measurements** (timing, etc.) must run in a **disposable checkout or
fixture**. Current `test-core` includes suites that modify checkout files and
generated state. Record configuration, enabled extensions, archive setting, and
warm/cold conditions with every number. Do not invent timings.

**This plan authorizes no moves, deletes, registry deletion, or README rewrite.**

Stage 0 records the direction actually given (lighter defaults, more opt-in,
builder placeholder untouched). Pilot names, aggregate mechanics, and other
design choices stay **proposals until verified or chosen**. Read-only discovery
and ledger work proceed without waiting for every implementation choice. Do
**not** delete meaningful assertions from a quick inspection alone.

---

## Evidence grounding (verified vs proposal)

| Kind | Meaning in this document |
|---|---|
| **Verified** | Spot-checked in this mother tree on 2026-12-03, or taken as verified from the two READ-ONLY investigations after spot-check |
| **Proposal** | Design recommendation; not current behavior |
| **Open** | Remaining implementation gate (discovery verification, measurement adjustment, case-level review, or exact smoke coding detail) — not an unsettled ownership/policy question |

**Disclaimer:** recommendations that cite suite internals (smoke cautions, owner
traces, builder emptiness, mixed-contract cases, fixture side effects) come from
**static / selective source inspection**. Suites were **not timed or executed**
in this review. Apparent overlaps (for example compression helpers vs
`file_system` archive checks) are **candidates**, not proven fully redundant.

Mother `git pull` failed earlier (SSH). Local tree was already level with
`origin/main`; that failure is **not** treated as blocking for this plan.

---

## Scope / non-goals

**In scope**

- Classify current core suites and extension contributors; lock heartbeat
  behavior definition and ownership for previously open cross-cuts
- Case-level disposition approach for mixed suites; seed dispositions from this
  review for named suites; schedule remaining suites for case-level review in
  their waves
- Coverage/reliability repairs (weak assertions, disposable-instance fixtures,
  order-dependent shared files) scheduled alongside placement
- Compare ≥2 viable implementation options; lock Option A with aggregate-in-scope amendment
- Recommend ownership, entry points, migration/compatibility, staged work
  (YAML **parser** pilot first), and verification
- Propose a heartbeat time budget as a **measurement-gated aim**, not a claimed timing

**Out of scope (this plan)**

- Moving or deleting suites/cases, changing runners, regenerating instance state, commits, or deploys
- Rewriting the mother README (proposals stay adjacent if/when authorized later)
- Assuming registry removal is a goal
- Inventing suite timings
- Declaring overlaps fully redundant without an isolated preservation check
- Retiring meaningful assertions from filename/LOC heuristics alone
- Automatic `*/test/` scanning for the first aggregate cut

---

## Observed baseline (verified 2026-12-03)

### Discovery and execution

| Piece | State |
|---|---|
| Core batch | `asc/test/core.sh` sets `ASC_TEST_SCOPE=test/core`, calls `hook -s test -a core`; `asc/test/core.hook.sh` runs `f_test_batch_exec 'asc/test/core'` |
| Suites on disk | **26** `*.test.sh` under `asc/test/core/` (+ `dsl_probe.fixture.sh`; `clone_hook.test.sh-wip.txt` WIP) |
| Individual pivots | `data/asc/pivots.mk` has **25** `test-core-$stem` targets + aggregate `test-core` |
| Missing pivot | `tree_write.test.sh` is on disk but **absent** from current pivots (verified) |
| Registry | `data/asc/cache/test-cases.sh` is **absent** in this checkout (drift vs generator contract) |
| Individual targets | Generated only from public action sibling batch dirs; duplicate stems silently skipped; extension hook batch paths do **not** get individual targets from the hook path alone |
| Double-extension | `*.test.sh` under a subject `test/` directory is **not** an action; a single-`.sh` under `test/` would become a public action |
| Objects | Object dirs are not active action roots by themselves |

### Extension / contrib `test/core` contributors

| Contributor | Hook / batch | Enabled on this mother? | Notes |
|---|---|---|---|
| Core | `asc/test/core.hook.sh` → `asc/test/core` | yes | Main batch |
| builder | `asc/extensions/builder/test/core.hook.sh` → `…/test/core` | yes (not in `.asc_extensions_ignore`) | `template.test.sh` — TODO with no assertions (**source inspection**) |
| compose | `…/compose/test/core.hook.sh` | **no** (ignored) | `required_programs.test.sh` |
| remote | `…/remote/test/core.hook.sh` | **no** (ignored) | `remote_lifecycle.test.sh` |
| drupalwt | `scripts/asc/contrib/asc/drupalwt/test/core.hook.sh` | **no** (ignored) | two suites under `test/core/` |
| mysql | `…/mysql/test/asc.hook.sh` | **no** (ignored) | Declares `test/core` hook but batch path `asc/extensions/mysql/test/asc` — **path mismatch** vs actual `scripts/asc/contrib/asc/mysql/test/asc/` |
| pgsql | same pattern as mysql | **no** (ignored) | Same mismatch class |
| agent | empty `asc/extensions/agent/test/core/` dir | ignored | No hook/suite files found |

### Archive and migration facts (verified from investigations + spec)

- Archive roots: `data/test/{result,frozen}/$sut/$scope/$batch`
- `$scope` comes from the public action (`ASC_TEST_SCOPE`), not from the suite file’s directory
- `$batch` = basename + sha256 of normalized project-relative batch directory string
- Move/split changes batch identity; no automatic remap of old evidence
- Partial reruns are suite-replacement under the **same** identity
- Registry is required today for individual dispatch and for recording scope/batch identity for those targets
- Coverage that leaves the heartbeat must keep independent entry points; sidecars follow owning action scope
- Builder templates hardcode `{{ path }}/test/core` for hook-style contrib; `test_group.tpl.sh` models multi-suite public actions with `ASC_TEST_SCOPE`

### Cost proxies (no timings — verified inventory only)

| Proxy signal | Lighter-looking | Heavier-looking |
|---|---|---|
| Case count / file size | `required_programs` (1), `tree_write` (1), `db_thin_opt_inc` (2), `wrap` (3), `caller_opt_inc` (3), `md_toc` (4), `autoload` (4) | `test_results` (30 / ~1000 LOC), `dsl` (16 / ~1000), `hook` (16 / ~732), `git_readme_toc` (16 / ~678), `cron` (13 / fixture clone), `install`, `remote_db`, `global` |
| Likely deps | Host programs; thin includes | Disposable ASC clones, Git fixtures, remote/DB stubs, archive self-tests |

These proxies inform **candidate** membership and budget aims only. They are
**not** measured durations. A small file is not automatically a useful heartbeat
check. **Case counts alone must not decide placement** (see `tree_write`).

---

## Proposed design directions

Option **A (hybrid)** is recommended, with this amendment: a **broader aggregate
entry point is in scope for migration**, not optional or deferred as “nice to
have.”

| # | Topic | Proposed direction |
|---|---|---|
| 1 | **Heartbeat membership** | Behavior-defined lean set: (a) required host programs; (b) bootstrap supplies essential context to run ASC; (c) a representative autoload works; (d) a minimal hook is discovered and invoked. Full bootstrap, autoload, and hook suites stay with their owners. Smokes are **slices**, not whole-file retain. Measure the proposed smoke group with archives enabled under normal configuration; use timing to trim or adjust smoke details, not to reopen this behavior definition. |
| 2 | **Naming** | Prefer `$subject-test` using existing subject/action conventions. Keep `test-core` as the established exception. Provisional broader aggregate name: **`asc-test`** (subject to discovery + collision check). Verify each proposed action against actual active-path and pivot discovery before committing to name/location. |
| 3 | **Cross-cutting ownership** | `test_results` → test harness. **DSL suite + `dsl_probe.fixture.sh` → core DSL** (interpreter/resolver in `asc/core/dsl.manual-inc.sh`), even though the suite also checks the Make carrier. **`db_dumps_alias` → instance initialization** (primarily `f_instance_yaml_alias_db_dumps_paths` and generated-config effect per `asc/test/core/db_dumps_alias.test.sh`); keep the DB-oriented suite **filename** for findability. Confirm both destinations have valid public action discovery during implementation (gate, not a precondition that blocks planning). |
| 4 | **Individual targets** | Temporary aliases where practical, with clear deprecation message and replacement target. Check collisions; aliases must not cause duplicate execution or write results under a misleading scope. If reliable aliases need disproportionate machinery, fail with explicit migration guidance instead. |
| 5 | **Evidence** | Leave old result/frozen trees intact and read-only under old identities. New evidence under new scopes/batches. No automatic copy/remap of old PASS. Explicit migration tool only if a real need appears. |
| 6 | **Extensions / builder** | As a general direction, `test/core` hooks contain cheap essential checks. Leave the existing builder placeholder and its heartbeat contribution untouched for now, as requested. `asc/extensions/builder/test/core/template.test.sh` is a TODO with no assertions (**source inspection**). Substantial extension tests get their own entry points, including currently disabled contributors. |
| 7 | **MySQL / PostgreSQL** | Investigate and repair hook/path mismatch as part of assigning those tests an owner. Do **not** wire an unexamined suite into the heartbeat just because an old comment says `test/core`. |
| 8 | **Broader aggregate** | Provisional name **`asc-test`** (verify discovery + collisions). Define it by its **selected configuration** (which public test actions run; how enabled/explicitly selected extensions participate). Invoke those **public test actions** (including heartbeat) so each action establishes its own scope and writes its own archive. Start with an **explicit, reviewable inventory** + a clear selection rule. Fail if a required entry cannot run; propagate failures; verify each selected suite runs once. Do **not** assume all extension tests are in the aggregate. Do not force ignored extensions into the run. **Do not** introduce automatic `*/test/` scanning for the first cut. |
| 9 | **Budget** | Measure in a **disposable checkout or fixture** only. Measure current baseline and proposed heartbeat first. Aim for **under 30 seconds** on the reference warm disposable checkout; record machine/configuration, archive setting, enabled extensions, and warm/cold. Treat **60 seconds as a signal to reduce the heartbeat**, not an automatic target. Measure cold startup separately so it does not hide costs. The prior 30–60s band in an earlier draft was a **hypothesis with no timings**. |
| 10 | **Pilot** | **YAML parser subset**, not the whole `yml.test.sh` file by filename. Split cases **by contract** before treating the suite as YAML-owner responsibility. Parser cases (parse/write/keys/failure-propagation and related parser hygiene) pilot proposed `yml-test` (`asc/yml/test.sh` + sibling batch — **verify discovery before locking path**). Consumer-specific checks (instance, thread, cron, software, remote-configuration patterns, etc.) need **explicit ownership disposition** and stay on the coverage ledger until moved or rehomed — do **not** automatically move them with the filename. The YAML pilot also tests discovery/action/archive/aggregate’s **first-subject path**. Avoid DSL fixture relocation in the first experiment. |
| 11 | **Disposition before delete** | Leave the builder placeholder untouched. Elsewhere, treat possible consolidation or repair as candidates for review. Do **not** retire meaningful assertions from a quick inspection alone. Overlaps must preserve any unique behavior in an isolated check before removing a redundant assertion. Do **not** invent `retire` without a stated reason and replacement (or an explicit “no replacement needed” reason such as empty TODO). |
| 12 | **Public actions for helpers** | When consolidating helper checks (utilities, Git staged-files helpers, test-runner helpers), distribute to suites for **actual owners** without creating a public action for every helper. |

Final smoke coding details, membership micro-adjustments, and remaining
case-level dispositions come from **measurement**, the **YAML parser pilot**,
and the **reliability/coverage track** — not from assuming the proposed
directions above.

---

## Case-level disposition approach (proposal)

Mixed suites are reviewed **case by case**, not only file by file. Disposition
vocabulary:

| Disposition | Meaning |
|---|---|
| **keep** | Retain assertion(s) where they are (or under the same owner after a file move that does not change contract ownership) |
| **move** | Relocate to a subject-owned batch / entry; contract ownership is clear |
| **consolidate** | Merge into an existing owner suite that already covers the same contract; remove duplicate assertions **only after** unique behavior is preserved elsewhere |
| **repair** | Fix weak, order-dependent, or checkout-mutating fixture design while keeping coverage intent |
| **retire** | Drop coverage only with an explicit reason and replacement (or “empty / no assertions”) |

Each disposition row records: case (or case group), disposition, reason, and
replacement / destination where relevant. Seeded rows below come from
**selective source inspection** on 2026-12-03. Suites not seeded here are
**pending case-level review** during their migration or reliability wave.
Overlaps are **not** marked fully redundant until an isolated preservation
check lands.

### Seeded dispositions (source inspection — suites not executed)

#### Builder — leave untouched

| Case / artifact | Disposition | Reason | Replacement |
|---|---|---|---|
| `asc/extensions/builder/test/core/template.test.sh` (`test_generate_from_temlate`, TODO body) | **keep unchanged for now** | User instruction; empty TODO with no assertions (**source inspection**) | Preserve current file and hook contribution |

#### `utilities.test.sh` — consolidate by contract (~file starts L1)

Mixes strings, arrays, compression, software, Git, and test-runner helpers.
Distribute checks to actual owners **without** inventing a public action per
helper.

| Case / group | Disposition | Reason | Replacement / destination (proposal) |
|---|---|---|---|
| String helpers (`test_u_str_*`, `test_f_str_*`, slug/bootstrap absence) | **consolidate** / **move** | String/utils contracts | Core utils / string owner suite(s); keep meaningful assertions |
| Array helpers (`test_f_in_array*`, `test_f_array_*`) | **consolidate** / **move** | Array helper contracts | Core utils / array owner suite(s) |
| `test_u_fs_compress_in_place` / `test_u_fs_extract_in_place` (~L77) | **consolidate** after **repair**/isolate | Share fixed file `data/asc/_tmphnc.txt`; order-dependent compress→extract (**source inspection**). `file_system.test.sh` ~L210 already has stronger archive checks including gzip round trip — **not identical ops** | Preserve any unique **in-place** behavior in an isolated test first; only then remove redundant assertions. Do **not** treat as fully redundant yet |
| `test_f_software_status_output_vars` | **move** / **consolidate** | Software status contract | Software / host-provision owner suite |
| `test_f_git_and_test_helper_output_vars` (~L366) | **split by contract** then **move** | Combines unrelated Git staged-files + test-case helper contracts in one case | Git-owned check(s) for `f_git_get_staged_files`; harness-owned check(s) for `f_test_case_*` / `f_test_batch_dir_from_script` — **no** new public action per helper |

#### Compression overlap (utilities ↔ `file_system`)

| Finding | Disposition | Reason | Replacement |
|---|---|---|---|
| utilities in-place compress/extract vs `file_system` `test_f_fs_compress_and_extract` / gzip round trip | **consolidate** candidate only | Stronger archive coverage already exists in `file_system` (**source inspection**); ops differ (in-place shared file vs parent-dir compress + gzip) | Isolated in-place coverage retained if unique; redundant assertions retired only after that |

#### Heartbeat repair — `bootstrap.test.sh`

| Case | Disposition | Reason | Replacement |
|---|---|---|---|
| `test_asc_has_essential_globals` (~L22) | **repair** | Description wants value checks; implementation uses file-existence predicates on variable values (`[ -e $ASC_SUBJECTS ]` etc.) (**source inspection**) | Replace with a meaningful bootstrap check that proves essential context is populated; **do not** count the weak assertion as heartbeat merely because it passes |

#### `extensions.test.sh` (~L33) — disposable instance

| Fixture / suite | Disposition | Reason | Replacement |
|---|---|---|---|
| Suite mutates `.asc_extensions_ignore` and creates contrib extension files under the project | **repair** (keep coverage) | Interruption/concurrency can leave the checkout unexpected (**source inspection**) | Run under a **disposable instance**; reliability &gt; shaving runtime. Coverage intent retained |

#### `tree_write.test.sh` (~L15)

| Case | Disposition | Reason | Replacement |
|---|---|---|---|
| `test_tree_write_sorts_directories_and_files` (copies ASC, inits Git) | **move** (keep coverage) | One case ≠ heartbeat; sorting coverage belongs under instance/tree ownership **outside heartbeat**. Case counts alone must not decide placement | Instance/tree-owned entry; assign exact owner during wave (likely `instance`) |

#### YAML — split by contract before owner assignment (`yml.test.sh`)

Prior language that preserved the **whole** suite under `yml` is **revised**.
YAML remains a useful pilot, but only the **parser subset** pilots `yml-test`.
Consumer integration assertions stay on the ledger until dispositioned.

| Case / group | Disposition | Reason | Replacement / owner decision |
|---|---|---|---|
| Parser core: `test_f_yaml_parse_printf_v`, stdout fallback, `test_f_yaml_get_keys`, write roundtrip, no-caller-capture (~L124), pipeline failure | **move** (YAML pilot) | YAML parser / writer contract | Pilot under `yml-test` |
| `test_f_instance_yaml_config_parse` | **pending ownership** | Instance config consumer of YAML | Explicit instance (or init) ownership — **not** automatic with filename |
| `test_f_thread_yml_load` | **pending ownership** | Thread YAML consumer | Explicit thread ownership decision |
| `test_f_crontab_load_base_templates` | **pending ownership** | Cron templates via YAML | Explicit cron extension ownership decision |
| `test_f_software_load_manifests` | **pending ownership** | Software manifests via YAML | Explicit software ownership decision |
| `test_f_yaml_parse_remote_instances_pattern` | **pending ownership** | Remote-configuration pattern | Explicit remote / config ownership decision |
| `test_f_yaml_parse_dwt_sites_pattern` | **pending ownership** | DrupalWT sites pattern | Candidate for DrupalWT-owned opt-in coverage; its absence from the default run while the extension is ignored is intentional |
| `test_f_yaml_parse_reinit_and_monitor_prefixes` | **pending ownership** | reinit / monitor prefix patterns | Explicit instance / thread / host ownership decision |

Consumer cases must remain **somewhere** (ledger) until moved or consolidated;
they are not dropped when the parser subset pilots.

#### `test_results.test.sh` (~L43)

Retain trust and failure cases (distinct archive guarantees). Consider splitting
into focused suites **only** where that makes failures easier to diagnose
without duplicating expensive setup.

| Case group (illustrative) | Disposition | Reason | Replacement |
|---|---|---|---|
| Capture / lifecycle / nested runner / teardown / fail-fast | **keep** under harness; optional **split** later | Diagnose capture vs lifecycle failures | Possible focused suite: capture/lifecycle |
| Archive publication, partial merge, distinct batches (~L43), frozen trust/regenerate | **keep**; optional **split** | Distinct archive guarantees — retain | Possible focused suite: archive publication/reruns |
| Scope/dispatch (`missing_scope`, `batch_exec` resolves scope, `run_case` fallback, remote without resolver) | **keep**; optional **split** | Scope/dispatch contracts | Possible focused suite: scope/dispatch |
| Entire file | **move** with harness owner | Proposed harness ownership | Subject harness entry; split only if diagnosis benefit outweighs setup cost |

#### Other core suites

| Suite | Disposition status |
|---|---|
| Remaining `asc/test/core/*.test.sh` not seeded above | **Pending case-level review** during their reliability/placement wave — default framing: keep meaningful coverage; move by clear owner; consolidate only with stated contract match; repair fixture/assertion weaknesses when found; retire only with reason + replacement |

---

## 1. Classification (proposed framing + measurement-gated details)

Legend: **H** = heartbeat (behavior-defined smoke or keep) · **M** = move to
subject-owned entry · **R** = reliability/coverage track (repair, consolidate,
or case-level disposition before or during move) · **U** = measure before
adding to heartbeat (not an ownership reopen). Tables mark owners that are
**proposed** vs still path/name gated by discovery.

### Heartbeat set (proposed behavior; smoke implementation details open)

| Include (proposal) | Form | Notes |
|---|---|---|
| `required_programs` | Keep as-is | Host readiness |
| bootstrap | **Focused smoke**, not full `bootstrap.test.sh` | Essential context to run ASC. **Repair (source inspection):** `test_asc_has_essential_globals` (~line 22) uses file-existence predicates on variable values — do **not** carry that assertion over unchanged as heartbeat proof |
| autoload | **Focused smoke**, not full suite | Representative autoload works |
| hook | **Minimal isolated check**, not full `hook.test.sh` | Discover + invoke one minimal hook. Existing hook suite creates fixtures and clears cache — heartbeat must **not** reuse that heavy path |

Measure the proposed smoke **group** with archives enabled under normal
configuration. Use timing to trim smoke detail or drop a non-essential slice;
do not promote whole heavy suites back into the heartbeat. Other light-looking
candidates (`shell`, `caller_opt_inc`, `db_thin_opt_inc`, `tree_write`, etc.)
stay out until measured essential — a small file ≠ useful heartbeat.

### Core suites under `asc/test/core/`

| Suite | Owner | Class | Notes |
|---|---|---|---|
| `required_programs.test.sh` | core / host readiness | **H** | Proposed lean set |
| `bootstrap.test.sh` | core / bootstrap | **H smoke / M full / R** | Repair essential-globals before treating it as heartbeat; full suite with owner |
| `autoload.test.sh` | core autoload | **H smoke / M full** | Same pattern |
| `hook.test.sh` | core hook | **H smoke / M full** | Isolated minimal check in heartbeat; full suite with owner |
| `shell.test.sh` | core utils | **M** (U→measure for H add) | Not automatic heartbeat |
| `caller_opt_inc.test.sh` | bootstrap / include rules | **M** (U→measure for H add) | Measure before any H add |
| `db_thin_opt_inc.test.sh` | `db` extension (likely) | **M** (U→measure for H add) | Ownership likely `db` |
| `tree_write.test.sh` | open (likely `instance`) | **M / R** | Keep sorting coverage under instance/tree ownership **outside heartbeat**; case count must not drive placement |
| `wrap.test.sh` | `log` / `thread` | **M** | Subject-owned; pending case-level review |
| `md_toc.test.sh` | `doc` | **M** | Subject-owned; pending case-level review |
| `logged_wrappers.test.sh` | `log` | **M** | Subject-owned; pending case-level review |
| `host_shell_aliases.test.sh` | `host` | **M** | Subject-owned; pending case-level review |
| `next_steps.test.sh` | `doc` | **M** | Subject-owned; pending case-level review |
| `extensions.test.sh` | core extension discovery | **M / R** | Keep coverage; move fixtures to disposable instance |
| `file_system.test.sh` | core utils / fs | **M / R** | Substantial; compression overlap candidate with utilities (not proven redundant) |
| `primitives.test.sh` | core discovery | **M** | Substantial S/O/A; pending case-level review |
| `yml.test.sh` | **split by contract** | **M parser pilot / R consumers** | Parser subset → `yml-test`; consumers dispositioned explicitly (ledger) |
| `db_dumps_alias.test.sh` | **instance initialization** | **M** | Proposed owner; keep suite name for findability |
| `install.test.sh` | core install | **M** | Heavy fixture; pending case-level review |
| `remote_db.test.sh` | `remote_db` / `remote_asc` | **M** | Extension/stack; pending case-level review |
| `global.test.sh` | core global | **M** | Fixture-heavy; pending case-level review |
| `utilities.test.sh` | mixed (by contract) | **R then M/consolidate** | Split by contract; Git+test helper case must split; no public action per helper |
| `cron.test.sh` | `cron` extension | **M** | Disposable instance clone; pending case-level review |
| `git_readme_toc.test.sh` | `git` | **M** | Native-hook / Git fixtures; pending case-level review |
| `dsl.test.sh` | **core DSL** | **M** | Proposed: with `asc/core/dsl.manual-inc.sh`; relocate fixture with suite (**not** in YAML pilot) |
| `test_results.test.sh` | `test` harness | **M / R** | Locked with harness; retain trust/failure cases; optional focused splits only for diagnosis |

**Snapshot:** lean heartbeat = required programs + three behavior-defined
smokes (after bootstrap repair); most other suites move or consolidate by
contract. YAML **parser** subset is the first real move. Final smoke coding
and micro-adds come from measurement + pilot — not from reopening owners.

### Extension contributors

| Contributor | Class | Notes |
|---|---|---|
| builder `template.test.sh` | **Keep unchanged for now** | Preserve the existing placeholder and hook contribution per user instruction |
| compose / remote / drupalwt | **M** (or H smoke only if measured essential) | Currently disabled; still get owned entry points — do not drop by omission |
| mysql / pgsql | **M after mismatch repair** | Investigate/repair hook/path mismatch when assigning owner; **never** wire unexamined into heartbeat because a comment says `test/core` |
| agent empty `test/core/` | ignore / cleanup later | No coverage today |

---

## 2. Options compared

### Option A — Hybrid: slim `test-core` + subject-owned public actions + documented aggregate (**recommended**)

**Shape (proposal)**

1. Keep `make test-core` / `asc/test/core.sh` / `test/core` hook as the heartbeat.
2. Leave only the proposed lean heartbeat set (required programs + focused smokes; intentional cheap extension heartbeat hooks only when justified) in the core batch directory or an explicitly slim sibling batch.
3. For each substantial owner, add a public action that sets `ASC_TEST_SCOPE` and runs that subject’s batch (anti-pattern-aligned: e.g. `asc/yml/test.sh` → `make yml-test`, batch `asc/yml/test/`).
4. Ship a **documented aggregate** (provisional `asc-test`) in the same migration wave, defined by its **selected configuration**: invoke each selected subject’s public test action **once**, propagate failure, keep per-subject archive scopes explicit. Enabled or explicitly selected extensions participate only per that configuration — not “all extension tests.” Ignored extensions remain opt-in. Prefer existing ASC mechanisms over new machinery. **No automatic `*/test/` scanning** in the first cut — explicit inventory.
5. **Keep the test-case registry**, regenerating it from all public test actions’ sibling batches so individual targets follow new scopes.
6. Run a parallel **reliability/coverage track**: case-level disposition, weak-assertion repair, disposable-instance fixtures, consolidate-only-after-isolation.

| Criterion | Assessment |
|---|---|
| Heartbeat speed | Strong — direct control of which suites remain; budget measurement-gated |
| Discoverability | Strong — suites live beside subjects; Make targets named by owner |
| ASC conventions / extensions | Strong — reuses public actions, hooks for true heartbeat contribs, builder `test_group` / subject templates |
| Individual + aggregate | Individual via registry per action; aggregate **in scope** for cutover |
| Registry | **Retain and evolve** (scope + batch identity per entry point) |
| Sidecars | New scopes → new archive paths; follow action scope; aggregate must not collapse scopes |
| Compatibility | Old `test-core-$stem` names need aliases or explicit migration guidance |
| Migration | YAML **parser** pilot end-to-end (incl. first aggregate subject invocation) + reliability track for mixed suites; coverage ledger tracks moved/dispositioned vs remaining |
| Complexity | Medium — several new actions + one aggregate + case-level disposition work; little new machinery if mechanisms already exist |

### Option B — Explicit aggregate inventory of substantial suites (**alternative**)

**Shape (proposal)**

1. Slim `test-core` as in A.
2. Move suites to subject `test/` directories for locality.
3. Run substantial coverage primarily through one (or few) aggregate entry points whose script **declares** an explicit list of batch dirs / suite paths.
4. Subject-owned actions optional/later.

| Criterion | Assessment |
|---|---|
| Heartbeat speed | Strong if slim core is separate |
| Discoverability | Weaker for “run this subject only” unless lists are duplicated into subject actions |
| ASC conventions | Weaker — central inventory fights “least machinery” and over-concentration guidance |
| Individual + aggregate | Aggregate easy; individual needs registry rows tied to whatever public actions exist |
| Registry | Still needed for individuals; aggregate alone does not replace it |
| Sidecars | Depends on aggregate’s single scope vs per-subject scopes — single scope re-concentrates archives |
| Compatibility | Similar move pain; list maintenance is ongoing cost |
| Migration | Can move files first and point the list at new paths |
| Complexity | Low–medium machinery, **higher** ongoing inventory cost |

Kept briefly for contrast: useful as a secondary pattern for the **documented
aggregate’s explicit inventory**, but not as the primary long-term discovery story.
Recommended Option A still uses an explicit inventory for the aggregate — it calls
subject **actions**, not raw suite paths as the primary model.

### Option C — Convention discovery across active paths (**alternative**)

**Shape (proposal)**

1. Slim or empty explicit core batch.
2. Discover `*/test/` (or `*.test.sh` trees) from active ASC paths / enabled extensions.
3. Heartbeat = filtered subset by naming convention or marker; full run = all discovered batches.

| Criterion | Assessment |
|---|---|
| Heartbeat speed | Risky — filters must be perfect or heartbeat grows again |
| Discoverability | Good locality; entry points may be implicit |
| ASC conventions | New discovery rules (enabled extensions, overrides, duplicates, order, failure) |
| Individual + aggregate | Needs careful generator integration; collision/omit/double-run hazards (verified concern from investigation) |
| Registry | Must be redesigned or regenerated from discovery results — higher change surface |
| Sidecars | Scope assignment ambiguous without a public action per batch |
| Compatibility | Harder to reason about; silent omit/double-run is unacceptable |
| Migration | Less explicit registration, more rule design and instance regen sensitivity |
| Complexity | Highest — new machinery beyond existing hooks/actions |

**Proposed first-cut constraint:** no automatic `*/test/` scanning for the
aggregate.

---

## 3. Recommendation

**Recommended: Option A (hybrid), with broader aggregate in migration scope, plus an
explicit reliability/coverage track.**

### Why

- Matches the idea’s directions with the **least new machinery**: existing public actions, `ASC_TEST_SCOPE`, hooks for heartbeat contribs, and the current registry generator already key off public actions’ sibling batches.
- Keeps `test-core` intentionally slim without abandoning a CI-useful full pass — the aggregate is part of cutover, not a later maybe.
- Treats mixed suites as **coverage contracts** to disposition, not only files to relocate — reducing silent loss and weak “green” heartbeat claims.
- Preserves extension patterns already modeled by builder (`test/core` hook templates **and** `test_group` multi-suite actions), while leaving its existing placeholder and hook contribution untouched for now.
- Avoids Option C’s omit/double-run/collision risks and avoids making Option B’s central inventory the primary discovery story (while still allowing an explicit aggregate that **calls** subject actions).

### Registry posture (decision)

**Do not delete the registry.** Retain `data/asc/cache/test-cases.sh` (and pivots generation) as the individual-target dispatch + scope/batch identity map. Evolve it only as needed so each new subject-owned test action contributes rows under that action’s scope. Replacement would require an equally explicit dispatch design; none is justified for this cut.

### Tradeoffs

- More public test actions to author and document than a single aggregate-only design.
- Case-level disposition adds planning/execution steps before some deletes or consolidations.
- Aggregate design must keep per-subject scopes explicit or archives re-concentrate.
- `make test-core-$stem` compatibility needs careful aliases or explicit fail-with-guidance.
- Archive paths change when batch directories or scopes change; old frozen evidence stays under old identities (read-only); no auto-remap.
- Instances must regenerate pivots/registry after upgrade (`make reinit` / equivalent).

### Design recommendations — status

| # | Topic | Status |
|---|---|---|
| 1 | Heartbeat membership | **Proposed** behavior definition (required programs + bootstrap/autoload/hook smokes); exact smoke code **open** (see open questions) |
| 2 | Public action naming | **Proposed** — prefer `$subject-test`; `test-core` exception; provisional aggregate `asc-test`; verify discovery before commit |
| 3 | Cross-cutting homes | **Proposed** — harness; DSL → core DSL; `db_dumps_alias` → instance initialization (keep suite name) |
| 4 | Compatibility window | **Proposed** — temporary aliases where practical; else fail with migration guidance; no misleading scopes / double-run |
| 5 | Evidence continuity | **Proposed** — old trees intact read-only; new evidence under new identities; tool only if real need |
| 6 | Extension / builder policy | **Proposed** — cheap essential only on `test/core`; builder placeholder and contribution untouched for now; substantial → own entry points |
| 7 | mysql/pgsql mismatch | **Proposed** — repair as part of owner assignment; never unexamined into heartbeat |
| 8 | Broader aggregate | **Proposed** — `asc-test` provisional; defined by selected configuration; call selected subject public test actions; explicit inventory; once-each; failure propagates; scopes explicit; extensions only when selected; **no** auto `*/test/` scan |
| 9 | Heartbeat time budget | **Proposed aim** — disposable checkout only; &lt;30s warm reference; 60s = reduce signal; record config/extensions/archive/warm-cold; prior 30–60s band was untimed hypothesis |
| 10 | Pilot | **Proposed** — YAML **parser subset** pilots `yml-test`; consumer YAML cases dispositioned separately; discovery/action/archive/aggregate first-subject path; then ledger-driven repeats |
| 11 | Disposition before delete | **Proposed** — builder placeholder untouched; elsewhere consolidate/repair candidates; no retire without reason + replacement |
| 12 | Helpers vs public actions | **Proposed** — distribute helper checks to owners; no public action per helper |

**Still open (narrow):** see [Open questions](#open-questions-narrow). Measurement and
case-level review adjust details; they do not reopen settled direction.

---

## 4. Proposed ownership and entry points (proposal)

Illustrative destinations. Exact action names and paths wait on **discovery
verification** (`$subject-test` preference). Ownership below is **proposed** where
marked; path strings remain proposals until discovery confirms.

| Owner | Example public action | Example batch dir | Suites / notes |
|---|---|---|---|
| Heartbeat | `asc/test/core.sh` (`test-core`, established exception) | `asc/test/core/` (slim) | `required_programs` + focused bootstrap / autoload / hook **smokes** (after bootstrap repair); existing builder contribution unchanged for now |
| core (substantial) | `asc/core/test.sh` → `core-test` (verify discovery) | `asc/core/test/` | Full bootstrap/autoload/hook suites; `extensions` (disposable-instance repair), `primitives`, `file_system`, `global`, utils after utilities disposition, `install`, etc. as assigned |
| core DSL | under core subject test action / batch (verify layout during wave) | with core DSL owner’s `test/` | `dsl.test.sh` + `dsl_probe.fixture.sh` — **proposed** to `asc/core/dsl.manual-inc.sh` |
| test (harness) | verify discovery before naming (e.g. harness-oriented `$subject-test`) | harness batch under `test` subject | `test_results` (**proposed** with harness); optional focused splits later |
| yml | `asc/yml/test.sh` → `yml-test` | `asc/yml/test/` | **Pilot:** parser subset of `yml.test.sh` only; consumers stay on ledger until dispositioned |
| instance initialization | `$subject-test` after discovery (likely `instance-test`) | instance-owned `test/` | `db_dumps_alias.test.sh` — **proposed** owner; keep DB-oriented suite name; likely home for `tree_write` sorting + some YAML consumer cases after disposition |
| git | `asc/git/test.sh` → `git-test` | `asc/git/test/` | `git_readme_toc`; Git half of utilities helper split |
| doc | `asc/doc/test.sh` → `doc-test` | `asc/doc/test/` | `md_toc`, `next_steps` |
| host | `asc/host/test.sh` → `host-test` | `asc/host/test/` | `host_shell_aliases` |
| log / thread | `$subject-test` after ownership check | matching `test/` | `wrap`, `logged_wrappers`; thread YAML consumer after disposition |
| cron ext | ext `$subject-test` or existing pattern | ext `test/` batch | `cron`; crontab YAML consumer after disposition |
| db / remote_db / software | ext test actions | ext batches | `remote_db`, `db_thin_opt_inc`, software status / manifest consumers after disposition |
| builder | Existing `test/core` hook unchanged for now | Existing `test/core` | Preserve `template.test.sh` placeholder and its contribution |
| mysql / pgsql | subject/ext entry after mismatch repair | repaired batch path | Do not heartbeat-wire unexamined |
| compose / remote / drupalwt | own entry points when enabled | their batches | Substantial vs cheap smoke per same rule |
| Broader aggregate | provisional `asc-test` (verify discovery + collisions; subject `asc` path still a proposal) | N/A (orchestrates other **actions**) | Defined by selected configuration: explicit inventory of subject public test actions (incl. heartbeat); extensions only when selected; each action owns scope/archive; once-each; fail if required entry cannot run; **no** auto `*/test/` scan |

**Layout rule (verified constraint):** place `*.test.sh` under `$subject/test/` so they are **not** discovered as actions; expose execution only through the public action script (single `.sh`).

**Fixture:** relocate `dsl_probe.fixture.sh` with `dsl.test.sh` and update the hard path in `dsl.test.sh` in the same move task (**after** the YAML parser pilot; not part of the first experiment).

**Naming gate:** before committing any new action name/location, verify it against
actual active-path and pivot discovery so the target is `$subject-test` (or
justified exception), not an accidental double-extension or colliding stem.

---

## 5. Migration and compatibility strategy (proposal)

1. **Coverage ledger** — see [03-tests-near-owned-subjects-ledger.md](03-tests-near-owned-subjects-ledger.md). Every suite (and, for mixed suites, every seeded case group) records owner, how to run, default vs opt-in, and disposition (keep/move/consolidate/repair/retire/pending) before any delete from `asc/test/core/`. Record disabled-extension tests as intentional opt-in absences from default/broader when that is the direction. Update the ledger as waves land; track **moved / dispositioned vs remaining**.
2. **Measure in parallel with direction** — only in a **disposable checkout or fixture**. Time current full `make test-core` (baseline) and the proposed lean heartbeat smoke group (archives enabled, recorded configuration) on agreed hardware; record machine/configuration, archive setting, enabled extensions, warm/cold. Adjust smoke **details** toward the &lt;30s warm aim; treat ≥60s as a reduce signal. Measurement does **not** reopen proposed owners, pilot choice or aggregate shape.
3. **Pilot = YAML parser subset E2E** — verify `yml-test` action + sibling directory discovery first; move **parser** cases only; exercise action, individual target, failure propagation, and its own archive scope; wire as the aggregate’s **first subject invocation**. Disposition consumer YAML cases before or as part of follow-on waves (ledger). Do **not** relocate the DSL fixture in this experiment. Do **not** stage via empty actions or temporary suite duplication as the primary path.
4. **Reliability/coverage track (parallelizable)** — schedule seeded review items: utilities consolidate-by-contract (incl. Git+test helper split; compression isolate-then-consolidate); bootstrap essential-globals repair; extensions disposable-instance repair; `tree_write` outside heartbeat under instance/tree; `test_results` keep trust/failure cases and consider focused splits only for diagnosis. Leave the builder placeholder and its current contribution untouched.
5. **Repeat by owner** — apply the proven pattern owner-by-owner (core DSL, instance init / `db_dumps_alias`, harness, git, doc, …); keep the coverage ledger current; regenerate pivots/registry as waves land. Confirm DSL and instance destinations have valid public action discovery during their waves. Pending suites get case-level review in their wave.
6. **Individual target compatibility** — prefer temporary aliases with deprecation message + replacement target where practical. Check collisions. Aliases must not double-execute suites or write results under a misleading scope. If reliable aliases need disproportionate machinery, fail with explicit migration guidance instead.
7. **Archive identity** — leave old `data/test/{result,frozen}/…` trees intact and read-only under old identities. New runs write under new scopes/batches only. No automatic copy/remap of old PASS. Add an explicit migration tool only if a real operational need appears.
8. **Broader aggregate before cutover complete** — provisional `asc-test`, defined by selected configuration: explicit reviewable inventory of subject public test actions (including heartbeat) + clear rule for which enabled/explicitly selected extension contributions participate; once-each; failure propagates; scopes/archives per called action. Do not assume all extension tests are included. Cutover is not complete without it. No automatic scanning.
9. **Templates / anti-patterns / docs** — update builder `core.hook.tpl.sh` / guidance only as needed so new extensions are not steered to dump substantial suites into heartbeat; leave the builder placeholder and its contribution untouched; keep README changes as dated proposals unless a rewrite is authorized.
10. **mysql/pgsql** — inventory coverage, repair hook/path mismatch, assign owner entry points; never treat an old `test/core` comment as heartbeat authorization.
11. **Instance upgrades** — document that existing instances regenerate Make pivots/registry; no automatic evidence migration.

---

## 6. Dependencies

| Dependency | Role |
|---|---|
| [Test archive spec](../../../specs/asc/test-archive.md) | Scope/SUT/batch identity; no silent remap |
| [Test simplification](01-test-simplification.md) | Public actions set `ASC_TEST_SCOPE`; registry stores scopes |
| [Test partial reruns](01-test-partial-reruns.md) | Suite replacement under same identity |
| [Tests anti-pattern](../../../anti-patterns/asc/tests.md) | Heartbeat hooks vs subject/extension test actions |
| Builder templates | `test_group.tpl.sh`, `subject/core.hook.tpl.sh` |
| Make generator | `f_make_generate_test_cases` — public-action sibling discovery only |
| Enabled-extension set | What actually runs on `test/core` hooks per instance |
| Measurement pass | Adjusts smoke detail and budget acceptance — does not reopen proposed direction |
| YAML parser pilot | Gates bulk migration pattern + first aggregate subject invocation |
| Reliability/coverage track | Gates consolidate/retire after isolation; bootstrap/extensions/tree_write/utilities/test_results repairs |
| Discovery verification | Gates exact action path/name for each new `$subject-test` (incl. `yml-test`, `asc-test`, DSL/instance destinations) |
| Case-level disposition ledger | [03-tests-near-owned-subjects-ledger.md](03-tests-near-owned-subjects-ledger.md) — prevents silent loss; records own/run/default |

---

## 7. Staged work (proposal)

No stage modifies implementation until a human authorizes execution; this
document remains design-only.

| Stage | Work | Exit criteria |
|---|---|---|
| **0 — Review direction** | Record the direction actually given: lighter defaults, more opt-in tests, builder placeholder untouched. Mark pilot names, aggregate mechanics, and other design choices as **proposals until verified or chosen**. Allow read-only discovery and ledger work without waiting for every implementation choice | Direction bullets recorded; proposals labeled; discovery/ledger unblocked; builder-untouched instruction preserved |
| **1 — Measure (adjust details)** | In a **disposable checkout/fixture** only: baseline full `test-core`; time proposed lean smoke group with archives enabled; cold startup separate; record configuration, archive setting, enabled extensions, warm/cold | Numbers recorded with conditions; smoke **details** trimmed toward &lt;30s warm aim; ≥60s triggers reduce — direction unchanged |
| **2 — Pilot YAML parser E2E** | Verify `yml-test` + sibling discovery; add action + batch; move **parser** cases only; individual target; failure propagation; archive scope; first aggregate subject invocation; alias or fail-with-guidance; short docs; ledger marks parser moved and consumers still pending | Generation/sibling layout assumption proven; aggregate path proven for one subject; consumers not silently dropped |
| **2b — Reliability/coverage track** | Schedule/seeded items: utilities by-contract (Git+test split; compression isolate-then-consolidate); bootstrap essential-globals repair; extensions disposable instance; `tree_write` outside heartbeat; `test_results` retain trust/failure + optional diagnosis splits | Seeded items dispositioned with reasons/replacements; no meaningful assertion deleted from inspection alone; overlaps not claimed fully redundant without isolation |
| **3 — Slim heartbeat** | Leave the proposed lean set in `test/core`, preserving the existing builder contribution; land focused smokes (meaningful bootstrap check; isolated hook check) | Heartbeat matches behavior definition, with the existing builder placeholder retained; weak essential-globals not counted as heartbeat; duration aim held or smoke detail reduced |
| **4 — Repeat by owner + consumer YAML dispositions** | Apply proven pattern per owner (core DSL + fixture, instance/`db_dumps_alias`, harness, git, doc, …); disposition remaining YAML consumers before or during these waves; coverage ledger; regenerate pivots/registry; discovery check per destination; pending suites get case-level review | Every suite/case group mapped and runnable via heartbeat or named entry, or explicitly retired with reason; no silent loss |
| **5 — Broader aggregate** | Provisional `asc-test` by selected configuration: explicit inventory of subject public test actions + rule for enabled/explicitly selected extension participation (not all extension tests by default); once-each; failure propagates; scopes per action; no auto scan | CI-useful selected pass without generic-scope collapse; no double-run of the same suite in one intentional full pass |
| **6 — Compatibility / evidence** | Aliases or migration guidance; old trees untouched read-only; new evidence only under new identities | No misleading scopes; no silent frozen reuse |
| **7 — Templates & contrib** | Review relevant templates; repair mysql/pgsql mismatch into owned entries; disabled contribs have opt-in entry plans; leave the builder placeholder and its existing contribution untouched | New contribs do not re-concentrate substantial tests into heartbeat |

Cutover is incomplete until Stages **2–5** succeed for the migrated set (YAML
parser pilot proven, ledger complete for in-wave owners including dispositioned
consumers, aggregate shipped). Stages 1, 2b, and 3 may overlap with 2 when
authorized — measurement adjusts smoke detail; reliability repairs need not wait
for every placement; the builder placeholder remains untouched.

---

## 8. Verification (meaningful checks)

Mark results **unchecked** until an execution wave runs them.

| Check | Intent |
|---|---|
| Coverage ledger | Every pre-move suite/case group has owner, how-to-run, default vs opt-in, and disposition; ignored-extension coverage may be intentional opt-in absence from default/broader |
| Disposition discipline | No `retire` without reason + replacement (or empty-TODO reason); consolidations only after unique behavior preserved; overlaps not assumed fully redundant from inspection alone |
| Heartbeat duration | Measured in disposable checkout; warm `make test-core` aims &lt;30s on reference host; ≥60s → reduce membership/smoke detail; cold measured separately; record config/extensions/archive/warm-cold; archives-on under recorded config for proposed smoke group |
| Heartbeat content | Behavior-defined essentials only; full behavioral suites with owners; builder placeholder unchanged; weak bootstrap assertion not counted as heartbeat |
| Heartbeat failures | Nonzero failure still fails the action; exit codes forwarded |
| Smoke cautions | Bootstrap smoke uses a meaningful populated-context check; hook smoke is isolated/minimal (no full-suite fixture + cache-clear path) |
| YAML parser pilot proof | Discovery → action → individual target → failure propagation → archive scope → first aggregate subject invocation; **parser** cases under `yml-test`; consumer cases still on ledger |
| Reliability track | Utilities contracts split (esp. Git vs test helpers); compression unique in-place preserved before redundant removal; extensions run in disposable instance; `tree_write` outside heartbeat; `test_results` trust/failure retained |
| Subject entry smoke | Each new public action runs its batch green (or known failures documented) |
| Individual targets | Representative `make $action-$stem` for moved suites; registry present and scoped |
| Alias / guidance | Temporary aliases deprecate cleanly **or** fail with explicit replacement; no double-run; no misleading scope writes |
| Target collisions | Duplicate stems across actions do not silently overwrite without policy |
| Extension contributions | Enabled cheap heartbeat hooks run once only when justified; preserve the existing builder placeholder and contribution for now; substantial ext tests have own entry points; disabled contribs are opt-in |
| mysql/pgsql | Mismatch repaired as part of owner assignment; not heartbeat-wired unexamined |
| Result archives | New runs land under `data/test/result/$sut/$scope/$batch/`; scope matches owning public action — not a collapsed generic aggregate scope |
| Frozen / partial rerun | Old identities untouched read-only; rerun under **new** identity replaces suite evidence there only |
| Aggregate | Defined by selected configuration; explicit inventory; calls selected subject public test actions; extensions only when selected; once-each; propagates failure; fails if required entry cannot run; CI-useful; no auto `*/test/` scan; no accidental one-scope dump |
| Fixtures | DSL probe (and any hard-coded `asc/test/core/…` references) work after relocation with core DSL owner (post-pilot) |
| Instance regen | Fresh reinit writes pivots + `test-cases.sh`; missing registry drift closed |
| Naming gate | Each new `$subject-test` (incl. `yml-test`, `asc-test`, DSL/instance destinations) verified against active-path / pivot discovery before lock-in |
| No helper-action sprawl | Helper consolidations do not create a public action per helper |

---

## 9. Heartbeat time budget (measurement-gated aim)

| Item | Value |
|---|---|
| **Aim** | **Under 30 seconds** wall time for warm `make test-core` on a reference **disposable** checkout |
| **Reduce signal** | **60 seconds** means shrink the heartbeat — not an automatic acceptable target |
| **Where** | Disposable checkout or fixture only — live mother tree is not the mutation target |
| **Record with every timing** | Configuration identity, archive setting (on/off / default), enabled extensions, warm vs cold, machine |
| **Proposed smoke group** | Measure as a group with **archives enabled under the recorded configuration** |
| **Cold startup** | Measure separately; do not let cold cost hide suite cost |
| **Prior draft band** | An earlier 30–60s proposal was a **hypothesis with no timings** — discarded as a claimed target |
| **Not claimed** | No timed baseline was collected in the investigations or this planning pass; **do not invent numbers** |
| **Adjust rule** | If measured lean set exceeds the aim, trim smoke **detail** before raising the budget; avoid restoring whole heavy suites to meet a narrative of “coverage in heartbeat”; leave the builder placeholder untouched |

---

## 10. Spot-check contradictions / deltas vs investigations

| Topic | Notes |
|---|---|
| Pivots path | Individual targets live in `data/asc/pivots.mk` (not under `cache/`); investigation wording “pivots.mk” is fine, path detail clarified here |
| Individual count | **25** `test-core-*` stems + aggregate `test-core`; **`tree_write` absent** — confirmed; **`yml` present** — confirmed |
| `test-cases.sh` | Absent under `data/asc/cache/` — confirmed drift |
| mysql batch path | Hook comments say `test/core` but call `asc/extensions/mysql/test/asc` while files live under `scripts/asc/contrib/asc/mysql/` — mismatch is **worse than name-only** (path prefix wrong for this tree) |
| agent | Empty `test/core` directory only; not an active contributor |
| builder `template.test.sh` | TODO / empty assertion body (**source inspection**; not executed) — retain placeholder and existing hook contribution unchanged for now |
| bootstrap ~L22 | Essential-globals case uses `[ -e $VAR ]` on variable values (**source inspection**) — **repair** before heartbeat credit |
| utilities ~L77 / ~L366 | Order-dependent in-place compression; Git+test helper combo case (**source inspection**) — consolidate/split by contract |
| `file_system` ~L210 | Stronger archive + gzip round trip (**source inspection**) — overlap candidate with utilities, **not** proven fully redundant |
| extensions ~L33 | Mutates `.asc_extensions_ignore` + creates project contrib files (**source inspection**) — disposable instance repair |
| `tree_write` ~L15 | Copies ASC + inits Git for sorting coverage (**source inspection**) — outside heartbeat despite 1 case |
| `yml` ~L124+ | Parser hygiene beside instance/thread/cron/software/remote consumers (**source inspection**) — split before owner move |
| `test_results` ~L43+ | Distinct archive trust/failure guarantees (**source inspection**) — retain; optional diagnosis-oriented splits |
| Otherwise | Discovery, archive identity, registry role, extension enablement, and double-extension filter findings **hold** |

---

## Stage 0 direction recorded (given)

Authoritative direction for this planning pass (not every design detail):

- Lighter core defaults; more opt-in tests
- Leave the builder placeholder and its current heartbeat contribution untouched
- Read-only discovery and ledger work proceed without waiting for every implementation choice
- Pilot names (e.g. `yml-test`), aggregate mechanics (e.g. `asc-test`), and other design choices remain **proposals until verified or chosen**
- “Preserve complete coverage” = ledger + reachable opt-in entry points, not everything in default/`asc-test`

## Discovery verification (read-only, 2026-12-03)

Spot-checked against README discovery recap, `asc/core/core.manual-inc.sh`
(`f_asc_extend` / `f_asc_primitive_values`), `asc/make/make.inc.sh`
(`f_make_list_entry_points`, `f_make_register_entry_point`, `f_make_task_name`),
`asc/make/generate.sh` (`f_make_generate_test_cases`), `asc/test/test.opt-inc.sh`
(`f_test_batch_dir_from_script`, `f_test_discover_batch_cases`), current
`data/asc/active.sh` / `data/asc/pivots.mk`, and `.asc_extensions_ignore`.
No actions implemented; no state regenerated.

### Provisional `yml-test` (`asc/yml/test.sh` + sibling `asc/yml/test/`)

| Check | Finding |
|---|---|
| Subject exists | **Yes** — `yml` is in `ASC_SUBJECTS` (active.sh) |
| Existing `yml/*` actions | `yml/extend`, `yml/merge`, `yml/parse` only — **no** `yml/test` |
| Pivot collision | **None** — no `yml-test` in `data/asc/pivots.mk` |
| Make name | `yml/test` → `yml-test` via `f_make_task_name` (`/` sanitized to `-`) |
| Sibling batch pattern | **Feasible** — same pattern as verified `asc/test/core.sh` + `asc/test/core/` |
| Double-extension filter | `*.test.sh` under the sibling dir are **not** actions (`f_asc_primitive_values` drops names that still contain `.` after stripping `.sh`) |
| Object pollution | Sibling dir with **only** `*.test.sh` does **not** enter `ASC_OBJECTS` (verified: `test/core` absent from `ASC_OBJECTS` despite the directory existing) |
| Individual targets | Generator discovers cases from sibling batch of each public action; targets like `yml-test-$stem`; duplicate stems across batches are **silently skipped** |
| Scope | Action must set `ASC_TEST_SCOPE` (proposal `yml/test`); archive identity follows that scope + batch dir hash |
| Verdict | **Would work** as a subject-owned public test action + batch, pending YAML parser pilot authorization |

### Provisional `asc-test` (broader aggregate)

| Check | Finding |
|---|---|
| Existing `asc-*` pivots | **None** in current `pivots.mk` |
| Hardcoded reserve | **Not** in `f_make_list_hardcoded` |
| Name as `$subject-$action` | Requires subject **`asc`** + action **`test`** → path shaped like `asc/asc/test.sh` (proposal) |
| Subject `asc` today | **Absent** from `ASC_SUBJECTS` (depth-1 dirs exclude `extensions`/`vendor` via `.asc_subjects_ignore`; no `asc/asc/` folder) |
| Naming awkwardness | Subject named `asc` inside tree root `asc/` is mechanically valid but easy to confuse with the tree / contrib vendor path `scripts/asc/contrib/asc/` — still a **proposal until chosen** |
| Orchestrator batch | Aggregate that only calls other public actions needs **no** sibling suite dir; missing sibling just yields no individual targets for that action |
| Selection model | Must be defined by **selected configuration**; do not default-include all extension tests |
| Extension participation (this mother) | Enabled: `builder`, `file_registry`. Ignored (among others): `compose`, `remote`, `cron`, `db`, `agent`, `asc/mysql`, `asc/pgsql`, `asc/drupalwt`, … Their `test/core` (or mismatched) suites are **intentional opt-in absences** from default/broader unless selected |
| Cross-namespace collision | Same task in another namespace gets extension-prefixed (`f_make_register_entry_point` return 1 → `$extension-$task`) |
| Verdict | **Name is free**; path/`asc` subject choice still a proposal; aggregate mechanics remain proposal until inventory + selection rule chosen |

### How selected/enabled extensions participate (without “all tests in aggregate”)

- Heartbeat today: `hook -s test -a core`; **enabled** extensions may supply `test/core` hooks (builder does). Ignored extensions’ hooks do not run.
- Subject-owned public test actions (proposed) appear in pivots only when their owning subject/extension is discovered/enabled.
- Broader aggregate should call an **explicit list** of public test actions for the chosen configuration, optionally adding extension-owned actions when that extension is enabled **and** selected for the aggregate — not a scan of every `*/test/`.

---

## Open questions (narrow)

The following implementation details remain open, alongside review of the
recommended directions above:

1. **Remaining discovery lock-ins** — `yml-test` path looks feasible (see above); still choose whether to accept subject `asc` for provisional `asc-test`, plus core DSL destination layout, instance-initialization action for `db_dumps_alias`, and each later `$subject-test`.
2. **Measurement adjustments** — disposable baseline and proposed smoke-group timings (archives on, recorded config/extensions/warm-cold); trim smoke detail if &gt;30s warm / ≥60s reduce signal. Does not reopen owners, pilot or aggregate shape.
3. **Exact smoke implementation details** — concrete bootstrap / autoload / hook smoke cases that match the proposed behavior definition while respecting the bootstrap **repair** requirement and the isolated-hook requirement.
4. **Aggregate inventory details** — first cut’s explicit reviewable list of subject public test actions and the precise rule for which enabled/explicitly selected extension contributions participate, once names are chosen.
5. **YAML consumer ownership** — explicit owners for instance / thread / cron / software / remote / dwt / reinit-monitor cases (ledger before or during follow-on waves).
6. **`tree_write` owner** — still assign during its wave (likely `instance`); keep coverage outside heartbeat; not a direction reopen for DSL/`db_dumps_alias`.
7. **Compression uniqueness** — after isolated in-place coverage exists, which utilities assertions are still redundant vs `file_system` (not claimed fully redundant yet; suites not executed).
8. **`test_results` split boundary** — whether diagnosis benefit of focused suites outweighs duplicated expensive setup (only split where it does).

---

## 11. Mother-guard / docs notes

- Content is mother-generic; no client instance identifiers included.
- Checks performed: mother AGENTS → AGENTS.asc.md → author-docs + mother-guard skills; documentation homes; idea + related plans/specs/anti-pattern; filesystem spot-checks listed above; selective source inspection of discovery/make/test helpers and of `bootstrap.test.sh` (~L22), `utilities.test.sh` (~L77, ~L366), `file_system.test.sh` (~L210), `extensions.test.sh` (~L33), `tree_write.test.sh` (~L15), `yml.test.sh` (~L124+), `test_results.test.sh` (~L43+), `db_dumps_alias.test.sh` owner signals, `dsl.manual-inc.sh`, and builder `template.test.sh`.
- Limits: no suite timing; no `make test-core` execution this pass; no disposable measurement yet; overlaps not proven fully redundant; registry generator behavior inferred from source + investigations; recommendations from source inspection are labeled as such. Mother `git pull` failed (SSH); local tree was already level with `origin/main`.
- This revision updates idea/plan + seeds the coverage ledger; no implementation, moves, deletes, commits, or README rewrite.

---

## What “done” means for this planning pass

- [x] Suites classified with uncertain markers (reframed as coverage/reliability + placement)
- [x] Case-level disposition approach defined; seeded for named review suites; others pending wave review
- [x] ≥2 options compared (A hybrid, B aggregate-list, C convention-discovery)
- [x] Option A recommended with aggregate-in-scope amendment; registry posture retained; reliability track added
- [x] Design recommendations recorded for review (parser-subset YAML pilot; disposition-before-delete; DSL/instance owners; smoke behavior; builder unchanged; `asc-test` shape)
- [x] User adjustments encoded: disposable measurements; `asc-test` by selected configuration; ledger columns (own/run/default); Stage 0 direction vs proposals
- [x] Read-only discovery verification for provisional `yml-test` / `asc-test`
- [x] Coverage ledger seeded at [03-tests-near-owned-subjects-ledger.md](03-tests-near-owned-subjects-ledger.md)
- [x] Open questions narrowed to remaining lock-ins, measurement, smoke coding, aggregate inventory, YAML consumers, `tree_write` owner, compression uniqueness, `test_results` split boundary
- [x] Migration staged as YAML parser pilot + reliability track → by-owner ledger (incl. YAML consumers) → aggregate before cutover
- [x] Dated plan at `docs/plans/2026/12/03-tests-near-owned-subjects.md`
- [ ] Implementation (explicitly **not** started; **not** authorized by this draft)
