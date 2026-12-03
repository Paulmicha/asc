# Prototype work in a shadow stash

Status: idea for discussion

Explore a Git-ignored “shadow stash” for work that is useful locally but not
yet ready to commit: ASC core backports developed through overrides, and
experiments with third-party tools. The name and mechanism are open. This is a
working area, not a claim that Git's stash already provides these semantics.

## Possible workflow

1. Keep a local prototype and its origin, purpose, baseline, and test evidence
   together; record whether it replaces an ASC implementation or evaluates an
   external tool. A Git-ignored directory is one possible home.
2. For a core backport, use the applicable override mechanism while testing in
   the instance. When ready, review the generic change for the mother and
   promote it through the Git workflow. An override is not automatically a
   patch or proof that the upstream version behaves identically.
3. For a tool experiment, record the version, setup, results, and decision to
   adopt, revise, or discard it. Promote only the intended artifacts and
   documentation after review.

Ignored files do not travel in ordinary commits and may be missed by backup,
review, or cleanup. Decide how to inventory, preserve, compare, and recover a
prototype, how it relates to branches or worktrees, and how conflicts or changes
in the upstream baseline are handled. What should happen to the override after
promotion? Can multiple experiments coexist without one silently affecting the
other? Which evidence is safe and useful to retain or share?

## Related

- [Git workflow and native hooks](02-git-workflow-and-native-hooks.md): proposed
  entry points and core implementations; the operation contracts are open.
- [README overrides](../../../../README.md#overrides): resolver-specific
  replacement paths, not a general-purpose overlay for every file.
- [Documentation anti-pattern: upstream-synced edits](../../../anti-patterns/general/upstream_synced_edits.md).
- [Active-tree snapshot history](02-active-tree-snapshot-history.md): snapshots
  currently omit ignored prototypes, so a record needs its own coverage rules.
- [Git-based discussions](02-git-based-agent-discussions.md): a possible place
  to review promotion, subject to its unresolved storage and sharing policy.
