# ASC shell conditions and errors migration plan

Status: draft

**Goal:** Apply the shared condition and error-handling standard across ASC-owned shell scripts while preserving their observable contracts.

**Standard:** [asc-author-code](../../../../.agents/skills/asc-author-code/SKILL.md#conditions-and-errors), [shell conditions](../../../anti-patterns/asc/shell_conditions.md), and [shell errors](../../../anti-patterns/asc/shell_errors.md). The README wording is still a proposal. This plan authorizes no execution by itself.

**Approach:** Inventory and classify first; migrate in small, independently verified slices. A short guard and `throw` are preferred only where their Bash status and ASC runtime behavior fit the existing contract. Fix actual defects separately from style changes, with their own expected behavior and tests.

**Environment:** Bash 4+, ASC bootstrap and shUnit2. Run from the project root and follow `AGENTS.asc.md`, including the code and actions skills. No extra shell framework is required.

## Scope and constraints

- Inventory tracked ASC-owned `*.sh` in `asc/` and `scripts/asc/`, including actions, includes, hooks, builder templates, and tests. Exclude `asc/vendor/` and other third-party copies; record any other exclusions with their owner and reason. Do not rewrite generated runtime artifacts under `data/` or instance-owned scripts in other repositories.
- The current inventory is a starting point, not a fixed file list: `git ls-files '*.sh' ':!:asc/vendor/**'` currently returns 654 paths throughout this checkout. Resolve membership and additions at execution time, including shell files without a `.sh` suffix if they are ASC-owned and in scope.
- Preserve outputs, side effects, branch choices, failure propagation, cleanup, postconditions, documented or consumed exit codes, and behavior in sourced versus executed contexts. Intentional behavior changes require a separately reviewed decision and focused tests.
- `throw` exits the current shell and invokes hooks; its `CODE` defaults to 1 and may be inherited, as can handler settings. Verify availability and intended hook effects, status and diagnostics at each call site. Retain a direct stderr/return/exit path before bootstrap, during bootstrap, or where `throw` would violate a contract.
- Do not replace `if` mechanically: multiple actions or branches, recoverable outcomes, `set -e`, `ERR` traps, pipelines, command substitutions, subshells and function return statuses require semantic review. Do not replace a command plus a postcondition with only the command-status check.
- Review the current `asc/core/install.sh` separately before using it as a migration example: its bare `-f` command is not a file test, and its recent changes altered distinct exit codes and a copy postcondition. Establish the intended contracts and add focused tests before correcting or migrating it.
- Mother changes reach other instances through their selected upstream installer/upgrade, not automatically. Instance-owned code requires a separate owner-approved rollout; do not access or change other instances under this plan without authorization.

## Review focus

For each migrated slice, demonstrate these where applicable:

1. False guards in a function do not accidentally change its successful return status or trigger `errexit`.
2. Failing commands and missing postconditions are both detected, with required diagnostics and status.
3. Recoverable failures and sourced includes do not unexpectedly exit the caller; cleanup and traps still run as contracted.
4. Pipelines, substitutions, hook variants and functions used on the left of `||` propagate the same intended failure and preserve needed context; test functions whose internal `errexit` can be suppressed by that position.
5. Alternate `CODE` / handler settings and existing callers retain their supported behavior; tests do not assume default hooks when overrides matter.

## 1. Inventory and contract map

**Files:** Read tracked shell files, `asc/extensions/builder/subject/`, `asc/test/`, and their callers; produce a dated inventory under `data/` using the instance's actual ignore rules. Do not assume that path is tracked or suitable for durable decisions.

- [ ] Record the commit/worktree baseline and enumerate in-scope paths using NUL-safe Git output; inspect shebangs and extensionless executable candidates as well. Classify vendor, generated, fixtures and intentionally retained examples separately.
- [ ] Search for multi-line simple guards, `$?` checks, `exit`, `return`, error output and `throw`; supplement searches with file-by-file review because text matches cannot prove coverage. Map each candidate to its caller, bootstrap state, branch behavior, error code, cleanup, diagnostics, and test or reason no runtime test applies.
- [ ] Group files into bounded slices by owner and dependency: core/bootstrap and installer; instance/host utilities; each `asc/extensions/` subject; `scripts/asc/contrib/asc/`; builder templates; and tests/fixtures. Record priority, size, owner, dependencies and verification command for each slice. Freeze and review the manifest before editing; reconcile new files at final audit.
- [ ] Identify external callers and documented status contracts before changing codes. Identify tests that depend on exact stderr, hook output, or exit status. List intentional behavior fixes as separate proposals rather than hiding them in the style migration.

## 2. Establish a safe pilot

**Files:** Select a bootstrapped action and its existing focused tests from the manifest, avoiding the installer until its contracts are resolved.

- [ ] Add focused tests for a valid path, a rejected condition, a failing command, and any independent postcondition. Check status, diagnostics, and side effects against the pre-change contract. Run the tests on the baseline and record results; when adding a test for a confirmed existing defect, record the expected baseline failure separately.
- [ ] Rewrite only eligible single-action guards and fatal failures according to the skill. Keep explicit branches and direct `return` / `exit` paths where needed. Preserve each required status and hook behavior; if not equivalent, defer the candidate.
- [ ] Run `bash -n` on changed shell files and the owning focused test suite using its supported ASC entry point. Compare success and injected failure results to baseline; inspect the diff against applicable templates and anti-patterns. Resolve failures before expanding the rollout.

## 3. Migrate the inventoried slices

**Files:** The manifest from step 1; change one reviewed slice at a time, including matching templates and tests only when appropriate.

- [ ] Before each slice, confirm its baseline and add focused coverage for untested contracts that the edit could affect. In particular, exercise both guard outcomes, failed commands, existing postconditions, meaningful non-default codes, cleanup, and sourced/standalone paths where applicable.
- [ ] Convert eligible code. Preserve `$?` immediately when its numeric value matters; avoid `! command` if the original failure code is needed. Keep separate checks for successful command execution and required resulting state. Record deferred candidates and the reason.
- [ ] Run `bash -n` on changed shell files and each slice's focused test entry points. Check actual assertions and exit codes, including shUnit2 guards that must invoke `fail`. Record command, result and scope in the manifest. Review each diff and resolve regressions before the next slice.
- [ ] Review builder templates and their generated examples against the standard and validate generated scripts where templates actually contain affected patterns. Update expected fixtures only for an intentional, reviewed observable change.

## 4. Whole-tree acceptance and distribution

- [ ] Re-enumerate in-scope files and reconcile the manifest: every candidate is migrated, deliberately retained with a reason, or assigned to a separate approved behavior change. Review changed shell files against applicable anti-patterns and templates; confirm no unrelated vendor or generated files changed.
- [ ] Run `make test-core` and the relevant extension suites identified in the manifest through supported ASC actions. Record actual pass/fail/blocked results and environment limits. Do not call the migration complete while required checks or candidates remain unresolved.
- [ ] In disposable fixtures, run the applicable existing installer/upgrade tests and verify that the updated `asc-author-code` skill and both anti-pattern records arrive in the instance, with local instance-owned settings preserved. Verify the selected source revision; an unrun upgrade does not establish deployment to any real instance.
- [ ] Summarize completed slices, retained exceptions, intentional behavior changes, test evidence, and rollout limitations. Update this plan's status only after acceptance; propose separately how instance owners adopt the upstream release and handle their own scripts.
