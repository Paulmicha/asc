# Test refactor

Status: draft

**Date:** 2026-12-01

## Plan and scope

This draft coordinates the test-result work in one place. It combines the
event proposal below with three detailed subplans; their tasks, constraints and
acceptance cases remain part of this plan:

| Work | Detailed subplan | Contribution |
| --- | --- | --- |
| Archive isolation and migration | [Test-result instance and scope](../11/30-test-result-env-isolation.md) | Path contract, frozen fallback, migration, ignore rules and distributed guidance |
| Entry-point simplification | [Test simplification](01-test-simplification.md) | Shared scope and SUT context, batch identity and remote ownership |
| Partial reruns | [Test partial reruns](01-test-partial-reruns.md) | Suite replacement, durable invalidation, generation publication and recovery |

The [test archive specification](../../../specs/asc/test-archive.md) remains
the distributed contract; these plans are mother-only. Browser summaries and
instance-specific resume remain outside this cutover, with browser alignment
tracked as a follow-up. The current flat archive and case-level evidence are
observed behavior; the hierarchy and event capture described here are proposed.
This consolidation authorizes no implementation and does not make the plan ready.

## Decisions and coordination before implementation

Ratify the combined contract and reconcile the README proposal and distributed
specification before marking this plan ready. In particular:

- **Identity and remote ownership:** settle scope propagation, batch and leaf
  encoding, accepted remote IDs, and whether a remote-owned archive uses
  `local` relative to its owner or the caller's ID. The isolation subplan's
  remote rule and the simplification subplan's owner-relative recommendation
  are alternatives until reconciled; do not silently combine them.
- **Evidence and outcomes:** assertion leaves need lifecycle and completeness
  records as described below; reconcile that with the README's assertion-leaf
  wording. Decide how lifecycle nonzero returns affect existing suites and how
  incomplete evidence with an observed failure is reported.
- **Reruns and concurrency:** agree on the executed suite as the replacement
  boundary, generation/state protocol, lock and stale-lock recovery, reader
  behavior, and required crash durability. A live invalidation must prevent an
  older live or frozen PASS from resurfacing.
- **Cutover:** settle legacy result and frozen migration, same-qualifier frozen
  lookup, attempt ownership, summary regeneration from the working tree,
  browser follow-up, and fresh-install versus upgrade ignore handling.

The subplans contain recommendations, examples and historical task lists, not
independently approved decisions. Resolve any differences here and update the
affected subplans and distributed specification together before coding. In
particular, prefer the smallest justified shared context and paths; the isolation
subplan's provisional path-helper inventory is not a mandate for new helpers.

## Coordinated sequence and gates

1. Close the decisions above, check actual action discovery and remote callers,
   and reconcile the distributed contract with the README proposals.
2. Specify capture, lifecycle, evidence and publication protocols; determine
   compatibility and migration before replacing the current archive.
3. Implement the adapter, handlers, shared entry-point context, isolated
   reader/writer and rerun publication as one coordinated cutover. Include
   frozen lookup and install/upgrade ignore and guidance changes.
4. Exercise the full action and registered individual target, multiple batch
   contributors and SUTs, capture/lifecycle failures, interrupted and concurrent
   reruns, frozen fallback, migration, and fresh-install/upgrade fixtures. Meet
   the detailed acceptance cases in all three subplans as well as those below.

Until these gates pass, distinguish a draft or static review from implemented
and runtime-verified behavior. Keep fixture archives isolated from the enclosing
test run.

## Goal

Treating a test result as an **event with pluggable handlers**, using the same pattern as `throw()`: a small, stable entry point supplies context, calls pre/main/post hooks, and leaves the implementation of each handler to an extension.

For the default test implementation, shUnit2 remains responsible for executing tests and determining assertion outcomes. An ASC adapter translates those outcomes and lifecycle boundaries into result events. A default handler writes evidence; other handlers can be added through normal ASC hooks.

This is a proposal, not an implementation. The key distinction is that `throw()` supplies a useful **dispatch pattern**, but its `exit` behavior must not be copied: recording an assertion must not terminate the test process.

## Existing behavior and the design constraint

[`throw()`](/home/paul/Documents/asc/asc/core/utils/shell.manual-inc.sh:50) sets event context, calls `hook` for pre/main/post implementations, then exits. `hook` invokes matching implementations, including variants; `hook_ms` instead selects the most specific implementation. For result events, I would start with **`hook`**, as in `throw()`, because recording, display, and instance-specific observation may all need to run. A backend that needs exactly one selected implementation could use `hook_ms` at its own selection boundary, but that is a separate decision.

The current test path is different:

- [`f_test_file_exec()`](/home/paul/Documents/asc/asc/test/test.opt-inc.sh:660) captures a test file’s output and then parses it.
- The modified [shUnit2 runner](/home/paul/Documents/asc/asc/vendor/shunit2/shunit2:874) emits case begin/end markers and aggregate counts when requested.
- The [parser](/home/paul/Documents/asc/asc/test/test.opt-inc.sh:238) derives a case result from those markers. It cannot reconstruct individual assertion outcomes from the current evidence.

shUnit2 does have centralized outcome functions: `_shunit_assertPass`, `_shunit_assertFail`, and `_shunit_assertSkip`. Those are the natural capture points. They also count assertions in setup and teardown, so the adapter must record **which phase** produced each event.

## Proposed architecture

```text
shUnit2 execution
  ├─ case and phase boundaries
  └─ assertion PASS / FAIL / SKIP
          │
          ▼
shUnit2 adapter: translates native events
          │
          ▼
ASC result event dispatch, modeled on throw()
  pre hook → result hook(s) → post hook
          │
          ▼
default archive handler: writes evidence
          │
          ▼
reader validates completeness and derives case/suite/batch results
```

### 1. Define one result-event contract

Introduce an ASC result dispatch function, loaded only when result capture is enabled. Like `throw()`, it supplies scoped context to pre/main/post hooks. Unlike `throw()`, it returns to its caller.

A conceptual event contains:

| Field | Meaning |
|---|---|
| Event type | `case_begin`, `phase_begin`, `assertion`, `phase_end`, `case_end`, plus suite boundaries |
| Run identity | Run ID and producer process identity |
| Test identity | SUT qualifier, scope, batch, suite and case |
| Phase | `setup`, `test`, `teardown`, or suite setup/teardown |
| Outcome | `PASS`, `FAIL`, `SKIP`, or `UNKNOWN`, where applicable |
| Sequence | Monotonic sequence within the run or case |
| Diagnostic | Optional message and source location, where reliably available |
| Protocol version | Allows readers to reject unsupported or incomplete evidence |

Use distinctly named variables such as `ASC_TEST_EVENT_*`, rather than reusing `ARGS`, `LV` or `HANDLER`: hooks are sourced into the calling shell and may run nested ASC operations. Preserve and restore any mutable state that could be overwritten by nested dispatch.

The exact hook subject, action and variant names should be chosen after checking `hook-debug` against real implementations. Conceptually, it would follow:

```text
pre result hook → result hook → post result hook
```

The main reason for a hook is concrete: an instance may record results differently or add a listener without changing shUnit2 or the generic dispatcher. Avoid a separate hook for every event type if event context and variants already express the distinction.

**Handler failures must be observable.** A result handler must not accidentally change a shUnit2 assertion’s own return value or counters. Instead, the adapter records capture failure in a separate run-level flag; the runner then fails the archive operation and refuses to publish trusted PASS evidence. Define hook error propagation explicitly, because merely calling several sourced hooks does not by itself establish that contract.

### 2. Add a shUnit2 adapter at the actual source of outcomes

The default adapter needs to capture events in two places in the existing vendored integration:

1. Around suite, case and phase execution in `_shunit_execSuite` and the suite-level setup/teardown calls.
2. At `_shunit_assertPass`, `_shunit_assertFail`, and `_shunit_assertSkip`, after or alongside their native counter updates.

Each assertion produces exactly one assertion event, including `fail()` and shUnit2 argument-error paths that reach `_shunit_assertFail`. Test this rather than wrapping every public assertion: public functions call other shUnit2 functions, so wrapping them risks duplicate events.

The adapter must be **optional**. Existing test scripts can source shUnit2 directly, and some fixtures do so without ASC bootstrap. Therefore the vendored code cannot assume `hook` or the ASC dispatcher exists. When capture is disabled, preserve ordinary shUnit2 behavior and output. When enabled, explicitly load or provide the adapter before execution; if the required adapter is unavailable, capture must fail closed.

This does require a small, maintained change to the already-modified vendor file. An alternative is an upstream-supported callback interface, if one is established for this bundled version; current inspection has not established one. I would not pretend stdout parsing can provide trustworthy assertion leaves.

### 3. Capture lifecycle failures explicitly

An assertion failure in setup or teardown is already observable through shUnit2’s failure counter. A plain nonzero return or `exit`, however, is not equivalent to an assertion failure, and the current runner simply invokes `setUp`, the test function and `tearDown`. It does not establish a reliable lifecycle-return contract.

I recommend recording phase begin and completion events and defining the following behavior for the refactored default runner:

- A **completed phase with a nonzero return** produces a phase failure, even if it emitted no failed assertion.
- A setup failure prevents the test body from being treated as successfully executed; teardown policy must be explicit. I recommend attempting teardown after a normally returning failed setup, while documenting that an abrupt `exit` or signal may prevent it.
- An assertion failure in any phase makes the case `FAIL`.
- An abrupt exit, signal, missing phase completion, missing case end, malformed sequence or failed evidence write makes the case **`UNKNOWN`**, unless complete evidence independently establishes failure. It must never become `PASS`.
- `oneTimeSetUp` and `oneTimeTearDown` produce **suite-level lifecycle evidence**. A suite setup failure blocks trustworthy PASS for affected cases; a suite teardown failure makes the suite fail even if individual cases passed.

This is a behavior change from merely observing shUnit2’s current aggregate result. It needs compatibility testing: shell `errexit`, functions invoked in conditional contexts, test functions returning the status of their last command, and teardown after a failed setup can all affect existing suites. In particular, capture a phase’s exit status immediately and do not use an `if function` wrapper without evaluating its effect on `errexit` inside that function.

### 4. Store assertion leaves plus lifecycle evidence

For the hierarchy proposed in the [isolation subplan](../11/30-test-result-env-isolation.md), a case could contain:

```text
test_example/
  case.yml
  assertion-000001.yml
  assertion-000002.yml
  ...
```

An assertion leaf records its phase, sequence, outcome, optional diagnostic and protocol/run identity. Sequence numbers identify occurrences **within a run**, including repeated assertions in a loop; they should not be presented as stable identities across edits or reruns.

`case.yml` is necessary evidence, not merely a cached summary: it records the case’s begin/end and phase completion information, expected event count, and capture status. Suite-level lifecycle evidence needs a similar home outside the case. Otherwise a case with no leaves could mean either “completed with zero assertions” or “the process died before writing evidence.”

The source of truth is therefore **assertion leaves together with lifecycle/completeness records**, rather than assertion leaves alone. Summaries can be regenerated from those records.

For transport, I would prefer a dedicated event stream or file descriptor over mixing machine records with stdout. The current parser already has to distinguish nested producer PIDs; a separate channel plus run ID and framing makes accidental marker-like output less likely. The protocol still needs explicit handling for nested test processes, partial writes, malformed events and capture errors. Do not rely on process ID alone for identity or on an unescaped line format for arbitrary diagnostics.

### 5. Derive case outcomes conservatively

I recommend this precedence:

| Evidence | Case outcome |
|---|---|
| A recorded assertion or completed lifecycle phase failed | `FAIL`, with an additional incomplete flag if capture later broke |
| Otherwise, missing or invalid required evidence, interrupted run, or evidence write failure | `UNKNOWN` |
| Complete case; zero assertions | `UNKNOWN`, reason `zero_assertions` |
| Complete case; all assertions skipped | `SKIP` |
| Complete case; some passed and some skipped | `UNKNOWN`, reason `partial_skip` |
| Complete case; one or more passed, none failed or skipped | `PASS` |

This retains the current conservative treatment of mixed skips while closing the current zero-assertion gap: the [parser](/home/paul/Documents/asc/asc/test/test.opt-inc.sh:272) currently returns `PASS` when skipped is zero, including when assertion count is zero.

Keep **outcome** separate from **completeness**. For example, a failure observed before interruption is useful evidence, but an incomplete case must still be distinguishable from a fully recorded failure. Likewise, a suite-level failure must not be hidden by successful case leaves.

At higher levels, a suite or batch can be `PASS` only if its required lifecycle evidence is complete and all included cases are `PASS`. Define how `SKIP` and `UNKNOWN` propagate in the distributed contract rather than inferring success from the absence of failure.

### 6. Publish results safely on reruns

A partial rerun must invalidate the attempted suite’s previous trusted result **before execution can fail**, while preserving other suites. The current runner removes attempted suite entries from its in-memory merge state, and [regression tests](/home/paul/Documents/asc/asc/test/core/test_results.test.sh:236) protect against a stale PASS after a failed rerun. The new design needs that protection to survive interruption of the writer itself.

I recommend:

1. Acquire the agreed batch lock and persist an “attempt in progress” invalidation for the attempted suite.
2. Write new evidence under a run-specific staging location.
3. Validate event sequence, counts, lifecycle records and writes.
4. Atomically publish the completed suite evidence and regenerate summaries.
5. On interruption or publication failure, leave the attempted suite `UNKNOWN` or unavailable; preserve untouched suites.

A reader must respect the persistent invalidation marker even if an older summary or frozen result exists. Otherwise a crash before summary replacement can resurrect an old PASS. Specify lock recovery and concurrent readers as part of the implementation; an atomic rename alone does not settle the full transaction.

For frozen evidence, regeneration should read the actual working tree after conflict resolution, including uncommitted changes, as the plan requires. Missing or inconsistent lifecycle records make the result `UNKNOWN`. Frozen fallback must be constrained to the same SUT qualifier and scope, and an in-progress or failed live attempt must not silently fall back to an older frozen PASS.

## Implementation sequence and acceptance

1. **Specify the event and evidence contracts** in the distributed test archive spec: identities, framing, lifecycle, outcome/completeness rules, handler failure and nested-process behavior. Resolve SUT qualifier, scope, encoding and concurrency decisions already open in the plan.
2. **Implement the optional shUnit2 adapter and result dispatch**, keeping ordinary shUnit2 execution functional without ASC bootstrap or result capture.
3. **Implement the default writer and validating reader**, including durable invalidation and atomic publication. Keep backend-specific execution details in the adapter.
4. **Integrate both full-batch and individual-case entry points**, and retain the existing flat archive until the complete cutover is ready.
5. **Test through real entry points**, with fixtures for:
   - pass, fail, all skipped, mixed pass/skip and zero assertions;
   - assertions in setup and teardown; plain nonzero returns in each phase;
   - suite setup/teardown failures, abrupt exit and signals;
   - missing, duplicated, malformed or truncated events; nested test processes;
   - failed capture and write/publication errors;
   - full run followed by partial, failed and interrupted reruns, preserving unrelated suites without trusting stale PASS;
   - capture disabled and direct shUnit2 use without bootstrap;
   - multiple hook listeners, nested dispatch, and a handler failure;
   - qualifier isolation and frozen fallback using the actual entry points.

This follows the existing [pre/main/post hook template](/home/paul/Documents/asc/asc/extensions/builder/subject/abstract_hook_call_with_pre_post.tpl.sh) and the test templates, while respecting the project’s guidance against unnecessary hooks and trivial wrappers. The proposed hook has a concrete extension purpose; the adapter and writer each have substantial, distinct responsibilities.

The remaining design choice I would flag before implementation is whether ASC wants **nonzero lifecycle returns to become failures for all default shUnit2 runs**, or only when the new capture mode is active. Applying different semantics by archive setting would be surprising, so I recommend one consistent default-runner contract, with compatibility assessed against existing suites.
