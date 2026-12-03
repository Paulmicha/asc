# Lock data sidecars

Status: idea for discussion

Explore a consistent way to locate and describe lock files associated with ASC
operations and their data sidecars. The inbox says “Locks data sidecars”; whether
that means relocating locks, documenting them, or adding descriptive records is
not yet settled.

Today [agent threads](../../../specs/asc/agent-threads.md) document an observed
`data/threads/$action.lock` used with `flock`; the intended singular
`data/thread/` pivot is distinct from that producer. The [plan promotion
contract](../../../specs/asc/agent-plans.md#paths-and-bytes) also describes a lock
beside the live plan. The [documentation specification](../../../specs/asc/documentation.md#workflow-and-sidecars)
asks readers to check real producers and ignore rules before assuming paths.

Possible questions for an inventory and design:

- What resource is protected, which processes cooperate, and is the lock local
  to a host, filesystem, instance, or action? A file's existence alone does not
  establish that a lock is held.
- When must locks remain beside an artifact, and when could a scoped data
  sidecar be appropriate? How do independent callers derive the same identity?
- What should persistent lock files and optional diagnostic metadata retain,
  and how are stale metadata, crashes, and cleanup handled without creating a
  second lock identity or racing active users?
- How do permissions, shared filesystems, portability, and non-cooperating
  editors affect the guarantee? What migration protects existing consumers?

Related: [local action records](../11/13-local-action-records.md),
[agent queue and priority](../11/11-agent-queue-and-priority.md), and
[Git-based discussions](02-git-based-agent-discussions.md), where concurrent
writers may need coordination. This idea changes no current locking contract.
