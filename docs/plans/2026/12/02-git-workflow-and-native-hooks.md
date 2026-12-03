# Git workflow operations and native hook bridge

| Field | Value |
|---|---|
| **Date** | 2026-12-02 |
| **Status** | ready — contract review complete. TOC restoration and workflow implementation are pending. |
| **Scope** | Mother checkout — contracts for ASC Git workflow operations, native Git hook dispatch, and restoring README TOC refresh after the WIP rename |
| **Source idea** | [Git workflow and native hooks](../../../ideas/2026/12/02-git-workflow-and-native-hooks.md) |
| **Related** | [README Git workflow](../../../../README.md#git-workflow) · [Mother/buffer/machine branch contract](../09/22-gitflow.md) · [Workflow](../09/22-workflow.md) · [Git hook contexts](../09/26-app-prefix-inventory.md) |

## Intent / problem

ASC already bridges native Git hooks into `hook -s git -a "$name"` via `f_git_write_hooks`. A WIP commit (`3bc11b4`) moved the README TOC helper into `asc/git/pre-commit-hook.hook.sh` and left `asc/git/pre-commit.hook.sh` as a TODO that claims (incorrectly by filename) to implement `hook -s git -a commit -p pre`. Empty stubs were added for workflow-shaped instance actions and `asc/git` hook files.

Two layers are now confused:

1. **Native Git events** (`pre-commit`, …) generated under `.git/hooks`.
2. **ASC workflow operations** (`branch`, `commit`, `fork`, `push`, `review`, `sync`) intended to follow the `notice()` pattern: instance entry points dispatch hook phases; `asc/git` supplies core defaults.

The default TOC listener is unreachable through the current generated wrapper.
The helper tests still source the old path. The wrapper fixture sources that
same path directly from a stub `hook` that ignores the requested action, so
the fixture by itself cannot prove the dispatch contract.

## Scope / non-goals

**In scope**

- Decide operation meanings, subjects, phases, variants, failure, and worktree/index mutation rules for the stubbed names worth keeping.
- Record the native `pre-commit` mapping, arguments, context, working directory, and failure behavior.
- Restore README TOC refresh on the native `pre-commit` path.
- Fix `asc/test/core/git_readme_toc.test.sh` sources and fixtures to match the chosen wiring.
- Distinguish ASC workflow ops from [09/22-gitflow.md](../09/22-gitflow.md) (branch topology between mother/buffer/machines).

**Out of scope (this plan)**

- Implementation beyond the TOC restore and first `instance-commit` operation.
- Enforcing Conventional Commits or a fixed branching model (README leaves those open).
- Worktree gitfiles or arbitrary `core.hooksPath` support unless a later decision expands `write_hooks.sh`.
- Replacing `make git-acp` or mother/buffer gitflow scripts.
- Treating “sync” as mother upgrade, host scan, or file sync without an explicit decision.

## Observed baseline (2026-12-02)

| Piece | State |
|---|---|
| Change history | The workflow stubs and TOC helper move landed in `3bc11b4`. |
| `notice()` | `asc/core/utils/shell.manual-inc.sh` — pre/main/post with subject **`instance` only**; `asc/instance/notice.sh` + `notice.echo.hook.sh` |
| Native bridge | `asc/git/write_hooks.sh` runs from `PROJECT_DOCROOT`, bootstraps ASC, and dispatches the event name on subject `git` with variants `STACK_VERSION HOST_TYPE INSTANCE_TYPE`. It exposes `git_hook_context`, `git_hook_args_nb`, and `git_hook_args`. |
| Wired default | `ASC_GIT_HOOKS_WIRED` includes `pre-commit` (via globals / `global.vars.sh`) |
| Generator limit | Requires real `.git/hooks` directories; **worktree gitfiles unsupported** |
| TOC implementation | `f_git_pre_commit_readme_toc` in `asc/git/pre-commit-hook.hook.sh` (action `pre-commit-hook`) |
| Native dispatch | Still calls action **`pre-commit`**, not `pre-commit-hook`, not `-p pre -a commit` |
| `pre-commit.hook.sh` | TODO only; header claims `-a commit -p pre` but prefix lookup would use `pre_commit.hook.sh` |
| Empty stubs | `asc/git/{branch,commit,fork,push,review,sync}.hook.sh`; `asc/instance/{branch,commit,fork,push,review}.sh` |
| `asc/instance/sync.sh` | Bootstrap + TODOs (not empty); name collides with other “sync” meanings |
| Tests | `asc/test/core/git_readme_toc.test.sh` still sources the old path and expects `f_git_pre_commit_readme_toc` there |

**Prefix naming:** `-p pre -a commit` resolves to `pre_commit.hook.sh`, not `pre-commit.hook.sh`. Native event `pre-commit` resolves to `pre-commit.hook.sh`.

## Touched areas

| Wave | Paths |
|---|---|
| Contracts | This plan. |
| TOC restore | `asc/git/pre-commit.hook.sh`, temporary `asc/git/pre-commit-hook.hook.sh`, and `asc/test/core/git_readme_toc.test.sh`. |
| First workflow operation | `asc/instance/commit.sh`, `asc/git/commit.hook.sh`, and a core test for the workflow contract. |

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
| `commit` | Keep as the first operation | Require one nonempty message. Commit the index with Git's normal hooks enabled. | `git` | Optional pre, required main, optional post | Main updates `HEAD` via Git. The action hands Git the existing index. The native TOC listener may additionally update and stage a qualifying `README.md`. | `git commit` once with the supplied message. |
| `fork` | Defer | Define the hosting provider, destination, and credentials when there is a concrete caller. | — | — | — | — |
| `push` | Keep for later | Require a named remote and local branch. Push that branch to the same name on that remote using an explicit non-forced refspec. | `git` | Main | Update the named remote branch through Git. Preserve the local index and working tree. | `git push` once for the named remote and branch. |
| `review` | Defer | Define the review base and expected output before adding a workflow action. | — | — | — | — |
| `sync` | Defer | Define the synchronization domain and direction in a separate contract. The instance sync stub carries its own TODOs. | — | — | — | — |

Pre and post are optional read-only workflow phases for project validation
and reporting. A missing optional phase succeeds. Invalid arguments or a
missing main implementation fail explicitly. A failing pre phase stops before
Git runs. A failing main returns its status and skips post. A failing post
reports its status and the completed Git operation, so callers know that
retrying may repeat a write. Preserve Git's resulting state, including any
changes made by a native hook before a later failure.

| Native event | ASC call | Bridge contract | Default TOC behavior |
|---|---|---|---|
| `pre-commit` | `hook -s git -a pre-commit` with `STACK_VERSION HOST_TYPE INSTANCE_TYPE` | Bootstrap in `PROJECT_DOCROOT`. Expose the existing context, argument count and argv array, including zero arguments. Preserve stdin and Git's environment, including the active index. The TOC listener exits the wrapper on a render or staging failure so Git can abort the commit. | Restore `f_git_pre_commit_readme_toc` at `asc/git/pre-commit.hook.sh` (option A). Run only in the bare instance or explicit `asc` context. Stage only root `README.md` when it has an existing `<nav>` block, is tracked or staged for addition, and has a clean working-tree copy relative to the index. This includes a clean tracked README absent from the initial staged set. |
| Other configured events | Existing event-name dispatch on subject `git`. | Preserve the current wrapper and per-event behavior. Any new event contract needs its own argv, stdin, and exit-status tests. | The TOC listener belongs to native `pre-commit` only. |

Keep `pre-commit` as the stable action name used by existing wrappers and
project overrides. The TOC listener skips named application contexts before
looking at the ASC README. The init hook installs the configured tokens when
the effective `ASC_GIT_HOOKS_WIRED` is nonempty. An installed wrapper can still
run after init wiring is disabled. This contract covers ordinary checkouts
using `.git/hooks`.

Direct Git commits enter only the native hook path. An ASC commit runs its
workflow phases and reaches the native path once through Git. The workflow
phases leave TOC refresh to native `pre-commit`. Native listeners may inspect
Git and stage files, and must terminate without calling ASC workflow entry
points or Git commands that emit the same event. The workflow pre phase uses
the `pre` prefix on `commit`, which resolves through `pre_commit.hook.sh`.

- [x] Record the retained operations, phase selection, and failure semantics.
- [x] Choose TOC option A and define the native event mapping and context guard.
- [x] Record how the workflow and native paths avoid duplicate TOC updates.

### Wave 1 — Restore TOC + tests (smallest safe code change)

- [ ] Restore the helper and its guarded invocation at `asc/git/pre-commit.hook.sh`. Update the file header to describe native `pre-commit`.
- [ ] Check the callers and retire the temporary `pre-commit-hook.hook.sh` name in the same change. Preserve the existing wrapper mapping and override lookup.
- [ ] Repair the helper fixtures in `asc/test/core/git_readme_toc.test.sh`. Add a real Git commit in an isolated ASC checkout using the generated wrapper and real hook lookup. Assert that Git commits the refreshed README and the configured action and context reach the listener.
- [ ] Verify skipped and failed refreshes against the acceptance cases below, including the current native cache hit and miss paths.
- [ ] Record verification evidence in this plan.

### Wave 2 — First workflow operation (after TOC restore)

- [ ] Implement `instance-commit` with its `git` main implementation and tests after the TOC restore passes.
- [ ] Verify that one selected main implementation runs, the message is passed as one argument, and unrelated unstaged changes stay outside the commit.
- [ ] Test phase status and ordering, including missing main, pre or main failure, and post failure after a successful commit. Compare direct Git and ASC commit in the same fixture and assert one TOC invocation per commit with the native hook enabled.

### Wave 3 — Broader native coverage / cleanup

- [ ] Add events only with per-event arg/stdin/exit checks.
- [ ] Delete or document rejected stub names; refresh hook cache guidance after listener moves.
- [ ] Optional README proposal once human wording is stable (escaped proposal tags unless a direct rewrite is authorized).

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

## Linkage

- Idea remains the design discussion; this plan is the dated work record.
- [09/22-gitflow.md](../09/22-gitflow.md) stays the mother/buffer/machine branch contract — do not merge those tasks into this file.
- The contract review completes Wave 0. Later waves record implementation and verification evidence.
