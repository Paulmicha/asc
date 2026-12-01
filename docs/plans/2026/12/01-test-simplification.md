# Test simplification

Status: in-progress (scope/SUT wiring landed; preferred API and remote collection incomplete)

**Date:** 2026-12-01  
**Parent:** [Test refactor](01-test-refactor.md). This is its entry-point
simplification subplan; shared decisions and sequencing are coordinated there.

## Status vs evidence (2026-12-01)

| Layer | State at `b0c0c622` |
| --- | --- |
| **(a) Implementation** | Public actions export `ASC_TEST_SCOPE` / `ASC_TEST_SUT`; archive init validates them; hierarchical roots use `$sut/$scope/$batch`. Generator records `test_case_registry_scopes_arr`. Compatibility: caller-discovery / registry / run-case fallback when scope is unset. |
| **(b) Recorded tests** | Focused cases: missing scope fails closed; batch_exec resolves missing scope; run-case fallback sets scope; empty SUT rejected; archives-off skips scope discovery; distinct batches under shared scope. Prior focused counts **13/13 → 19/19 → 23/23** (agent-reported). |
| **(c) Still open** | Preferred **explicit argument** to archive init (not only env/calling-scope variable); remote collection operation; full two-contributor public-action soak beyond focused helpers; re-verify of latest four trust fixes (includes empty SUT + archives-off). |

### Preferred design vs implemented

| Preferred (this plan’s design note) | Implemented |
| --- | --- |
| Explicit `batch_begin(scope, sut, batch_directory, partial)` argument so a missing scope fails before write | `f_test_results_batch_begin` still takes directory + partial; identity comes from **`ASC_TEST_SCOPE` / `ASC_TEST_SUT`** (and related exports) validated inside init |
| Registry records path-shaped scope for individual targets | **Done** — generator appends `test_case_registry_scopes_arr` |
| Fail closed when scope cannot be established | **Done** for archive-on paths; plus **compatibility fallback** that discovers scope from the calling entry point / registry when unset |

Do not describe the registry as “does not currently record scope.” Do not claim
the explicit-argument API shipped.

## Goal

Use **one archive context, established at the test entry point and consumed by both full-batch and individual-suite execution**. The context has only two identity fields:

- `scope`: the ASC action path, such as `test/core`.
- `sut`: `local` or a remote instance ID, relative to the instance that owns the archive.

Every result and frozen lookup then uses the same base:

```text
data/test/{result|frozen}/$sut/$scope/$batch/...
```

That follows the [README hierarchy](/home/paul/Documents/asc/README.md) and keeps the sidecar pattern visible in the filesystem. The identity mechanism itself should not need a new entity, configuration file, hook, or collection of path helpers.

### 1. Establish the scope once

Have each public test action set its own scope before it runs its batches or dispatches its hooks. For example, `asc/test/core.sh` establishes `test/core`, which is then available to its `test core` hook implementations.

That distinction matters: `test-core` invokes multiple hook implementations, each with a different batch directory. The entry point is `test/core`; the batch directory identifies the contributing batch beneath it. The scope should therefore **not** be inferred from each batch directory.

**Implemented:** actions/templates export `ASC_TEST_SCOPE`; archive init requires a usable scope when archiving. **Preferred remaining polish:** pass scope as an explicit archive-init argument so callers cannot forget the export. Until then, keep documenting the calling-scope variable as the supported contract, with discovery fallback for legacy entry points (focused coverage present).

Do not reconstruct scope by splitting a Make target on hyphens. The registry
records owning batch task, script, **and path-shaped scope** via the generator
(`test_case_registry_scopes_arr`), using the same action-discovery
`sp_pairs_arr` information that identifies the entry point.

### 2. Use the same initialization for both routes

Full batches and individual execution both call `f_test_results_batch_begin`
with a directory and `partial=0|1`. Identity is completed via `ASC_TEST_SCOPE`
and `ASC_TEST_SUT` rather than new positional scope/sut arguments.

- **Full action:** the action supplies `scope` and `sut`; each hook or direct batch passes its batch directory to `batch_begin`.
- **Individual target:** registry entry supplies owning action scope, batch directory, and batch identity; invocation supplies the same `sut`; `partial=1`.
- **Status/frozen lookup:** same `scope`, `sut`, and batch identity only. A valid PASS under another qualifier or the old flat tree cannot satisfy it.

The batch component retains basename-plus-hash-of-normalized-project-relative-directory. Generated individual targets represent a discovered test **file**; the README “test case” means `test_*` functions inside that file — keep those levels distinct.

### 3. Make SUT identity explicit at the boundary

Documented input `ASC_TEST_SUT`:

- Unset means `local` **only when the action is invoked without an explicit remote target**.
- A remote-targeting action must set it to the configured remote ID before archive initialization.
- Validate before creating directories. Reject empty explicit values, separators, `.` and `..`, and reserved remote ID `local`. Align with remote inventory (`^[a-zA-Z0-9_]+$`).
- Do not equate individual-case `p_env`/filter with SUT identity automatically.

Focused coverage includes invalid/reserved IDs and explicit empty SUT rejection
(empty-SUT among unreverified latest fixes).

### 4. Define remote execution and archive ownership

Owner-relative qualifier rules remain as ratified in the parent/spec:

1. **Local harness tests local SUT:** archive locally under `local`.
2. **Local harness tests configured remote `preprod`:** archive locally under `preprod`.
3. **Harness runs on `preprod` and tests that same instance:** archive-on-remote ⇒ `local` there; caller collection ⇒ caller’s id for that remote.

Remote collection remains a **separate, unimplemented** operation. Generic
remote-exec is unchanged and does not establish archive context.

### 5. Verify the real paths and entry points

| Case | Evidence |
| --- | --- |
| Full action / two batch contributors share `local/test/core` with distinct batch ids | Focused distinct-batch case (helper-level); broader public-action soak **unchecked** |
| Registered individual target shares scope/qualifier/batch root with full action | Registry scope + run-case fallback focused cases |
| Remote-target fixtures for two IDs; filter vs SUT cannot silently disagree | Distinct roots / validation focused; live remote **unchecked** |
| Wrong qualifier / legacy flat frozen not PASS | Focused legacy/frozen case |
| Remote execution + collection identity/destination | **Unchecked** (deferred) |
| Invalid/reserved IDs, missing scope, remote-without-identity fail before write | Focused cases present |
| Failed test / archive-write exit through both entry points; fixture isolation | Partial focused coverage; not full matrix |

Isolate fixture output so running the tests does not overwrite the archive of
the enclosing test run.

The README assertion-leaf hierarchy and hierarchical writer are **no longer
merely proposals** for this cutover; see the ratified spec and parent evidence
table. Remote collection and browser summaries remain deferred.
