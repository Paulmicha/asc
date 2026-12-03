# Active-tree presetting for hook cache warmup

| Field | Value |
|---|---|
| **Date** | 2026-12-02 |
| **Status** | ready — experiment format and gate accepted in the plan review. Measurement is pending. |
| **Scope** | Mother checkout — measure whether a path inventory can answer cold `hook -w` existence checks cheaper than repeated filesystem probes, without changing cache keys, candidate order, or override/opt-inc resolution |
| **Source idea** | [Active tree and hook cache presetting](../../../ideas/2026/12/02-active-tree-hook-cache-presetting.md) |
| **Related** | [Tree snapshots](../../../../data/asc/README.md#tree-snapshots) · [Bootstrap cache layout](../09/11-bootstrap-cache-layout-and-invalidation.md) · [Reinit performance](../10/02-reinit-performance.md) · [README synchronization discussion](../../../../README.md#synchronization) |

---

## Intent / problem

Instance init writes `data/asc/active.tree.txt`, then post-init warms common hooks with `hook -w`. On a cache miss, the resolver builds an ordered candidate list and probes the filesystem (`[ -f ]` / `[[ -f ]]`) for each candidate, optional include, and override path before writing `data/asc/cache/hook/<key>.sh`. Warmup skips sourcing bodies; an existing cache entry returns immediately.

The idea asks whether loading one path inventory once per cold batch can replace many of those probes. Inventory build/load may cost more than the savings, especially for the current small post-init batch. Correctness (identical cache keys and file contents) comes before any speed claim.

## Scope / non-goals

**In scope**

- Evaluate the accepted flat inventory format in a disposable fixture.
- Measure cold post-init warmup and a larger synthetic cold batch with and without inventory-assisted probes.
- Prove cache output parity (keys + file contents) against today's resolver, including overrides, opt-inc, Git-ignored locals, symlink-to-file vs dangling/dir, and post-write churn.
- Keep filesystem checks as the fallback wherever inventory coverage or freshness is not established.

**Out of scope (this plan)**

- Redesigning sync, content identity, or conflict rules for tree-driven upgrades.
- Changing hook cache key format, candidate generation, or override mapping.
- Making the indented browse tree the authoritative membership index.
- Splitting core/instance tree files as a prerequisite for the experiment.
- Claiming a permanent resolver redesign before the gate below passes.
- Restoring or inventing `make asc-cache-warmup` / `asc_cache_warmup.sh` (post-init comments mention them; they are not current pivots).

## Observed baseline (verify before coding)

| Piece | Location / behavior |
|---|---|
| Tree writer | `asc/instance/tree/write.sh` runs during `f_instance_init` and can also be invoked separately via `make tree-write`. |
| Active snapshot | Indented hierarchy from `git ls-files --cached --others --exclude-standard`, ASC extension ignore, synthetic `.git/hooks/` append |
| Sibling snapshot | `data/asc/cache/not-gitignored.tree.txt` (same inventory, no ASC ignore filter) |
| Warmup caller | `asc/instance/post_init.hook.sh` — instance start/stop/setup phases plus ownership/perms over `$ASC_APPS` or `app` + `instance` |
| Resolver | `asc/core/hook.manual-inc.sh` — `f_hook_cache_key`, miss path `-f` probes, opt-inc, `f_hook_resolve_source_path`, `-w` skips sourcing |
| Historical timing | One instrumented run reported 24.94 s for hook warmup. That run predates changes to cache hits and candidate generation, so collect a new baseline. [Reinit performance](../10/02-reinit-performance.md) |

Coverage gaps of today's active tree vs resolver needs: Git-ignored locals (often overrides), freshness after init, live `-f` semantics vs snapshot existence, and indented paths that need reconstruction before set membership.

## Accepted experiment format

Use one full path relative to the project root per line in a temporary
inventory. A trailing `/` marks a directory. Other records represent paths
that satisfy the resolver's regular-file test. Escape backslashes, newlines,
carriage returns, and tabs as `\\`, `\n`, `\r`, and `\t` and preserve literal
spaces. Decode entries before lookup. Directory records provide context and
cannot satisfy a regular-file lookup. Use `data/asc/active.tree.txt` as the
indented browse view. The experiment uses a single inventory in disposable
storage. A persistent path and core/instance ownership are future decisions.

### Correctness contract

1. Preserve candidate generation, ordering, override and optional include
   resolution, cache keys, and cache file bytes. Build and load the inventory
   once, on the first miss in the batch, so a batch of hits does neither.
2. Use membership to answer a regular-file probe only inside a completely
   enumerated scope that stays stable from enumeration through the lookup.
   Enumerate resolver-visible filesystem paths, including Git-ignored files
   where the experiment claims coverage. The existing Git-filtered writer's
   output alone cannot establish completeness, even just after init.
3. Use the live probe for both hits and misses when the path is outside proven
   coverage, the inventory is missing or malformed, or freshness is uncertain.
   Give ignored paths, symlinked directory traversal, and failed enumeration
   the same fallback whenever the producer cannot prove full coverage. An
   isolated stable fixture can establish coverage for the prototype. Exercise
   fallback by adding and removing files between enumeration and a lookup in
   a fixture marked for invalidation. A later or standalone batch uses live
   checks unless it establishes a fresh inventory for its own run.

### Acceptance gate

- **Parity.** All tested cache key sets and file bytes match the live resolver
  from the same fixture state, including fallback cases. A single mismatch stops
  the experiment until its cause is understood and corrected.
- **Speed.** Run 10 paired baseline and prototype trials of the current
  post-init warmup batch in disposable storage, alternating which variant runs
  first. Reset only the fixture's hook cache before each cold trial and hold
  discovery state fixed. Include all inventory generation or refresh and load
  cost along with candidate resolution, fallback probes, and cache writes. If
  the prototype changes the existing snapshot writer, start both timers before
  the writer so both include the shared work. Require a reduction of at least
  10% in median end-to-end cold time and a win in at least 8 of 10 pairs.
  Also record the distinct key count, live probe count, and fallback
  count. A larger synthetic batch can identify a break-even point.
- **Warm path.** Run an all-hit batch separately and verify zero inventory
  builds and loads. Keep timing instrumentation separate from any probe-count
  instrumentation that affects elapsed time.

Advance toward a lasting change only when all three checks pass and a real
warmup batch can establish coverage and freshness under its normal operating
conditions. A win limited to the synthetic batch leaves the production change
deferred.

## Experiment surfaces

| Area | Paths |
|---|---|
| Inventory | Temporary fixture inventory for the experiment. Review any coupling to `asc/instance/tree/write.sh` after measuring. |
| Warmup batch | `asc/instance/post_init.hook.sh` for the batch definition. |
| Resolver miss path | `asc/core/hook.manual-inc.sh` for the prototype's membership checks. |
| Ordering | `asc/instance/instance.inc.sh` writes the browse tree before post-init. |
| Tests / docs | `asc/test/core/hook.test.sh`; `data/asc/README.md`; this plan + source idea |

## Risks to measure

- Frequent fallback or expensive enumeration may erase the savings on the
  post-init workload. Record where the probes and time are spent.
- A stable fixture can demonstrate parity and speed. A lasting design also
  needs a credible way to establish stable, complete coverage during real init.

## Suggested execution waves

### Wave 0 — Review decisions (docs only)

- [x] Accept flat membership records and keep the indented browse view.
- [x] Define the parity, speed, and warm-path gate.
- [x] Define the paired measurements and fixture isolation.

### Wave 1 — Measure only

- [ ] Instrument or sample cold post-init `-f` probe counts and wall time on a clean cache.
- [ ] Measure a larger synthetic set of distinct cold `hook -w` lookups.
- [ ] Measure an already-warm batch (baseline: inventory must stay off the hit path).
- [ ] Record results in this plan; stop if the probe cost is clearly tiny vs inventory build.

### Wave 2 — Offline oracle

- [ ] Build a fresh flat inventory from resolver-visible paths in the fixture.
- [ ] For recorded candidate/opt-inc/override paths, compare inventory answers to live `-f`.
- [ ] Record where inventory answers are conclusive and where live fallback is required.

### Wave 3 — In-process prototype (only if Wave 2 looks promising)

- [ ] In the disposable fixture, load the set once on the first miss and apply the coverage and fallback contract.
- [ ] Verify exact cache parity, then run the paired cold and warm measurements.
- [ ] Record the evidence and pass or fail against the gate in this plan.

### Wave 4 — Follow-ups (separate, optional)

- Core/instance derived views, sync/content identity, or broader resolver redesign — only if still justified after Wave 3.

## Verification notes

- Use a disposable checkout with its own generated state for both runs.
- Cover variant ordering, overrides, optional includes, Git-ignored locals,
  added and removed paths, symlinks to files, symlinks to directories, paths
  through symlinked directories, and dangling links. Round-trip path records
  with spaces, backslashes, tabs, and line breaks.
- Exercise missing, malformed, and invalidated inventories and a later batch
  without a fresh inventory.

## Linkage

- Idea stays exploratory; this plan is the dated work record for review and measurement.
- The review records the experiment design. Implementation and evidence belong
  to the execution waves.
