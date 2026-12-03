# Agent-role sink and sandbox wrappers

Status: idea for discussion

Explore mapping agent roles to Linux users and wrapping execution with a sink
and a sandbox. The inbox does not define “sink”: it could mean a controlled
output destination, an execution target, or another mechanism. Establish its
meaning and the problem it solves before designing a contract.

One possible direction is a launcher that resolves an agent role to an
OS identity, applies a sandbox profile, routes the defined outputs to a sink,
and reports what was actually enforced. Role identity, permission to perform
an operation, filesystem and network isolation, and process supervision are
separate concerns; one does not automatically provide the others.

Questions to investigate:

- Are identities per role, agent, run, or project? Who provisions and changes
  them, and how do ownership, groups, credentials, shared files, and cleanup
  work across runs and hosts?
- Which effects must the sandbox constrain, and how are a missing profile,
  failed setup, unsupported host, and degraded isolation reported? What is the
  relationship to a provider's own sandbox?
- What enters the sink, who can read it, and how are redaction, retention,
  concurrent writes, failure, and provenance handled? Is it local, remote,
  or both?
- How can tests demonstrate the claimed boundaries, including inherited
  credentials, subprocesses, mounts, and access to the supervising process?
  Avoid claiming complete isolation from a user mapping alone.

The [agent work specification](../../../specs/asc/agent-work.md#permissions-and-sandboxing-proposed)
describes sandbox and permission actions as stubs and leaves their connection
open. [Agent plan isolation](../../../specs/asc/agent-plans.md#isolation)
distinguishes enforced and weakened modes; [agent control](../11/11-preliminary-minimal-agent-control.md)
separates sandboxing from process control. [Local action records](../11/13-local-action-records.md)
and [lock data sidecars](02-lock-data-sidecars.md) may inform output and
concurrency, depending on what “sink” means.
