# Git workflow and native hooks

| Field | Value |
|---|---|
| Date | 2026-12-02 |
| Status | Idea for discussion |
| Related plan | [02-git-workflow-and-native-hooks.md](../../../plans/2026/12/02-git-workflow-and-native-hooks.md) |
| Scope | ASC Git workflow operations, native Git hook dispatch, and the WIP rename of the README TOC listener in the mother checkout. |
| Evidence | Static inspection; the proposed workflow and its runtime behavior have not been validated. The stub and TOC-move files landed in commit `3bc11b4` (no longer merely uncommitted). |
| Later decision | Native listeners use `*.git-hook.sh` via `hook -c 'git-hook.sh'`. The ASC `commit` pivot prepares `GIT_MSG` for local push preparation and review (`pre_commit.hook.sh`), separate from native events. Re-run `make git-write-hooks` / init to upgrade installed wrappers; rename other `$name.hook.sh` native listeners. See the related plan; paths below describe the 2026-12-02 starting point. |

## Starting point

The intended design follows the `notice()` pattern: generic instance workflow
entry points call ASC hooks, and the `asc/git` scope supplies ASC core's default
Git implementations. This also distinguishes ASC workflow operations from
Git's own hook events. The exact operation contracts remain to be specified. ASC's
[README](../../../../README.md#git-workflow) leaves branching and conventions
open and does not enforce Conventional Commits by default.

The tree contains the following relevant files (committed WIP as of 2026-12-02):

| File | Observed change |
|---|---|
| `pre-commit.hook.sh` (later retired as native) | The README table-of-contents implementation was removed. The remaining TODO describes a `git` / `commit` hook with a `pre` prefix. |
| `pre-commit-hook.hook.sh` (later retired) | The removed README implementation is present under a new name, described as `git` / `pre-commit-hook`. It retains the context guard and staging behavior. |
| `asc/git/branch.hook.sh`, `commit.hook.sh`, `fork.hook.sh`, `push.hook.sh`, `review.hook.sh`, `sync.hook.sh` | New empty files. Their names suggest possible workflow concepts, but no behavior or caller is defined by their contents. |
| `asc/instance/branch.sh`, `commit.sh`, `fork.sh`, `push.sh`, `review.sh` | New empty instance action files, intended as generic workflow entry points. |
| [asc/instance/sync.sh](../../../../asc/instance/sync.sh) | Existing action stub with bootstrap and TODOs; the corresponding `asc/git/sync.hook.sh` is new and empty. |

The `asc/git/*.hook.sh` files are hook implementations; the `asc/instance/*.sh`
files are action entry points by naming convention. The new action files are
empty, so neither their dispatch nor their behavior is implemented. Empty files
alone do not establish a working workflow or a calling contract.

## The notice pattern and the intended layers

Today [notice()](../../../../asc/core/utils/shell.manual-inc.sh) prepares its
call-scoped inputs and invokes pre, main, and post `instance` hooks. Its
[instance action](../../../../asc/instance/notice.sh) bootstraps ASC and calls
that function; [notice.echo.hook.sh](../../../../asc/instance/notice.echo.hook.sh)
is a core implementation of the main hook. `hook` sources matching
implementations; the example does not imply a single-winner `hook_ms` call.

For this idea, the corresponding division is: instance actions expose the
generic workflow operations and dispatch their hook phases, while `asc/git`
provides ASC core's default implementations. Other applicable hook
implementations can extend the operations according to normal `hook` lookup.
This is the intended pattern, not behavior demonstrated by the empty stubs.
The generic caller needs to include the `git` subject in its hook lookup for
`asc/git` implementations to be candidates; a call limited to `instance`, as
in `notice()`, does not by itself select them. Decide the full subject list,
variants, inputs and failure semantics for these operations, then verify them
against the actual lookup and overrides. This pattern does not by itself require
introducing a separate function like `notice()` for every action.

## Existing bridge and immediate gap

[Git hook generation](../../../../asc/git/write_hooks.sh) writes native Git
hook scripts for configured names. A generated script bootstraps ASC and calls
`hook` with subject `git` and the native Git hook name as its action. It exposes
`git_hook_context`, `git_hook_args_nb`, and `git_hook_args` to listeners. The
current wiring sends native `pre-commit` to action `pre-commit`; it does not
send it to `pre-commit-hook`, nor explicitly dispatch an ASC `commit` hook with
a `pre` prefix.

Consequently, moving the README updater leaves it unreachable through the
existing generated `pre-commit` dispatch. The old path now contains only a TODO,
so this working-tree change removes the existing automatic README refresh and
staging from that route. The [README TOC tests](../../../../asc/core/tests/git_readme_toc.test.sh)
also source the old file and call the function that is no longer defined there;
their generated-hook fixture points at the old file too. These are static
findings, not a test-run result.

Before this becomes an implementation, decide whether to preserve the existing
native event name, add an explicit mapping to a distinct native-event name, or
use another arrangement. Trace both the generator and all existing listeners,
including project overrides, before changing their contract. A compatibility
and migration policy is needed if existing hook implementations are renamed.
Do not assume that a native Git pre-commit event and the pre phase of an ASC
commit operation are interchangeable: a user can invoke Git directly, and an
ASC operation could in turn invoke Git. Define which events each path emits and
how duplicate execution or recursion is avoided.

## Needs and open questions

- **Operation boundaries.** Define what branch, commit, fork, push, review, and
  sync mean, their inputs and outputs. The intended structure has instance
  actions and `asc/git` core default hook implementations. For example, decide
  whether sync means local Git integration, upstream ASC synchronization, or
  another operation. A filename
  does not settle that meaning.
- **Lifecycle and ownership.** Specify which pre/main/post phases each action
  needs, how matching listeners interact, and how failures stop an
  operation. Specify whether hooks may change the worktree or index and what
  happens when a later phase fails.
- **Native Git coverage.** Map relevant native events to ASC calls explicitly.
  Preserve event arguments, stdin where Git supplies it, exit status, working
  directory, and repository context. The current generator exposes arguments
  and context; any broader event contract still needs to be established and
  checked for each event.
- **Installation and compatibility.** Account for opt-in configuration,
  generated-hook replacement, existing custom hooks, multiple repository
  contexts and overrides. The existing generator requires `.git/hooks`
  directories and explicitly does not support worktree gitfiles; decide whether
  worktrees or configured hook paths are in scope before promising them.
- **README updater.** Decide its event and ownership, then preserve its current
  safeguards: skip unstaged README edits and untracked, unstaged files; refresh
  a qualifying README and stage the result; run only in the intended context;
  propagate failures. Its existing behavior can add a clean tracked README to a
  commit even if it was not previously staged, which should remain explicit.
- **Discovery and names.** Check the existing hook lookup, prefix and variant
  semantics, naming collisions, and cache refresh requirements against real
  callers. Prefix lookup constructs `pre_commit.hook.sh` for action `commit`
  with prefix `pre`. Native events must not reuse that ordinary `*.hook.sh`
  path: accepted plan uses `$name.git-hook.sh` with `-c 'git-hook.sh'`. Verify
  both routes and any migration independently.
- **Verification.** Update the existing TOC tests and exercise the actual
  generated hook in temporary repositories, not just a directly sourced helper.
  Cover direct Git and any ASC operation, enabled and disabled wiring, context
  isolation, staged and unstaged README states, listener failure, arguments,
  matching of the core Git implementation and other intended listeners,
  compatibility with existing listeners, and absence of duplicate invocation.
  Add event-specific checks for stdin and other inputs if those events are wired.

This is an exploratory record, not an approved implementation plan. The dated
work record for review is the related plan above; no runtime acceptance is
claimed.
