---
name: asc-data
description: "Create, change, or review an ASC filesystem sidecar or data layout, including YAML metadata, caches, temporary files, logs, and retained evidence."
---

# Work with ASC data and sidecars

Use the data conventions in the [portable ASC README](../../../README.asc.md#data-and-evidence)
and the [documentation specification](../../../docs/specs/asc/documentation.md#path-naming-for-docs-and-data).
Start a new shared sidecar at `data/$subject/` using the subject that owns the
data. Use the action's slash-delimited scope where the layout calls for it.
For example, the `log` writer stores captures under `data/log/$scope/`, with
the scope of the action being logged. Follow the producer's contract for
segment order and target qualifiers. An established path can already be part
of a contract with readers, mounts, and retained evidence. See the
[subject-oriented convention](../../../README.asc.md#subject-oriented-convention).

1. Identify the producer, consumers, owner, and resolved path. Use
   [asc-state](../asc-state/SKILL.md) for the effective configuration. Check
   explicit path overrides, host and container paths, and which checkout owns
   `local` or a remote identifier. Review the active `.gitignore` and any
   retention, cleanup, and locking logic.
2. Establish the sidecar's role. Change inputs at their source and regenerate
   caches, inventories, and summaries with the owning action. Keep secrets,
   logs, dumps, and transient outputs within their owning instance and follow
   its tracking policy. Reserve tracked paths for authored inputs, selected
   fixtures, or reviewed retained evidence as the contract permits. Keep
   durable decisions in `docs/` and point to evidence from there.
3. Preserve existing data and compatible readers during a change. Include
   derived state, rotation, cleanup, ignore rules, and mounts where they depend
   on the old path. Confirm that failed or repeated writes leave usable state
   and that concurrent writers use the owner's locking rules. Follow the
   [migration guide](../../../docs/how-to/asc/migrate-a-shared-contract.md) for
   a shared layout change and [asc-author-code](../asc-author-code/SKILL.md) for
   changes to writers, readers, or YAML contracts.

For tests, use the [archive specification](../../../docs/specs/asc/test-archive.md).
Live and frozen batches use `data/test/result|frozen/$sut/$scope/$batch/`.
Browser summaries have a separate layout. Verify the claimed outcome from
the records for that attempt and system under test. Use the installed
[log](../../../data/log/README.md) and [thread](../../../data/thread/README.md)
references for wrapper output and process records. For actual synchronization
or migration, use [asc-sync](../asc-sync/SKILL.md).
