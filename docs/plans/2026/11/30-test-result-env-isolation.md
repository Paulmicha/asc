# Test-result instance + scope path contract

Status: in-progress (hierarchy cutover landed; ignore-policy acceptance incomplete)

**Date:** 2026-11-30  
**Revised:** 2026-12-01 (README hierarchy; distributed spec; post-cutover status/evidence)

**Parent:** [Test refactor](../12/01-test-refactor.md). This is its isolation
and migration subplan; shared decisions and sequencing are coordinated there.

**Scope:** mother (`asc/test/`, `.gitignore`, README proposals, shared skills/docs)  
**Authorization:** implement with parent cutover.

Separate follow-up from [30-core-doc-dump-stub-regressions.md](./30-core-doc-dump-stub-regressions.md).

**Durable contract (installed):** [docs/specs/asc/test-archive.md](../../../specs/asc/test-archive.md) — copied with `docs/specs/asc/` on install/upgrade. This plan is **mother-only** (not installed). Skills, documentation spec, and `data/test/*/local/README.md` must link the **spec**, never this plan, so fresh instances do not get broken references.

**Privacy:** inspired by a private instance review of writer/reader layout drift. No client names, hostnames, or instance paths.

## Status vs evidence (2026-12-01)

| Layer | State at `b0c0c622` |
| --- | --- |
| **(a) Implementation** | Hierarchical writer/reader under `data/test/{result\|frozen}/$sut/$scope/$batch/`; mother `.gitignore` tracks frozen, ignores result payloads; distributed guidance points at the spec. |
| **(b) Recorded tests** | Focused archive suite covers qualifier isolation, missing scope, legacy flat / wrong-qualifier frozen not trusted, concurrency. Install suite: evidence preserved, distributed-link check for archive guidance, upgrade preserves instance `.gitignore` and writes `.gitignore.asc-upstream-copy`. Prior sessions: archive focused **13/13 → 19/19 → 23/23** (agent-reported); install **3/3**. |
| **(c) Acceptance still open** | Fresh-install **active** ignore policy via `git check-ignore -v`; upgrade **post-merge** intended frozen-trackable policy; frozen regeneration after Git conflict + uncommitted leaf edits; remote-host SUT scenario; browser helper. Four latest trust fixes **not** re-verified in this docs pass. |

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
rejection, and invalid IDs. **Unchecked:** “run on remote host” / collection
scenario (remote collection deferred).

### Ignore policy — fresh install vs upgrade (P1)

| Case | Behavior | Evidence |
| --- | --- | --- |
| Mother `.gitignore` | Result ignored; frozen under the new shape trackable | **Code present** (mother rules updated) |
| **Fresh install** | Instance receives mother `.gitignore` when none exists → verify with `git check-ignore -v` | **Unchecked** — no demonstrated `check-ignore` fixture |
| **Upgrade** | Existing `.gitignore` **preserved**; `.gitignore.asc-upstream-copy` written | **Partially demonstrated** — install upgrade test asserts preserve + upstream copy bytes; **not** intended-policy `check-ignore` |
| Upgrade after merge | Frozen trackable, result still ignored | **Unchecked** — no post-merge fixture |

Do **not** treat a mother-only `git check-ignore` as proof for upgraded instances.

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
| Evidence hierarchy | Assertion leaves identify evidence; summaries derive | Implemented; reader leaf-derivation tests present (**latest trust fixes unreverified**) |
| Frozen working tree regen after Git conflict + uncommitted leaf edits | Regeneration includes working-tree truth | **Unchecked** (code may exist; no demonstrated test found) |
| Valid case-v1 PASS only under wrong qualifier / unscoped frozen | Other qualifier / flat lookup is not PASS | Focused legacy/frozen case |
| Invalid / reserved qualifier | Fail closed; no write outside intended root | Focused validation case |
| After cutover | No new writes under flat `data/test/result/${slug}/` | Hierarchical roots asserted in focused suite |
| Concurrent second writer | Rejected | Focused lock case |
| Fresh install ignore | Active rules: result ignored, frozen trackable | **Unchecked** |
| Upgrade before merge | Active old ignore may still ignore frozen; upstream copy has new rules | Preserve + upstream copy **demonstrated**; policy `check-ignore` **unchecked** |
| Upgrade after merge | Active rules match intended policy | **Unchecked** |
| Installed guidance | No broken `docs/plans/` links in owned distributed files | Install suite coverage for archive guidance paths |

## Architecture

- Spec holds durable contract; this plan holds cutover tasks and mother-only notes.
- One writer cutover for batch begin / flush_case / end / case_status.
- Instance resume stays in extend.

## File map

| Path | Role |
| --- | --- |
| `docs/specs/asc/test-archive.md` | Distributed contract |
| `asc/test/test.opt-inc.sh` / `test_results.opt-inc.sh` | Writer/lookup cutover |
| `asc/test/core/test_results*.test.sh` | Isolation, qualifier, frozen, concurrency |
| `.gitignore` | Mother rules |
| Result/frozen local READMEs | Point at spec |
| Skills + documentation.md | Point at spec |
| `asc/test/core/install.test.sh` | Distributed-link check; ignore upgrade preserve/copy |

## Implementation tasks

### Task 0: Ratify open decisions

- [x] Reconcile the README proposal with the distributed spec; lock identity encoding, leaf and summary formats, scope supply, qualifier wiring, legacy, frozen, attempt ownership, concurrency, reports, and gitignore merge steps.
- [x] Status left `ready` only after that ratification (historical); now `in-progress` for remaining acceptance.

### Task 1: Path helpers + qualifier fixtures

- [x] Helpers for qualifier, scope, batch, suite, case, and assertion paths using the ratified encoding. *(code exists)*
- [x] Fixtures: two remotes; reserved `local` remote id; invalid IDs; local and remote SUT path roots. *(focused suite)*
- [ ] Remote-host / collection SUT scenario if the harness can express it. *(deferred with remote collection)*

### Task 2: Batch writer cutover

- [x] `batch_begin`, `flush_case`, `batch_end`, `case_status` together; no flat-root writes. *(code + focused hierarchy asserts)*
- [x] Marked case-v1 frozen leak fixture; concurrency per decision 7.
- [ ] Derive/verify frozen regeneration after Git conflict resolution and uncommitted leaf additions, edits, and deletions. *(not demonstrated)*

### Task 3: Ignore rules — mother, fresh install, upgrade

- [x] Mother `.gitignore` cutover. *(code)*
- [ ] Fresh-install `git check-ignore -v` on active rules. *(unchecked)*
- [ ] Upgrade: preserved ignore still ignores frozen under **active** file; upstream copy differs; post-merge fixture passes intended policy. *(preserve + upstream copy tested; policy/`check-ignore`/post-merge unchecked)*
- [ ] Document operator merge in What was done / spec ignore section if still incomplete.

### Task 4: Docs (mother) + keep distributed links valid

- [x] README / distributed guidance point at the spec for owned paths.
- [x] Install distributed-link check covers archive guidance paths (re-run after guidance edits).

### Task 5: Privacy gate

- [ ] Search mother diff for client-identifying strings before publish. Exclude `asc/vendor/**`. *(process gate; not claimed done here)*

## Safety notes

- Do not claim ignore-policy acceptance from mother rules or preserve/copy tests alone.
- Do not claim attempt-accurate resume from path isolation alone.
- Closing unscoped frozen PASS (with real case-v1 evidence) remains mandatory for trust; focused coverage exists, latest related trust fixes unreverified this pass.
- Invalid qualifiers must not escape the intended directory tree.

## Open tasks

- [ ] Fresh-install and post-merge upgrade ignore-policy fixtures (`git check-ignore`)
- [ ] Frozen working-tree regeneration acceptance
- [ ] Browser helper follow-up
- [ ] Re-verify latest trust-fix focused suite; optional full `make test-core` soak

## What was done

- Split from the doc/dump/stub plan; path contract and naming guideline captured.
- **Review revision:** frozen/attempt/concurrency/cutover; marked case-v1 fixture.
- **Distributed guidance:** durable contract moved to `docs/specs/asc/test-archive.md`; installed skills/spec/READMEs retargeted off this plan.
- **Ignore upgrade:** fresh vs upgrade verification and operator merge called out.
- **Qualifier:** SUT-based rules, reserved `local`, valid path components, multi-remote fixtures required.
- **2026-12-01 cutover:** hierarchical writer landed; mother ignore cutover landed; this pass records evidence gaps without claiming full acceptance.
- **2026-12-01 docs pass:** status/evidence reconciled; checklists updated; undemonstrated ignore/regen cases left unchecked.

## References

- [test-archive.md](../../../specs/asc/test-archive.md) (installed)
- [test.opt-inc.sh](../../../../asc/test/test.opt-inc.sh)
- [install.sh](../../../../asc/core/install.sh) (gitignore preserve ~L136)
- [30-core-doc-dump-stub-regressions.md](./30-core-doc-dump-stub-regressions.md)
- [documentation.md](../../../specs/asc/documentation.md)
- [asc-mother-guard](../../../../.agents/skills/asc-mother-guard/SKILL.md)
