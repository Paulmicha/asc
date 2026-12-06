# Test refactor

Status: in-progress (cutover landed; acceptance incomplete)

**Date:** 2026-12-01  
**Checkout grounding:** `b0c0c622` (clean)

## Plan and scope

This plan coordinates the test-result work in one place. It combines the
event design below with three detailed subplans; their tasks, constraints and
acceptance cases remain part of this plan:

| Work | Detailed subplan | Contribution |
| --- | --- | --- |
| Archive isolation and migration | [Test-result instance and scope](../11/30-test-result-env-isolation.md) | Path contract, frozen fallback, migration, ignore rules and distributed guidance |
| Entry-point simplification | [Test simplification](01-test-simplification.md) | Shared scope and SUT context, batch identity and remote ownership |
| Partial reruns | [Test partial reruns](01-test-partial-reruns.md) | Suite replacement, durable invalidation, generation publication and recovery |

The [test archive specification](../../../specs/asc/test-archive.md) remains
the distributed contract; these plans are mother-only. Browser summaries and
instance-specific resume remain outside this cutover, with browser alignment
tracked as a follow-up.

## Status vs evidence (2026-12-01)

Distinguish three layers; do not collapse them:

| Layer | State at `b0c0c622` |
| --- | --- |
| **(a) Implementation** | Coordinated cutover landed: event-v1 leaves + lifecycle, shUnit2 adapter/hooks, hierarchical `$sut/$scope/$batch` writer/reader, suite `state/` + generation publication, owner-relative SUT/`ASC_TEST_SCOPE`, same-qualifier frozen lookup, mother ignore cutover. |
| **(b) Recorded test results** | Prior agent sessions reported focused `asc/core/tests/test_results.test.sh` **13/13** after initial cutover, then **19/19** after the six-issue trust pass, then **23/23** after the four later trust fixes (agent-reported; includes new regressions for those fixes). `asc/core/tests/install.test.sh` **3/3** after initial cutover. |
| **(c) Acceptance / re-verification** | **Incomplete.** User has **not** re-verified the four latest trust fixes in this docs pass. Full `make core-test` soak not recorded. Several subplan acceptance cases lack demonstrated tests (see subplans). |

**Four latest trust fixes (code + new tests in tree; not re-verified here):** missing assertion leaves vs `assertion_count`; consecutive event sequence numbers; `ASC_TEST_RESULTS=0` skips scope discovery; explicit empty `ASC_TEST_SUT` rejected. Treat (b) agent counts as historical session claims, not this-pass acceptance.

## Ratified decisions (2026-12-01)

- **Identity and remote ownership:** `ASC_TEST_SCOPE` is required at archive
  init (action path). `ASC_TEST_SUT` defaults to `local` for local actions;
  remote-targeting actions set it explicitly. Qualifiers are **owner-relative**
  (simplification recommendation). Remote ids match inventory
  `^[a-zA-Z0-9_]+$`; reserved `local` rejected as a remote id. Batch id stays
  basename + hash. No new path-helper inventory.
- **Evidence and outcomes:** assertion leaves + lifecycle/`case.yml` are source
  of truth (`event-v1`). Outcome table and nonzero lifecycle-phase failures apply
  whenever ASC result capture runs. Incomplete evidence with an established
  failure reports `FAIL` with `complete: false`; otherwise `UNKNOWN`.
- **Reruns and concurrency:** suite replacement boundary; `state/` +
  `attempts/$run_id/`; persist `IN_PROGRESS` before run; concurrent second
  writer rejected via batch lock; live invalidation blocks frozen PASS.
- **Cutover:** hierarchical writer only; frozen lookup same `$sut/$scope/$batch`;
  legacy flat/unscoped not trusted; fresh-install ignore tracks frozen;
  upgrades preserve `.gitignore` and merge from `.gitignore.asc-upstream-copy`.
  Browser and instance resume deferred. Remote collection remains a separate
  unimplemented operation (generic remote-exec unchanged).

## Coordinated sequence and gates

1. Close the decisions above, check actual action discovery and remote callers,
   and reconcile the distributed contract with the README proposals. **Done**
   (spec ratified; decisions above).
2. Specify capture, lifecycle, evidence and publication protocols; determine
   compatibility and migration before replacing the current archive. **Done**
   in [test-archive.md](../../../specs/asc/test-archive.md).
3. Implement the adapter, handlers, shared entry-point context, isolated
   reader/writer and rerun publication as one coordinated cutover. Include
   frozen lookup and install/upgrade ignore and guidance changes. **Code landed**;
   install/upgrade *policy* fixtures still incomplete (isolation subplan).
4. Exercise the full action and registered individual target, multiple batch
   contributors and SUTs, capture/lifecycle failures, interrupted and concurrent
   reruns, frozen fallback, migration, and fresh-install/upgrade fixtures. Meet
   the detailed acceptance cases in all three subplans as well as those below.
   **Partially evidenced** via focused archive/install suites; **not** full
   acceptance. Keep fixture archives isolated from the enclosing test run.

## Goal

Treating a test result as an **event with pluggable handlers**, using the same pattern as `throw()`: a small, stable entry point supplies context, calls pre/main/post hooks, and leaves the implementation of each handler to an extension.

For the default test implementation, shUnit2 remains responsible for executing tests and determining assertion outcomes. An ASC adapter translates those outcomes and lifecycle boundaries into result events. A default handler writes evidence; other handlers can be added through normal ASC hooks.

**Cutover status:** that architecture is **implemented** in this tree (adapter +
`result` hooks + hierarchical archive handler). The dispatch pattern still
follows `throw()`’s pre/main/post shape **without** copying `exit`: recording an
assertion must not terminate the test process. Remaining work is verification
and the deferred items above, not a green-field design.

## Post-cutover behavior (observed)

[`throw()`](/home/paul/Documents/asc/asc/core/utils/shell.manual-inc.sh:50) still
sets event context, calls `hook` for pre/main/post implementations, then exits.
Result events use **`hook`** the same way, but return to the caller.

After cutover, the default capture path is:

- [`f_test_file_exec()`](/home/paul/Documents/asc/asc/test/test.opt-inc.sh) loads
  the optional [shUnit2 result adapter](/home/paul/Documents/asc/asc/test/shunit2_result_adapter.inc.sh)
  when archiving is active and consumes an event stream into the archive writer.
- Assertion outcomes are captured at `_shunit_assertPass` /
  `_shunit_assertFail` / `_shunit_assertSkip` (and lifecycle boundaries), not by
  reconstructing individual assertions from stdout alone.
- A **legacy stdout-marker parse path remains only as fallback** when the
  adapter produces no events; it is not the primary trust path for assertion
  leaves.

shUnit2’s centralized outcome functions remain the natural capture points and
still count assertions in setup and teardown, so the adapter records **which
phase** produced each event.

## Architecture (delivered shape)

```text
shUnit2 execution
  ├─ case and phase boundaries
  └─ assertion PASS / FAIL / SKIP
          │
          ▼
shUnit2 adapter: translates native events
          │
          ▼
ASC result event dispatch (pre → result hook(s) → post)
          │
          ▼
default archive handler: writes event-v1 evidence under
  data/test/result|$frozen/$sut/$scope/$batch/
          │
          ▼
reader validates completeness and derives case/suite/batch results
```

### 1. Result-event contract

ASC result dispatch is loaded when result capture is enabled. Like `throw()`, it
supplies scoped context to pre/main/post hooks. Unlike `throw()`, it returns.

Conceptual event fields (see distributed spec for the ratified encoding):

| Field | Meaning |
|---|---|
| Event type | `case_begin`, `phase_begin`, `assertion`, `phase_end`, `case_end`, plus suite boundaries |
| Run identity | Run ID and producer process identity |
| Test identity | SUT qualifier, scope, batch, suite and case |
| Phase | `setup`, `test`, `teardown`, or suite setup/teardown |
| Outcome | `PASS`, `FAIL`, `SKIP`, or `UNKNOWN`, where applicable |
| Sequence | Monotonic consecutive sequence within the run |
| Diagnostic | Optional message and source location, where reliably available |
| Protocol version | Allows readers to reject unsupported or incomplete evidence |

Use distinctly named variables such as `ASC_TEST_EVENT_*`. Handler failures must
remain observable without corrupting shUnit2 assertion return values; capture
failure refuses trusted PASS publication.

### 2. shUnit2 adapter

The optional adapter captures suite/case/phase boundaries and assertion
functions. When capture is disabled, ordinary shUnit2 behavior is preserved.
When enabled, a missing adapter fails closed.

### 3. Lifecycle failures

Recorded behavior under capture (see focused suite + spec):

- Completed phase with nonzero return → phase failure even without a failed assertion.
- Setup failure prevents treating the test body as successfully executed; teardown policy remains explicit.
- Assertion failure in any phase → case `FAIL`.
- Abrupt exit, missing completion, malformed/gapped sequence, or failed evidence write → `UNKNOWN` (or `FAIL` with `complete: false` when failure is established); never `PASS`.
- Suite setup/teardown produce suite-level evidence; suite teardown failure blocks trusted suite PASS/COMPLETE (focused coverage present).

### 4. Assertion leaves plus lifecycle evidence

Under `$sut/$scope/$batch`, cases live as:

```text
attempts/$run_id/$suite/$case/
  case.yml
  assertion-000001.yml
  ...
```

with suite `state/` naming the current generation. Assertion leaves plus
lifecycle/completeness records are the source of truth; summaries are caches.

### 5. Derive case outcomes conservatively

| Evidence | Case outcome |
|---|---|
| A recorded assertion or completed lifecycle phase failed | `FAIL`, with an additional incomplete flag if capture later broke |
| Otherwise, missing or invalid required evidence, interrupted run, or evidence write failure | `UNKNOWN` |
| Complete case; zero assertions | `UNKNOWN`, reason `zero_assertions` |
| Complete case; all assertions skipped | `SKIP` |
| Complete case; some passed and some skipped | `UNKNOWN`, reason `partial_skip` |
| Complete case; one or more passed, none failed or skipped | `PASS` |

Keep **outcome** separate from **completeness**. Suite/batch `PASS` requires
complete required lifecycle evidence and all included cases `PASS`.

### 6. Publish results safely on reruns

Implemented shape: batch lock; persist `IN_PROGRESS`; capture under
`attempts/$run_id/`; validate; switch suite state to the new generation.
Readers respect live invalidation over summaries and same-suite frozen PASS.

Focused tests cover failed/incomplete partial reruns, concurrent writers, some
write failures, truncated streams, and removed-case frozen blocking. **Not**
demonstrated as discrete cases: interrupt after invalidation before capture, and
interrupt after staging before the generation switch (see partial-reruns
subplan).

## Implementation sequence and acceptance

Historical sequence (for context):

1. Specify event/evidence contracts in the distributed spec. **Done.**
2. Optional shUnit2 adapter and result dispatch. **Done.**
3. Default writer/validating reader with durable invalidation. **Done.**
4. Full-batch and individual-case entry points; hierarchical cutover (no new flat writes). **Done** in code; registry records scope; scope also has caller-discovery compatibility fallback.
5. Test through real entry points — **acceptance matrix below.**

### Acceptance matrix (evidence discipline)

| Area | Evidence at `b0c0c622` | Status |
| --- | --- | --- |
| Pass/fail/skip/mixed/zero assertions; setup assertion failure; nonzero lifecycle | Focused `test_results.test.sh` cases | Prior focused runs claimed OK; **re-verify gap** for latest four fixes |
| Suite teardown failure; truncated stream; leaf count/metadata; sequence gap | Focused cases added in trust passes | Code + tests present; **user not re-verified this pass** |
| Nested runners; capture disabled; concurrent writer | Focused cases | Prior focused claims; not re-run here |
| Partial rerun preserves other suites; failed/incomplete attempted suite | Focused cases | Present; publication-boundary interrupts **unchecked** |
| Qualifier isolation; legacy flat / wrong-qualifier frozen not PASS | Focused cases | Present |
| Missing scope fails closed; empty SUT rejected; archives-off skips scope discovery | Focused cases | Present in tree; empty-SUT / archives-off among **unreverified** four |
| Registry scope + run-case fallback | Focused cases + generator records scopes | Present |
| Fresh-install / upgrade ignore policy via `git check-ignore` | Install suite preserves ignore + writes `.gitignore.asc-upstream-copy`; **no** intended-policy `check-ignore` / post-merge fixture | **Unchecked** |
| Remote collection / browser summaries / instance resume | Deferred by design | Out of cutover |
| Full `make core-test` soak | Not recorded for this cutover | **Unchecked** |

Do not mark this parent plan **completed** until subplan acceptance cases that
matter for trust are demonstrated and the unreverified trust fixes are
re-checked deliberately.
