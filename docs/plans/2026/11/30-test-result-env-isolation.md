# Test-result instance + scope path contract

Status: in-progress (hierarchy cutover + in-scope acceptance landed; remote-host SUT + browser helper deferred)

**Date:** 2026-11-30  
**Revised:** 2026-12-01 (README hierarchy; distributed spec; ignore/regen acceptance fixtures)

**Parent:** [Test refactor](../12/01-test-refactor.md). This is its isolation
and migration subplan; shared decisions and sequencing are coordinated there.

**Scope:** mother (`asc/test/`, `.gitignore`, README proposals, shared skills/docs)  
**Authorization:** implement with parent cutover.

Separate follow-up from [30-core-doc-dump-stub-regressions.md](./30-core-doc-dump-stub-regressions.md).

**Durable contract (installed):** [docs/specs/asc/test-archive.md](../../../specs/asc/test-archive.md) — copied with `docs/specs/asc/` on install/upgrade. This plan is **mother-only** (not installed). Skills, documentation spec, and `data/test/*/local/README.md` must link the **spec**, never this plan, so fresh instances do not get broken references.

**Privacy:** inspired by a private instance review of writer/reader layout drift. No client names, hostnames, or instance paths.

## Status vs evidence (2026-12-01)

| Layer | State |
| --- | --- |
| **(a) Implementation** | Hierarchical writer/reader under `data/test/{result\|frozen}/$sut/$scope/$batch/`; mother `.gitignore` tracks frozen, ignores result payloads; distributed guidance points at the spec. |
| **(b) Recorded tests** | Focused archive suite **28/28** (2026-12-01 re-verify, includes frozen regen + prior trust cases). Install suite **5/5** (fresh-install + post-merge `git check-ignore -q` fixtures added). |
| **(c) In-scope acceptance** | Fresh-install ignore policy **PASS**; upgrade post-merge intended frozen-trackable policy **PASS**; frozen regeneration after conflict + uncommitted leaf add/edit/delete **PASS**; latest trust-fix focused suite re-verified **PASS**. |
| **(d) Documented deferrals** | Remote-host / collection SUT scenario (Task 1 follow-up with remote collection). Browser helper `kind`-first summaries remain out of this cutover (follow-up or permanent exception). |

## Goal

Reconcile and ratify the hierarchy in the README and distributed test-archive
spec, then isolate archives: keep singular pivots `data/test/result|frozen/`,
add `local|$remote_id` and `$scope`, close unscoped frozen PASS leaks, migrate
ignore rules for **fresh install and upgrade**, and define a safe instance
qualifier.

## Observed context (post-cutover)

Summarized in the [test archive specification](../../../specs/asc/test-archive.md)
(status: ratified). **Observed now:** hierarchical batch writer under
`$sut/$scope/$batch` with `state/`, `attempts/`, and event-v1 leaves; frozen
lookup same shape; legacy flat/unscoped evidence not trusted for PASS. Browser
`kind`-first helper remains out of this cutover. Dumps still illustrate the
`local|$remote_id` pattern.

Do not describe the pre-cutover flat batch-slug writer as current behavior.

## Naming guideline

[Path naming](../../../specs/asc/documentation.md#path-naming-for-docs-and-data) supports keeping singular `data/test/result|frozen/` while making instance and batch segments explicit. It does not settle segment order or require Markdown leaves.

## Path contract (ratified / implemented)

The [README's 2026-12-01 proposal](../../../../README.md#test-results-hierarchy-in-data-sidecars-paths) and the [distributed spec](../../../specs/asc/test-archive.md) agree on:

```text
data/test/result/local|$remote_id/$scope/$test_batch/$test_suite/$test_case/$assertion
data/test/frozen/local|$remote_id/$scope/$test_batch/$test_suite/$test_case/$assertion
```

The scope is the entry point; batch, suite, and case directories follow it.
Assertion leaves are the source of truth; summaries derive from descendants.
On-disk layout uses `state/` + `attempts/$run_id/` rather than only nested
published suite dirs (see partial-reruns subplan).

### Instance qualifier (ratified)

The qualifier names the **system under test (SUT)** relative to the **archive
owner** (not the host that happens to run the harness).

| Rule | Detail |
| --- | --- |
| Default | `local` when the SUT is the local project instance |
| Remote SUT | Use that remote’s id when the archive owner records a remote target |
| Owner-relative | Archive stored on the remote while testing that instance uses `local` there; caller collection uses the caller’s id for that remote |
| Reserved | `local` is reserved; a remote configured as id `local` is **rejected** |
| Valid component | Remote ids: `^[a-zA-Z0-9_]+$` (inventory). Reject empty, `/`, `\`, `..` **before** any write |
| Isolation | Two distinct remote ids → two distinct roots for the same scope and batch |

**Fixtures:** focused suite covers distinct remote roots, reserved/`local`
rejection, and invalid IDs. **Deferred (out of this cutover):** “run on remote
host” / collection scenario (with remote collection).

### Ignore policy — fresh install vs upgrade (P1)

| Case | Behavior | Evidence |
| --- | --- | --- |
| Mother `.gitignore` | Result ignored; frozen under the new shape trackable | **Code present** (mother rules updated) |
| **Fresh install** | Instance receives mother `.gitignore` when none exists → verify with `git check-ignore -q` | **PASS** — `test_install_gitignore_fresh_install_intended_ignore_policy` |
| **Upgrade** | Existing `.gitignore` **preserved**; `.gitignore.asc-upstream-copy` written | **PASS** — preserve + upstream copy bytes (existing upgrade test) |
| Upgrade after merge | Frozen trackable, result still ignored | **PASS** — `test_upgrade_gitignore_post_merge_intended_ignore_policy` |

Do **not** treat a mother-worktree-only `git check-ignore` as proof for upgraded
instances; the fixtures run against installed/upgraded temp instances.

### Browser summaries — out of this slice

`f_test_results_write_browser_tree` stays on `data/test/result/${kind}/${p_env}.txt` until a follow-up. The README proposes scoped browser summaries in the same hierarchy; plan that alignment or document a permanent exception rather than claiming it is already implemented.

## Distributed guidance (P1)

| Distributed path | Must link |
| --- | --- |
| `docs/specs/asc/test-archive.md` | Contract (self) |
| `docs/specs/asc/documentation.md` | Spec, not this plan |
| `.agents/skills/asc-author-*.md` | Spec, not this plan |
| `data/test/result|frozen/local/README.md` | Spec, not this plan |
| `README.asc.md` proposals | Spec (README is copied as `README.asc.md`) |

**Installation check:** install suite asserts distributed test-archive guidance
and local result/frozen READMEs are installed without `docs/plans/` links for
those owned paths. Broader “any installed guidance under those trees” remains
tied to the sibling install plan.

## Out of scope

- Instance freeze/`finish:` implementation here.
- Attempt provenance unless ratified as a mother format (qualify as instance-owned until then).
- Browser helper cutover.
- Doc/dump/stub slices (sibling plan), except dumps as pattern precedent and shared installer checks.

## Open decisions

Closed in the parent plan and [test-archive.md](../../../specs/asc/test-archive.md):
owner-relative SUT, `ASC_TEST_SCOPE`, basename+hash batch id, `event-v1` leaves,
suite state/generation, reject concurrent writers, hierarchical frozen only,
instance resume stays in extend, reports deferred, upgrade merge via
`.gitignore.asc-upstream-copy`.

### Acceptance

| Case | Expected | Evidence |
| --- | --- | --- |
| Same scope and batch, `local` vs remote A vs remote B | Three distinct roots | Focused SUT isolation case (code+test) |
| Evidence hierarchy | Assertion leaves identify evidence; summaries derive | Focused reader leaf-derivation + trust suite **28/28** re-verified 2026-12-01 |
| Frozen working tree regen after Git conflict + uncommitted leaf edits | Regeneration includes working-tree truth | **PASS** — `test_archive_frozen_regenerate_summary_after_conflict_and_leaf_edits` |
| Valid case-v1 PASS only under wrong qualifier / unscoped frozen | Other qualifier / flat lookup is not PASS | Focused legacy/frozen case |
| Invalid / reserved qualifier | Fail closed; no write outside intended root | Focused validation case |
| After cutover | No new writes under flat `data/test/result/${slug}/` | Hierarchical roots asserted in focused suite |
| Concurrent second writer | Rejected | Focused lock case |
| Fresh install ignore | Active rules: result ignored, frozen trackable | **PASS** (`git check-ignore -q` fixture) |
| Upgrade before merge | Active old ignore may still ignore frozen; upstream copy has new rules | **PASS** (preserve + upstream copy + pre-merge ignore assert) |
| Upgrade after merge | Active rules match intended policy | **PASS** (post-merge `check-ignore` fixture) |
| Installed guidance | No broken `docs/plans/` links in owned distributed files | Install suite coverage for archive guidance paths |
| Remote-host / collection SUT | Distinct archive roots when harness can express remote collection | **Deferred** (not in this cutover) |
| Browser helper alignment | Scoped browser summaries or permanent exception | **Deferred** (out of this slice) |

## Architecture

- Spec holds durable contract; this plan holds cutover tasks and mother-only notes.
- One writer cutover for batch begin / flush_case / end / case_status.
- Instance resume stays in extend.

## File map

| Path | Role |
| --- | --- |
| `docs/specs/asc/test-archive.md` | Distributed contract |
| `asc/test/test.opt-inc.sh` / `test_results.opt-inc.sh` | Writer/lookup cutover |
| `asc/core/tests/test_results*.test.sh` | Isolation, qualifier, frozen, concurrency |
| `.gitignore` | Mother rules |
| Result/frozen local READMEs | Point at spec |
| Skills + documentation.md | Point at spec |
| `asc/core/tests/install.test.sh` | Distributed-link check; ignore upgrade preserve/copy |

## Implementation tasks

### Task 0: Ratify open decisions

- [x] Reconcile the README proposal with the distributed spec; lock identity encoding, leaf and summary formats, scope supply, qualifier wiring, legacy, frozen, attempt ownership, concurrency, reports, and gitignore merge steps.
- [x] Status left `ready` only after that ratification (historical); now `in-progress` for remaining acceptance.

### Task 1: Path helpers + qualifier fixtures

- [x] Helpers for qualifier, scope, batch, suite, case, and assertion paths using the ratified encoding. *(code exists)*
- [x] Fixtures: two remotes; reserved `local` remote id; invalid IDs; local and remote SUT path roots. *(focused suite)*
- [ ] Remote-host / collection SUT scenario if the harness can express it. *(deferred with remote collection; out of this cutover)*

### Task 2: Batch writer cutover

- [x] `batch_begin`, `flush_case`, `batch_end`, `case_status` together; no flat-root writes. *(code + focused hierarchy asserts)*
- [x] Marked case-v1 frozen leak fixture; concurrency per decision 7.
- [x] Derive/verify frozen regeneration after Git conflict resolution and uncommitted leaf additions, edits, and deletions. *(2026-12-01 fixture)*

### Task 3: Ignore rules — mother, fresh install, upgrade

- [x] Mother `.gitignore` cutover. *(code)*
- [x] Fresh-install `git check-ignore -q` on active rules. *(2026-12-01 fixture)*
- [x] Upgrade: preserved ignore still ignores frozen under **active** file; upstream copy differs; post-merge fixture passes intended policy. *(2026-12-01 fixture)*
- [x] Operator merge documented in spec ignore section + What was done.

### Task 4: Docs (mother) + keep distributed links valid

- [x] README / distributed guidance point at the spec for owned paths.
- [x] Install distributed-link check covers archive guidance paths (re-run after guidance edits).

### Task 5: Privacy gate

- [x] Search mother diff for client-identifying strings before publish. Exclude `asc/vendor/**`. *(2026-12-01 acceptance commit diff scanned; no client hits)*

## Safety notes

- Do not claim ignore-policy acceptance from mother rules or preserve/copy tests alone — use the install/upgrade fixtures.
- Do not claim attempt-accurate resume from path isolation alone.
- Closing unscoped frozen PASS (with real case-v1 evidence) remains mandatory for trust; focused coverage re-verified 2026-12-01 (**28/28**).
- Invalid qualifiers must not escape the intended directory tree.
- Remote-host collection and browser-helper alignment are **follow-ups**, not blockers for this hierarchy cutover acceptance.

## Open tasks

- [x] Fresh-install and post-merge upgrade ignore-policy fixtures (`git check-ignore -q`)
- [x] Frozen working-tree regeneration acceptance
- [ ] Browser helper follow-up (deferred; out of this cutover)
- [x] Re-verify latest trust-fix focused suite (**28/28**); optional full `make core-test` soak still optional
- [ ] Remote-host / collection SUT scenario (deferred with remote collection)

## What was done

- Split from the doc/dump/stub plan; path contract and naming guideline captured.
- **Review revision:** frozen/attempt/concurrency/cutover; marked case-v1 fixture.
- **Distributed guidance:** durable contract moved to `docs/specs/asc/test-archive.md`; installed skills/spec/READMEs retargeted off this plan.
- **Ignore upgrade:** fresh vs upgrade verification and operator merge called out.
- **Qualifier:** SUT-based rules, reserved `local`, valid path components, multi-remote fixtures required.
- **2026-12-01 cutover:** hierarchical writer landed; mother ignore cutover landed; this pass records evidence gaps without claiming full acceptance.
- **2026-12-01 docs pass:** status/evidence reconciled; checklists updated; undemonstrated ignore/regen cases left unchecked.
- **2026-12-01 acceptance fixtures:** fresh-install + post-merge ignore policy (`install.test.sh`); frozen regen after conflict/leaf edits (`test_results.test.sh`); trust suite re-run **28/28**; install suite **5/5**. In-scope mother acceptance closed; remote-host SUT + browser helper remain deferred.

## References

- [test-archive.md](../../../specs/asc/test-archive.md) (installed)
- [test.opt-inc.sh](../../../../asc/test/test.opt-inc.sh)
- [install.sh](../../../../asc/core/install.sh) (gitignore preserve ~L136)
- [30-core-doc-dump-stub-regressions.md](./30-core-doc-dump-stub-regressions.md)
- [documentation.md](../../../specs/asc/documentation.md)
- [asc-mother-guard](../../../../.agents/skills/asc-mother-guard/SKILL.md)
