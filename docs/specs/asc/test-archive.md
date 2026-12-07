# Test archive paths

Status: ratified (2026-12-01 cutover)

Living contract for ASC test batch archives under `data/test/`. Copied to
project instances with `docs/specs/asc/` on install/upgrade. Implementation
checklists stay in the mother repository’s dated plans tree (not installed).

## Path naming

Follow [path naming for docs/ and data/](documentation.md#path-naming-for-docs-and-data):
keep the singular pivots `data/test/result/` and `data/test/frozen/`. Deeper
segments name roles (SUT qualifier, `$scope`, batch, suite, case).

## Batch-archive layout

Live results (**gitignored**):

```text
data/test/result/$sut/$scope/$batch/
  batch.yml
  summary.yml
  output.txt
  lock
  state/$suite
  attempts/$run_id/$suite/$case/case.yml
  attempts/$run_id/$suite/$case/assertion-NNNNNN.yml
```

Frozen (**trackable** after ignore-rule cutover):

```text
data/test/frozen/$sut/$scope/$batch/
  …same hierarchy…
```

| Token | Meaning |
|---|---|
| `$sut` | System under test relative to the **archive owner**: `local`, or a remote id configured on that owner. |
| `$scope` | Entry-point action path: `$subject/$action` or `$subject/$object/$action` (for example `core/test`). Set by the public action; not inferred from a batch directory basename. |
| `$batch` | Collision-resistant batch id: directory basename + `-` + sha256 of the normalized project-relative batch directory. |
| `$suite` | Suite stem (usually the `*.test.sh` filename without suffix). Distinct from a single `test_*` case inside that file. |
| `$case` | Case function name (`test_*`). |
| `$run_id` | Opaque id for one suite attempt / generation. |

### Instance qualifier (SUT)

1. Unset `ASC_TEST_SUT` means `local` only when the action is invoked without an
   explicit remote target. An explicitly empty value must not be coerced to
   `local` before archive initialization; reject it.
2. A remote-targeting action must set `ASC_TEST_SUT` to the configured remote id
   before archive initialization. Fail closed if it cannot determine the id.
3. Qualifiers are interpreted **relative to the archive owner**. A harness that
   archives on the remote while testing that same instance uses `local` there.
   Collection into a caller’s archive places evidence under that caller’s name
   for the remote. Remote collection into a caller archive is a separate
   operation; generic `remote-exec` does not establish archive context.
4. `local` is reserved. A remote whose configured id is `local` is rejected.
5. Accepted remote id syntax matches remote inventory: `^[a-zA-Z0-9_]+$`.
   Reject empty values, `.`, `..`, and path separators before any write.
6. Distinct remote ids → distinct roots for the same `$scope/$batch`.

### Scope supply

Public test actions set `ASC_TEST_SCOPE` before batches or hooks run. Archive
initialization requires a non-empty scope. The generated individual-case
registry stores the same scope for that entry point. Do not reconstruct scope
by splitting Make target hyphens.

**Migration / compatibility:** Prefer an explicit `ASC_TEST_SCOPE` on every
public test action (see the builder `test_group` template). When archiving is
enabled and scope is unset, `f_test_batch_exec` and individual-case fallback
resolve it from the calling discovered entry-point script’s subject/action
pair (`sp_pair`). That keeps pre-cutover actions that call `f_test_batch_exec`
directly working without inventing a scope from the batch directory basename.
If no calling entry point can be matched, archive init still fails closed.
When `ASC_TEST_RESULTS=0`, scope discovery is skipped so plain test execution
does not depend on archive context. Hook implementations should inherit scope
from their entry point rather than overriding it. After upgrade, regenerate
the test-case registry (`make reinit`) so cached rows include scopes; stale
pre-scope caches fall back to the same entry-point discovery.

**Core entry-point scope rename:** `asc/core/test.sh` archives under `core/test`
(matching the action path and Make pivot `core-test`). Older trees under
`…/test/core/…` stay intact and read-only; new runs do not remap them. Frozen
PASS fallback and partial reruns only see the current scope. Re-freeze under
`core/test` when a prior `test/core` freeze is still needed. Regenerate the
test-case registry after upgrade so individual-case rows store `core/test`.

### Evidence protocol (`event-v1`)

Assertion leaves plus lifecycle / completeness records are the source of truth.
Summaries are derived caches.

| Record | Role |
|---|---|
| `assertion-NNNNNN.yml` | One assertion: phase, sequence, outcome, optional diagnostic, run id, protocol. |
| `case.yml` | **Intended evidence contract:** case begin/end, per-phase completion and return status, expected assertion count, capture status, `lifecycle_failed`, derived outcome, `complete` flag. **Persisted today** (`f_test_results_write_case_yml`): aggregate `complete`, optional `reason`, `assertion_count`, `capture_ok`, `lifecycle_failed`, and derived `outcome` — not individual begin/end or per-phase completion/return records. Stored `outcome` is a cache; readers re-derive from assertion leaves plus lifecycle/completeness fields, and require leaf count to match `assertion_count` with required leaf metadata (`protocol`, `run_id`, `phase`, `seq`, `outcome`) before trusting `PASS`. |
| `state/$suite` | Suite attempt state: `IN_PROGRESS`, `COMPLETE`, or `INCOMPLETE`, plus generation (`$run_id`). |
| `batch.yml` / `summary.yml` | Batch metadata and derived suite/case rollups. |

Outcome derivation for a case:

| Evidence | Outcome |
|---|---|
| Recorded assertion or completed lifecycle phase failed | `FAIL` (`complete: false` if capture later broke) |
| Missing / invalid required evidence, interrupted run, or write failure | `UNKNOWN` |
| Complete case; zero assertions | `UNKNOWN` (`zero_assertions`) |
| Complete case; all assertions skipped | `SKIP` |
| Complete case; mixed pass and skip | `UNKNOWN` (`partial_skip`) |
| Complete case; one or more passed, none failed or skipped | `PASS` |

A suite or batch may be `PASS` only when required lifecycle evidence is complete
and every included case is `PASS`. `SKIP` and `UNKNOWN` never become success by
absence of failure.

Default ASC shUnit2 capture treats a **completed phase with a nonzero return**
as a phase failure even without a failed assertion. Setup failure still attempts
teardown when setup returns normally. Abrupt `exit` / signals may skip teardown
and yield `UNKNOWN` unless failure is already established.

### Result events

When capture is enabled, shUnit2 emits framed events to a dedicated event file
(not mixed as the sole machine channel on stdout). The ASC adapter translates
events into `f_test_result_event` dispatch (`hook` pre/main/post on
`test` / `result`, default handler `archive`). Dispatch returns to its caller;
it must not `exit` like `throw()`. Handler failures set a run-level capture
failure flag and must not alter shUnit2 assertion return values. Capture fails
closed when the adapter or event file is unavailable.

### Partial reruns

The replacement boundary is the **executed suite** (one `*.test.sh` file).

1. Acquire the batch lock. A second concurrent writer is **rejected**.
2. Persist `state/$suite` as `IN_PROGRESS` for a new `$run_id` before execution.
3. Capture into `attempts/$run_id/$suite/` only (never into a prior generation).
4. Validate sequence, lifecycle, counts, and writes.
5. Atomically point `state/$suite` at the new generation (`COMPLETE`) or mark
   `INCOMPLETE` on failure / interruption.
6. Regenerate summaries from current generations and state. Readers consult
   state before leaves or summaries.

Incomplete attempts never yield trusted `PASS`. An in-progress or incomplete
live attempt also blocks frozen PASS fallback for that suite. A completed rerun
replaces the suite’s entire case set; absent cases are removed, not merged.
Event streams must include consecutive sequence numbers (next expected integer,
no gaps), a stable producer PID, `suite_begin` / `suite_end`, and ordered
suite/case phases; truncated, gapped, or invalid streams publish `INCOMPLETE`
only. Capture or publication failure must make the capturing command fail even
when the test process exited zero.

A full batch marks every suite that will run as `IN_PROGRESS` before executing
the first suite. This prevents a stopped batch from reviving a frozen PASS for
a suite it has not yet run.

### Frozen fallback

Lookup uses the same `$sut/$scope/$batch` under `data/test/frozen/`. Unscoped
legacy `data/test/frozen/$batch_slug.txt` and wrong-qualifier trees are not
trusted. Frozen applies only when there is **no** live suite state for that
batch boundary. A live `COMPLETE` suite that lacks a case must not revive that
case from frozen; live `IN_PROGRESS` / `INCOMPLETE` blocks frozen PASS.
After Git conflict resolution, regenerate summaries from the working tree
including uncommitted leaf edits.

### Ignore policy

| Tree | Policy |
|---|---|
| `data/test/result/**` | Gitignored (README placeholders may stay tracked). |
| `data/test/frozen/**` | Trackable after cutover. |

**Fresh install:** mother `.gitignore` applies.

**Upgrade:** install preserves an existing instance `.gitignore` and writes
`.gitignore.asc-upstream-copy`. Merge upstream frozen rules into the active
file when ready; verify with `git check-ignore -v` on the **active** ignore
file. Typical merge: un-ignore `data/test/frozen/**` while keeping
`data/test/result/**` ignored, preserving any tracked README exceptions.

### Browser summaries

Still `data/test/result/$kind/$instance_id.txt` until a follow-up aligns them
with this hierarchy or documents a permanent exception.

### Legacy

After cutover, writers do not create flat `data/test/result/$batch_slug/`
archives. Flat live trees and unscoped frozen files are ignored for trusted
PASS lookup.

## Related

- [documentation specification](documentation.md)
- Mother-only plans under `docs/plans/` (not installed)
