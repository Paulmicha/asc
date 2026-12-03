# Use the active tree to preset the hook cache

Status — idea for discussion  
Related plan: [02-active-tree-hook-cache-presetting.md](../../../plans/2026/12/02-active-tree-hook-cache-presetting.md)

Could ASC preset several hook cache entries faster by loading a path inventory
once per warmup batch? Reusing that inventory could reduce filesystem checks
across distinct cold lookups. The cost of building and loading it may outweigh
the savings, especially for small batches.

## What ASC does today

Instance initialization writes `data/asc/active.tree.txt` before running the
post-init hook. The post-init implementation calls `hook -w` for common hooks.
On a cache miss, `hook` builds an ordered candidate list, checks for regular
files, resolves overrides and optional includes, and writes a resolved cache
entry. During warmup it skips sourcing the hook implementations and their
optional includes. An existing cache entry lets `hook -w` return immediately.
[Instance initialization](../../../../asc/instance/instance.inc.sh) · [Post-init warmup](../../../../asc/instance/post_init.hook.sh) · [Hook resolver](../../../../asc/core/hook.manual-inc.sh)

The current sidecar is an indented inventory of existing Git-visible paths
with ASC extension filtering and an appended list of standard Git hooks.
The resolver can see Git-ignored local files that the writer omits. The
snapshot can also become stale after files change. Its current coverage and
freshness are therefore insufficient for answering hook lookups on their own.
[Generated ASC state](../../../../data/asc/README.md#tree-snapshots) · [Snapshot writer](../../../../asc/instance/tree/write.sh)

## Path format and ownership

| Option | Advantages | Tradeoffs |
| --- | --- | --- |
| Keep the indented `data/asc/active.tree.txt` | Compact, easy to browse as a hierarchy, and already generated. | A reader has to reconstruct each path from its parent lines before it can use the entries for membership checks. Extracted lines can lose their context. |
| Use one full project-relative path per line, with a trailing `/` for directories | Entries stand alone for search, filtering, diffs, and loading into an in-memory set. | Repeated parent paths add bulk and make the hierarchy harder to scan. A directory rename changes every descendant line. Filenames with backslashes or line breaks still need a reversible encoding. |
| Split into `data/asc/active.core.tree.txt` and `data/asc/active.instance.tree.txt` | Helps inspect upstream and instance-owned paths separately, especially during upgrade review. | Shared directories, contributed extensions, overrides, and local edits to upstream files need explicit classification. Independently generated lists can drift. Warmup still needs complete coverage across both sets of paths. |

A single full-path inventory is the simplest option to explore for warmup.
An indented view can be generated for browsing. Core and instance views could
be derived from the same inventory once ownership rules establish whether
entries can overlap and whether the two views must cover the whole inventory.
A path list can show additions and removals. Synchronizing file contents would
also require content identities, a baseline, and rules for conflicts and
deletions. [README synchronization discussion](../../../../README.md#synchronization)

## What an experiment would need to show

1. Build or obtain a fresh inventory and load it once for a batch of cold
   `hook -w` calls. Keep candidate generation, order, override resolution, and
   the cache key and file format. Use the inventory to answer file checks only
   where its coverage and freshness are established. Keep direct filesystem
   checks as the fallback for missing, stale, or incomplete inventory data.
2. Compare the resulting cache keys and file contents against the current
   warmup from the same cold state. Cover variant ordering, overrides, optional
   includes, Git-ignored local files, and paths added or removed after the
   inventory was written. Match the resolver's regular-file test, including
   symlinks to regular files, dangling symlinks, and paths through symlinked
   directories. Check freshness for both post-init and standalone warmup.
3. Measure end-to-end time for the existing post-init batch and a larger batch
   of distinct cold lookups. Account for inventory generation or refresh,
   loading, candidate resolution, and cache writes. Measure an already-warm
   batch separately to check that cache hits avoid the inventory cost.

Matching cache output and a measurable reduction in total cold warmup time
would justify pursuing the idea.
