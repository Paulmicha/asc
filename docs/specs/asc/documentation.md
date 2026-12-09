# ASC project documentation

Status: current

This specification defines a common documentation convention for ASC projects.
Projects can add categories and need not create empty directories or optional
files. The [ASC README](../../../README.md) remains authoritative for the meaning
and purpose of ASC concepts; instance-specific documentation belongs in its own
project.

Use Diátaxis to choose the reader's purpose (tutorial, how-to, reference, or
explanation). Directory names such as `docs/tutorials/` and `docs/howtos/`
are optional. Use the document homes below for shared ASC conventions.

Use the [README.asc.md](../../../README.asc.md) portable recap as general ASC
guidance, especially its
[Documentation](../../../README.asc.md#documentation) and
[File structure](../../../README.asc.md#file-structure) sections.

## Organize by subject

Use the same concrete subject in prose, skills, and technical references.
For an ASC action, identify its subject, any object that groups related
actions, and its action name. Once you choose a document's purpose, carry
the relevant subject and object into its title and path where useful. A
guide can describe a whole subject or one operation within it.

For example, an instance could add an accessibility check with the pivot
`a11y-test`, the action `scripts/asc/extend/a11y/test.sh`, and a filesystem
sidecar under `data/a11y/test/`. A procedure could live at
`docs/how-to/a11y/test.md` in an instance that uses that collection. Reusing
`a11y` lets someone find the procedure, implementation, and results by the
same subject. These are illustrative paths. Follow the producer's contract
for actual sidecar paths, including target qualifiers.

When a guide refers to an existing action, use its registered entry point
and verified implementation paths. A shortcut can omit the subject from
the Make name, and a hook call can delegate to a different subject. See the
[subject-oriented convention](../../../README.asc.md#subject-oriented-convention).

## Document homes

| Path | Purpose |
|---|---|
| `README.md` | Introduce the project; the mother README defines ASC concepts and scope. |
| `AGENTS.md` | Entry point for agent instructions and pointers to applicable guidance. |
| `CHANGELOG.md` | Optional record of notable delivered changes, typically grouped by release. |
| `docs/README.md` | Optional map of the project's documentation and its authority. |
| `docs/ideas/YYYY/MM/DD-subject.md` | Exploration, questions, and rough proposals. |
| `docs/plans/YYYY/MM/DD-subject.md` | Task-specific work, progress, decisions, and verification. |
| `docs/decisions/YYYY/MM/DD-subject.md` | Significant decisions, their context, rationale, and consequences. |
| `docs/specs/subject.md` | Living specifications and technical reference for a subject. |
| `docs/specs/asc/subject.md` | Living specifications and technical reference for conventions shared among all projects using ASC. |
| `docs/guides/subject.md` | Optional task-oriented guidance; `how-to-subject.md` is also suitable. |

Choose the home by the document's primary purpose. A plan can include
requirements and decisions without requiring separate documents for every task.
Create a separate spec or decision record when the knowledge deserves a
longer-lived home. A guide should make its reader's goal clear near the start.

Dated records use the year and month directories and day-prefixed filename
shown above. Living specs and guides use stable subject names; subject
subdirectories can be added as they grow. Keep a document's path stable through
status changes so links and references continue to work.

## Path naming for `docs/` and `data/`

Guide **new shared paths** by what the name represents. Do not apply a blanket
singular-versus-plural rule at every depth, and do not rename an existing path
only for spelling consistency: producers, readers, ignore rules, and retained
evidence may depend on the current name.

| Area | Prefer | Examples |
|---|---|---|
| Document categories under `docs/` | Plural collection names | `docs/plans/`, `docs/specs/`, `docs/ideas/`, `docs/anti-patterns/` |
| Top-level pivots under `data/` | Singular ASC subject (or namespace) names | `data/test/`, `data/doc/`, `data/host/`, `data/log/`, `data/thread/` |
| Deeper segments under a `data/` pivot | Names that fit their role | Singular category such as `data/test/result/`; plural collection such as `data/doc/fonts/` |

Tracked top-level directories largely follow that split. Wrapper logs use
`data/log/` and thread records use `data/thread/`. Generated files in both
pivots are Git-ignored. Label intended and observed paths when they differ.

This guideline supports keeping the singular pivot `data/test/result/` (and
`data/test/frozen/`) while making instance and batch segments explicit. It does
not by itself settle segment order or require individual Markdown result files.
See the [test archive specification](test-archive.md).

## Status and authority

Place a clear status near the top when a document's lifecycle matters. The
following labels provide a common vocabulary:

- Plans: `draft`, `ready`, `in-progress`, `completed`, `abandoned`, `superseded`.
- Specs: `draft`, `current`, `superseded`, `retired`.
- Decisions: `proposed`, `accepted`, `superseded`, `rejected`.

A `ready` plan is prepared for review or execution; its status does not grant
authorization. Applicable gates or direct human instructions govern execution.
Keep completed plans as historical records in `docs/plans/`. A later decision
may supersede an earlier one. Do not infer a status merely from a document's
age or treat an old proposal as current behavior or permission to act. Existing
historical documents may use different status wording and need not be relabeled
without review.

Specs describe an enduring contract or current technical reference. Clearly
distinguish required behavior, observed implementation, limitations, and
proposed changes when they differ. Link related plans and update the relevant
spec when a delivered change alters its contract. A task's acceptance criteria
can remain in its plan. Markdown source documents are authoritative over any
derived index or status dashboard.

## Workflow and sidecars

The [README workflow](../../../README.md#typical-steps) gives a typical sequence.
Substantial work can iterate through ideas, specification and review, planning
and review, execution and review, then update issues, living docs, and next
steps as needed. For a quick one-shot, a plan and execution can suffice. Use
`docs/plans/` for dated plans in either workflow.

Keep durable requirements, decisions, and conclusions in the appropriate
Markdown document. Local transcripts, generated test output, and other
supporting files may live in `data/`. For data associated with an ASC action,
the README prefers paths following the action's scope. Its workflow table
sketches possible layouts for reviews, issues, and other sidecars. Consult the
actual producer and the instance's ignore rules before relying on a particular
path or tracking policy. The batch writer currently archives under singular
`data/test/result|frozen/$sut/$scope/$batch/` (SUT-qualified). The
[test archive specification](test-archive.md) documents that layout and its
limits; do not assume the workflow table’s `$test_filename.md` sketch is what
the writer writes. See also [path naming](#path-naming-for-docs-and-data).
Shared guidance installed into instances must not depend on mother-only
`docs/plans/` links.

For changes that migrate a shared action, data layout, or interface, follow
[Migrate a shared ASC contract](../../how-to/asc/migrate-a-shared-contract.md).
The installer refreshes this named shared guide without replacing other how-tos.

## Adoption and existing material

This convention is the shared documentation model, not a claim that every ASC
instance already has every file or has migrated its history. The mother
checkout's [completed migration plan](../../plans/2026/11/10-changelog-refactor.md)
records the move of dated legacy notes to `docs/plans/`; it did not migrate
other instances or implement all categories. Its retained
[legacy index](../../../CHANGELOG.md) preserves historical context.

The mother uses `docs/plans/` for dated work records. The next-steps
scanner defaults to that directory; its longer-term workflow is addressed by
the [gates and next-steps idea](../../ideas/2026/11/10-gates-and-next-steps.md).
