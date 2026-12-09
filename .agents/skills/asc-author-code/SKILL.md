---
name: asc-author-code
description: "Use when creating, modifying, proposing, or reviewing ASC code in this project, including shell actions, includes, hook calls and implementations, tests, YAML contracts, and code examples."
---

# Author ASC code from its maintained conventions

Treat builder templates and applicable anti-pattern records as required working
references throughout the task. Do not substitute remembered conventions or a
convenient neighboring implementation for reading these sources.

All paths below are relative to the project root containing `asc/bootstrap.sh`,
not to this skill directory. Run ASC commands from that project root.

## Source of truth

- `README.md` **is the most authoritative source of truth describing how things should be, and how they should work**. This is true in the ASC upstream ("mother") repo **and** in other projects using ASC.
- `README.asc.md` is the copy of the main `README.md` from ASC upstream ("mother") repo meant to travel to every ASC project instances (projects using ASC). It will be copied *as is* in each project's "dev stack" repo.

## Start with the subject

Choose the concrete subject being acted on. For an instance accessibility
test, name the pivot `a11y-test` and place its action at
`scripts/asc/extend/a11y/test.sh`. Add an object directory when it groups
related actions under that subject. Carry the subject into related docs and
sidecars where their contracts allow it.

The usual Make name is `$subject-$action` or `$subject-$object-$action`.
Check the discovered mapping for an existing entry point. Shortcuts and
collisions can affect the Make name. For a hook implementation, follow
the subject, action, and variants selected by its caller. Preserve
established names when the task only adds a related scope. See the
[subject-oriented convention](../../../README.asc.md#subject-oriented-convention)
and `docs/anti-patterns/asc/abstract_subject_names.md`.

## Upstream changes

In a project instance, prefer a supported local override for a project-specific
change to an upstream-synced file; make a reusable upstream change in the
mother when that is the task. Inspect the selected caller and current resolver
before choosing a counterpart: `hook` and autoload / `hook_ms` do not all
necessarily use the same root. An override is a replacement, not an additional
lookup candidate. Verify the selected behavior and upgrade persistence. See
`docs/anti-patterns/general/upstream_synced_edits.md` and the instance's
`scripts/asc/override/README.md` when available.

## Shell files

README holds bootstrap, Bash 4, `$PROJECT_DOCROOT`, the naming prefixes
(`f_`, `p_`), include extensions, and the generated files that must not be
hand-edited (`.env`, `data/asc/globals.sh`, `data/asc/pivots.mk`,
`data/asc/cache/*`). `global.vars.sh` in an active directory is source.

A `*.sh` file in an active directory is an action. After the `.sh` suffix is
removed, a name that still contains a dot is not an action. Helpers use a
second extension: `*.hook.sh`, `*.inc.sh`, `*.opt-inc.sh`, `*.manual-inc.sh`,
`*.make.sh`. A helper that only one hook calls stays in that hook file.

For function inputs, prefer positional arguments assigned to local `p_` variables
over exported mutable variables. Preserve existing public and hook contracts;
coordinate callers and hooks when migrating one. See
`docs/anti-patterns/asc/shell_function_parameters.md`.

Before adding a function, search `scripts/asc/extend/<subject>/<subject>.inc.sh`,
then `asc/extensions/*/*.inc.sh`, then `asc/core/`. Call another action as
`scripts/asc/extend/<subject>/<action>.sh`.

Prefer direct variable expansions, local path assignments, and simple shell
conditions over helper functions. Multiple callers alone do not justify
extraction. A new helper must encapsulate substantial behavior beyond naming
the expression it replaces. That is `shell_function_existence.md`.

### Conditions and errors

Use a short-circuit guard for a single simple condition or command and one
resulting action: `[[ condition ]] && action` when true triggers the action,
or `command || action` when failure triggers it. For fatal errors in a fully
bootstrapped ASC context, the usual action is `throw` with a diagnostic naming
the failed operation and relevant context. Break a long diagnostic onto the
next line with `\`. Use `[[ ... ]]` (or another actual test command) for file
and value predicates; a bare `-f` is not a Bash test.

Use `if` / `elif` / `else` for multiple branches, multiple actions, or when
the control flow or status is clearer that way. `a && b || c` also runs `c`
when `b` fails; do not use it as an if/else substitute. A false `[[ ... ]] &&`
guard returns nonzero: do not accidentally make it a function's final status
or change behavior under `set -e`. Consider pipelines, subshells, traps, and
the caller's status handling before rewriting. Calling a shell function as the
left side of `||` can suppress `errexit` inside that function, so inspect its
body and test its failures before putting it in that position.

Classify feedback by category. Any older blanket “stdout → notice, stderr →
throw” wording in `docs/anti-patterns/asc/shell_conditions.md` Correct §3 is
superseded by that record’s category table and by this list:

| Category | Prefer |
|---|---|
| Bootstrapped stdout human feedback (continuation; hooks OK) | `notice "…"` |
| Fatal diagnostic (exit current shell; `throw` available) | Quoted `throw "…"`; `throw "…" N` when status is not 1 |
| Recoverable stderr then `return` | Consider `error` and propagate its status after site-by-site review |
| Nonfatal warning / skip; continuation intended | Use `error` for stderr or `notice` for other human feedback; discard unnecessary feedback |
| Machine / protocol / generated | Retain direct `printf` / redirects; do not use `notice`, `error`, or `throw` |
| Prompts / interactive UI | Retain direct shell I/O |
| Pre-bootstrap / incomplete load | Context-appropriate direct path until utils load |
| Notice/error output hooks; `hook()` dispatcher errors | Retain direct output / stderr+`return` (avoid recursion) |

`error` dispatches instance pre/main/post error hooks and returns the effective
`$p_code`; its default `printf` handler writes to stderr. `throw` calls `error`
and exits with its status. Inputs are positionals assigned to local `p_` vars:
diagnostic (`$p_args`), status (`$p_code`), level (`$p_lv`), handler
(`$p_handler`), and variant names (`$p_variants`). Optional `ASC_ERROR_HANDLER`
applies only when `$p_handler` is empty. Sourced hooks may mutate `$p_code` via
dynamic scope. After hooks, invalid or zero `$p_code` becomes status 2. Handle
the nonzero return explicitly when cleanup or propagation is needed, for example
`error "…" || return $?`. When feedback is nonfatal, handle the status so
execution continues, including under `set -e`. Account for conditional-call
suppression inside functions. Review consumers and hook effects before changing
or discarding feedback. Preserve documented statuses, cleanup, and required
postconditions. Keep protocol output, prompts, dispatcher hooks, and
pre-bootstrap paths on their appropriate direct paths. Capture a command's
status directly when needed.

The extension ignore file is the project-root `.asc_extensions_ignore` and the
variants listed in `f_asc_extensions_ignore_filepath`.
`scripts/asc/override/.asc_extensions_ignore` is not one of them (legacy path).

Directories replaced on upgrade are the list in `asc/core/upgrade.sh`.

`*.manual-inc.sh` is explicit source only. Loaders never derive it.
`private-inc` is not a suffix. `asc/core/utils/` is not a caller or hook
directory.

Ship the smallest change that still works. Do not add an include with no
caller, and do not make an include eager when only one action or hook needs
it. Do not copy a third-party library into `asc/vendor/`, contrib, or extend.
Delegate it to a host installer. README (Vendor) names the exceptions already
in `asc/vendor/`.

Do not add `gap.entity.yml` or `gap.able.yml` in this core tree.

A harness is one generic `$subject-$action` that makes a `hook_ms` call. The
tool's extension supplies the hook implementation. Do not add a second make
pivot, entity, or able for that tool, and do not score entry points. Place
that hook implementation in `scripts/asc/contrib/asc/$extension/` unless the
tool belongs in almost every instance, then `asc/extensions/$extension/`.
Another vendor: `scripts/asc/contrib/$vendor/`. One project:
`scripts/asc/extend/`. Rank is `f_hook_ms_measure` in
`asc/core/hook.manual-inc.sh`.

When an abstract namespace delegates to a tool or backend, trace each public
action through dispatch and classify its implementation by owner. Keep
backend-specific commands, data formats, dependencies, and lifecycle logic in
that backend extension; the generic action exposes the contract and dispatches
its hook. Verify an alternate backend can be selected without loading or
invoking the first backend, and check the no-implementation behavior. Do not
move a tool-specific function into the abstract namespace for convenience.

Before proposing selection logic or a core hook extension, check whether existing
`hook_ms` variants already express the needed distinction. Pass variant variable
names to `-v` and preserve normal unqualified fallback, combinations, ranking,
and overrides unless the task explicitly requires different behavior. If normal
behavior is insufficient, identify the concrete unmet requirement before proposing
a change to core.

## Before writing code

1. Read the relevant concepts, scope, and naming conventions in `README.md`,
   plus `.editorconfig` for the files being changed.
2. Read the anti-pattern catalog before choosing a shape. The maintained
   catalog is `docs/anti-patterns/` in the ASC tree being edited.
   When that directory is absent, read `$reg_val/docs/anti-patterns/`
   after `f_host_registry_get asc_mother_repo_path`. When `$reg_val` is empty,
   use `$HOME/Documents/asc` if that tree contains `asc/bootstrap.sh`.
   Records that exist in the tree being edited still apply. Read each record
   whose `globs` match a file you will add or change: `general` for formatting,
   `asc` for shell and YAML, and other groups when relevant. Include new
   records added since this skill was written. If neither catalog can be read,
   stop and name the missing path. Do not skip the records and continue.
3. List and read matching templates under `asc/extensions/builder/subject/`,
   including relevant subdirectories. Select the shape before creating a file.
   Do not paste those templates, or the anti-pattern records, into the reply.
   When the workspace root is not the tree being edited, resolve that tree
   with `f_host_registry_get asc_mother_repo_path` after `. asc/bootstrap.sh`.
   The path is `$reg_val`. When it is empty, use `$HOME/Documents/asc` if that
   directory contains `asc/bootstrap.sh`.

   | Intended code | Template |
   |---|---|
   | Action entry point | `action.tpl.sh` |
   | Optional include | `subject.opt-inc.tpl.sh` |
   | Justified eager include | `subject.inc.tpl.sh` |
   | Abstract hook call | `abstract_hook_call.tpl.sh` or `abstract_hook_call_with_pre_post.tpl.sh` |
   | Test registration/group/case | Inspect `core.hook.tpl.sh`, `test_group.tpl.sh`, `core/`, and `{test_suite}/` |

## While implementing

- Follow the selected template closely: structure, shebang, spacing, docblocks,
  naming, and relevant bootstrap/hook conventions. Fill placeholders with
  task-specific content; retain only meaningful sections and dependencies.
- Apply the anti-patterns when choosing actions, functions, includes, and hook
  calls. Each addition must justify its existence. Prefer direct code to trivial
  wrappers and optional loading to unnecessary eager loading, as prescribed.
- Retain a source/include only when this file uses it or its required side
  effects. A source line in a sibling is not evidence that this file needs it.
- Adapt existing code within the requested scope; do not refactor unrelated
  files or third-party code to make the entire tree match.
- If no template fits, inspect the closest template and a working implementation
  of the relevant contract. Explain material departures instead of silently
  inventing conventions. Do not create a template or framework just for this task.
- TODO examples are not established syntax. The record's description still
  binds. The "Correct example" is the form to write. The "Anti-pattern example"
  is the form to refuse. Do not invent the missing example or copy a stale
  identifier. If a template and a record disagree, stop and say which lines
  disagree.
- Resolve other conflicts using user instructions, README definitions, and the
  actual runtime contract. Raise an unresolved material conflict with the user.
- Editing existing code still follows the matching records. Reshape a file
  onto a template only when the task is to change its shape.
- Recheck sources when scope or file types change. After context loss, reload
  relevant sources before continuing edits.

## Before delivering

Review the actual diff or proposed code against the selected templates and every
applicable record read. Which new functions can be replaced by direct
expressions without losing substantial behavior? Remove those before delivery.
Correct other violations introduced by this work, check that no template
placeholders remain, and run checks appropriate to the change.
A syntax check of this skill is not evidence the function rule holds. After a
change to this guidance, replay a small representative shell task in a fresh
agent session and read the functions it created.
Support runtime claims with `make core-test`, a file under `asc/test/`, or the
action under test, actually executed, and report its result. Static inspection
or syntax checks alone do not prove runtime behavior. Unrun stays unverified.

When adding shared filesystem paths, follow
[path naming for docs/ and data/](../../../docs/specs/asc/documentation.md#path-naming-for-docs-and-data):
plural document categories under `docs/`; singular subject pivots under
`data/`; role-based names deeper in. Do not rename existing producer paths for
spelling alone.

When editing test-archive writers or readers under `asc/test/`, follow the
distributed [test archive specification](../../../docs/specs/asc/test-archive.md).
Until the proposed layout ships, preserve the observed flat
`data/test/result/$batch_slug/` behavior unless the task explicitly implements
the cutover. Browser summaries under `data/test/result/$kind/…` are a separate
layout. Do not link installed skills to mother-only `docs/plans/` paths.

Briefly report the templates/records used, validation performed, and unresolved
departures. Reading guidance once does not replace this final comparison. Apply
this workflow to code written by delegated agents too.
