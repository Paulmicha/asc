# Test-result instance + scope path contract

Status: draft

**Date:** 2026-11-30  
**Revised:** 2026-12-01 (README hierarchy proposal; distributed spec reconciliation)

**Parent:** [Test refactor](../12/01-test-refactor.md). This is its isolation
and migration subplan; shared decisions and sequencing are coordinated there.

**Scope:** mother (`asc/test/`, `.gitignore`, README proposals, shared skills/docs)  
**Authorization:** draft only. Ratify open decisions before implementation. Execution needs a direct instruction or applicable gate.

Separate follow-up from [30-core-doc-dump-stub-regressions.md](./30-core-doc-dump-stub-regressions.md).

**Durable contract (installed):** [docs/specs/asc/test-archive.md](../../../specs/asc/test-archive.md) — copied with `docs/specs/asc/` on install/upgrade. This plan is **mother-only** (not installed). Skills, documentation spec, and `data/test/*/local/README.md` must link the **spec**, never this plan, so fresh instances do not get broken references.

**Privacy:** inspired by a private instance review of writer/reader layout drift. No client names, hostnames, or instance paths.

## Goal

Reconcile and ratify the proposed hierarchy in the README and distributed test-archive spec, then implement isolation: keep singular pivots `data/test/result|frozen/`, add `local|$remote_id` and `$scope`, close unscoped frozen PASS leaks, migrate ignore rules for **fresh install and upgrade**, and define a safe instance qualifier.

## Observed context (do not conflate)

Summarized in the [test archive specification](../../../specs/asc/test-archive.md). In short: flat batch-slug writer; `local/` placeholder; unscoped frozen fallback with case-v1 gate; browser `kind`-first helper out of this cutover; dumps show the `local|$remote_id` pattern.

## Naming guideline

[Path naming](../../../specs/asc/documentation.md#path-naming-for-docs-and-data) supports keeping singular `data/test/result|frozen/` while making instance and batch segments explicit. It does not settle segment order or require Markdown leaves.

## Proposed path contract

The [README's 2026-12-01 proposal](../../../../README.md#test-results-hierarchy-in-data-sidecars-paths) refines the older suite/slug sketch in the [distributed spec](../../../specs/asc/test-archive.md). Both are proposals; reconcile the spec before implementation. The proposed shape is:

```text
data/test/result/local|$remote_id/$scope/$test_batch/$test_suite/$test_case/$assertion
data/test/frozen/local|$remote_id/$scope/$test_batch/$test_suite/$test_case/$assertion
```

The scope is the entry point; batch, suite, and case directories follow it.
Assertion leaves are the proposed source of truth; summaries at case, suite,
batch, and entry-point levels are derived from their descendants. Summary and
leaf names and formats are illustrative, not settled. For frozen evidence,
resolve conflicting leaves using Git, then regenerate summaries from the
working tree, including uncommitted additions, edits, and deletions. The
current writer does not implement this hierarchy.

### Instance qualifier (must ratify before coding)

The qualifier names the **system under test (SUT)**, not the host that runs the harness.
The remote-owned archive rule below is an open proposal: the parent plan also
records the alternative of interpreting the qualifier relative to the archive
owner. Reconcile both before implementation.

| Rule | Detail |
| --- | --- |
| Default | `local` when the SUT is the local project instance |
| Remote SUT | Use that remote’s id, including when tests execute on a remote host against that SUT |
| Reserved | `local` is reserved; a remote configured as id `local` must be **rejected or remapped** (no silent collision) |
| Valid component | `^[a-zA-Z0-9][a-zA-Z0-9._-]*$` — reject empty, `/`, `\`, `..`, and other separators **before** any write |
| Isolation | Two distinct remote ids → two distinct roots for the same scope and batch |

**Fixtures required:** two distinct remotes; reserved/`local` remote id rejected; invalid IDs (`a/b`, `..`, empty); local SUT path; remote SUT path (including “run on remote host” scenario if the harness can express it).

### Ignore policy — fresh install vs upgrade (P1)

| Case | Behavior |
| --- | --- |
| Mother `.gitignore` | Result ignored; frozen under the new shape trackable (after cutover edits) |
| **Fresh install** | Instance receives mother `.gitignore` when none exists → verify active rules with `git check-ignore -v` |
| **Upgrade** | Existing `.gitignore` is **preserved**; only `.gitignore.asc-upstream-copy` is written ([install.sh](../../../../asc/core/install.sh) ~L136). Frozen can remain ignored until the instance merges upstream rules |

**Required verification:**

1. Fresh-install fixture: active ignore matches the intended result/frozen policy.
2. Upgrade fixture: instance keeps an old ignore that still ignores frozen; assert frozen stays ignored under the **active** file; assert upstream copy contains the new rules; document operator merge steps (what to copy from `.gitignore.asc-upstream-copy`).
3. Upgrade fixture after simulated merge: frozen trackable, result still ignored.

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

**Installation check:** after `core-install` into a disposable instance, fail if distributed guidance under those trees contains relative links to `docs/plans/` (or missing targets for required relative links). Owned with [30-core-doc-dump-stub-regressions.md](./30-core-doc-dump-stub-regressions.md) installer tasks / `install.test.sh`.

## Out of scope

- Instance freeze/`finish:` implementation here.
- Attempt provenance unless ratified as a mother format (qualify as instance-owned until then).
- Browser helper cutover.
- Doc/dump/stub slices (sibling plan), except dumps as pattern precedent and shared installer checks.

## Open decisions (must close before coding)

1. Reconcile the distributed spec and older README sketches with the newer hierarchy proposal; ratify batch, suite, case, and assertion identity and collision-safe encoding, and define evidence and summary formats.
2. How `$scope` is supplied (stable for the same batch).
3. Wire qualifier selection to the rules above (close the old “open selection” item).
4. Legacy migration for flat result / unscoped frozen.
5. Frozen fallback only under new-shape paths; marked case-v1 wrong-qualifier fixture.
6. Attempt / resume ownership.
7. Concurrency (lock vs run-id).
8. Reports tree deferral (default: defer).
9. Exact operator steps for merging `.gitignore` on upgrade.

### Acceptance

| Case | Expected |
| --- | --- |
| Same scope and batch, `local` vs remote A vs remote B | Three distinct roots |
| Evidence hierarchy | Assertion leaves identify evidence; case, suite, batch, and entry-point summaries derive from their descendants |
| Frozen working tree | After normal Git conflict resolution, regeneration includes uncommitted leaf additions, edits, and deletions |
| Valid case-v1 PASS only under wrong qualifier / unscoped frozen | Other qualifier lookup is not PASS |
| Invalid / reserved qualifier | Fail closed; no write outside intended root |
| After cutover | No new writes under flat `data/test/result/${slug}/` |
| Concurrent second writer | Rejected or isolated per decision 7 |
| Fresh install ignore | Active rules: result ignored, frozen trackable |
| Upgrade before merge | Active old ignore may still ignore frozen; upstream copy has new rules |
| Upgrade after merge | Active rules match intended policy |
| Installed guidance | No broken `docs/plans/` links in distributed files |

## Architecture

- Spec holds durable contract; this plan holds cutover tasks and mother-only notes.
- One writer cutover for batch begin / flush_case / end / case_status.
- Instance resume stays in extend.

## File map (provisional)

| Path | Role |
| --- | --- |
| `docs/specs/asc/test-archive.md` | Distributed contract |
| `asc/test/test.opt-inc.sh` | Writer/lookup cutover |
| `asc/test/core/test_results*.test.sh` | Isolation, qualifier, frozen, concurrency |
| `.gitignore` | Mother rules |
| Result/frozen local READMEs | Point at spec |
| Skills + documentation.md | Point at spec |
| `asc/test/core/install.test.sh` | Distributed-link check; ignore upgrade cases (with sibling plan) |

## Implementation tasks (after decisions)

### Task 0: Ratify open decisions

- [ ] Reconcile the README proposal with the distributed spec; lock identity encoding, leaf and summary formats, scope supply, qualifier wiring, legacy, frozen, attempt ownership, concurrency, reports, and gitignore merge steps.
- [ ] Status → `ready` only after that ratification.

### Task 1: Path helpers + qualifier fixtures

- [ ] Helpers for qualifier, scope, batch, suite, case, and assertion paths using the ratified encoding.
- [ ] Fixtures: two remotes; reserved `local` remote id; invalid IDs; local and remote SUT paths.

### Task 2: Batch writer cutover

- [ ] `batch_begin`, `flush_case`, `batch_end`, `case_status` together; no flat-root writes.
- [ ] Marked case-v1 frozen leak fixture; concurrency per decision 7.
- [ ] Derive summaries from assertion evidence at each level; verify frozen regeneration after Git conflict resolution and uncommitted leaf additions, edits, and deletions.

### Task 3: Ignore rules — mother, fresh install, upgrade

- [ ] Mother `.gitignore` cutover.
- [ ] Fresh-install `git check-ignore -v` on active rules.
- [ ] Upgrade: preserved ignore still ignores frozen; upstream copy differs; post-merge fixture passes intended policy.
- [ ] Document operator merge in What was done / spec ignore section.

### Task 4: Docs (mother) + keep distributed links valid

- [ ] README proposals already point at the spec; keep them updated.
- [ ] Re-run install distributed-link check after any guidance edit.

### Task 5: Privacy gate

- [ ] Search mother diff for client-identifying strings. Exclude `asc/vendor/**`.

## Safety notes

- Do not claim the batch writer already matches the README Markdown sketch.
- Do not claim attempt-accurate resume from path isolation alone.
- Closing unscoped frozen PASS (with real case-v1 evidence) is mandatory before ratification.
- Upgrade ignore preservation means mother-only ignore tests are insufficient.
- Invalid qualifiers must not escape the intended directory tree.

## Open tasks

- [ ] Ratify Task 0
- [ ] Implement Tasks 1–4
- [ ] Browser helper follow-up

## What was done

- Split from the doc/dump/stub plan; path contract and naming guideline captured.
- **Review revision:** frozen/attempt/concurrency/cutover; marked case-v1 fixture.
- **Distributed guidance:** durable contract moved to `docs/specs/asc/test-archive.md`; installed skills/spec/READMEs retargeted off this plan.
- **Ignore upgrade:** fresh vs upgrade verification and operator merge called out.
- **Qualifier:** SUT-based rules, reserved `local`, valid path components, multi-remote fixtures required.
- **2026-12-01:** captured the newer README hierarchy proposal and the need to reconcile the distributed spec before ratification.

## References

- [test-archive.md](../../../specs/asc/test-archive.md) (installed)
- [test.opt-inc.sh](../../../../asc/test/test.opt-inc.sh)
- [install.sh](../../../../asc/core/install.sh) (gitignore preserve ~L136)
- [30-core-doc-dump-stub-regressions.md](./30-core-doc-dump-stub-regressions.md)
- [documentation.md](../../../specs/asc/documentation.md)
- [asc-mother-guard](../../../../.agents/skills/asc-mother-guard/SKILL.md)
