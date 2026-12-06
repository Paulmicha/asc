# Speed up opt-inc resolve via a shared helper

Status — idea for discussion

Could ASC make lazy `*.opt-inc.sh` loading cheaper and clearer by collapsing
the always-run caller block into one helper such as `f_asc_opt_inc_resolve`,
and later sharing that resolve path with hook seeding? The win may come from
fewer repeated probes and less duplicated override-aware sourcing logic, not
from changing which files are eligible. Parse cost of large opt-inc bodies is
a separate concern already covered by earlier lazy-include plans.

## What ASC does today

Two independent loaders can source the same double-extension files. Neither
is a third registry such as `ASC_OPT_INC`.

**Caller opt-inc** lives inline at the tail of `asc/bootstrap.sh`. It runs on
every `. asc/bootstrap.sh`, including warm re-entry when `ASC_BS_FLAG` is
already 1. Interactive bootstrap with no `BASH_SOURCE[1]` is a no-op. When a
caller exists, the block derives subject and action paths, classifies
`$subject/$object/$action` via discovered object pairs, builds up to two
candidate `*.opt-inc.sh` paths, then for each existing file runs
`f_autoload_override`, optional `eval` of override reaction code, and
sources the remaining path. Nested `$extension/$subject/$action.sh` stays
2-level (Pick A): caller-dir subject opt-inc only; it does not load
`$extension/$extension.opt-inc.sh`.
[Bootstrap](../../../../asc/bootstrap.sh) ·
[Caller opt-inc tests](../../../../asc/core/tests/caller_opt_inc.test.sh)

**Hook-seeded opt-inc** derives colocated candidates from each matched
`*.hook.sh` through `f_hook_opt_inc_append_candidates`, prefers an override
via `f_hook_resolve_source_path`, writes `. $src` lines into the hook cache
on miss, and sources them unless `hook -w` warmup. `hook_ms` uses
`f_hook_source_opt_incs_for_path` for the single winning path. Dry-run
`hook -t` never seeds or sources.
[Hook resolver](../../../../asc/core/hook.manual-inc.sh)

Observed cost shape for this idea (not a measured claim):

| Path | When it pays | Typical work |
| --- | --- | --- |
| Caller block | Every bootstrap source with a real caller | Path derivation, `f_asc_objects_has_pair` for 3-level callers, `-f` probes, override helper, `.` of matches |
| Hook seeding | Cache miss (and ad hoc `hook_ms`) | Per matched hook: candidate `-f`, override `-f`, append or source |
| Make wrap + action | Two processes | Caller opt-inc runs in each; wrap and action see different `BASH_SOURCE[1]` |

Caller and hook helpers already diverge slightly: action stem rules differ
(bootstrap strips one trailing `.sh`; hook action is the stem before the first
`.` after stripping `.hook.sh`), and override helpers are not the same
function. Unification must preserve those contracts or change them
deliberately with tests.
[Lazy opt-inc plan caveats](../../../plans/2026/09/11-lazy-opt-inc-and-entry-point-extraction.md)

## Bootstrap orientation (working tree)

Uncommitted edits in `asc/bootstrap.sh` sketch replacing the inline always-run
block with a single helper. An earlier sketch used:

```bash
f_asc_opt_inc_resolve || throw \
  "TODO error message"
```

That bare `fn || throw` shape is **not** the unquestioned extraction target.
Observed Bash contract: calling a shell function on the left of `||`
suppresses `errexit` inside that function, including commands in opt-in
includes it sources. Today's **inline** loader under a `set -e` caller stops
when a sourced opt-inc fails; an extracted helper invoked as left-of-`||`
can let the caller continue after the same failure. Align with ASC
author-code conditions/errors guidance: do not use `a && b || c` as if/else;
inspect a function body before putting it left of `||`.

Safer call shapes to evaluate before extraction lands (open design constraint):

- Capture status, then `[[ $status -eq 0 ]] || throw …` (or `if` / explicit
  check) so the helper itself is not left of `||`.
- Keep the loader inline under `set -e` if extraction cannot preserve stop-on-
  include-failure for `set -e` callers.

The bootstrap TODO now notes that pitfall. The comment still sits above the
current caller opt-inc implementation and leaves derivation, Pick A,
override-aware sourcing, and tests as the behavior to preserve. Proposed:
treat extraction as an API and speed discussion, not a request to change
eligibility rules or weaken failure behavior in the same step.

## Proposed direction

1. **Extract first.** Move today's caller logic into `f_asc_opt_inc_resolve`
   (or a similarly named core helper) with the same inputs: optional explicit
   caller path for tests, otherwise `BASH_SOURCE[1]` relative to the bootstrap
   frame. Keep silent success when there is no caller. Preserve stop-on-
   include-failure for `set -e` callers (do not land bare `fn || throw` until
   that contract is settled). Decide separately when `throw` is warranted
   (malformed caller path vs missing optional files).
2. **Measure the resolve path.** Instrument cold and warm `. asc/bootstrap.sh`
   for a 2-level and a 3-level entry point, and a second source in the same
   shell. Count `-f` / override probes and wall time for the caller block alone,
   distinct from kernel / `ASC_INC` parse cost.
3. **Look for cheap wins that keep semantics.** Candidates to evaluate, not
   commit to: memoize "already sourced this opt-inc path in this shell"; skip
   redundant subject/action when paths collide earlier; share one override
   resolve helper between caller and hook seeding; optionally answer existence
   checks from a proven path inventory during hook warmup only.
4. **Optional later share with hook seeding.** Reuse candidate derivation where
   rules truly match. Do not force `$subject/$object` classification into hook
   paths, and do not invent a third loader.

## Relation to active-tree hook-cache presetting

The [active-tree hook-cache presetting idea](02-active-tree-hook-cache-presetting.md)
asks whether one path inventory can answer cold `hook -w` filesystem probes,
including opt-inc candidates on the miss path, without changing cache keys or
resolution order. That experiment is about warmup probe volume.

This idea is about the opt-inc **implementation**: extract the caller block,
clarify failure semantics, and reduce repeated resolve/source work on ordinary
bootstrap. Overlap exists only if inventory-assisted `-f` answers are later
wired into a shared resolve helper. Correctness gates stay separate; neither
idea should wait on the other unless measurement shows the same bottleneck.

## What an experiment would need to show

1. After extraction, caller opt-inc behavior matches today's tests and the
   documented 2-level / 3-level / interactive cases, including overrides and
   subject/action dedupe.
2. A measurable reduction in time or probe count for the caller resolve path on
   warm re-entry and on `make`'s wrap-plus-action double bootstrap, without
   shrinking which helpers the action sees.
3. If hook seeding shares code, seeded cache file contents for representative
   hooks remain byte-identical for the same cold tree, including warmup
   (`-w` still skips sourcing in that process).
4. If inventory-assisted probes are tried here, apply the same coverage and
   freshness fallback rules as the hook-cache presetting experiment; do not
   treat today's indented `data/asc/active.tree.txt` alone as authoritative.

## Non-goals

- Demoting more eager `*.inc.sh` bodies into `*.opt-inc.sh` (that remains the
  lazy-include plans' job).
- Adding `ASC_OPT_INC` or globbing every `*.opt-inc.sh` under a subject.
- Changing Pick A for nested extension entry points in the same step as
  extraction.
- Rewriting hook cache keys, stamp invalidation, or post-init warmup batches.
- Claiming a speedup from extraction alone without before/after numbers.

## Open questions

- Should `f_asc_opt_inc_resolve` only replace the bootstrap caller block, or
  also absorb `f_hook_opt_inc_append_candidates` / `f_hook_source_opt_incs_for_path`?
- When should resolve `throw` versus return success with nothing sourced?
- How should the extracted call preserve inline-loader failure behavior for
  `set -e` callers: status return + explicit check, keep inline under
  `set -e`, or another shape that does not suppress `errexit` inside the
  helper and sourced opt-incs?
- Is in-shell memoization of sourced opt-inc paths safe given override swaps
  and intentional re-source patterns in tests?
- Do caller and hook override helpers need semantic alignment before any shared
  helper lands, or should sharing preserve today's per-loader mapping?
- Is the dominant cost probe volume, override helper work, object-pair lookup,
  or sourcing large opt-inc files once found?
