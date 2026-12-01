# Test partial reruns

Status: ready (ratified with parent 2026-12-01)

**Date:** 2026-12-01  
**Parent:** [Test refactor](01-test-refactor.md). This is its partial-rerun
subplan; shared decisions and sequencing are coordinated there.

## Goal

Treating a partial rerun as a **replacement of the attempted suite’s evidence**, with a persistent invalidation written before the suite starts. Other suites remain untouched.

That matches the current runner’s suite-level behavior: even an individual-case entry point currently executes a suite file, so the invalidation boundary should follow what is actually executed. A future runner that truly executes one case could use case-level replacement, but it must declare that narrower execution boundary explicitly.

### Proposed contract

| Situation | Attempted suite | Other suites |
|---|---|---|
| Before rerun starts | Persist `IN_PROGRESS`; old results cease to be trusted | Preserved |
| Rerun completes with valid evidence | Replace the suite’s previous evidence with the new complete set | Preserved |
| Rerun returns failure with complete evidence | Publish the new failures and any other complete case results | Preserved |
| Rerun stops or evidence is incomplete | Keep observed evidence for diagnosis; affected results are `UNKNOWN`, unless a failure is independently established | Preserved |
| Writer cannot invalidate or persist evidence | Abort or fail the run; never report a trusted PASS for the attempted suite | Preserved |
| Case existed in the old suite but is absent from a complete rerun | Remove it from the current suite result; do not merge its old leaves | Preserved |

The last rule is essential: a completed rerun replaces the suite’s **entire set of cases and assertion leaves**. It does not overlay new leaves on old ones. If a test is removed, renamed, takes a different branch, or executes fewer assertions, obsolete evidence cannot survive.

### Publication protocol

Use a batch lock and a run-specific staging directory. Conceptually:

```text
batch/
  suites/
    alpha/                   # currently published evidence
    beta/
  attempts/
    <run-id>/
      alpha/                 # new evidence being captured
  state/
    alpha                   # active attempt / publication state
```

1. **Lock the batch.** Reject or serialize a concurrent writer according to the final concurrency contract.
2. **Persist the invalidation.** Atomically write a state record identifying the suite and new attempt as `IN_PROGRESS`. Only start the suite once this succeeds.
3. **Capture the entire suite into a fresh staging directory.** Never write new leaves into the previously published suite directory.
4. **Validate capture.** Check suite and case boundaries, lifecycle records, assertion counts, event sequence and successful writes.
5. **Publish the new suite generation.** After a complete run, atomically switch a small state record to identify the validated generation. The old generation may then be cleaned up separately.
6. **Regenerate summaries from the published generations and state records.** A summary is a cache: the reader must not trust an old summary when the state says a newer attempt is in progress or incomplete.

A generation pointer avoids relying on replacing a non-empty directory atomically. The state update must be an atomic same-filesystem replacement, and the lock and state transition rules need to cover crashes at every step. If crash durability across power loss is required, the implementation also needs an explicit durability strategy; atomic rename alone only addresses visibility.

### Reader behavior after an interrupted attempt

The reader checks the suite’s state **before** consulting published leaves or summaries:

- `IN_PROGRESS`: return `UNKNOWN` while the writer is active.
- An abandoned `IN_PROGRESS` attempt: return `UNKNOWN` with an interruption reason until recovery records it as incomplete or a later rerun succeeds.
- `COMPLETE`: read the generation named by the state and validate its evidence.
- Missing, malformed or contradictory state/evidence: return `UNKNOWN`.

An observed failure in incomplete evidence may be reported as `FAIL` **with `complete: false`**, as proposed earlier. The simpler initial contract is to return `UNKNOWN` for the attempted suite after interruption and expose observed failures as diagnostics. Either is safe provided incomplete evidence never produces `PASS`.

The previous generation may remain on disk for inspection or later cleanup, but it is **superseded**, not current evidence. A live invalidation or incomplete attempt must also prevent fallback to an older frozen PASS for the same suite.

### Required regression cases

Extend the existing [partial-rerun tests](/home/paul/Documents/asc/asc/test/core/test_results.test.sh:236) to cover:

1. A full run publishes suites A and B. A successful rerun of A changes its assertions: A contains only new leaves; B remains unchanged.
2. A rerun of A fails before producing any case evidence: A is not PASS; B remains PASS.
3. A rerun of A emits a case begin and stops: that case is `UNKNOWN`; old A results and frozen PASS cannot leak through.
4. A rerun completes but no longer contains an old case or assertion: neither appears in the current result.
5. Interrupt at each publication boundary, including **after invalidation but before capture**, and **after staging but before the generation switch**. No state may expose the old A result as current.
6. Simulate invalidation, capture and publication write failures; the runner reports failure and the reader does not trust stale PASS.
7. Run two writers against the same batch: the second is rejected or serialized as specified, and cannot mix generations.
8. Verify that a stale summary and an old frozen PASS cannot override a newer `IN_PROGRESS` or incomplete live attempt.

This proposes preservation and invalidation for the leaf-based design; the
parent plan tracks their ratification alongside qualifier, scope and migration.
