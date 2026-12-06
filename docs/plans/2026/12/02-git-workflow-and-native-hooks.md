# Git workflow operations and native hook bridge

| Field | Value |
|---|---|
| **Date** | 2026-12-02 |
| **Status** | in-progress — Wave 0 contracts revised for `GIT_MSG` prep; Wave 1 TOC + `.git-hook.sh` naming verified; Wave 1b wrapper upgrade + non-pre-commit listener rule verified. Wave 2 implementation pending. |
| **Scope** | Mother checkout — contracts for ASC Git workflow operations, native Git hook dispatch, and restoring README TOC refresh after the WIP rename |
| **Source idea** | [Git workflow and native hooks](../../../ideas/2026/12/02-git-workflow-and-native-hooks.md) |
| **Related** | [README Git workflow](../../../../README.md#git-workflow) · [Mother/buffer/machine branch contract](../09/22-gitflow.md) · [Workflow](../09/22-workflow.md) · [Git hook contexts](../09/26-app-prefix-inventory.md) |

## Intent / problem

ASC already bridges native Git hooks into `hook -s git -a "$name"` via `f_git_write_hooks`. A WIP commit (`3bc11b4`) moved the README TOC helper into `asc/git/pre-commit-hook.hook.sh` and left `asc/git/pre-commit.hook.sh` as a TODO that claims (incorrectly by filename) to implement `hook -s git -a commit -p pre`. Empty stubs were added for workflow-shaped instance actions and `asc/git` hook files.

Two layers are now confused:

1. **Native Git events** (`pre-commit`, …) generated under `.git/hooks`.
2. **ASC workflow operations** (`branch`, `commit`, `fork`, `push`, `review`, `sync`) intended to follow the `notice()` pattern: instance entry points dispatch hook phases; `asc/git` supplies core defaults.

Wave 1 restored the TOC on ordinary `pre-commit.hook.sh`. A follow-up decision
renames native listeners to `*.git-hook.sh` so they cannot collide with workflow
`*.hook.sh` names (especially `commit` + prefix `pre` → `pre_commit.hook.sh`).

## Scope / non-goals

**In scope**

- Decide operation meanings, subjects, phases, variants, failure, and worktree/index mutation rules for the stubbed names worth keeping.
- Record the native `pre-commit` mapping, arguments, context, working directory, and failure behavior.
- Restore README TOC refresh on the native `pre-commit` path.
- Fix `asc/core/tests/git_readme_toc.test.sh` sources and fixtures to match the chosen wiring.
- Distinguish ASC workflow ops from [09/22-gitflow.md](../09/22-gitflow.md) (branch topology between mother/buffer/machines).
- Document and wire the `*.git-hook.sh` / `-c 'git-hook.sh'` native-listener contract.

**Out of scope (this plan)**

- Full Wave 2 `instance-commit` implementation beyond contract and stub headers.
- Enforcing Conventional Commits or a fixed branching model (README leaves those open).
- Worktree gitfiles or arbitrary `core.hooksPath` support unless a later decision expands `write_hooks.sh`.
- Replacing `make git-acp` or mother/buffer gitflow scripts.
- Treating “sync” as mother upgrade, host scan, or file sync without an explicit decision.
- Forever dual-lookup of `$name.hook.sh` and `$name.git-hook.sh` for native events.

## Observed baseline (2026-12-02)

| Piece | State |
|---|---|
| Change history | The workflow stubs and TOC helper move landed in `3bc11b4`. |
| `notice()` | `asc/core/utils/shell.manual-inc.sh` — pre/main/post with subject **`instance` only**; `asc/instance/notice.sh` + `notice.echo.hook.sh` |
| Native bridge | `asc/git/write_hooks.sh` runs from `PROJECT_DOCROOT`, bootstraps ASC, and dispatches the event name on subject `git` with variants `STACK_VERSION HOST_TYPE INSTANCE_TYPE`. It exposes `git_hook_context`, `git_hook_args_nb`, and `git_hook_args`. |
| Wired default | `ASC_GIT_HOOKS_WIRED` includes `pre-commit` (via globals / `global.vars.sh`) |
| Generator limit | Requires real `.git/hooks` directories; **worktree gitfiles unsupported** |
| TOC implementation (pre-Wave 1) | `f_git_pre_commit_readme_toc` in `asc/git/pre-commit-hook.hook.sh` (action `pre-commit-hook`) |
| Native dispatch (pre-Wave 1) | Called action **`pre-commit`** with default `*.hook.sh` suffix |
| Empty stubs | `asc/git/{branch,commit,fork,push,review,sync}.hook.sh`; `asc/instance/{branch,commit,fork,push,review}.sh` |
| `asc/instance/sync.sh` | Bootstrap + TODOs (not empty); name collides with other “sync” meanings |
| Tests | `asc/core/tests/git_readme_toc.test.sh` still sourced the old path before Wave 1 |

**Prefix naming:** `-p pre -a commit` resolves to `pre_commit.hook.sh`, not `pre-commit.hook.sh`.

**Native naming (accepted after Wave 1):** generated wrappers call
`hook -s git -a "$name" -c 'git-hook.sh'`, which looks up `$name.git-hook.sh`
(for example `asc/git/pre-commit.git-hook.sh`). This uses the existing hook
custom-suffix filter (`-c`), the same mechanism as `-c 'yml'` / `-c 'md'`. It
is not a new discovery subsystem.

## Touched areas

| Wave | Paths |
|---|---|
| Contracts | This plan. |
| TOC restore + git-hook rename | `asc/git/pre-commit.git-hook.sh`, `asc/git/write_hooks.sh`, `asc/git/pre_commit.hook.sh` stub, retired `pre-commit-hook.hook.sh` / `pre-commit.hook.sh` native names, and `asc/core/tests/git_readme_toc.test.sh`. |
| First workflow operation | `asc/instance/commit.sh`, `asc/git/commit.hook.sh`, optional `pre_commit.hook.sh` body, and a core test for the workflow contract. |

## Suggested execution waves

### Wave 0 — Accepted contracts

The instance action validates arguments and passes call-scoped inputs to the
`git` subject. It operates in the ASC checkout at `PROJECT_DOCROOT`. For
workflow phases, use the existing `hook_ms` selection with variant names
`STACK_VERSION HOST_TYPE INSTANCE_TYPE` and ordinary unqualified fallback.
Select one implementation per phase so a write cannot run twice because two
variants match. The `git` subject serves both core defaults and applicable
instance implementations.

| Operation | Disposition | Inputs and behavior | Subject | Phases | Index, worktree, and ref effects | Git invocation |
|---|---|---|---|---|---|---|
| `branch` | Keep for later | Require a new local branch name. Accept an optional start revision, default `HEAD`. | `git` | Main | Create one local branch ref. Preserve the checked-out branch, index, and working tree. | `git branch` once. |
| `commit` | Keep as the first operation (prep pivot) | Prepare `GIT_MSG` and related inputs for **local push preparation and review** in a local project instance. Pre phase owns message/prep assembly; main/post continue that preparation and review path. This pivot is **not** “require a message and run `git commit`”. Native Git commit events stay on `$name.git-hook.sh`. | `git` | Optional pre, required main, optional post | Workflow phases prepare call-scoped / instance-local artifacts (`GIT_MSG`, etc.). They must not pretend to be the native `pre-commit` listener. Any later Git write that does run still enters native hooks once through Git. | No required `git commit` in this contract. A later decision may add an explicit Git write step; do not assume it in Wave 2. |
| `fork` | Defer | Define the hosting provider, destination, and credentials when there is a concrete caller. | — | — | — | — |
| `push` | Keep for later | Require a named remote and local branch. Push that branch to the same name on that remote using an explicit non-forced refspec. | `git` | Main | Update the named remote branch through Git. Preserve the local index and working tree. | `git push` once for the named remote and branch. |
| `review` | Defer | Define the review base and expected output before adding a workflow action. | — | — | — | — |
| `sync` | Defer | Define the synchronization domain and direction in a separate contract. The instance sync stub carries its own TODOs. | — | — | — | — |

**Commit pivot vs native hooks.** `hook -s git -a commit -p pre` →
`pre_commit.hook.sh` prepares `GIT_MSG` (and related prep) for local push
preparation and review. `hook -s git -a commit` / post continue that workflow.
Generated `.git/hooks/$name` wrappers remain the native Git event triggers and
dispatch `hook -s git -a "$name" -c 'git-hook.sh'` → `$name.git-hook.sh`.

Pre and post are optional workflow phases for that preparation and reporting.
A missing optional phase succeeds. Invalid arguments or a missing main
implementation fail explicitly. A failing pre phase stops before main. A
failing main returns its status and skips post. A failing post reports its
status after a successful main. Preserve Git's resulting state when a native
hook ran as part of a separate Git invocation, including changes made before a
later failure.

| Native event | ASC call | Bridge contract | Default TOC behavior |
|---|---|---|---|
| `pre-commit` | `hook -s git -a pre-commit -c 'git-hook.sh'` with `STACK_VERSION HOST_TYPE INSTANCE_TYPE` | Bootstrap in `PROJECT_DOCROOT`. Expose the existing context, argument count and argv array, including zero arguments. Preserve stdin and Git's environment, including the active index. The TOC listener exits the wrapper on a render or staging failure so Git can abort the commit. | Restore `f_git_pre_commit_readme_toc` at `asc/git/pre-commit.git-hook.sh`. Run only in the bare instance or explicit `asc` context. Stage only root `README.md` when it has an existing `<nav>` block, is tracked or staged for addition, and has a clean working-tree copy relative to the index. This includes a clean tracked README absent from the initial staged set. |
| Other configured events | Same event-name dispatch on subject `git` with `-c 'git-hook.sh'`. | Preserve the wrapper shape and per-event behavior. Any new event contract needs its own argv, stdin, and exit-status tests. Listeners live at `$name.git-hook.sh` only (no dual lookup of `$name.hook.sh`). | The TOC listener belongs to native `pre-commit` only. |

Keep `pre-commit` as the stable **action** name used by existing wrappers and
project overrides; change only the **file suffix** to `git-hook.sh` via `-c`.
The TOC listener skips named application contexts before looking at the ASC
README. The init hook installs the configured tokens when the effective
`ASC_GIT_HOOKS_WIRED` is nonempty. An installed wrapper can still run after
init wiring is disabled. This contract covers ordinary checkouts using
`.git/hooks`.

**Installed-wrapper upgrade.** Changing the generator does not update wrappers
already on disk. Re-run the normal writer so existing `.git/hooks/$name` files
are overwritten with `-c 'git-hook.sh'` dispatch:

- `make git-write-hooks` (legacy six-event default when no tokens are passed), or
- `asc/git/write_hooks.sh '<tokens>'` / `f_git_write_hooks` with the same list
  instance init uses (`ASC_GIT_HOOKS_WIRED`, commonly `pre-commit`), or
- instance init when `ASC_GIT_HOOKS_WIRED` is nonempty.

Successful writes also remove `data/asc/cache/hook/s-git.a-$name*.sh` for each
rewritten event so a warm lookup cannot keep sourcing a retired
`$name.hook.sh` path.

**Non-pre-commit listeners (durable rule).** Every generated Git event uses
`-c 'git-hook.sh'`. Instance or extension listeners named
`$name.hook.sh` for native Git event names (`post-merge`, `post-checkout`,
`pre-push`, …) are not discovered after wrappers regenerate. Migration checklist:

1. Rename each native-event listener `$name.hook.sh` → `$name.git-hook.sh`
   (overrides under `scripts/asc/override/git/` follow the same suffix).
2. Re-run `make git-write-hooks` or init wiring for the configured tokens.
3. Confirm wrappers contain `-c 'git-hook.sh'` and that lookup resolves the new
   files (hook cache for those events was cleared by the writer).

Do not keep a silent forever dual-path. Workflow phases such as
`pre_commit.hook.sh` stay on ordinary `*.hook.sh` and are unaffected.

Direct Git commits enter only the native hook path. An ASC `commit` workflow
prepares `GIT_MSG` (and related) for local push preparation and review; it does
not substitute for native Git events. When a separate step later invokes Git,
that invocation reaches native hooks once. Workflow phases leave TOC refresh to
native `pre-commit`. Native listeners may inspect Git and stage files, and must
terminate without calling ASC workflow entry points or Git commands that emit
the same event. The workflow pre phase uses the `pre` prefix on `commit`, which
resolves through `pre_commit.hook.sh`.

- [x] Record the retained operations, phase selection, and failure semantics.
- [x] Choose TOC on the native event path and define the mapping and context guard.
- [x] Record how the workflow and native paths avoid duplicate TOC updates.
- [x] Accept `*.git-hook.sh` / `-c 'git-hook.sh'` for native listeners vs
  ordinary `*.hook.sh` for workflow phases.
- [x] Revise the `commit` pivot to `GIT_MSG` / local push preparation and review
  (not require-message + `git commit`).
- [x] Document installed-wrapper upgrade, cache invalidation, and non-pre-commit
  listener rename checklist.

### Wave 1 — Restore TOC + tests (smallest safe code change)

- [x] Restore the helper and its guarded invocation on the native listener path.
  Update the file header to describe native `pre-commit`.
- [x] Check the callers and retire the temporary `pre-commit-hook.hook.sh` name
  in the same change.
- [x] Repair the helper fixtures in `asc/core/tests/git_readme_toc.test.sh`. Add
  a real Git commit in an isolated ASC checkout using the generated wrapper and
  real hook lookup. Assert that Git commits the refreshed README and the
  configured action and context reach the listener.
- [x] Verify skipped and failed refreshes against the acceptance cases below,
  including the current native cache hit and miss paths.
- [x] Record verification evidence in this plan.
- [x] Rename the native listener to `pre-commit.git-hook.sh`, teach
  `f_git_write_hooks` to pass `-c 'git-hook.sh'`, add a clarifying
  `pre_commit.hook.sh` stub header for the ASC commit pre phase, and re-verify
  the TOC suite plus generated-hook dispatch.

#### Wave 1 verification evidence (2026-12-03)

- Restored native listener, then renamed to `asc/git/pre-commit.git-hook.sh`
  (`hook -s git -a pre-commit -c 'git-hook.sh'`). Removed
  `asc/git/pre-commit-hook.hook.sh`. Retired native `pre-commit.hook.sh`.
  Added header-only `asc/git/pre_commit.hook.sh` for the workflow pre phase.
- `f_git_write_hooks` generates wrappers with `-c 'git-hook.sh'`.
- `bash asc/core/tests/git_readme_toc.test.sh` — 14 tests, OK (after
  `.git-hook.sh` rename). Covers staged and clean-tracked refresh; skips for
  missing `<nav>`, untracked README, unstaged edits, **partially staged**
  README, and unrelated unstaged files; helper **staging failure** returns 1
  after a forced `git add` failure; writer fixtures with action + `-c` stub;
  native generated-hook commit; cold/warm render-failure abort. Isolated
  dry-run: generated wrapper calls `-c 'git-hook.sh'`; lookup hits
  `asc/git/pre-commit.git-hook.sh`; ordinary `-a pre-commit` without `-c`
  matches nothing.
- Portable recap `README.asc.md` lists `pre-commit.git-hook.sh` and
  `pre_commit.hook.sh`. Mother `README.md` keeps human text and updates escaped
  `proposal-2026-12-03` corrections for the git-hook naming.
- Mother working tree left uncommitted for review.

#### Wave 1b verification evidence (2026-12-03)

- `f_git_write_hooks` drops `data/asc/cache/hook/s-git.a-$name*.sh` after
  successful writes. Documented upgrade via `make git-write-hooks` /
  `asc/git/write_hooks.sh` / init + `ASC_GIT_HOOKS_WIRED`.
- Mother checkout: old `.git/hooks/pre-commit` (no `-c`) regenerated to include
  `-c 'git-hook.sh'`; seeded stale `s-git.a-pre-commit.v-mother-stale.sh` removed;
  dry-run lookup resolves `asc/git/pre-commit.git-hook.sh`.
- `bash asc/core/tests/git_readme_toc.test.sh` — 16 tests, OK (upgrade +
  `post-merge` coverage added). Mother tree has no remaining native-event
  `*.hook.sh` listeners to rename (`pre-commit.hook.sh` already retired).
- Commit pivot contract + stub headers updated for `GIT_MSG` / local push
  preparation and review; Wave 2 body still TODO.

### Wave 1b — Wrapper upgrade + non-pre-commit coverage (review follow-up)

- [x] Extend `f_git_write_hooks` to drop `data/asc/cache/hook/s-git.a-$name*.sh`
  after successful writes; document `make git-write-hooks` / init re-run.
- [x] Update stub headers for `pre_commit.hook.sh` / `commit.hook.sh` to the
  `GIT_MSG` preparation contract (no Wave 2 body yet).
- [x] Tests: regenerating upgrades an old wrapper (no `-c`) and clears a stale
  no-`-c` cache that pointed at a retired `.hook.sh` path; `post-merge`
  wrappers use `-c 'git-hook.sh'` and discover `$name.git-hook.sh`.
- [x] Grep mother for native-event `*.hook.sh` listeners; none present beyond
  the retired `pre-commit` path already renamed.

### Wave 2 — First workflow operation (after TOC restore)

- [ ] Implement `instance-commit` around **`GIT_MSG` / local push preparation
  and review**, with `git` pre/main/post as accepted above — not “require a
  message and execute `git commit`”.
- [ ] Fill `pre_commit.hook.sh` / `commit.hook.sh` bodies under that contract;
  keep them distinct from `pre-commit.git-hook.sh`.
- [ ] Verify one selected main implementation runs, prep outputs (`GIT_MSG`,
  etc.) are produced for the local instance, and native TOC still runs only
  when a real Git commit path is exercised separately.
- [ ] Test phase status and ordering (missing main, pre/main/post failure).
  When a fixture also runs Git, assert one TOC invocation per Git commit with
  the native hook enabled.

### Wave 3 — Broader native coverage / cleanup

- [ ] Add events only with per-event arg/stdin/exit checks; new listeners use
  `$name.git-hook.sh` (rename checklist already recorded in Wave 0).
- [ ] Delete or document rejected stub names; keep cache-key guidance
  (`c-git-hook.sh`) aligned with the writer invalidation.
- [ ] Optional README proposal once human wording is stable (escaped proposal
  tags unless a direct rewrite is authorized).

## Verification notes

- On a fresh fixture, cover a configured native hook and an empty effective
  installation list. Verify bare and explicit `asc` bindings and a `site`
  binding that leaves the ASC README and index alone.
- Refresh a staged README addition and a clean tracked README absent from the
  initial staged set. Verify the committed file and check that a missing
  `<nav>`, an untracked README, and unstaged or partially staged README edits
  are skipped. Confirm that unrelated unstaged files stay outside the index.
- Force a render or staging failure and verify Git aborts without creating a
  commit. Check the native hook's exit both with a cold lookup and a cache hit.
- Confirm the generated wrapper contains `-c 'git-hook.sh'` and that lookup
  sources `pre-commit.git-hook.sh` (not `pre-commit.hook.sh` /
  `pre_commit.hook.sh`).
- Start from an **old** generated wrapper (no `-c`) plus a warm
  `s-git.a-pre-commit*.sh` cache that sources a retired `.hook.sh` path;
  re-run `f_git_write_hooks`, confirm the new wrapper and that dispatch finds
  `pre-commit.git-hook.sh`.
- Cover at least one non-`pre-commit` wired event (for example `post-merge`):
  wrapper `-c 'git-hook.sh'` and lookup of `$name.git-hook.sh`.

## Linkage

- Idea remains the design discussion; this plan is the dated work record.
- [09/22-gitflow.md](../09/22-gitflow.md) stays the mother/buffer/machine branch contract — do not merge those tasks into this file.
- The contract review completes Wave 0. Later waves record implementation and verification evidence.
