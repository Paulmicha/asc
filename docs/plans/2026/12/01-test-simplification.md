# Test simplification

Status: ready (ratified with parent 2026-12-01)

**Date:** 2026-12-01  
**Parent:** [Test refactor](01-test-refactor.md). This is its entry-point
simplification subplan; shared decisions and sequencing are coordinated there.

## Goal

Use **one archive context, established at the test entry point and consumed by both full-batch and individual-suite execution**. The context has only two identity fields:

- `scope`: the ASC action path, such as `test/core`.
- `sut`: `local` or a remote instance ID, relative to the instance that owns the archive.

Every result and frozen lookup then uses the same base:

```text
data/test/{result|frozen}/$sut/$scope/$batch/...
```

That follows the [README’s proposed hierarchy](/home/paul/Documents/asc/README.md:798) and keeps the sidecar pattern visible in the filesystem. The identity mechanism itself should not need a new entity, configuration file, hook, or collection of path helpers.

### 1. Establish the scope once

Have each public test action set its own scope before it runs its batches or dispatches its hooks. For example, `asc/test/core.sh` establishes `test/core`, which is then available to its `test core` hook implementations.

That distinction matters: `test-core` invokes multiple hook implementations, each with a different batch directory. The entry point is `test/core`; the batch directory identifies the contributing batch beneath it. The scope should therefore **not** be inferred from each batch directory.

For a direct action that calls `f_test_batch_exec`, the action likewise supplies its own path-shaped scope, for example `test/example`. An action with an object supplies the three components explicitly, such as `test/browser/check`.

I would make scope a required argument to the shared archive initialization contract, or a documented calling-scope variable set by the action and passed to it. My preference is an **explicit argument at archive initialization**: a missing scope then fails before any archive write. Inside a hook, the action’s calling-scope variable can carry that value without changing every hook signature.

Do not reconstruct scope by splitting a Make target on hyphens: those do not unambiguously distinguish words from ASC path components. The registry already records the owning batch task and script for individual execution, but it does not currently record the path-shaped scope ([generator](/home/paul/Documents/asc/asc/make/generate.sh:190)). Add that field when generating the registry, using the same action-discovery information that identifies the entry point. Verify that discovery exposes the actual subject/object/action components; if it only exposes a flattened name, extend the discovery record rather than guessing.

### 2. Use the same initialization for both routes

Today, full batches call `f_test_results_batch_begin` with a directory and `partial=0`; individual execution calls it separately with a directory and `partial=1` ([full batch](/home/paul/Documents/asc/asc/test/test.opt-inc.sh:941), [individual execution](/home/paul/Documents/asc/asc/test/test.opt-inc.sh:787)).

Keep that shared initialization point, but give it a complete identity:

```text
batch_begin(scope, sut, batch_directory, partial)
```

The initializer validates the values, determines the batch identity, and sets one current batch-root variable. Writers and readers use that root instead of reconstructing `data/test/result/...` independently.

- **Full action:** the action supplies `scope` and `sut`; each hook or direct batch passes those values and its batch directory to `batch_begin`.
- **Individual target:** its registry entry supplies the owning action’s same `scope`, batch directory, and batch identity; the invocation supplies the same `sut`. It calls `batch_begin` with `partial=1`.
- **Status/frozen lookup:** takes the same `scope`, `sut`, and batch identity, and searches only the corresponding result and frozen roots. A valid PASS under another qualifier or the old flat tree cannot satisfy it.

The batch component must distinguish contributions with the same directory basename. For example, several `test/core` hooks can contribute directories named `core`. Retaining the existing basename-plus-hash-of-normalized-project-relative-directory is a minimal collision-resistant choice. It is less attractive than the README’s illustrative `core/`, but avoids inventing an ambiguous mapping. A later readability change can be made independently.

A generated individual target currently represents a discovered test **file**, whereas the README uses “test case” for the `test_*` functions inside that file. Keep those levels distinct in the contract and tests. Also, generated target discovery must be checked for hook-contributed batches: do not claim individual execution works for every `test-core` hook unless the registry actually discovers those batches.

### 3. Make SUT identity explicit at the boundary

Use one documented input, for example `ASC_TEST_SUT`, with these semantics:

- Unset means `local` **only when the action is invoked without an explicit remote target**.
- A remote-targeting action must set it to the configured remote ID before archive initialization.
- Validate the value before creating directories. Reject empty explicit values, separators, `.` and `..`, and the reserved remote ID `local`. Align the accepted remote-ID syntax with the existing remote inventory, which currently accepts letters, digits and underscores ([remote setup](/home/paul/Documents/asc/asc/extensions/remote/remote.inc.sh:649)).
- Do not equate the existing individual-case `p_env`/filter with SUT identity automatically: it selects a runner or environment subdirectory and defaults from `HOST_TYPE` in [single_case.make.sh](/home/paul/Documents/asc/asc/test/single_case.make.sh:17). An action may explicitly map a known remote argument to `ASC_TEST_SUT`, but a filter alone is not proof of which system was tested.

The critical rule is that **the action that knows the target supplies the identity**. If a test can target a remote but its entry point cannot determine which one, fail before archiving rather than silently recording it as local. Ordinary local actions can retain the simple default.

### 4. Define remote execution and archive ownership

A remote ID is relative to the instance that configured it. Consequently, the plan needs to say where the archive lives:

1. **Local harness tests local SUT:** archive locally under `local`.
2. **Local harness tests configured remote `preprod`:** archive locally under `preprod`.
3. **Harness runs on `preprod` and tests that same instance:** if the archive remains on that remote instance, it is local to the archive owner and belongs under `local`. If the invoking instance collects it into its own archive, the collection step places it under `preprod`.

This is the one place where I recommend refining the current proposal. Saying “always use the remote ID even when tests run remotely” leaves the namespace ambiguous: the remote may not know the caller’s name for it, and two callers can use different names. The same `local|$remote_id` pattern stays intact if the qualifier is always interpreted **relative to the archive owner**.

For remote collection, transmit the target identity explicitly and collect only into that target’s destination; do not expect the remote shell to inherit it automatically. The existing [remote execution wrapper](/home/paul/Documents/asc/asc/extensions/remote/remote.inc.sh:196) runs a command over SSH; it does not establish test archive context or collect results. The implementation should either add this to an existing test-specific remote caller, if one exists for the intended workflow, or document remote collection as a separate, unimplemented operation. It should not change every generic remote command merely to support test archives.

If the intended contract instead requires archives *stored on the remote* to use the caller’s ID, that is possible, but the caller must explicitly transmit that ID and the specification must acknowledge that the same remote’s archive namespace depends on its caller.

### 5. Verify the real paths and entry points

Use isolated fixture instances and exercise the public actions and generated targets, not just initialization helpers:

1. Run a real full action with at least two batch contributors. Assert their roots share `local/test/core` and remain distinct even if their batch directory basenames match.
2. Run a registered individual target for a discoverable batch, then its full action. Assert both resolve to the **same** scope, qualifier and batch root, and that partial updates preserve the intended unaffected evidence.
3. Run equivalent remote-target fixtures for two IDs and assert separate trees; verify that the runner/filter and SUT identity cannot silently disagree.
4. Put valid marked PASS evidence under the wrong qualifier and under the legacy flat frozen path. Assert neither produces PASS for the selected SUT.
5. Exercise remote execution and collection using a controlled fixture that verifies the transmitted identity and destination. Separately verify the remote-owned `local` case.
6. Test invalid and reserved IDs, missing scope, and remote-target-without-identity: each fails before any archive write.
7. Check failed test and archive-write exit statuses through both entry points. Isolate fixture output so running the tests does not overwrite the archive of the enclosing test run.

This proposes an interface for the parent plan to reconcile with assertion
evidence, summary regeneration, concurrency, migration and browser summaries.
The README’s assertion-leaf hierarchy is still a proposal; the current writer
produces case-level evidence and does not yet implement that hierarchy.
