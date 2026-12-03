# Place tests near owned subjects

| Field | Value |
|---|---|
| **Date** | 2026-12-03 |
| **Status** | draft — design and planning only; no file moves or implementation authorized |
| **Scope** | Mother checkout — classify current suites, compare exposure options, lock Option A (hybrid) with a documented broader aggregate in migration scope, recommend ownership and entry points, stage migration without rewriting the mother README |
| **Source idea** | [Place tests near the subjects they exercise](../../../ideas/2026/12/03-tests-near-owned-subjects.md) |
| **Related** | [Test refactor](01-test-refactor.md) · [Test simplification](01-test-simplification.md) · [Test partial reruns](01-test-partial-reruns.md) · [Test archive](../../../specs/asc/test-archive.md) · [Tests anti-pattern](../../../anti-patterns/asc/tests.md) |

---

## Intent / problem

`asc/test/core/` concentrates suites for bootstrap, discover, hooks, Git, YAML,
remote DB, install, DSL, and other subjects. That makes the broad `test/core`
category a meeting place for otherwise unrelated work and keeps `make test-core`
from being a quick heartbeat.

The idea asks for a lightweight `test-core` heartbeat, with substantial coverage
relocated beside owning subjects, discoverable as independent entry points, while
preserving archive contracts and existing extension hook/template patterns. A
documented broader aggregate must ship with the migration so CI and operators
can still run heartbeat + substantial subject tests without stuffing everything
into `test-core`.

**This plan authorizes no moves, registry deletion, or README rewrite.**

Settle direction now; use measurement to adjust details. Do **not** treat every
choice as a precondition for starting.

---

## Evidence grounding (verified vs proposal)

| Kind | Meaning in this document |
|---|---|
| **Verified** | Spot-checked in this mother tree on 2026-12-03, or taken as verified from the two READ-ONLY investigations after spot-check |
| **Proposal** | Design recommendation; not current behavior |
| **Open** | Remaining implementation gate (discovery verification, measurement adjustment, or exact smoke coding detail) — not an unsettled ownership/policy question |

**Disclaimer:** recommendations that cite suite internals (smoke cautions, owner
traces, builder emptiness) come from **source inspection**. Suites were **not
timed or executed** in this review.

Mother `git pull` failed earlier (SSH). Local tree was already level with
`origin/main`; that failure is **not** treated as blocking for this plan.

---

## Scope / non-goals

**In scope**

- Classify current core suites and extension contributors; lock heartbeat
  behavior definition and ownership for previously open cross-cuts
- Compare ≥2 viable implementation options; lock Option A with aggregate-in-scope amendment
- Recommend ownership, entry points, migration/compatibility, staged work
  (YAML pilot first), and verification
- Propose a heartbeat time budget as a **measurement-gated aim**, not a claimed timing

**Out of scope (this plan)**

- Moving suites, changing runners, regenerating instance state, commits, or deploys
- Rewriting the mother README (proposals stay adjacent if/when authorized later)
- Assuming registry removal is a goal
- Inventing suite timings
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
| builder | `asc/extensions/builder/test/core.hook.sh` → `…/test/core` | yes (not in `.asc_extensions_ignore`) | `template.test.sh` — TODO with no assertions (source inspection) |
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
check.

---

## Locked decisions (authoritative for this plan)

Option **A (hybrid)** is chosen, with this amendment: a **broader aggregate
entry point is in scope for migration**, not optional or deferred as “nice to
have.”

| # | Topic | Locked direction |
|---|---|---|
| 1 | **Heartbeat membership** | Behavior-defined lean set: (a) required host programs; (b) bootstrap supplies essential context to run ASC; (c) a representative autoload works; (d) a minimal hook is discovered and invoked. Full bootstrap, autoload, and hook suites stay with their owners. Smokes are **slices**, not whole-file retain. Measure the proposed smoke group with archives enabled under normal configuration; use timing to trim or adjust smoke details, not to reopen this behavior definition. |
| 2 | **Naming** | Prefer `$subject-test` using existing subject/action conventions. Keep `test-core` as the established exception. Provisional broader aggregate name: **`asc-test`** (subject to discovery + collision check). Verify each proposed action against actual active-path and pivot discovery before committing to name/location. |
| 3 | **Cross-cutting ownership** | `test_results` → test harness. **DSL suite + `dsl_probe.fixture.sh` → core DSL** (interpreter/resolver in `asc/core/dsl.manual-inc.sh`), even though the suite also checks the Make carrier. **`db_dumps_alias` → instance initialization** (primarily `f_instance_yaml_alias_db_dumps_paths` and generated-config effect per `asc/test/core/db_dumps_alias.test.sh`); keep the DB-oriented suite **filename** for findability. Confirm both destinations have valid public action discovery during implementation (gate, not a precondition that blocks planning). |
| 4 | **Individual targets** | Temporary aliases where practical, with clear deprecation message and replacement target. Check collisions; aliases must not cause duplicate execution or write results under a misleading scope. If reliable aliases need disproportionate machinery, fail with explicit migration guidance instead. |
| 5 | **Evidence** | Leave old result/frozen trees intact and read-only under old identities. New evidence under new scopes/batches. No automatic copy/remap of old PASS. Explicit migration tool only if a real need appears. |
| 6 | **Extensions / builder** | Same heartbeat rule for every extension: `test/core` hook = only cheap essential check. **Remove builder’s current contribution from the heartbeat now** (do not wait on timing). `asc/extensions/builder/test/core/template.test.sh` is a TODO with no assertions — not an essential health check (**source inspection**). Give builder a subject-owned test entry when it has meaningful coverage; add a builder heartbeat later **only if** there is a concrete cheap check worth every heartbeat. Substantial extension tests get their own entry points, including currently disabled contributors. |
| 7 | **MySQL / PostgreSQL** | Investigate and repair hook/path mismatch as part of assigning those tests an owner. Do **not** wire an unexamined suite into the heartbeat just because an old comment says `test/core`. |
| 8 | **Broader aggregate** | Provisional name **`asc-test`** (verify discovery + collisions). Invoke each subject’s **public test action** (including heartbeat) so each action establishes its own scope and writes its own archive. Start with an **explicit, reviewable inventory** + a clear rule for enabled extension contributions. Fail if a required entry cannot run; propagate failures; verify each intended suite runs once. **Do not** introduce automatic `*/test/` scanning for the first cut. |
| 9 | **Budget** | Measure current baseline and proposed heartbeat first. Aim for **under 30 seconds** on the reference warm checkout; record machine, archive setting, and enabled extensions. Treat **60 seconds as a signal to reduce the heartbeat**, not an automatic target. Measure cold startup separately so it does not hide costs. The prior 30–60s band in an earlier draft was a **hypothesis with no timings**. |
| 10 | **Pilot** | **YAML.** Move `asc/test/core/yml.test.sh` into a subject-owned batch behind proposed `yml-test` (`asc/yml/test.sh` + sibling batch — **verify discovery before locking path**). Substantial enough for a real move; **avoid DSL fixture relocation** in the first experiment. First verify action + sibling directory discovery; then exercise action, individual target, failure propagation, and its own archive scope. Preserve YAML **consumer integration** cases in the suite; do not narrow to parser-only. The YAML pilot also tests the aggregate’s **first subject invocation**. Once that path works, remaining migrations follow the same pattern; the coverage ledger tracks moved vs remaining. |

Final smoke coding details and membership micro-adjustments come from
**measurement** and the **YAML pilot**, not from reopening the locked directions
above.

---

## 1. Classification (locked framing + measurement-gated details)

Legend: **H** = heartbeat (behavior-defined smoke or keep) · **M** = move to
subject-owned entry · **U** = measure before adding to heartbeat (not an
ownership reopen). Tables mark owners that are **locked** vs still path/name
gated by discovery.

### Heartbeat set (locked behavior; smoke implementation details open)

| Include (proposal) | Form | Notes |
|---|---|---|
| `required_programs` | Keep as-is | Host readiness |
| bootstrap | **Focused smoke**, not full `bootstrap.test.sh` | Essential context to run ASC. **Caution (source inspection):** `test_asc_has_essential_globals` (~line 22) uses file-existence predicates on variable values (`[ -e $ASC_SUBJECTS ]` etc.) — do **not** carry that assertion over unchanged as proof values are populated |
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
| `required_programs.test.sh` | core / host readiness | **H** | Locked lean set |
| `bootstrap.test.sh` | core / bootstrap | **H smoke / M full** | Full suite with owner; smoke only in heartbeat (see caution above) |
| `autoload.test.sh` | core autoload | **H smoke / M full** | Same pattern |
| `hook.test.sh` | core hook | **H smoke / M full** | Isolated minimal check in heartbeat; full suite with owner |
| `shell.test.sh` | core utils | **M** (U→measure for H add) | Not automatic heartbeat |
| `caller_opt_inc.test.sh` | bootstrap / include rules | **M** (U→measure for H add) | Measure before any H add |
| `db_thin_opt_inc.test.sh` | `db` extension (likely) | **M** (U→measure for H add) | Ownership likely `db` |
| `tree_write.test.sh` | open (likely `instance`) | **M** | Light (1 case) but absent from pivots; do not discard; assign owner during wave |
| `wrap.test.sh` | `log` / `thread` | **M** | Subject-owned |
| `md_toc.test.sh` | `doc` | **M** | Subject-owned |
| `logged_wrappers.test.sh` | `log` | **M** | Subject-owned |
| `host_shell_aliases.test.sh` | `host` | **M** | Subject-owned |
| `next_steps.test.sh` | `doc` | **M** | Subject-owned |
| `extensions.test.sh` | core extension discovery | **M** | Substantial; subject-owned even if internals are essential |
| `file_system.test.sh` | core utils / fs | **M** | Substantial |
| `primitives.test.sh` | core discovery | **M** | Substantial S/O/A |
| `yml.test.sh` | `yml` | **M — pilot** | Move first; keep consumer integration cases |
| `db_dumps_alias.test.sh` | **instance initialization** | **M** | Locked owner; keep suite name for findability |
| `install.test.sh` | core install | **M** | Heavy fixture |
| `remote_db.test.sh` | `remote_db` / `remote_asc` | **M** | Extension/stack |
| `global.test.sh` | core global | **M** | Fixture-heavy |
| `utilities.test.sh` | core utils | **M** | Broad |
| `cron.test.sh` | `cron` extension | **M** | Disposable instance clone |
| `git_readme_toc.test.sh` | `git` | **M** | Native-hook / Git fixtures |
| `dsl.test.sh` | **core DSL** | **M** | Locked: with `asc/core/dsl.manual-inc.sh`; relocate fixture with suite (**not** in YAML pilot) |
| `test_results.test.sh` | `test` harness | **M** | Locked: with harness; non-heartbeat |

**Snapshot:** lean heartbeat = required programs + three behavior-defined
smokes; most other suites move. YAML is the first real move. Final smoke coding
and any micro-adds come from measurement + pilot — not from reopening owners.

### Extension contributors

| Contributor | Class | Notes |
|---|---|---|
| builder `template.test.sh` | **Remove from heartbeat now** | TODO / no assertions (**source inspection**). Subject-owned entry later when coverage is meaningful; builder heartbeat only if a concrete cheap check is worth every run |
| compose / remote / drupalwt | **M** (or H smoke only if measured essential) | Currently disabled; still get owned entry points — do not drop by omission |
| mysql / pgsql | **M after mismatch repair** | Investigate/repair hook/path mismatch when assigning owner; **never** wire unexamined into heartbeat because a comment says `test/core` |
| agent empty `test/core/` | ignore / cleanup later | No coverage today |

---

## 2. Options compared

### Option A — Hybrid: slim `test-core` + subject-owned public actions + documented aggregate (**chosen**)

**Shape (proposal)**

1. Keep `make test-core` / `asc/test/core.sh` / `test/core` hook as the heartbeat.
2. Leave only the locked lean heartbeat set (required programs + focused smokes; intentional cheap extension heartbeat hooks only when justified) in the core batch directory or an explicitly slim sibling batch.
3. For each substantial owner, add a public action that sets `ASC_TEST_SCOPE` and runs that subject’s batch (anti-pattern-aligned: e.g. `asc/yml/test.sh` → `make yml-test`, batch `asc/yml/test/`).
4. Ship a **documented aggregate** (provisional `asc-test`) in the same migration wave that invokes each subject’s public test action **once**, propagates failure, and keeps per-subject archive scopes explicit. Prefer existing ASC mechanisms over new machinery. **No automatic `*/test/` scanning** in the first cut — explicit inventory.
5. **Keep the test-case registry**, regenerating it from all public test actions’ sibling batches so individual targets follow new scopes.

| Criterion | Assessment |
|---|---|
| Heartbeat speed | Strong — direct control of which suites remain; budget measurement-gated |
| Discoverability | Strong — suites live beside subjects; Make targets named by owner |
| ASC conventions / extensions | Strong — reuses public actions, hooks for true heartbeat contribs, builder `test_group` / subject templates |
| Individual + aggregate | Individual via registry per action; aggregate **in scope** for cutover |
| Registry | **Retain and evolve** (scope + batch identity per entry point) |
| Sidecars | New scopes → new archive paths; follow action scope; aggregate must not collapse scopes |
| Compatibility | Old `test-core-$stem` names need aliases or explicit migration guidance |
| Migration | YAML pilot end-to-end (incl. first aggregate subject invocation), then repeat by owner with a coverage ledger |
| Complexity | Medium — several new actions + one aggregate, little new machinery if mechanisms already exist |

### Option B — Explicit aggregate inventory of substantial suites (**not chosen**)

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
Chosen Option A still uses an explicit inventory for the aggregate — it calls
subject **actions**, not raw suite paths as the primary model.

### Option C — Convention discovery across active paths (**not chosen**)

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

**Locked rejection for first cut:** no automatic `*/test/` scanning for the
aggregate.

---

## 3. Recommendation

**Chosen: Option A (hybrid), with broader aggregate in migration scope.**

### Why

- Matches the idea’s directions with the **least new machinery**: existing public actions, `ASC_TEST_SCOPE`, hooks for heartbeat contribs, and the current registry generator already key off public actions’ sibling batches.
- Keeps `test-core` intentionally slim without abandoning a CI-useful full pass — the aggregate is part of cutover, not a later maybe.
- Preserves extension patterns already modeled by builder (`test/core` hook templates **and** `test_group` multi-suite actions), while removing the empty builder heartbeat contribution immediately.
- Avoids Option C’s omit/double-run/collision risks and avoids making Option B’s central inventory the primary discovery story (while still allowing an explicit aggregate that **calls** subject actions).

### Registry posture (decision)

**Do not delete the registry.** Retain `data/asc/cache/test-cases.sh` (and pivots generation) as the individual-target dispatch + scope/batch identity map. Evolve it only as needed so each new subject-owned test action contributes rows under that action’s scope. Replacement would require an equally explicit dispatch design; none is justified for this cut.

### Tradeoffs

- More public test actions to author and document than a single aggregate-only design.
- Aggregate design must keep per-subject scopes explicit or archives re-concentrate.
- `make test-core-$stem` compatibility needs careful aliases or explicit fail-with-guidance.
- Archive paths change when batch directories or scopes change; old frozen evidence stays under old identities (read-only); no auto-remap.
- Instances must regenerate pivots/registry after upgrade (`make reinit` / equivalent).

### Decisions — status after user lock

| # | Topic | Status |
|---|---|---|
| 1 | Heartbeat membership | **Locked** behavior definition (required programs + bootstrap/autoload/hook smokes); exact smoke code **open** (see open questions) |
| 2 | Public action naming | **Locked** — prefer `$subject-test`; `test-core` exception; provisional aggregate `asc-test`; verify discovery before commit |
| 3 | Cross-cutting homes | **Locked** — harness; DSL → core DSL; `db_dumps_alias` → instance initialization (keep suite name) |
| 4 | Compatibility window | **Locked** — temporary aliases where practical; else fail with migration guidance; no misleading scopes / double-run |
| 5 | Evidence continuity | **Locked** — old trees intact read-only; new evidence under new identities; tool only if real need |
| 6 | Extension / builder policy | **Locked** — cheap essential only on `test/core`; **builder out of heartbeat now**; substantial → own entry points |
| 7 | mysql/pgsql mismatch | **Locked** — repair as part of owner assignment; never unexamined into heartbeat |
| 8 | Broader aggregate | **Locked** — `asc-test` provisional; call subject public test actions; explicit inventory; once-each; failure propagates; scopes explicit; **no** auto `*/test/` scan |
| 9 | Heartbeat time budget | **Locked aim** — &lt;30s warm reference; 60s = reduce signal; cold separate; prior 30–60s band was untimed hypothesis |
| 10 | Pilot | **Locked** — YAML / `yml-test`; verify discovery; keep consumer cases; first aggregate subject invocation; then ledger-driven repeats |

**Still open (narrow):** see [Open questions](#open-questions-narrow). Measurement adjusts
details; it does not reopen settled direction.

---

## 4. Proposed ownership and entry points (proposal)

Illustrative destinations. Exact action names and paths wait on **discovery
verification** (`$subject-test` preference). Ownership below is **locked** where
marked; path strings remain proposals until discovery confirms.

| Owner | Example public action | Example batch dir | Suites / notes |
|---|---|---|---|
| Heartbeat | `asc/test/core.sh` (`test-core`, established exception) | `asc/test/core/` (slim) | `required_programs` + focused bootstrap / autoload / hook **smokes** (behavior-defined); builder **removed** |
| core (substantial) | `asc/core/test.sh` → `core-test` (verify discovery) | `asc/core/test/` | Full bootstrap/autoload/hook suites; `extensions`, `primitives`, `file_system`, `global`, `utilities`, `install`, etc. as assigned |
| core DSL | under core subject test action / batch (verify layout during wave) | with core DSL owner’s `test/` | `dsl.test.sh` + `dsl_probe.fixture.sh` — **locked** to `asc/core/dsl.manual-inc.sh` |
| test (harness) | verify discovery before naming (e.g. harness-oriented `$subject-test`) | harness batch under `test` subject | `test_results` (**locked** with harness) |
| yml | `asc/yml/test.sh` → `yml-test` | `asc/yml/test/` | **Pilot:** move `yml.test.sh`; keep consumer integration; verify discovery before locking path |
| instance initialization | `$subject-test` after discovery (likely `instance-test`) | instance-owned `test/` | `db_dumps_alias.test.sh` — **locked** owner; keep DB-oriented suite name |
| git | `asc/git/test.sh` → `git-test` | `asc/git/test/` | `git_readme_toc` |
| doc | `asc/doc/test.sh` → `doc-test` | `asc/doc/test/` | `md_toc`, `next_steps` |
| host | `asc/host/test.sh` → `host-test` | `asc/host/test/` | `host_shell_aliases` |
| log / thread | `$subject-test` after ownership check | matching `test/` | `wrap`, `logged_wrappers` |
| cron ext | ext `$subject-test` or existing pattern | ext `test/` batch | `cron` |
| db / remote_db | ext test actions | ext batches | `remote_db`, `db_thin_opt_inc` after measure/owner |
| builder | **no heartbeat hook for now**; subject-owned entry when coverage exists | builder `test/` when ready | `template.test.sh` empty today — not essential |
| mysql / pgsql | subject/ext entry after mismatch repair | repaired batch path | Do not heartbeat-wire unexamined |
| compose / remote / drupalwt | own entry points when enabled | their batches | Substantial vs cheap smoke per same rule |
| Broader aggregate | provisional `asc-test` (verify discovery + collisions) | N/A (orchestrates other **actions**) | Explicit inventory of subject public test actions (incl. heartbeat); each action owns scope/archive; once-each; fail if required entry cannot run; **no** auto `*/test/` scan |

**Layout rule (verified constraint):** place `*.test.sh` under `$subject/test/` so they are **not** discovered as actions; expose execution only through the public action script (single `.sh`).

**Fixture:** relocate `dsl_probe.fixture.sh` with `dsl.test.sh` and update the hard path in `dsl.test.sh` in the same move task (**after** the YAML pilot; not part of the first experiment).

**Naming gate:** before committing any new action name/location, verify it against
actual active-path and pivot discovery so the target is `$subject-test` (or
justified exception), not an accidental double-extension or colliding stem.

---

## 5. Migration and compatibility strategy (proposal)

1. **Coverage ledger** — every suite maps to heartbeat or a named entry point (including disabled-ext contributors as deferred-but-owned) before any delete from `asc/test/core/`. Update the ledger as waves land; track **moved vs remaining**.
2. **Measure in parallel with direction** — time current full `make test-core` (baseline) and the proposed lean heartbeat smoke group (archives enabled, normal configuration) on agreed hardware; record machine, archive setting, enabled extensions. Measure cold startup separately. Adjust smoke **details** toward the &lt;30s warm aim; treat ≥60s as a reduce signal. Measurement does **not** reopen locked owners, pilot choice, builder removal, or aggregate shape.
3. **Pilot = YAML end-to-end** — verify `yml-test` action + sibling directory discovery first; then move `yml.test.sh` (keep consumer integration cases); exercise action, individual target, failure propagation, and its own archive scope; wire as the aggregate’s **first subject invocation**. Do **not** relocate the DSL fixture in this experiment. Do **not** stage via empty actions or temporary suite duplication as the primary path.
4. **Repeat by owner** — apply the proven pattern owner-by-owner (core DSL, instance init / `db_dumps_alias`, harness, git, doc, …); keep the coverage ledger current; regenerate pivots/registry as waves land. Confirm DSL and instance destinations have valid public action discovery during their waves.
5. **Individual target compatibility** — prefer temporary aliases with deprecation message + replacement target where practical. Check collisions. Aliases must not double-execute suites or write results under a misleading scope. If reliable aliases need disproportionate machinery, fail with explicit migration guidance instead.
6. **Archive identity** — leave old `data/test/{result,frozen}/…` trees intact and read-only under old identities. New runs write under new scopes/batches only. No automatic copy/remap of old PASS. Add an explicit migration tool only if a real operational need appears.
7. **Broader aggregate before cutover complete** — provisional `asc-test`: explicit reviewable inventory of subject public test actions (including heartbeat) + clear rule for enabled extension contributions; once-each; failure propagates; scopes/archives per called action. Cutover is not complete without it. No automatic scanning.
8. **Templates / anti-patterns / docs** — update builder `core.hook.tpl.sh` / guidance only as needed so new extensions are not steered to dump substantial suites into heartbeat; remove builder’s empty heartbeat contribution as part of heartbeat slim; keep README changes as dated proposals unless a rewrite is authorized.
9. **mysql/pgsql** — inventory coverage, repair hook/path mismatch, assign owner entry points; never treat an old `test/core` comment as heartbeat authorization.
10. **Instance upgrades** — document that existing instances regenerate Make pivots/registry; no automatic evidence migration.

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
| Measurement pass | Adjusts smoke detail and budget acceptance — does not reopen locked direction |
| YAML pilot | Gates bulk migration pattern + first aggregate subject invocation |
| Discovery verification | Gates exact action path/name for each new `$subject-test` (incl. `yml-test`, `asc-test`, DSL/instance destinations) |

---

## 7. Staged work (proposal)

No stage modifies implementation until a human authorizes execution; this
document remains design-only.

| Stage | Work | Exit criteria |
|---|---|---|
| **0 — Direction locked** | Record user decisions (this revision) | Locked table includes pilot=YAML, DSL/instance owners, smoke behavior, builder out, `asc-test` aggregate shape; only narrow opens remain |
| **1 — Measure (adjust details)** | Baseline full `test-core`; time proposed lean smoke group with archives enabled; cold startup separate; note machine, archive setting, enabled extensions | Numbers recorded; smoke **details** trimmed toward &lt;30s warm aim; ≥60s triggers reduce — direction unchanged |
| **2 — Pilot YAML E2E** | Verify `yml-test` + sibling discovery; add action + batch; move `yml.test.sh` (keep consumer cases); individual target; failure propagation; archive scope; first aggregate subject invocation; alias or fail-with-guidance; short docs | Generation/sibling layout assumption proven; ledger marks YAML moved; aggregate path proven for one subject |
| **3 — Slim heartbeat** | Leave only locked lean set in `test/core`; remove builder contribution now; land focused smokes (respecting bootstrap assertion caution and isolated hook check) | Heartbeat matches behavior definition; builder absent; duration aim held or smoke detail reduced |
| **4 — Repeat by owner** | Apply proven pattern per owner (core DSL + fixture, instance/`db_dumps_alias`, harness, git, doc, …); coverage ledger; regenerate pivots/registry; discovery check per destination | Every suite mapped and runnable via heartbeat or named entry; no silent loss |
| **5 — Broader aggregate** | Provisional `asc-test`: explicit inventory of subject public test actions + enabled-ext contribution rule; once-each; failure propagates; scopes per action; no auto scan | CI-useful full pass without generic-scope collapse; no double-run of the same suite in one intentional full pass |
| **6 — Compatibility / evidence** | Aliases or migration guidance; old trees untouched read-only; new evidence only under new identities | No misleading scopes; no silent frozen reuse |
| **7 — Templates & contrib** | Align builder templates; repair mysql/pgsql mismatch into owned entries; disabled contribs have deferred-owned entry plans | New contribs do not re-concentrate substantial tests into heartbeat |

Cutover is incomplete until Stages **2–5** succeed for the migrated set (YAML
pilot proven, ledger complete for in-wave owners, aggregate shipped). Stages 1
and 3 may overlap with 2 when authorized — measurement adjusts smoke detail;
builder removal need not wait for timing.

---

## 8. Verification (meaningful checks)

Mark results **unchecked** until an execution wave runs them.

| Check | Intent |
|---|---|
| Coverage ledger | Every pre-move suite appears in heartbeat or a named subject/extension entry (including ignored-ext contributors as “deferred but owned”); tracks moved vs remaining |
| Heartbeat duration | Measured warm `make test-core` aims &lt;30s on reference host; ≥60s → reduce membership/smoke detail; cold measured separately; archives-on under normal config for proposed smoke group |
| Heartbeat content | Behavior-defined essentials only; full behavioral suites with owners; builder not contributing |
| Heartbeat failures | Nonzero failure still fails the action; exit codes forwarded |
| Smoke cautions | Bootstrap smoke does not reuse the broken file-existence-as-populated assertion unchanged; hook smoke is isolated/minimal (no full-suite fixture + cache-clear path) |
| YAML pilot proof | Discovery → action → individual target → failure propagation → archive scope → first aggregate subject invocation; consumer cases preserved |
| Subject entry smoke | Each new public action runs its batch green (or known failures documented) |
| Individual targets | Representative `make $action-$stem` for moved suites; registry present and scoped |
| Alias / guidance | Temporary aliases deprecate cleanly **or** fail with explicit replacement; no double-run; no misleading scope writes |
| Target collisions | Duplicate stems across actions do not silently overwrite without policy |
| Extension contributions | Enabled cheap heartbeat hooks run once only when justified; builder absent from heartbeat until a real cheap check exists; substantial ext tests have own entry points; disabled contribs deferred-but-owned |
| mysql/pgsql | Mismatch repaired as part of owner assignment; not heartbeat-wired unexamined |
| Result archives | New runs land under `data/test/result/$sut/$scope/$batch/`; scope matches owning public action — not a collapsed generic aggregate scope |
| Frozen / partial rerun | Old identities untouched read-only; rerun under **new** identity replaces suite evidence there only |
| Aggregate | Explicit inventory; calls subject public test actions; once-each; propagates failure; fails if required entry cannot run; CI-useful; no auto `*/test/` scan; no accidental one-scope dump |
| Fixtures | DSL probe (and any hard-coded `asc/test/core/…` references) work after relocation with core DSL owner (post-pilot) |
| Instance regen | Fresh reinit writes pivots + `test-cases.sh`; missing registry drift closed |
| Naming gate | Each new `$subject-test` (incl. `yml-test`, `asc-test`, DSL/instance destinations) verified against active-path / pivot discovery before lock-in |

---

## 9. Heartbeat time budget (measurement-gated aim)

| Item | Value |
|---|---|
| **Aim** | **Under 30 seconds** wall time for warm `make test-core` on a reference mother checkout |
| **Reduce signal** | **60 seconds** means shrink the heartbeat — not an automatic acceptable target |
| **Record with every timing** | Machine, archive setting (on/off / default), enabled extensions |
| **Proposed smoke group** | Measure as a group with **archives enabled under normal configuration** |
| **Cold startup** | Measure separately; do not let cold cost hide suite cost |
| **Prior draft band** | An earlier 30–60s proposal was a **hypothesis with no timings** — discarded as a claimed target |
| **Not claimed** | No timed baseline was collected in the investigations or this planning pass; **do not invent numbers** |
| **Adjust rule** | If measured lean set exceeds the aim, trim smoke **detail** before raising the budget; never restore whole heavy suites or the empty builder contribution to meet a narrative of “coverage in heartbeat” |

---

## 10. Spot-check contradictions / deltas vs investigations

| Topic | Notes |
|---|---|
| Pivots path | Individual targets live in `data/asc/pivots.mk` (not under `cache/`); investigation wording “pivots.mk” is fine, path detail clarified here |
| Individual count | **25** `test-core-*` stems + aggregate `test-core`; **`tree_write` absent** — confirmed; **`yml` present** — confirmed |
| `test-cases.sh` | Absent under `data/asc/cache/` — confirmed drift |
| mysql batch path | Hook comments say `test/core` but call `asc/extensions/mysql/test/asc` while files live under `scripts/asc/contrib/asc/mysql/` — mismatch is **worse than name-only** (path prefix wrong for this tree) |
| agent | Empty `test/core` directory only; not an active contributor |
| builder `template.test.sh` | TODO / empty assertion body (**source inspection**; not executed) — removed from heartbeat by locked policy |
| bootstrap ~L22 | Essential-globals case uses `[ -e $VAR ]` on variable values (**source inspection**) — caution for smoke design |
| Otherwise | Discovery, archive identity, registry role, extension enablement, and double-extension filter findings **hold** |

---

## Open questions (narrow)

Settled directions are **not** listed here. Remaining gates:

1. **Discovery verification** — confirm proposed action names/paths before lock-in: `yml-test` (`asc/yml/test.sh` + sibling batch), provisional `asc-test`, core DSL destination layout, instance-initialization action for `db_dumps_alias`, and each later `$subject-test`.
2. **Measurement adjustments** — baseline and proposed smoke-group timings (archives on, normal config); trim smoke detail if &gt;30s warm / ≥60s reduce signal; cold separate. Does not reopen owners, pilot, builder removal, or aggregate shape.
3. **Exact smoke implementation details** — concrete bootstrap / autoload / hook smoke cases that match the locked behavior definition while respecting the bootstrap assertion caution and the isolated-hook requirement.
4. **Aggregate inventory details** — first cut’s explicit reviewable list of subject public test actions and the precise rule for which enabled extension contributions are required vs optional, once discovery confirms names.
5. **`tree_write` owner** — still assign during its wave (likely `instance`); do not discard; not a direction reopen for DSL/`db_dumps_alias`.

---

## 11. Mother-guard / docs notes

- Content is mother-generic; no client instance identifiers included.
- Checks performed: mother AGENTS → author-docs + mother-guard skills; documentation homes; idea + related plans/specs/anti-pattern; filesystem spot-checks listed above; source inspection of `bootstrap.test.sh` (~L22), `db_dumps_alias.test.sh` owner signals, `dsl.manual-inc.sh`, and builder `template.test.sh`.
- Limits: no suite timing; no `make test-core` execution this pass; registry generator behavior inferred from source + investigations; recommendations from source inspection are labeled as such.
- This revision updates the plan only; no implementation, commits, or README rewrite.

---

## What “done” means for this planning pass

- [x] Suites classified with uncertain markers (reframed; owners locked where directed)
- [x] ≥2 options compared (A hybrid, B aggregate-list, C convention-discovery)
- [x] Option A chosen with aggregate-in-scope amendment; registry posture retained
- [x] User locked decisions recorded (pilot=YAML; DSL/instance owners; smoke behavior; builder out; `asc-test` shape)
- [x] Open questions narrowed to discovery, measurement, smoke coding, aggregate inventory details, `tree_write` owner
- [x] Migration staged as YAML pilot → by-owner ledger → aggregate before cutover
- [x] Dated plan at `docs/plans/2026/12/03-tests-near-owned-subjects.md`
- [ ] Implementation (explicitly **not** started; **not** authorized by this draft)
