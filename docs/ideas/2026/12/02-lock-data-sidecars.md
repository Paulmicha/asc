# Lock data sidecars

Status: idea for discussion

## Proposed path

Mirror the override-relative path under the Git-ignored `data/lock/` pivot.
For `scripts/asc/override/git/init.hook.sh`, the proposed path is
`data/lock/git/init.hook.sh/lock.yml`. The pattern
`data/lock/$override_pattern/lock.yml` preserves the original extension in the
resource directory and gives the record a fixed filename. It follows the same
path convention as [Git-based discussions](02-git-based-agent-discussions.md).

Derive the directory from the resource being protected. Callers writing the
same archive, for example, need a common lock even when they enter through
different actions. For a resource shared across checkouts or hosts, callers
need a common lock location on a filesystem that supports the chosen locking
mechanism.

## Locking and metadata

`lock.yml` can record the owner, run ID, and acquisition time. Use `flock`
acquisition to determine whether the resource is available. The YAML can still
exist after the holder exits.

If callers take `flock` on `lock.yml` itself, keep the file in place and update
it through the locked descriptor. Renaming a replacement into place would let
another caller lock the new file while the old file is still locked. If the YAML
needs atomic replacement, use a stable sibling file named `lock` for `flock`
and replace `lock.yml` while holding that lock.

## Existing paths and migration

The current thread wrapper uses `data/threads/$action.lock`. The earlier
plan promotion design describes a lock beside the live plan. Check each
producer and the project's ignore rules before moving a lock. Switch cooperating
callers together, after holders and waiters on the old path have drained.
Otherwise, callers using both paths can acquire separate locks for the same
resource. See [agent threads](../../../specs/asc/agent-threads.md#locations-observed),
[plan promotion](../../../specs/asc/agent-plans.md#paths-and-bytes), and
[workflow and sidecars](../../../specs/asc/documentation.md#workflow-and-sidecars).

The metadata schema, crash recovery, cleanup, and permissions remain open.

Related: [local action records](../11/13-local-action-records.md),
[agent queue and priority](../11/11-agent-queue-and-priority.md).
