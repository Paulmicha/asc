# Gates, next-steps, and mature ASC entry points

Status: open idea  
Created: 2026-11-10  
Related migration: [docs/plans/2026/11/10-changelog-refactor.md](../../../plans/2026/11/10-changelog-refactor.md)

## Question

Are `gates*.yml` and the generated / human next-steps files still the right surfaces for authorizing and prioritizing agent work in ASC? What problem do they solve today, and how should that relate to:

- mature `$subject` / `$object` / `$action` entry points and Make pivots
- the [DSL interpreter plan](../../../plans/2026/09/22-make-ds.md)
- agent tools (hooks, contrib implementations, desktop vs headless)

This idea is **not** an implementation go-ahead. The changelog → `docs/plans/` migration only retargets broken paths; it does not assume the current scanner or gate model is the long-term design.

## What the README settled on 2026-11-28

The [workflow](../../../../README.md#workflow) keeps dated plans and describes
next-steps sync as a follow-up phase. `docs/plans/` is the established home
for work records. The phase does not depend on a particular queue or scanner.

The tracked files in the mother still include `gates.core.yml`,
`SPECIMEN.gates.yml`, and `NEXT_STEPS*.md`. The README raises
`data/next-steps/**/*.yml` as a possible successor. Retention, Git tracking,
generator retirement, and any runtime connection between a gate and a worker
remain open.

## Why separate this from the docs-tree migration

Moving dated notes out of `docs/plans/` forces path maintenance in gates rows, next-steps lists, and `@see` comments. That mechanical work must not quietly redesign approval, lane classification, or queue generation. Those are product questions about ASC’s agent workflow.

## What to explore later

1. **Need:** Which failures appear without gates / next-steps (lost approvals, duplicate work, unclear authorization)?
2. **Overlap:** What already belongs in README, plans’ own status lines, Make entry points, or agent skills?
3. **Scanner coupling:** Today `asc/doc/next_steps.sh` classifies notes by status-cell wording under a scanned directory. Should that continue, move, or shrink once plans live under `docs/plans/`?
4. **Gates shape:** Keep YAML approvals, replace with another store, or fold go-ahead into entry-point / DSL / agent-tool contracts?
5. **Instance variants:** How `gates.$INSTANCE_TYPE.yml` and `NEXT_STEPS*.md` should behave across mother vs client instances after docs layout changes.

## Known follow-up after the docs/plans migration

The [scanner](../../../../asc/doc/next_steps.sh) still defaults to `docs/plans/`,
so it misses the dated notes now under `docs/plans/`. Choosing a new default
or retiring the scan belongs here, alongside any lane or classification change.

## Non-goals for this idea file

- Migrating `docs/plans/` files (see the related plan).
- Extracting ADRs from historical notes.
- Rewriting the root README’s ASC concept sections.
- Running next-steps or gates as part of the docs-tree move.

## Outcome when ready

A short decision or plan that either (a) keeps gates + next-steps with a clarified contract, (b) replaces them with named successors tied to entry points / DSL / agent tools, or (c) retires parts of the model with an explicit migration for instances.
