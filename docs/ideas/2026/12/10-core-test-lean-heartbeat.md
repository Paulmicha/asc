# Lean `make core-test` heartbeat and subject test fan-out

Status: idea for discussion

This note proposes how to slim `make core-test` down to a fast, bare-essentials
heartbeat and fan out slower or domain-specific suites to their owning subjects.
It builds on [Place tests near the subjects they exercise](03-tests-near-owned-subjects.md),
its [plan](../../../plans/2026/12/03-tests-near-owned-subjects.md), and the
implemented `yml-test` pilot (`asc/yml/test.sh`). Everything below that is not
explicitly marked as observed is a proposal.

## Current state (observed)

- `make core-test` runs [`asc/core/test.sh`](../../../../asc/core/test.sh), which
  sets `ASC_TEST_SCOPE='core/test'` and triggers
  `hook -s 'test' -a 'core' -v 'PROVISION_USING HOST_TYPE HOST_OS'`.
- [`asc/test/core.hook.sh`](../../../../asc/test/core.hook.sh) runs
  `f_test_batch_exec 'asc/core/tests'`, executing all 32 `*.test.sh` files in
  that directory sequentially, plus any `test/core.hook.sh` implementations from
  enabled extensions.
- Disposable baseline timings in
  [03-tests-near-owned-subjects-measurement.md](../../../plans/2026/12/03-tests-near-owned-subjects-measurement.md)
  recorded >60 s wall clock even before completing the full batch, while single
  lightweight suites such as `required_programs.test.sh` ran in ~1.3 s.
- One subject-owned pilot already exists:
  [`asc/yml/test.sh`](../../../../asc/yml/test.sh) (`make yml-test`,
  `ASC_TEST_SCOPE='yml/test'`, batch directory `asc/yml/test/`).

## Proposed shape for `make core-test`

Turn `make core-test` into a **non-destructive, bare-essentials heartbeat**
(target: well under 30 s warm, ideally 5–15 s) that answers one question:
*can ASC bootstrap and dispatch actions on this host right now?*

### Admission criteria (proposed)

A test belongs in `make core-test` only if it meets all of these:

1. **Fast:** runs in sub-second to a few seconds; no heavy subshell matrices or
   repeated `make init` / `make reinit` loops.
2. **Non-destructive:** does not mutate checkout files or wipe
   `data/asc/cache/` (unlike the cache-clear case currently in
   `bootstrap.test.sh`, which invalidates `data/asc/cache/test-cases.sh`).
3. **Kernel-level:** exercises host prerequisites, bootstrap, autoload, hook
   dispatch, or core shell primitives rather than a specific subject or
   extension.

### Candidate bare-essentials set (proposed)

- `required_programs.test.sh` — host binaries present.
- `autoload.test.sh` — eager/lazy include resolution smoke.
- `hook.test.sh` — basic `hook` / `hook_ms` dispatch.
- `primitives.test.sh` — core helper functions.
- `shell.test.sh` (or a slimmed smoke subset) — `notice` / `throw` contract.
- A **read-only** `bootstrap` smoke check (moving cache-clearing and heavy
  lifecycle cases out of the heartbeat).

Extension `test/core.hook.sh` implementations should follow the same rule:
keep only a fast readiness smoke check in `test/core`, or leave `test/core`
empty and expose a subject-owned test action instead.

## Fan-out pattern: `$subject-test` actions (proposed)

Replicate the `asc/yml/test.sh` pattern for each owning subject:

- Entry point: `asc/$subject/test.sh` → `make $subject-test`
  (or `asc/extensions/$ext/test.sh` / `scripts/asc/contrib/asc/$ext/...` for
  extension-owned suites).
- Batch directory: `asc/$subject/test/` (keeping `asc/core/tests/` strictly for
  the lean heartbeat, or moving non-heartbeat core suites to their own subject
  directories).
- Archive scope: `ASC_TEST_SCOPE='$subject/test'`, so batch results land under
  `data/test/result/$sut/$subject/test/$batch/` per
  [test-archive.md](../../../specs/asc/test-archive.md).

### Candidate subject fan-out map (proposed)

| Proposed entry point | Candidate suites currently in `asc/core/tests/` | Why fan out |
| --- | --- | --- |
| `instance-test` (`asc/instance/test.sh`) | `instance_lifecycle.test.sh`, `install.test.sh`, `extensions.test.sh`, full `bootstrap.test.sh` (cache-clear cases) | Slowest fixture-heavy suites; mutate temp checkouts or caches |
| `dsl-test` | `dsl.test.sh` | Heavy Make-carrier + DSL matrix (~29 s in prior disposable run) |
| `wrap-test` / `log-test` | `wrap.test.sh`, `make_call_wrap.test.sh`, `logged_wrappers.test.sh`, `log_rotate.test.sh` | Wrapper/logging subsystem, not needed for every heartbeat |
| `test-test` (or `test-archive-test`) | `test_results.test.sh` | Exercises the test-archive writer itself |
| `host-test` | `host_registry.test.sh`, `host_shell_aliases.test.sh` | Host-provisioning subject |
| `db-test` | `remote_db.test.sh`, `db_dumps_alias.test.sh`, `db_thin_opt_inc.test.sh` | Database subject / extension-adjacent |
| `cron-test` | `cron.test.sh` | Cron subject |
| `fs-test` | `file_system.test.sh` (and `file_registry.test.sh` under its extension) | Filesystem helpers and optional extension |
| `doc-test` / `git-test` | `md_toc.test.sh`, `git_readme_toc.test.sh`, `next_steps.test.sh`, `tree_write.test.sh` | Documentation, TOC, and tree-writing utilities |
| `yml-test` (existing) | Move remaining consumer cases out of `asc/core/tests/yml.test.sh` to owning subjects | Completes the `yml-test` pilot |
| `core-test` (slimmed) | `required_programs.test.sh`, `autoload.test.sh`, `hook.test.sh`, `primitives.test.sh`, `shell.test.sh` (smoke), `caller_opt_inc.test.sh`, `global.test.sh`, `utilities.test.sh` (as trimmed) | Fast, non-destructive kernel heartbeat |

## Suggested incremental rollout (proposed)

1. **Rank by measured wall time first (disposable checkout):** run each
   `asc/core/tests/*.test.sh` individually in a disposable worktree and sort by
   duration. Fan out the slowest 4–5 suites first for immediate payoff.
2. **Reuse the `yml-test` template:** copy `asc/yml/test.sh`'s structure
   (`ASC_TEST_SCOPE`, `ASC_TEST_SUT`, `f_test_batch_exec`) so every new
   `$subject-test` action behaves identically.
3. **Separate destructive cases from the heartbeat:** move `bootstrap.test.sh`'s
   cache-clearing case and `install.test.sh` / `instance_lifecycle.test.sh` out
   of `asc/core/tests/` early so `make core-test` stops invalidating
   `data/asc/cache/test-cases.sh`.
4. **Add a broader aggregate only after the fan-out:** keep full-suite runs
   reachable via a selected-configuration aggregate action (contract before
   name, per [03-tests-near-owned-subjects.md](03-tests-near-owned-subjects.md)),
   without bloating `make core-test`.
5. **Update the coverage ledger:** record each moved suite's owner, entry
   point, and default vs opt-in status in the ledger so nothing is silently
   dropped.

## Open questions

- **Budget:** Should the heartbeat target a hard wall-clock ceiling (e.g.
  <15 s warm on a reference host) as a regression gate?
- **Compatibility for `make core-test-$stem`:** When a suite moves from
  `asc/core/tests/` to `asc/$subject/test/`, should old `core-test-$stem`
  targets be dropped after `make reinit`, or fail with a pointer to
  `make $subject-test`?
- **Opt-in vs default in a broader aggregate:** Which fanned-out subject suites
  should run in a broader "full local check" aggregate, and which should remain
  explicitly opt-in (e.g. slow installer/lifecycle fixtures)?
