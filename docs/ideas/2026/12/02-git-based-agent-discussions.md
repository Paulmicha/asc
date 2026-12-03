# Git-based agent discussions

Status: idea for discussion

Use a Git-ignored `discussion/` directory at the project root for local agent
discussions. The proposed pattern `discussion/$override_pattern.*` reuses the
relative path below the override root, including the original extension. For
example, `scripts/asc/override/git/init.hook.sh` corresponds to
`discussion/git/init.hook.sh.md`. The proposed `/discussion/` ignore rule would
cover the directory. The same relative path can identify a lock sidecar for the
hook. See [ASC overrides](../../../../README.md#overrides) and
[lock data sidecars](02-lock-data-sidecars.md).

A discussion could connect a question to contributions, the revision each
participant saw, review findings, and a human decision. Record durable
conclusions in the relevant idea, specification, plan, or decision. The local
discussion can link to that record. For a shared Git workflow, decide which
reviewed excerpts or pointers can be committed and which details stay local.

An agent could propose a contribution for human review. Once authorized, a
participant can commit and push the reviewed material, and another can continue
from the resulting revision. Git history can help track revisions. Coordination
between concurrent writers, participant identity, provenance, ordering, and
recovery from interrupted work need explicit rules.

The inbox asks “retry on git entry points?” Investigate whether a failed or
conflicting operation should be retried through the proposed Git workflow
entry points, which failures are safe to retry, and when a human must resolve
ambiguity. Do not assume those entry points already implement retry or remote
coordination. A retry must avoid duplicate effects and preserve the original
failure for review.

Related: [Git workflow and native hooks](02-git-workflow-and-native-hooks.md),
[agent chats](../../../specs/asc/agent-chats.md),
[agent threads](../../../specs/asc/agent-threads.md),
[agent session stores](../11/11-agent-session-stores.md), and the
[documentation workflow](../../../specs/asc/documentation.md#workflow-and-sidecars).
