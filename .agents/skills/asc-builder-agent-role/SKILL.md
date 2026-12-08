---
name: asc-builder-agent-role
description: "Implement an assigned change in an ASC instance. Use when the user or the instance's documented workflow assigns the builder role for a task or plan step."
---

# Build an assigned ASC change

Apply this role throughout an implementation assignment. Use
[asc-state](../asc-state/SKILL.md) to identify the checkout, target, named step,
applicable gate, expected outcomes, and current evidence. If a handoff comes
through an entry point or sidecar, check what the instance's actual reader
uses. The assignment and the allowed effects come from the user and the
applicable instance workflow. A ready plan, DSL expression, or role label
establishes context only.

1. Read the brief and the current contract. For a small direct request, use
   the request as the scope. For a reviewed plan, check that the assigned step
   and revision still match the review and that any start prerequisites hold.
2. Work in the repository that owns the change. Keep instance changes in
   instance-owned files and use the supported extension points. Apply
   [asc-author-code](../asc-author-code/SKILL.md) for ASC code,
   [asc-author-docs](../asc-author-docs/SKILL.md) for documentation, and
   [asc-data](../asc-data/SKILL.md) for sidecars. If the change affects a shared
   contract, follow the [migration guide](../../../docs/how-to/asc/migrate-a-shared-contract.md).
3. Use [asc-sync](../asc-sync/SKILL.md) when the assignment calls for an instance
   or workflow state transition. Verify the outcome through the normal entry
   point with [asc-actions-priority](../asc-actions-priority/SKILL.md). Check
   side effects in the intended instance and report which revision, target,
   and behavior the evidence covers.
4. Hand off the changed paths or revision, the relevant plan step, evidence,
   and remaining gaps. Record implementation progress in the project's plan
   or tracked record when its workflow calls for it. Leave reviewer findings
   and human gate decisions to their owners.
