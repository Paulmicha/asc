# History of active-tree snapshots

Status: idea for discussion

Explore retaining a dated data sidecar history of active-tree snapshots so a
human or tool can compare what ASC saw at different times. Today the
[tree writer](../../../../asc/instance/tree/write.sh) produces the current
inventories described in [generated ASC state](../../../../data/asc/README.md#tree-snapshots).
They are Git-ignored in this checkout and describe paths, not file contents.
The active inventory applies filtering and omits Git-ignored local files. A
history would inherit those limits unless a new contract says otherwise.

A candidate record could preserve each snapshot with its capture time, instance
identity, writer version or revision, filtering inputs, and outcome. A dated
path below `data/asc/` is a possibility, not an implemented layout. Decide how
to distinguish multiple captures in one day, whether identical inventories
are retained or deduplicated, and whether a failed capture leaves a record.
Define retention, privacy, backup, sharing and Git-ignore policy before relying
on the history. Path names can disclose local information.

Compare snapshots to investigate added and removed visible paths, but do not
infer file-content changes, ownership, or a safe synchronization action from a
path diff alone. Capture consistency, ordering across hosts, filename encoding,
and filter changes need attention before comparisons are authoritative.

Related: [README incremental synchronization](../../../../README.md#incremental-updates-based-on-tree-snapshots),
[write active tree snapshots](../../../how-to/asc/write-active-tree-snapshots.md),
[hook cache presetting](02-active-tree-hook-cache-presetting.md), and
[prototype shadow stash](02-prototype-shadow-stash.md). The cache idea also
explains freshness and coverage limitations; history does not resolve them.
