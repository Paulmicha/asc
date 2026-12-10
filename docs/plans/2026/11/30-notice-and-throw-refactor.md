# ASC notice and throw refactor plan

Status: open (integration 2026-12-04 NOT ACCEPTED; suite blockers cleared 2026-12-04 — see § Acceptance blocker fix; whole-tree criteria still open)

Systematically review ASC-owned shell output, conditions and error handling in the mother repository against the shell-conditions record. Migrate eligible human-facing feedback to `notice` and fatal diagnostics to `throw`, and use short-circuit guards where their control flow fits. Preserve observable behavior in style changes and review any changed contract or defect fix on its own merits.

The shared code skill and anti-pattern records provide the working guidance. The README wording remains a proposal. Execution requires separate authorization. [ASC code skill](../../../../.agents/skills/asc-author-code/SKILL.md#conditions-and-errors) · [Shell conditions](../../../anti-patterns/asc/shell_conditions.md) · [Shell errors](../../../anti-patterns/asc/shell_errors.md) · [README proposal](../../../../README.md#skills-instructions-capabilities-agentsmd--skillmd)

Run from the project root with Bash 4+. Follow shared project guidance and use existing actions and shUnit2 suites for verification. [AGENTS.asc.md](../../../../AGENTS.asc.md)

## Contract update (2026-12-04)

The local rewrite replaces the proposed and previously tested `THROW_MODE`
contract below: `error` now dispatches pre/main/post **error** hooks and returns
`CODE`; `throw` calls it and exits. The default handler is `error.printf`.
Earlier references to throw hooks, return mode, completed checks and test
results describe the prior WIP and are historical, not acceptance evidence for
this rewrite. Existing throw-hook implementations and probes must migrate to
error hooks; review compatibility and rerun the affected suites. Review
recoverable sites individually and handle `error`'s nonzero status explicitly.
The existing `throw.echo` hook is retained as a legacy file and is not selected
by the new dispatcher. Instance-owned throw hooks require migration as well.
The feedback policy now directs nonfatal warnings and skips to `error` for
stderr or `notice` for other human feedback, and permits discarding unnecessary
feedback. Handle `error`'s nonzero status when execution must continue; review
consumers and hooks before changing output. Earlier decisions to retain direct
warning output are historical and those sites need reassessment.
The updated shell suite ran 14 tests successfully on 2026-12-04; it covers the
new hook order, returning and exiting paths, status mutation, invalid status,
cleanup and default output. The file-registry probe was migrated but has not
been rerun: its fixture changes permissions on the configured host registry.

## Scope and constraints

- Inventory tracked ASC-owned shell sources in `asc/` and `scripts/asc/`, including currently disabled extensions, actions, includes, hooks, builder templates and test code. Inspect extensionless or differently named sources and embedded Bash where the source emits executable shell. Classify vendor copies, generated artifacts and fixtures by ownership and purpose. Treat fixtures and expected output as evidence of existing behavior. Edit the maintained source when a generated script needs to change.
- Keep edits at the owning action, include or hook implementation. Retain existing entry points, loading and dispatch boundaries. Prefer a direct test or command. A new helper needs substantial behavior, and a style change needs no new loader, error framework, test runner or shell options.
- Inventory `echo`, including redirected, blank and option-bearing calls, as well as other feedback producers; classify each output by purpose and consumer. The record calls for replacing stdout `echo` with `notice` and stderr `echo` with `throw`. Treat this as a systematic refactor objective, not a mechanical replacement: machine-readable output, generated shell, prompts, protocol data and hook implementations need individual review. In particular, replacing the default notice or throw echo hook with its own dispatcher would recurse.
- Preserve status, stdout and stderr, branch choices, hook effects, cleanup, and state on disk. Add context to diagnostics through a separately reviewed behavior change if their text, stream, or presence would change. Preserve expected silent outcomes such as a predicate returning false, a probe missing an optional resource, or a recoverable return handled by the caller.
- `notice` dispatches pre, main and post instance hooks and returns the final hook status; its default echo hook writes to stdout. Its `ARGS`, `LV`, `HANDLER` and `DEFAULT_VARIANTS` are local to the call, with caller values influencing hook selection. Even when the default text looks identical, hooks, formatting, argument joining, redirection and status may change behavior. Verify those effects and availability at each site; retain and explain cases where they conflict with an output contract.
- Currently, use `throw` through the existing hook path where a fatal exit from the current shell fits. The default echo hook writes to stderr and the default exit code is 1. Inherited `CODE`, `HANDLER`, `LV`, and `DEFAULT_VARIANTS`, as well as the selected hooks, can affect the result. Verify availability at the point of failure. Keep an appropriate direct error path when bootstrap is incomplete or a caller needs to recover. The return mode below is proposed, not available until implemented and verified. [Bootstrap](../../../../asc/bootstrap.sh) · [`throw` implementation](../../../../asc/core/utils/shell.manual-inc.sh#L50)
- The record's blanket stderr instruction conflicts with preserving nonfatal diagnostics and recoverable returns: `throw` exits, and its default hook is not a general stderr replacement. Resolve and document this policy with the shared guidance before declaring whole-tree acceptance. Until then, classify such sites as open decisions; do not silently make them fatal or claim universal `echo` removal. A proposed returning `throw` below would not itself establish the right behavior for every diagnostic.
- Verify distribution in disposable instance fixtures. Adopting an upstream revision and migrating instance-owned scripts in another repository require that instance owner's authorization.

## Installer baseline

Treat the installer as a separate repair. In a disposable copy of `bfafddb2`, `bash asc/core/tests/install.test.sh` failed with `-f: command not found`. The same suite passed at its parent, `c9bad73e`. A separate invocation with a nonexistent target returned 1 at `bfafddb2` and 2 at `c9bad73e`. The installer diff also removed the directory postcondition after `cp -r` and changed the handling of codes 5, 6, 7 and 8. [Installer](../../../../asc/core/install.sh)

- [x] Recheck the installer against the execution baseline. If the regression is still present, review the previous status and diagnostic contracts and the two copy postconditions. Cover a valid target, a nonexistent target, command failures, and a copy that reports success without creating the required file or directory. Keep unrelated installer changes outside the repair.
  - **2026-12-04 integration:** `bfafddb2` `-f: command not found` regression not reproduced on current WIP. Suite covers valid install, nonexistent target (status 2), failed `cp -r` (6), missing-dir postcondition (6), missing `AGENTS.asc.md` postcondition (7). **Still open:** no injection tests for `CODE=5` (`rm -rf` fail) or `CODE=8` (`.asc_extensions_ignore` copy fail).
- [x] Verify install and upgrade separately. Upgrade invokes the selected source tree's installer and maps its failure to upgrade status 2. Check both interfaces through their normal entry points. The isolated pilot can proceed while the installer repair is pending. Integrated acceptance requires the installer tests to pass. [Upgrade action](../../../../asc/core/upgrade.sh#L99)
  - **2026-12-04:** `bash asc/core/tests/install.test.sh` and (after `make reinit` regenerates `data/asc/cache/test-cases.sh`) `make core-test-install` → Ran 10 tests, OK. Includes local-source upgrade `n k` preserve + upgrade→install failure maps to 2.

## Proposed function-scoped error reporting

Today `throw` always exits the current shell, even when called from a function. For an error that must be reported through the same instance hooks but returned to a caller that can clean up or recover, propose extending the existing function with a dynamically scoped `THROW_MODE`, defaulting to `exit` and accepting `return`. Both modes retain the existing argument, level, status, handler and variant settings and the pre, main and post hook calls. After those calls, exit or return the effective `CODE`, including a deliberate hook mutation. Decide and document how invalid modes and invalid or zero status codes behave before implementation; a failure-returning call must yield a nonzero status.

The mode selects control flow, not a hook implementation. `HANDLER` selects how the error is recorded, `CODE` carries its status, and `LV` and `DEFAULT_VARIANTS` already have distinct roles. Do not overload them or add the mode to hook variants without a concrete requirement for hooks to distinguish it. A hook variant cannot return from the function that called `throw`: the hook is sourced within hook dispatch. Likewise, returning from `throw` only returns to its caller; that caller must explicitly return or otherwise handle the failure.

For example, once implemented, a function could use a local mode and propagate a nonzero status:

```bash
local THROW_MODE='return'

operation || throw "Could not complete operation for '$path'." || return $?
```

`THROW_MODE` is implemented in current WIP (`asc/core/utils/shell.manual-inc.sh`); prefer documented usage over inventing wrappers. Review each call site's `CODE` and scope: existing settings are mutable and may persist, so localize them where appropriate without silently changing existing hook-visible behavior. In conditional contexts, a function used on the left of `||` may execute with `errexit` suppressed; inspect and test the operation's body rather than relying on `set -e`. Perform required cleanup before returning or structure a common cleanup path; neither a returning `throw` nor a hook automatically releases locks or removes temporary files.

- [x] Implement and document the smallest compatible extension to `throw`, retaining default exit behavior and existing hook selection, ordering, environment and status semantics. Resolve invalid mode and status behavior explicitly; avoid a separate framework or wrapper that only renames the call.
  - **2026-12-04:** WIP implements unset/empty/`exit` → exit; `return` → return `$CODE`; invalid mode → exit 2; invalid/zero `CODE` after hooks → status 2 per mode. Documented in author-code skill + shell anti-patterns (+ README proposal tags already present).
- [x] Exercise real pre, main and post hooks in both modes, default and custom handler and status, hook status mutation, invalid settings, dynamic-scope restoration and the actual action entry point. In a child shell assert the default still exits; for return mode assert the enclosing shell survives, the calling function stops only when it propagates the status, and cleanup runs. Cover `set -e`, conditional calls and any affected traps or subshells.
  - **2026-12-04:** `bash asc/core/tests/shell.test.sh` / `make core-test-shell` → Ran 20 tests, OK (includes THROW_MODE cases + action entry point).
- [ ] Review error sites individually after this capability is available. Do not convert expected false predicates, optional probes, silent recoverable outcomes or already reported propagation into new diagnostics. Preserve failure codes, cleanup, and test evidence; separately review any changed output or behavior. The local test archive work offers candidates such as configuration errors and lock cleanup, but is not itself proof of a missing mandatory `throw` or authorization to change those files. [Batch setup](../../../../asc/test/test_results.opt-inc.sh) · [Test execution](../../../../asc/test/test.opt-inc.sh)
  - **Still open:** leaf slices retained recoverable stderr+`return`; no bulk `THROW_MODE=return` migration (by design).
- [x] If delivered, update the shared code guidance, shell error record and applicable README proposal to distinguish current exit behavior from the new opt-in return contract. Verify distribution with the existing install and upgrade fixtures.
  - **2026-12-04:** Policy rewrite applied (`shell_conditions` Correct §3 category table; `shell_errors`; `asc-author-code`). Install fixture `cmp` matched skill + both anti-pattern records + `README.asc.md` to selected source.

## Review focus

For each candidate, apply the checks that match its callers.

1. Compare both condition outcomes and the enclosing status. A false `[[ ... ]] && action` yields nonzero where an `if` with no executed branch yields zero. Check final commands in actions, sourced files and functions, including the caller's `errexit` and `ERR` behavior. Keep explicit `if` branches where they convey the contract. In `a && b || c`, failure of `b` also runs `c`.
2. Check the command status and the required result independently when both are contractual. Capture `$?` before another command can overwrite it. In an `if` failure branch, a non-negated condition preserves the original status for immediate capture. Check distinct failure codes and any diagnostics or output that callers consume.
3. Reproduce the actual execution context for `set -e`, `ERR` and `EXIT` traps, pipelines with the caller's `pipefail` setting, command substitutions and subshells. A function or sourced file evaluated in a conditional can run with `errexit` ignored inside it. Exercise the failing operation inside the body and assert which work still runs, which shell exits, and when cleanup occurs.
4. Where a candidate uses `throw`, verify the selected hooks and the resulting status and streams under contract-relevant default and non-default settings. Use the real action or hook path for at least one representative case. Run a fatal-path test in a child shell so shUnit2 can assert the result. If the proposed return mode is delivered, also verify explicit status propagation and cleanup in the calling function.
5. For `notice`, compare exact output bytes, newlines, stream, return status and continuation with the baseline, including empty and multiline messages, multiple arguments, echo options, redirection and command substitution where relevant. Exercise real pre, main and post hooks, default and selected variants, hook failure, and restoration of caller variables. Check that diagnostic hooks do not recursively dispatch themselves and that data consumers receive unchanged output.
6. Pass multiline diagnostics as quoted arguments, not stdin or a heredoc to `throw`: the default hook reads `ARGS`. When the diagnostic convention requires surrounding blank lines, include them in the argument and verify the resulting bytes and selected hook. Preserve a required non-default status with `CODE` and test it. Review grouped commands and DSL calls for subshell, failure propagation and `errexit` effects before using an outer `|| throw`.

## 1. Inventory and contract map

- [x] Record the revision and any local changes. Start with `git ls-files -z -- asc scripts/asc`, read the NUL-delimited paths, and inspect shell shebangs and source references as well as `.sh` suffixes. Use the active action and hook inventories to trace dispatch in each test fixture. Keep disabled extensions in the source inventory.
  - Sidecar: `data/tmp/2026-12-04-notice-throw-inventory.md` (rev `d3f5c4b9` + noted WIP).
- [x] Search for `echo`, `printf` and other output, guards, `$?` checks, `exit`, `return`, diagnostics, `notice` and `throw`, then review each in-scope source. Classify human feedback, machine-consumed output, generated content, prompts and hook internals; identify stdout, stderr and redirects. For a candidate, trace direct callers, Make and hook dispatch, and any documented or observed external contract. Record bootstrap state, status, output bytes and consumers, hook effects, cleanup and postconditions, plus the existing verification entry point or a specific coverage gap. Retain ambiguous cases with the reason.
- [x] Reconcile the record's stdout and stderr prescriptions with output protocols, nonfatal stderr, bootstrap and dispatcher internals. Record decisions and any guidance corrections as separately reviewed work, rather than counting unresolved exceptions as migrated.
  - Policy: `data/tmp/2026-12-04-feedback-policy-decision.md` + applied rewrite `data/tmp/2026-12-04-policy-docs-rewrite.md`.
- [x] Group the inventory by script owner and dependency. Keep installer and bootstrap work distinct from leaf actions. Review the affected tests and templates with their owning slice. Use a local sidecar under `data/tmp/` for the detailed inventory after confirming ignore rules. Record decisions, deferred work and links to test evidence in this plan.

## 2. Establish a safe pilot

- [x] Select a bootstrapped leaf action with eligible stdout feedback and a guard or fatal failure path, an existing focused suite, and a disposable fixture. If no single action has both, select a second focused pilot. Prefer local operations with controllable inputs and failure injection. Record the exact actions, test commands and fixtures before editing.
- [x] Run the focused suite and capture baseline results for the affected paths. Add coverage in the owning suite where an affected contract lacks it. Record any confirmed baseline defect separately and review its intended behavior before changing it.
- [x] Make the smallest eligible `notice` and `throw` rewrites. Run `bash -n` on the edited scripts and rerun the same focused tests. Compare status, exact output, hook effects and side effects against the baseline, including failure injection and relevant non-default hooks. Review the diff against the applicable templates and anti-patterns before expanding the rollout.
  - Pilot + independent review: `data/tmp/2026-12-04-pilot-migration-report.md`, `…-pilot-independent-review.md` (approve with nits). Agreed pattern: `…-agreed-migration-pattern.md`.

## 3. Migrate the inventoried slices

- [x] Repeat the pilot checks for each reviewed slice. For bootstrap and autoload changes, exercise cold and initialized runs and any affected optional include or hook variant. Check that relevant `@return` documentation still describes the caller contract. Record retained cases and the reasons.
  - Slices A–F reports under `data/tmp/2026-12-04-slice-*.md`. Dispatcher/bootstrap/installer frozen from leaf slices. **Remaining eligible progress `echo` still present** (esp. disabled contrib/db/remote hooks) — not systematic completion.
- [x] Capture each suite's exit status and actual assertions. In shUnit2, setup guards that prevent assertions must record a failure with `fail`. Treat an empty, skipped or undiscovered suite as missing coverage for the affected path. Record commands, configuration and executed cases.
  - Integration re-ran owning focused suites with real asserts (see § Integration acceptance). Empty/stub builder template suite ran 1 TODO case (not treated as migration coverage).
- [ ] Check Bash produced from affected templates with `bash -n` and the relevant success and failure cases. The builder render action and its template test are stubs today. For an affected authoring template, fill its placeholders in a disposable fixture and record how it was expanded. If a real consumer is identified, exercise that path as well. [Render action](../../../../asc/extensions/builder/tpl/render.sh) · [Template test](../../../../asc/extensions/builder/test/core/template.test.sh)
  - **Still open / out of notice-throw scope:** templates have no echo/notice/throw literals; render remains stub.
- [ ] If the test-group template is selected, address failure forwarding as a separate behavior issue. A manually expanded two-suite fixture with a stub batch function returned 0 when its first suite failed and its second passed. Verify that the entry point forwards the failure through the real batch function before accepting a correction. [Test-group template](../../../../asc/extensions/builder/subject/test_group.tpl.sh#L19) · [Tests record](../../../anti-patterns/asc/tests.md#exit-codes-forwarding)
  - **Still open:** `test_group.tpl.sh` still loops `f_test_batch_exec` without `|| exit $?` (separate defect).

## 4. Whole-tree acceptance and distribution

- [ ] Re-enumerate in-scope sources and reconcile every output and condition candidate with the inventory. Record eligible changes completed, deliberate retentions, unresolved policy conflicts and approved follow-up repairs. Resolve the stderr policy and account for remaining `echo` sites by purpose before claiming systematic completion. Review diffs against applicable templates and anti-patterns and verify the tracked changes are limited to the reviewed source, tests and documentation.
  - **Partial 2026-12-04:** re-enumerated (≈1504 echo line hits / 165 files vs inventory ~1908/185); stderr policy resolved in guidance; remaining eligible human stdout echoes and recoverable Aborting+return retained by policy. Systematic echo-account-by-purpose **not** closed enough to claim completion.
- [x] In an initialized disposable checkout, run `make core-test` and any additional owning extension suites from the inventory. Enable affected extensions in the fixture as needed and verify their suites actually ran. Record failed, skipped and blocked checks and their causes. Resolve missing required coverage before marking the migration complete.
  - **2026-12-04 blocker fix:** after `ds`→`dsl` suite/recipe alignment + `next_steps` live-`INSTANCE_TYPE` asserts + removing empty `return_error` stub, disposable `make core-test` **OK** (includes `dsl` 16, `next_steps` 5, `file_registry` 2, builder template stub 1). Live-tree `bash asc/core/tests/*.test.sh`: **32/32 OK**. Cache still needs `make reinit` for single-case Make targets.
- [x] Run `make core-test-install` in the initialized disposable checkout, or `bash asc/core/tests/install.test.sh` from the project root in a cold fixture without generated test targets. Reuse the install and local-source upgrade fixtures and verify the source revision. Compare the installed `asc-author-code` skill, both shell anti-pattern records and `README.asc.md` against the selected source. Assert instance-owned files and settings are preserved, including local extension settings, `AGENTS.md`, `.gitignore`, `Makefile`, and project-specific scripts. Use the existing local-source upgrade path (`n k`) to exercise replacement and read back the result.
  - Cold `bash` + post-reinit `make core-test-install` OK; guidance `cmp` MATCH; upgrade preserve cases in suite OK. Gaps: CODE 5/8 injection tests still absent.
- [ ] Record the verification results and remaining rollout scope here. Mark this plan completed when the mother migration and fixture acceptance pass. Track any real-instance adoption with the instance owner.
  - **Not completed** (suite blockers cleared; whole-tree echo account / CODE 5/8 / builder forwarding / F2–F6 nits remain). Evidence: `data/tmp/2026-12-04-integration-acceptance.md`, `data/tmp/2026-12-04-acceptance-blocker-fix.md`.

## Integration acceptance (2026-12-04)

**Verdict: NOT ACCEPTED — plan remains open.**

Coordinator integration agent edited **only this plan file** among tracked docs; wrote gitignored report `data/tmp/2026-12-04-integration-acceptance.md`. No mass migration; no commit/push; shared WIP preserved. Skill gap: `AGENTS.asc.md` → `.agents/skills/asc-upstream-sync` **absent**.

### Deferred-item classification

| Item | Classification |
|---|---|
| install CODE=5/8 injection tests | **Still open** (6/7/fail-cp covered; 5/8 not) |
| `dsl.test.sh` `make ds`→`dsl` rename drift | **Cleared 2026-12-04** (tests + companion guard; see § Acceptance blocker fix) |
| `next_steps.test.sh` INSTANCE_TYPE=dev vs core | **Cleared 2026-12-04** (suite follows live `INSTANCE_TYPE`) |
| builder `test_group`/`core.hook` exit forwarding | **Still open** (out of notice/throw style) |
| Make test-case cache missing for some single-case targets | **Still open** until `make reinit` writes `data/asc/cache/test-cases.sh`; batch `test-core` path works without it |
| pre-bootstrap setup paths retained by design | **Out of scope / fixed as design** (Slice E retained) |
| eligible human stdout `echo` leftovers; F2–F6 nits; THROW_MODE site review | **Still open** (independent accept-with-nits) |

### Fixture commands (disposable rsync checkout under `data/tmp/integration-acceptance-*`)

| Command | Result |
|---|---|
| `make core-test` | **FAIL** abort at `dsl.test.sh` (20 asserts; `Nothing to be done for 'ds'`) — **superseded** by § Acceptance blocker fix |
| `bash asc/core/tests/*.test.sh` loop | **30 OK / 2 FAIL** (`dsl`, `next_steps`); all others ran ≥1 real test case — **superseded** |
| `bash` / `make core-test-install` (after reinit cache) | **OK** (10) |
| `make core-test-shell` (after reinit cache) | **OK** (20) |
| `make core-test-wrap` before reinit | **blocked** missing `test-cases.sh` |
| Install guidance `cmp` skill + anti-patterns + `README.asc.md` | **MATCH** |
| Enabled ext focused: `file_registry.test.sh` | **OK** (2) |
| Disabled-tree samples (compose/remote/drupalwt) | OK where host programs present; mysql/pgsql required_programs env-fail (Slice F) |

## Acceptance blocker fix (2026-12-04)

**Suite blockers cleared; plan remains open** (whole-tree echo account, CODE 5/8, builder forwarding, F2–F6). Report: `data/tmp/2026-12-04-acceptance-blocker-fix.md`. Skill gap: `asc-upstream-sync` still **absent**. No commit/push; shared WIP preserved.

### Fixes

| Area | Change |
|---|---|
| `asc/make/default.mk` | `.PHONY` `ds`→`dsl`; restore companion-goal parse refusal for `make dsl` (dropped in rename) |
| `asc/core/tests/dsl.test.sh` | Make carrier invocations `ds`→`dsl`; keep hardcoded pivot reservation name `ds` |
| `asc/core/tests/next_steps.test.sh` | Docroot/gates asserts follow live readonly `INSTANCE_TYPE`; keep core specimen content checks; stage disposable human/gates pair when missing |
| `asc/core/utils/shell.manual-inc.sh` | Remove empty WIP `return_error()` stub (broke file parse; `notice` never loaded) |

### Evidence

| Command | Result |
|---|---|
| `bash asc/core/tests/dsl.test.sh` | **OK** (16) |
| `bash asc/core/tests/next_steps.test.sh` | **OK** (5) |
| `bash asc/core/tests/file_registry.test.sh` | **OK** (2) spot-check post-F1 |
| `bash asc/core/tests/*.test.sh` | **32/32 OK** |
| disposable `make core-test` (cache via reinit; sidecars present) | **OK** (exit 0); `dsl` 16 + `next_steps` 5 included |
