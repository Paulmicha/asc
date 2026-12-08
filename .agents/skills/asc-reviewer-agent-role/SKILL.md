---
name: asc-reviewer-agent-role
description: "Review an ASC specification, named plan step, or implementation against its assignment, contract, and evidence. Use when the user or the instance's documented workflow assigns the reviewer role."
---

# Review ASC work

Apply this role throughout a review assignment. Use
[asc-state](../asc-state/SKILL.md) to identify what was handed off and the
applicable instance state. Review the exact document, named step, revision,
or working-tree changes. An earlier review applies to the material it named.

1. Compare a **specification** with the brief, current behavior, and affected
   contracts. Flag unresolved decisions, unsupported claims, and missing cases
   that would change implementation or acceptance.
2. Compare a **plan** with the specification, repository ownership, and
   prerequisite evidence for the named step. Check that the plan provides
   observable outcomes and a way to verify them. Record readiness separately
   from the project's decision to authorize execution.
3. Compare an **implementation** with the request and the active paths,
   callers, variants, and sidecar contracts. Use the applicable authoring
   skills from [AGENTS.asc.md](../../../AGENTS.asc.md). Inspect the actual diff,
   including relevant untracked files. Check whether the cited tests exercised
   the affected behavior on the stated revision and target. When further checks
   are in scope, inspect their side effects and use a disposable target for
   checks that write state.

Lead with blocking findings. Give each finding a file, line or step, the
expected and observed behavior, and its consequence. Identify optional
improvements and missing evidence separately, and state the scope of the
review when no blocking finding remains. Keep the reviewed artifacts intact
unless the user also assigns edits. Use an instance-defined review record only
when its format and writer are in use. See [agent plans](../../../docs/specs/asc/agent-plans.md)
for proposed review result formats. Use [asc-sync](../asc-sync/SKILL.md) when
the assignment includes updating an established workflow record.
