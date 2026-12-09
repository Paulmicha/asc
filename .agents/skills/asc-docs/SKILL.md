---
name: asc-docs
description: "Find the right ASC documentation and determine which source answers a question. Use when choosing among the instance README, shared specifications, how-tos, decisions, plans, and ideas."
---

# Find the right ASC documentation

Read the instance `README.md` for local setup, ownership, and decisions, and
`AGENTS.md` for instructions. Read the [portable ASC README](../../../README.asc.md)
for the shared model shipped with this version. The mother repository's main
README defines ASC's purpose and intended concepts. The
[documentation specification](../../../docs/specs/asc/documentation.md) defines
document homes, path conventions, and lifecycle status.

Start the search with the concrete subject and any object that narrows it.
If you have a Make name, check its discovered action path for the subject
when the name is a shortcut. Follow that vocabulary across the instance's
docs, skills, hooks, and data references. Use the table below to choose the
source that answers the question. See the
[subject-oriented convention](../../../README.asc.md#subject-oriented-convention).

| Question | Start with |
| --- | --- |
| How do I do this here? | The instance README or a maintained how-to for that target. |
| What contract should I follow? | A current `docs/specs/` document. Use `docs/specs/asc/` for shared contracts and check status near the top. |
| What was decided, and why? | The applicable decision record or the decision linked from the living spec. |
| What was assigned, changed, or verified? | The dated `docs/plans/` record and its evidence. A plan's status describes that work. |
| What may change later? | `docs/ideas/`, draft specs, or explicitly marked proposals. Check for a later decision or implementation. |
| How do I learn this from scratch? | The instance's tutorial, if available, then the relevant README or how-to. |

Use the instance's established paths. Some directories are optional and some
projects still use older layouts. When prose and the checkout disagree, cite
the intended contract and check the actual configuration, action, and outcome
with [asc-state](../asc-state/SKILL.md). Consult
[asc-author-docs](../asc-author-docs/SKILL.md) when asked to write or edit.
