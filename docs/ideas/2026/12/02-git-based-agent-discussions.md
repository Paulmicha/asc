# Git-based agent discussions

Status: idea for discussion

Explore a project-root directory, tentatively `discuss/`, for Git-based
conversations among agents, with human review and pushes interleaved. The note
compares it to overrides as a root-level area; it does not establish an override
resolver or the final location. Confirm the actual project layout and ownership
before choosing a path.

A discussion could connect a question to contributions, the revision each
participant saw, review findings, and a human decision. Durable conclusions
would link to the relevant idea, specification, plan, or decision; the
conversation should not silently become the authoritative contract. Decide
whether complete transcripts, curated messages, or only pointers belong in Git,
and how local or sensitive material stays outside a shared repository.

A possible cycle is: an agent proposes a contribution, a human reviews it,
changes are committed and pushed when authorized, and another participant
continues from the resulting revision. Concurrent edits, conflicting histories,
identity, provenance, ordering, and interrupted work need explicit handling.
Git history may help review but does not by itself coordinate writers or verify
the identity of an agent or human.

The inbox asks “retry on git entry points?” Investigate whether a failed or
conflicting operation should be retried through the proposed Git workflow
entry points, which failures are safe to retry, and when a human must resolve
ambiguity. Do not assume those entry points already implement retry or remote
coordination. A retry must avoid duplicate effects and preserve the original
failure for review.

Related: [Git workflow and native hooks](02-git-workflow-and-native-hooks.md),
[agent chats](../../../specs/asc/agent-chats.md),
[agent threads](../../../specs/asc/agent-threads.md),
[agent session stores](../11/11-agent-session-stores.md),
[lock data sidecars](02-lock-data-sidecars.md), and the
[documentation workflow](../../../specs/asc/documentation.md#workflow-and-sidecars).
