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

When describing test archives, distinguish **observed** batch paths
(`data/test/result/$batch_slug/`) from the **proposed**
`local|$remote_id/$scope/$test_suite_or_slug` contract under the singular pivot
`data/test/result/` in
[30-test-result-env-isolation.md](../../../docs/plans/2026/11/30-test-result-env-isolation.md)
and any matching escaped README proposals. Do not treat the workflow table’s
older `$scope/$test_filename.md` sketch as the batch writer’s layout.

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
