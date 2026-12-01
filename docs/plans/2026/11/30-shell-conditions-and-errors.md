# ASC shell conditions and errors migration plan

Status: draft

Apply the shared condition and error-handling standard to ASC-owned shell code in the mother repository. Preserve observable behavior in style changes and review any defect fix on its own merits.

The shared code skill and anti-pattern records provide the working guidance. The README wording remains a proposal. Execution requires separate authorization. [ASC code skill](../../../../.agents/skills/asc-author-code/SKILL.md#conditions-and-errors) · [Shell conditions](../../../anti-patterns/asc/shell_conditions.md) · [Shell errors](../../../anti-patterns/asc/shell_errors.md) · [README proposal](../../../../README.md#skills-instructions-capabilities-agentsmd--skillmd)

Run from the project root with Bash 4+. Follow shared project guidance and use existing actions and shUnit2 suites for verification. [AGENTS.asc.md](../../../../AGENTS.asc.md)

## Scope and constraints

- Inventory tracked ASC-owned shell sources in `asc/` and `scripts/asc/`, including currently disabled extensions, actions, includes, hooks, builder templates and test code. Inspect extensionless or differently named sources and embedded Bash where the source emits executable shell. Classify vendor copies, generated artifacts and fixtures by ownership and purpose. Treat fixtures and expected output as evidence of existing behavior. Edit the maintained source when a generated script needs to change.
- Keep edits at the owning action, include or hook implementation. Retain existing entry points, loading and dispatch boundaries. Prefer a direct test or command. A new helper needs substantial behavior, and a style change needs no new loader, error framework, test runner or shell options.
- Preserve status, stdout and stderr, branch choices, hook effects, cleanup, and state on disk. Add context to diagnostics through a separately reviewed behavior change if their text, stream, or presence would change. Preserve expected silent outcomes such as a predicate returning false, a probe missing an optional resource, or a recoverable return handled by the caller.
- Currently, use `throw` through the existing hook path where a fatal exit from the current shell fits. The default echo hook writes to stderr and the default exit code is 1. Inherited `CODE`, `HANDLER`, `LV`, and `VARIANTS`, as well as the selected hooks, can affect the result. Verify availability at the point of failure. Keep an appropriate direct error path when bootstrap is incomplete or a caller needs to recover. The return mode below is proposed, not available until implemented and verified. [Bootstrap](../../../../asc/bootstrap.sh) · [`throw` implementation](../../../../asc/core/utils/shell.manual-inc.sh#L50)
- Verify distribution in disposable instance fixtures. Adopting an upstream revision and migrating instance-owned scripts in another repository require that instance owner's authorization.

## Installer baseline

Treat the installer as a separate repair. In a disposable copy of `bfafddb2`, `bash asc/test/core/install.test.sh` failed with `-f: command not found`. The same suite passed at its parent, `c9bad73e`. A separate invocation with a nonexistent target returned 1 at `bfafddb2` and 2 at `c9bad73e`. The installer diff also removed the directory postcondition after `cp -r` and changed the handling of codes 5, 6, 7 and 8. [Installer](../../../../asc/core/install.sh)

- [ ] Recheck the installer against the execution baseline. If the regression is still present, review the previous status and diagnostic contracts and the two copy postconditions. Cover a valid target, a nonexistent target, command failures, and a copy that reports success without creating the required file or directory. Keep unrelated installer changes outside the repair.
- [ ] Verify install and upgrade separately. Upgrade invokes the selected source tree's installer and maps its failure to upgrade status 2. Check both interfaces through their normal entry points. The isolated pilot can proceed while the installer repair is pending. Integrated acceptance requires the installer tests to pass. [Upgrade action](../../../../asc/core/upgrade.sh#L99)

## Proposed function-scoped error reporting

Today `throw` always exits the current shell, even when called from a function. For an error that must be reported through the same instance hooks but returned to a caller that can clean up or recover, propose extending the existing function with a dynamically scoped `THROW_MODE`, defaulting to `exit` and accepting `return`. Both modes retain the existing argument, level, status, handler and variant settings and the pre, main and post hook calls. After those calls, exit or return the effective `CODE`, including a deliberate hook mutation. Decide and document how invalid modes and invalid or zero status codes behave before implementation; a failure-returning call must yield a nonzero status.

The mode selects control flow, not a hook implementation. `HANDLER` selects how the error is recorded, `CODE` carries its status, and `LV` and `VARIANTS` already have distinct roles. Do not overload them or add the mode to hook variants without a concrete requirement for hooks to distinguish it. A hook variant cannot return from the function that called `throw`: the hook is sourced within hook dispatch. Likewise, returning from `throw` only returns to its caller; that caller must explicitly return or otherwise handle the failure.

For example, once implemented, a function could use a local mode and propagate a nonzero status:

```bash
local THROW_MODE='return'

operation || throw "Could not complete operation for '$path'." || return $?
```

This is a proposed usage, not a current API. Review each call site's `CODE` and scope: existing settings are mutable and may persist, so localize them where appropriate without silently changing existing hook-visible behavior. In conditional contexts, a function used on the left of `||` may execute with `errexit` suppressed; inspect and test the operation's body rather than relying on `set -e`. Perform required cleanup before returning or structure a common cleanup path; neither a returning `throw` nor a hook automatically releases locks or removes temporary files.

- [ ] Implement and document the smallest compatible extension to `throw`, retaining default exit behavior and existing hook selection, ordering, environment and status semantics. Resolve invalid mode and status behavior explicitly; avoid a separate framework or wrapper that only renames the call.
- [ ] Exercise real pre, main and post hooks in both modes, default and custom handler and status, hook status mutation, invalid settings, dynamic-scope restoration and the actual action entry point. In a child shell assert the default still exits; for return mode assert the enclosing shell survives, the calling function stops only when it propagates the status, and cleanup runs. Cover `set -e`, conditional calls and any affected traps or subshells.
- [ ] Review error sites individually after this capability is available. Do not convert expected false predicates, optional probes, silent recoverable outcomes or already reported propagation into new diagnostics. Preserve failure codes, cleanup, and test evidence; separately review any changed output or behavior. The local test archive work offers candidates such as configuration errors and lock cleanup, but is not itself proof of a missing mandatory `throw` or authorization to change those files. [Batch setup](../../../../asc/test/test_results.opt-inc.sh) · [Test execution](../../../../asc/test/test.opt-inc.sh)
- [ ] If delivered, update the shared code guidance, shell error record and applicable README proposal to distinguish current exit behavior from the new opt-in return contract. Verify distribution with the existing install and upgrade fixtures.

## Review focus

For each candidate, apply the checks that match its callers.

1. Compare both condition outcomes and the enclosing status. A false `[[ ... ]] && action` yields nonzero where an `if` with no executed branch yields zero. Check final commands in actions, sourced files and functions, including the caller's `errexit` and `ERR` behavior. Keep explicit `if` branches where they convey the contract. In `a && b || c`, failure of `b` also runs `c`.
2. Check the command status and the required result independently when both are contractual. Capture `$?` before another command can overwrite it. In an `if` failure branch, a non-negated condition preserves the original status for immediate capture. Check distinct failure codes and any diagnostics or output that callers consume.
3. Reproduce the actual execution context for `set -e`, `ERR` and `EXIT` traps, pipelines with the caller's `pipefail` setting, command substitutions and subshells. A function or sourced file evaluated in a conditional can run with `errexit` ignored inside it. Exercise the failing operation inside the body and assert which work still runs, which shell exits, and when cleanup occurs.
4. Where a candidate uses `throw`, verify the selected hooks and the resulting status and streams under contract-relevant default and non-default settings. Use the real action or hook path for at least one representative case. Run a fatal-path test in a child shell so shUnit2 can assert the result. If the proposed return mode is delivered, also verify explicit status propagation and cleanup in the calling function.

## 1. Inventory and contract map

- [ ] Record the revision and any local changes. Start with `git ls-files -z -- asc scripts/asc`, read the NUL-delimited paths, and inspect shell shebangs and source references as well as `.sh` suffixes. Use the active action and hook inventories to trace dispatch in each test fixture. Keep disabled extensions in the source inventory.
- [ ] Search for guards, `$?` checks, `exit`, `return`, diagnostics and `throw`, then review each in-scope source. For a candidate, trace direct callers, Make and hook dispatch, and any documented or observed external contract. Record the relevant bootstrap state, status, output, cleanup and postconditions, plus the existing verification entry point or a specific coverage gap. Retain ambiguous cases with the reason.
- [ ] Group the inventory by script owner and dependency. Keep installer and bootstrap work distinct from leaf actions. Review the affected tests and templates with their owning slice. Use a local sidecar under `data/tmp/` for the detailed inventory after confirming ignore rules. Record decisions, deferred work and links to test evidence in this plan.

## 2. Establish a safe pilot

- [ ] Select one bootstrapped leaf action with an eligible guard or failure path, an existing focused suite, and a disposable fixture. Prefer a local operation with controllable inputs and failure injection. Record the exact action, test command and fixture before editing.
- [ ] Run the focused suite and capture baseline results for the affected paths. Add coverage in the owning suite where an affected contract lacks it. Record any confirmed baseline defect separately and review its intended behavior before changing it.
- [ ] Make the smallest eligible rewrite. Run `bash -n` on the edited scripts and rerun the same focused tests. Compare status, output and side effects against the baseline, including any failure injection. Review the diff against the applicable templates and anti-patterns before expanding the rollout.

## 3. Migrate the inventoried slices

- [ ] Repeat the pilot checks for each reviewed slice. For bootstrap and autoload changes, exercise cold and initialized runs and any affected optional include or hook variant. Check that relevant `@return` documentation still describes the caller contract. Record retained cases and the reasons.
- [ ] Capture each suite's exit status and actual assertions. In shUnit2, setup guards that prevent assertions must record a failure with `fail`. Treat an empty, skipped or undiscovered suite as missing coverage for the affected path. Record commands, configuration and executed cases.
- [ ] Check Bash produced from affected templates with `bash -n` and the relevant success and failure cases. The builder render action and its template test are stubs today. For an affected authoring template, fill its placeholders in a disposable fixture and record how it was expanded. If a real consumer is identified, exercise that path as well. [Render action](../../../../asc/extensions/builder/tpl/render.sh) · [Template test](../../../../asc/extensions/builder/test/core/template.test.sh)
- [ ] If the test-group template is selected, address failure forwarding as a separate behavior issue. A manually expanded two-suite fixture with a stub batch function returned 0 when its first suite failed and its second passed. Verify that the entry point forwards the failure through the real batch function before accepting a correction. [Test-group template](../../../../asc/extensions/builder/subject/test_group.tpl.sh#L19) · [Tests record](../../../anti-patterns/asc/tests.md#exit-codes-forwarding)

## 4. Whole-tree acceptance and distribution

- [ ] Re-enumerate in-scope sources and reconcile every candidate with the inventory. Record eligible changes completed, deliberate retentions and approved follow-up repairs. Review diffs against applicable templates and anti-patterns and verify the tracked changes are limited to the reviewed source, tests and documentation.
- [ ] In an initialized disposable checkout, run `make test-core` and any additional owning extension suites from the inventory. Enable affected extensions in the fixture as needed and verify their suites actually ran. Record failed, skipped and blocked checks and their causes. Resolve missing required coverage before marking the migration complete.
- [ ] Run `make test-core-install` in the initialized disposable checkout, or `bash asc/test/core/install.test.sh` from the project root in a cold fixture without generated test targets. Reuse the install and local-source upgrade fixtures and verify the source revision. Compare the installed `asc-author-code` skill, both shell anti-pattern records and `README.asc.md` against the selected source. Assert instance-owned files and settings are preserved, including local extension settings, `AGENTS.md`, `.gitignore`, `Makefile`, and project-specific scripts. Use the existing local-source upgrade path (`n k`) to exercise replacement and read back the result.
- [ ] Record the verification results and remaining rollout scope here. Mark this plan completed when the mother migration and fixture acceptance pass. Track any real-instance adoption with the instance owner.
