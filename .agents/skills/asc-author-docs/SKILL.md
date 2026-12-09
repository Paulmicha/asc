---
name: asc-author-docs
description: "Use when writing, editing, or reviewing ASC documentation, README proposals, changelogs, project instructions, or explanatory prose about ASC concepts."
---

# Write ASC documentation from its maintained concepts

Paths below are relative to the project root containing `asc/bootstrap.sh`.
Read the relevant README sections and `.editorconfig` before editing. The mother
README owns ASC concepts and scope; report material inconsistencies instead of silently
redefining concepts in another document. Label proposed behavior as proposed and
verify paths before describing them as existing implementations.

For ASC project documentation conventions, read and follow the local
[documentation specification](../../../docs/specs/asc/documentation.md).
It defines document homes, lifecycle status, path naming for `docs/` and
`data/`, and authority across ASC projects; apply it without assuming that an
instance has already migrated its existing files. If the specification is
unavailable, report that limitation.

Prefer plural collection names under `docs/` and singular subject pivots under
`data/` for **new** shared paths. Within a data pivot, name segments for their
role. Do not rename an existing path only for singular/plural consistency.
See [path naming](../../../docs/specs/asc/documentation.md#path-naming-for-docs-and-data).

When describing test archives, follow the distributed
[test archive specification](../../../docs/specs/asc/test-archive.md)
(observed vs proposed under `data/test/result|frozen/`). Do not treat the
workflow table’s older `$scope/$test_filename.md` sketch as the batch writer’s
layout. Do not link installed guidance to mother-only `docs/plans/` paths.

## Write around the subject

Use the same concrete subject in prose, document titles, paths, and skill
guidance. Choose the document collection by reader purpose, then name the
document for the subject or operation it covers. For example, a procedure
for an instance's `a11y-test` action could live at `docs/how-to/a11y/test.md`
where that collection is in use.

Preserve the `$subject-$action` or `$subject-$object-$action` grammar for new
scoped names. Use the registered name for existing entry points and link to
the current implementation or sidecar contract where it helps the reader.
See [Organize by subject](../../../docs/specs/asc/documentation.md#organize-by-subject).

## Upstream-synced documents

For instance-specific changes to upstream-synced documents, prefer a separate
local counterpart rather than editing a file that an upgrade replaces. The
README illustrates `scripts/asc/override/docs/`, but verify the current
installer and reader before treating that path as an automatic override: this
ASC source tree's installer does not reapply documentation counterparts, and
an upgrade uses the selected upstream tree's installer, which may differ.
Preserve local guidance in an instance-owned location and make its use explicit
when no supported mechanism exists. See
`docs/anti-patterns/general/upstream_synced_edits.md`. Reusable upstream
changes belong in the mother when authorized.

## Source of truth

- `README.md` is written by a human (agent edits are wrapped in `<proposal...>`tags, see "README proposals" below), and **it is the most authoritative source of truth describing how things should be, and how they should work**. This is true in the ASC upstream ("mother") repo **and** in other projects using ASC.
- `README.asc.md` is the copy of the main `README.md` from ASC upstream ("mother") repo meant to travel to every ASC project instances (projects using ASC). It will be copied *as is* in each project's "dev stack" repo.

## README proposals

This section applies only to the ASC mother repository's main README. Other ASC
project instances set their own rules for their main README.

Preserve human-written README text. Unless the user explicitly authorizes a
direct rewrite, put proposed wording beside the relevant passage inside escaped
`&lt;proposal-YYYY-MM-DD&gt;` and `&lt;/proposal-YYYY-MM-DD&gt;` delimiters, using
today's date. Leave a blank line above and below each delimiter in the source.
Make the nearby explanation clearer or shorter; use one example per idea.
Keep detailed plans in the appropriate docs or changelog, rather than expanding
README proposals into implementation inventories or creating alternate READMEs.
Do not add a README sibling, a `.diff`, or a changelog whose only purpose is
to stand in for a README edit. Raw `<proposal-…>` tags are HTML; GitHub hides
them. Keep the tags escaped.

## Vocabulary and notation

- Use self-explanatory English labels and established ASC tokens or synonyms.
  Reply in the user's language while keeping ASC tokens unchanged. Suggest a
  clearer name when useful; rename existing concepts only within the task scope.
- In prose, distinguish a hook call from a hook implementation.
- Use `$` for conceptual placeholders such as `$subject`, `$object`, `$action`,
  `$subject-$action`, `$subject--$predicate--$object`, `$entity`, `$field`,
  `$extension` (or `$ext`), and `$vendor`. That prefix is not a make target
  and not a pivot name. Actual names such as index, extract, relate, research,
  and run-agent have no `$` prefix. Preserve real shell-variable syntax, such
  as `$HOME` and `$1`, when explaining shell expressions.
- English is the pivot natural language for labels (README, Overarching goal).
  Do not put another project's language policy in this tree.
- Keep instance-specific facts and policies in their owning instance. Link to
  maintained definitions and contracts instead of duplicating implementation
  inventories in skills.

For ASC code examples, also follow
[asc-author-code](../asc-author-code/SKILL.md). Before delivering, check terminology,
links, proposal formatting, and the distinction between planned and verified
behavior. Record durable lessons when relevant; do not create rule or changelog
edits merely to satisfy a per-step update ritual.
