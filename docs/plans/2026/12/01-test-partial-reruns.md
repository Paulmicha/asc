# Test partial reruns

Status: in-progress (suite state/generation landed; interrupt acceptance incomplete)

**Date:** 2026-12-01  
**Parent:** [Test refactor](01-test-refactor.md). This is its partial-rerun
subplan; shared decisions and sequencing are coordinated there.

## Status vs evidence (2026-12-01)

| Layer | State at `b0c0c622` |
| --- | --- |
| **(a) Implementation** | Suite replacement via `state/` (`IN_PROGRESS` / `COMPLETE` / `INCOMPLETE`) + `attempts/$run_id/` generations; batch lock; readers consult state before leaves/summaries/frozen. |
| **(b) Recorded tests** | Focused suite cases for successful partial merge, failed partial invalidation, incomplete rerun → `UNKNOWN`, concurrent second writer, some output write failures, truncated streams, removed-case frozen block. Prior focused counts **13/13 → 19/19 → 23/23** (agent-reported). |
| **(c) Acceptance** | **Do not mark complete.** Publication-boundary interrupts and full write-failure matrix lack demonstrated discrete tests (table below). Latest trust fixes unreverified this pass. |

Publication is **implemented**, not merely proposed. Treat the contract below as
the delivered design; acceptance still tracks demonstrated regressions.

## Goal

Treating a partial rerun as a **replacement of the attempted suite’s evidence**, with a persistent invalidation written before the suite starts. Other suites remain untouched.

That matches the current runner’s suite-level behavior: even an individual-case entry point currently executes a suite file, so the invalidation boundary should follow what is actually executed. A future runner that truly executes one case could use case-level replacement, but it must declare that narrower execution boundary explicitly.

### Contract (implemented shape)

| Situation | Attempted suite | Other suites |
|---|---|---|
| Before rerun starts | Persist `IN_PROGRESS`; old results cease to be trusted | Preserved |
| Rerun completes with valid evidence | Replace the suite’s previous evidence with the new complete set | Preserved |
| Rerun returns failure with complete evidence | Publish the new failures and any other complete case results | Preserved |
| Rerun stops or evidence is incomplete | Keep observed evidence for diagnosis; affected results are `UNKNOWN`, unless a failure is independently established | Preserved |
| Writer cannot invalidate or persist evidence | Abort or fail the run; never report a trusted PASS for the attempted suite | Preserved |
| Case existed in the old suite but is absent from a complete rerun | Remove it from the current suite result; do not merge its old leaves | Preserved |

The last rule is essential: a completed rerun replaces the suite’s **entire set of cases and assertion leaves**. It does not overlay new leaves on old ones.

### Publication protocol (implemented)

```text
batch/
  suites/                    # optional published mirror / cleanup target
  attempts/
    <run-id>/
      <suite>/               # new evidence being captured
  state/
    <suite>                  # status + generation pointer
```

1. **Lock the batch.** Concurrent second writer rejected (focused coverage).
2. **Persist the invalidation.** Atomically write suite state `IN_PROGRESS` for the new attempt before suite execution.
3. **Capture into a fresh staging generation** under `attempts/$run_id/`. Do not write new leaves into a previously trusted generation as an overlay merge.
4. **Validate capture.** Boundaries, lifecycle, assertion counts, consecutive sequence, successful writes.
5. **Publish by switching the state record** to the validated generation (`COMPLETE`) or mark `INCOMPLETE` on failure paths.
6. **Regenerate summaries from published generations and state.** Summaries are caches.

### Reader behavior after an interrupted attempt

The reader checks suite state **before** published leaves, summaries, or frozen:

- `IN_PROGRESS`: `UNKNOWN` while the writer is active / abandoned until recovery.
- `COMPLETE`: read the named generation and validate evidence.
- Missing/malformed/contradictory state or evidence: `UNKNOWN`.
- Incomplete evidence with established failure may be `FAIL` with `complete: false`; never `PASS`.
- Live invalidation / incomplete attempt blocks same-suite frozen PASS fallback.

### Required regression cases — evidence

Extend/retain coverage relative to `asc/core/tests/test_results.test.sh`:

| # | Case | Evidence at `b0c0c622` | Acceptance |
| --- | --- | --- | --- |
| 1 | Full run A+B; successful rerun of A replaces A only; B unchanged | `test_archive_partial_merge_and_distinct_batches` (and related) | Demonstrated in focused suite *(prior agent runs; not re-run this docs pass)* |
| 2 | Rerun of A fails before useful case evidence; A not PASS; B remains PASS | `test_archive_failed_partial_invalidates_attempted_suite` | Demonstrated (same caveat) |
| 3 | Rerun emits case begin and stops → `UNKNOWN`; no old/frozen PASS leak | Incomplete branch of failed-partial test + truncated-stream / frozen-block cases | Partially demonstrated; not a dedicated “begin then stop mid-capture” harness beyond related cases |
| 4 | Complete rerun drops an old case/assertion; absent from current result | `test_archive_completed_live_blocks_removed_case_frozen` | Demonstrated (code+test; trust-pass era) |
| 5 | Interrupt **after invalidation before capture** | No dedicated test found (no `IN_PROGRESS`-only reader assertion after crash injection) | **Unchecked** |
| 5b | Interrupt **after staging before generation switch** | No dedicated test found | **Unchecked** |
| 6 | Invalidation / capture / publication **write failures**; runner fails; reader rejects stale PASS | `test_archive_output_write_failures_propagate` covers **case capture** when `attempts` is not writable. Invalidation-state write failure and generation-switch write failure **not** separately demonstrated | **Partially checked** — do not treat whole matrix as done |
| 7 | Two writers same batch; second rejected; generations not mixed | `test_archive_concurrent_writer_rejected` | Demonstrated (same caveat) |
| 8 | Stale summary / old frozen PASS cannot override newer `IN_PROGRESS` or incomplete live attempt | Live-vs-frozen interactions covered for COMPLETE removed-case and incomplete streams; dedicated stale-summary override case **thin** | **Partially checked** |

Because items **5**, **5b**, and the full **6** matrix lack demonstrated coverage,
this subplan stays **in-progress** and is **not** marked completed.
