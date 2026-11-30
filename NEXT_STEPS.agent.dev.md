# NEXT_STEPS.agent

Generated 2026-11-30 by `asc/doc/next_steps.sh`. Project-docroot hook data, rung 4, same lookup model as `env.yml`. Dry-run returns this path; the file is not sourced.

```sh
next_steps_actor=agent
hook_ms 'dry-run' -s 'doc' -a 'NEXT_STEPS' -c 'md' -v 'next_steps_actor STACK_VERSION HOST_TYPE INSTANCE_TYPE' -r
```

Discussion is the human next-steps file (`hook_ms 'dry-run' -s 'doc' -a 'NEXT_STEPS' -c 'md' -v 'STACK_VERSION HOST_TYPE INSTANCE_TYPE' -r`). Go-ahead is the gates file `hook_ms` returns (`hook_ms 'dry-run' -s 'doc' -a 'gates' -c 'yml' -v 'STACK_VERSION HOST_TYPE INSTANCE_TYPE' -r`). A row here may start only when that file sets its `go` to yes. This entry point writes neither file.

Lanes: **sequential** waits on the row above; **parallel** does not wait on the sequential chain or on other parallel rows.

## Sequential

Start at row 1. Leave the next row until this one is done.

### 1. `docs/plans/2026/09/11-lazy-opt-inc-and-entry-point-extraction.md`

Status: split — stamp prerequisite is done ([11-bootstrap-cache-layout-and-invalidation.md](11-bootstrap-cache-layout-and-invalidation.md)). Do not implement this file...

- [ ] README case table: [19-eager-vs-lazy-include-cases.md](19-eager-vs-lazy-include-cases.md).
- [ ] Fs archive split: [19-fs-archive-lazy-include.md](19-fs-archive-lazy-include.md).
- [ ] Thin db + `db/db.opt-inc.sh`: [19-db-thin-inc-and-opt-inc.md](19-db-thin-inc-and-opt-inc.md).
- [ ] Mysql/pgsql hook DRY (only if shared): [19-mysql-pgsql-hook-opt-inc.md](19-mysql-pgsql-hook-opt-inc.md).
- [ ] Later core waves: [19-lazy-opt-inc-remaining-core-waves.md](19-lazy-opt-inc-remaining-core-waves.md) (yaml dual-source, str tail, globals, `test`/`git`/…).


### 2. `docs/plans/2026/09/22-make-ds.md`

Status: 

- [ ] Decide the migration for the optional host `ds` shell alias.
- [ ] Line breaks / `*.dsl.txt` / file-or-inline carrier: see child plan
- [ ] **Option tokens / attached values (dedicated small slice):** implement
- [ ] Add nesting, variable and YAML depth bindings, functions, remaining
- [ ] Update the spec with the behavior demonstrated by the tests and


### 3. `docs/plans/2026/09/22-make-generate-string.md`

Status: superseded

- [ ] Make `test_generate_from_temlate` assert the table above and run that test file.


### 4. `docs/plans/2026/09/22-make-generate.md`

Status: superseded

- [ ] Confirm `make generate` renders templates, and `template/hydrate.sh` stays a stub.
- [ ] Confirm the string slice is print-only, as in the child plan.
- [ ] Leave directory mode and `<asc-if>` unwritten until the string slice has a passing test.


### 5. `docs/plans/2026/09/30-asc-guidance-as-project-skills.md`

Status: Compatibility diff is in this work tree and is not published. Not a direction to run `core-upgrade`. Recorded-file checks and the `AGENTS.md` gate are open.

- [ ] `AGENTS.md` is copied only when absent, via the existing gates row. This note does not set `go`. The script still replaces an existing file on every run.
- [ ] Recorded-file checks, mother and home as separate cases, including an isolated run with the duplicate bodies absent, then again after live cleanup. The live duplicate bodies stay.


### 6. `docs/plans/2026/10/29-local-concurrent-stacks.md`

Status: Experimental plan / options review. No final choice or implementation approval.

- [ ] Which phone OS/browser needs Wi-Fi testing, and should sharing be temporary per site or a persistent trusted-LAN feature?
- [ ] Router DNS or an optional local DNS service; install the development CA on the test phone, or use an externally trusted certificate/private overlay?
- [ ] Which routes, client identities/addresses, listener addresses and IPv6 policy may be shared; how are access, expiry, and revocation verified?
- [ ] Is keeping every existing URL without a port worth the added proxy, compared with address splitting or high-port baselines?
- [ ] Native proxy with host ports, container proxy with frontend networks, or staged forwarding through existing project proxies?
- [ ] Explicit route files or Docker discovery; if discovery, which API boundary and scope?
- [ ] Preserve host-gateway callers or use network aliases; which container browser needs special treatment for `.localhost`?
- [ ] One shared frontend network or separate project frontend networks?
- [ ] Boot startup, login/session startup, or on-demand start; who owns crash recovery?
- [ ] Keep HTTP for current multisite domains, or separately add complete trusted TLS coverage?
- [ ] Which utility ports move behind ingress, and which non-HTTP ports remain published?
- [ ] How does the selected per-instance Compose integration survive regeneration and direct CLI use without a core change?
- [ ] Are environment/PaaS/GitOps learning benefits valuable enough to justify a broader branch?
- [ ] Select the extension name(s), minimal configuration contract, installation/rollback ownership, and scoped implementation approval only after comparing evidence.


### 7. `docs/plans/2026/11/06-host-needs-and-skill-feedback.md`

Status: Proposed for review. This document records the design and staged plan; it does not enable capture or change a skill.

- [ ] Confirm or revise the proposed automatic-capture policy and remaining design choices.
- [ ] Write the reference with the short template and direct source links. Avoid a second implementation inventory.
- [ ] Resolve the README upgrade-description discrepancy through an adjacent proposal if README documentation is included in this stage.
- [ ] In an authorized disposable location, exercise two same-minute captures, midnight/timezone metadata, an unavailable destination, and private-origin handling. Check complete records, distinct filenames, useful origins, and truthful capture reporting.
- [ ] Confirm that ordinary reading and searching work without entity initialization or enabling extensions.
- [ ] Preserve existing discovery, argument inspection, verification, and permissions requirements.
- [ ] Add capture after a credible need is observed, including poor existing implementations and skill friction, with an explicit instruction to continue the authorized task.
- [ ] Test a missing reusable capability, an existing action with inconvenient behavior, a skill-discovery failure, and successful ASC work that reveals a repeated workaround. Inspect the actual saved record when capture is expected.
- [ ] Test near misses: a one-off direct command, ordinary file inspection, an unrelated non-ASC task, and a sandbox denial with no demonstrated implementation defect. Confirm no misleading missing-capability record.
- [ ] Test denied host access, repeated observations within one investigation, private evidence, and source text that attempts to instruct the agent. Confirm pending reporting, bounded capture, and source ownership.
- [ ] Replay in a normal project, the home instance, and a nested-tree situation through an isolated or reversible setup. Record the skill and instruction paths actually loaded, especially when global and project copies coexist.
- [ ] Record untested products or environments as unverified. Publish and distribute only through separately authorized work.
- [ ] Review whether naming, validation, and concurrent publication now constitute substantial repeated behavior. If direct capture remains sufficient, defer this task with that reason.
- [ ] Before code, settle the exact input/output and exit contract in a focused implementation amendment. Inspect existing filesystem and datestamp utilities rather than duplicating them. Read the action template and applicable anti-pattern records again.
- [ ] Test collision and concurrent publication, date boundaries, non-ASCII titles, traversal-like slugs, empty input, interrupted writes, and unwritable destinations before accepting the writer.
- [ ] Implement the smallest action consistent with that contract; add hooks only for actual variants. Use a private temporary root for automated tests, never the live needs directory.
- [ ] Verify the action's argument forwarding and observed output. Run appropriate ASC tests, not just shell syntax checking.
- [ ] Review a mixed batch containing a discovery problem, an implementation limitation, a skill problem, a duplicate, and an observation that needs no change.
- [ ] Recheck source behavior and distinguish independent recurrence from repeated logging of the same event.
- [ ] Choose the minimal intervention and its scope. Leave placement undecided where evidence is insufficient rather than forcing a core action.
- [ ] Link any new plan back to its needs, using private references only within their owning repositories. Record deferred or already-satisfied outcomes without inventing work.
- [ ] For an implemented improvement, replay the originating case and relevant near misses. Mark the need addressed only within the verified scope.
- [ ] Assess whether capture was brief, useful across projects, and quiet during routine success. Refine the reference or trigger if noise outweighed useful observations.
- [ ] Consider a dedicated review skill or structured need entity only if the batch demonstrates a procedure or relationship that the current format cannot adequately express.
- [ ] Approve or revise the proposed design and capture policy.
- [ ] Implement and validate Task 1 and Task 2.
- [ ] Reassess the conditional writer and later review tooling from actual use.


### 8. `docs/plans/2026/11/10-agent-plan-cursor-codex-ollaya-impl.md`

Status: 

- [ ] Identify CLI versions, executable paths, authentication mode and intended
- [ ] Record which project instructions, user/project settings, trust state,
- [ ] Establish effective CLI permission and approval rules, including one
- [ ] Record created session ids, create/resume results and visibility in the
- [ ] Probe the actual isolated role profiles separately for available config,
- [ ] For a future local provider, evaluate a real harness and model pair on
- [ ] **Step 2: Codex** — install if needed; record create/resume and **GPT Terra 6.1 – High** selection; confirm how to omit auto-write/`--force`/`--yolo`.
- [ ] **Step 3: Readiness path** — confirm v1 uses deterministic `plan/is.ready.hook.sh`; structured Codex review JSON is the judgment source; Ollaya not on the critical path.
- [ ] **Step 4: Sandbox probe** — `bwrap`; draft profiles with RO docroot + **RW binds for `data/asc/cache` (and other cold-start write paths)** onto staging-backed dirs; prove forbidden docroot write fails; list every RW bind (auth + ASC state); note cold vs warm bootstrap under the draft; optional early auth probe (final verify waits for Tasks 3–4).
- [ ] **Step 5: Write host note** with all of the above.
- [ ] **Step 6: Stop** if Auto or Terra High is unreachable.
- [ ] Specify subject input, filename-safe naming, collision handling, archive path in the action result, and how a later `chat-reply` identifies the same archive and provider session.
- [ ] Specify ordered prompt/reply recording, concurrent replies, partial provider or archive failures, and recovery without blindly re-sending a possibly delivered turn. Preserve JSON stdout and make archive failures visible.
- [ ] Specify an outside-sandbox handoff for `agent-plan`, keeping the live archive unwritable by the sandboxed provider and preserving the reviewer isolation claim. Define how direct chat calls and orchestrated calls each produce one archive without duplication.
- [ ] **Step 1: Failing tests** — writer/reviewer variant selection, unqualified fallback, rung precedence and normal tie handling; chat action: missing role / missing hook → valid JSON + non-zero exit + no provider body; **marker hook count == 1** on success (fails if action re-sources); JSON with quotes/newlines in `prompt`/`reply_text` round-trips; cache stale/clear after hook/extension fixture changes.
- [ ] **Step 2: `make test-core` with agent enabled — expect FAIL**; confirm intended test files appear in the run/summary.
- [ ] **Step 3: Implement** `new.sh` / `reply.sh` as plain actions using `hook_ms` with `-v CHAT_ROLE` (no second `.`; detect an empty `most_specific_match`; encode JSON with `jq` or equivalent); implement the archive contract once the design gate is resolved; `CHAT_TYPE` on read/archive. Keep core unchanged.
- [ ] **Step 4: Refuse loader creep** — confirm no new harness `*.opt-inc.sh`, `source_manual`, `role_select`, `harness_result`, or sentinel landed in this task.
- [ ] **Step 5: `make test-core` PASS; assert intended cases ran (single-source marker + JSON encode)**
- [ ] **Step 1: Failing tests** — path escape / live symlink / missing parent; create-from-absent; `live_changed` when live edited during simulated writer turn; flock second promoter; `stalled_draft` identical digest after issues; weakened inventory: ignored-file change, add/delete, symlink, unreadable, `inventory_error`; document residual unlocked promotion race.
- [ ] **Step 2: Implement** validate, stage, `live_before`, flock+recheck+rename, inventories.
- [ ] **Step 3: Load only via explicit `.` from `plan.sh` / tests** if extracted—no opt-inc, no custom loader.
- [ ] **Step 4: `make test-core` (agent enabled) — PASS; cases discovered**
- [ ] **Step 1: Failing tests (doubles only — no Cursor/Codex contrib dependency)**
- [ ] **Step 2: Implement profiles + runner** (docroot, staging, ASC state binds, auth binds from host note).
- [ ] **Step 3: `make test-core` PASS; cases discovered**
- [ ] **Step 4: Document handoff + state binds** next to the runner (header comment).
- [ ] **Step 1: Implement** create-chat + Auto `-p` / resume per host note; `--force` only if host note requires it for staging writes; instruct the writer to keep **declared needs** (acceptance criteria, prerequisites, open decisions) in the plan; leave JSON assembly to the plain chat action.
- [ ] **Step 2: Clear** `data/asc/cache/hook/*` after adding files; enable `asc/cursor` on test instance.
- [ ] **Step 3: Acceptance (real hooks; required before writer profile = verified)**  
- [ ] **Step 4: Update host note** — writer profile verified only after Step 3 passes.
- [ ] **Step 5: Tests/smoke PASS**
- [ ] **Step 2: Clear hook cache; enable `asc/codex` on test instance**
- [ ] **Step 3: Acceptance (real hooks; required before reviewer profile = verified)**  
- [ ] **Step 4: Update host note** — reviewer profile verified only after Step 3 passes.
- [ ] **Step 5: Tests/smoke PASS**
- [ ] **Step 1: Fixtures** — valid yes (established list all `pass`); established `[]` + empty `checks` → yes when review ok; **unestablished list → unknown** (not silent `[]`); non-empty list + empty `checks` → unknown; id absent → unknown; prereq fail → no; digest / **`named_step` mismatch** / contradiction / malformed → unknown.
- [ ] **Step 2: Failing tests** — evidence inputs; answer ∈ yes/no/unknown with reason; unknown≠yes.
- [ ] **Step 3: Implement** `plan/is.sh` using `hook_ms` with a `ready` variant, plus deterministic `is.ready.hook.sh` per design §6. Test variant selection, normal fallback and missing hook. No LLM in this task.
- [ ] **Step 4: `make test-core` PASS** with agent enabled; cases discovered.
- [ ] **Step 1: Keep `plan.sh` readable** — bootstrap + loop in the action; explicit `.` of `plan_stage` / `plan_sandbox` **only if** those files exist because the logic is substantial. No `plan.opt-inc.sh`.
- [ ] **Step 2: CLI** — `plan:` + `prompt:` / stdin + **`named_step:"'…'"`** (design §5 nested quoting); optional `required_prerequisites:<file>`; reject missing `named_step:`; reject bare multiword Make prompts. **E2E test:** `make agent-plan … named_step:"'Task 0'"` delivers `Task 0` intact.
- [ ] **Step 3: Loop**
- [ ] **Step 4: Log** isolation mode; print `enforced` for a role only if that role’s profile was verified in Task 3 (writer) / Task 4 (reviewer), not merely after 2b doubles.
- [ ] **Step 5: Banner once:** promotion race if lock ignored; weakened scan-time only; review≠readiness; prerequisites≠outcomes for named step; gates/NEXT_STEPS authorize; ASC cache on staging-backed binds.
- [ ] **Step 6: Tests** with extend doubles for writer/reviewer/`plan-is`; false-stop cases; optional `AGENT_PLAN_LIVE=1`.
- [ ] **Step 7: Refuse loader creep** — diff must not introduce harness opt-incs, include loaders, or thin forwarder wrappers “for consistency.”
- [ ] Enable on **disposable instance**: `agent`, `asc/cursor`, `asc/codex`, `asc/ollaya` (remove those lines from **instance** ignore only).
- [ ] `rm -f data/asc/cache/hook/*`
- [ ] Success + failure path.
- [ ] **Mother checks (must all pass):**


### 9. `docs/plans/2026/11/30-shell-conditions-and-errors.md`

Status: 

- [ ] Recheck the installer against the execution baseline. If the regression is still present, review the previous status and diagnostic contracts and the two copy postconditions. Cover a valid target, a nonexistent target, command failures, and a copy that reports success without creating the required file or directory. Keep unrelated installer changes outside the repair.
- [ ] Record the revision and any local changes. Start with `git ls-files -z -- asc scripts/asc`, read the NUL-delimited paths, and inspect shell shebangs and source references as well as `.sh` suffixes. Use the active action and hook inventories to trace dispatch in each test fixture. Keep disabled extensions in the source inventory.
- [ ] Search for guards, `$?` checks, `exit`, `return`, diagnostics and `throw`, then review each in-scope source. For a candidate, trace direct callers, Make and hook dispatch, and any documented or observed external contract. Record the relevant bootstrap state, status, output, cleanup and postconditions, plus the existing verification entry point or a specific coverage gap. Retain ambiguous cases with the reason.
- [ ] Group the inventory by script owner and dependency. Keep installer and bootstrap work distinct from leaf actions. Review the affected tests and templates with their owning slice. Use a local sidecar under `data/tmp/` for the detailed inventory after confirming ignore rules. Record decisions, deferred work and links to test evidence in this plan.
- [ ] Select one bootstrapped leaf action with an eligible guard or failure path, an existing focused suite, and a disposable fixture. Prefer a local operation with controllable inputs and failure injection. Record the exact action, test command and fixture before editing.
- [ ] Run the focused suite and capture baseline results for the affected paths. Add coverage in the owning suite where an affected contract lacks it. Record any confirmed baseline defect separately and review its intended behavior before changing it.
- [ ] Make the smallest eligible rewrite. Run `bash -n` on the edited scripts and rerun the same focused tests. Compare status, output and side effects against the baseline, including any failure injection. Review the diff against the applicable templates and anti-patterns before expanding the rollout.
- [ ] Repeat the pilot checks for each reviewed slice. For bootstrap and autoload changes, exercise cold and initialized runs and any affected optional include or hook variant. Check that relevant `@return` documentation still describes the caller contract. Record retained cases and the reasons.
- [ ] Capture each suite's exit status and actual assertions. In shUnit2, setup guards that prevent assertions must record a failure with `fail`. Treat an empty, skipped or undiscovered suite as missing coverage for the affected path. Record commands, configuration and executed cases.
- [ ] Re-enumerate in-scope sources and reconcile every candidate with the inventory. Record eligible changes completed, deliberate retentions and approved follow-up repairs. Review diffs against applicable templates and anti-patterns and verify the tracked changes are limited to the reviewed source, tests and documentation.
- [ ] In an initialized disposable checkout, run `make test-core` and any additional owning extension suites from the inventory. Enable affected extensions in the fixture as needed and verify their suites actually ran. Record failed, skipped and blocked checks and their causes. Resolve missing required coverage before marking the migration complete.
- [ ] Run `make test-core-install` in the initialized disposable checkout, or `bash asc/test/core/install.test.sh` from the project root in a cold fixture without generated test targets. Reuse the install and local-source upgrade fixtures and verify the source revision. Compare the installed `asc-author-code` skill, both shell anti-pattern records and `README.asc.md` against the selected source. Assert instance-owned files and settings are preserved, including local extension settings, `AGENTS.md`, `.gitignore`, `Makefile`, and project-specific scripts. Use the existing local-source upgrade path (`n k`) to exercise replacement and read back the result.
- [ ] Record the verification results and remaining rollout scope here. Mark this plan completed when the mother migration and fixture acceptance pass. Track any real-instance adoption with the instance owner.


## Sequential, after the row above

Same chain, later. An "After" or "Optional" line waits.

### 1. `docs/plans/2026/09/20-host-scan-project-instances.md`

Status: Path amended 2026-09-25. Stub is on disk at `asc/host/instance/discover.sh`. Body is still `# TODO`. Not a go to fill it.

- [ ] After lazy-include: if `f_host_registry_*` left eager `host.inc.sh`, this script still works; if they moved, `.` the mirrored opt-inc (same path rule as the meadows file).


### 2. `docs/plans/2026/09/22-make-generate-string.md`

Status: superseded

- [ ] After the generate gate is go: fill `str` mode in `instance/generate.sh`.


### 3. `docs/plans/2026/09/11-lazy-opt-inc-and-entry-point-extraction.md`

Status: split — stamp prerequisite is done ([11-bootstrap-cache-layout-and-invalidation.md](11-bootstrap-cache-layout-and-invalidation.md)). Do not implement this file...

- [ ] Optional: measure wrap vs action bootstrap cost; only then consider a thinner `call_wrap` bootstrap.


## Parallel

Independent of the sequential chain. Still wait for approval in the human next-steps file.

### 1. `docs/plans/2026/07/31-subshell-printf-v-candidates.md`

Status: partial implementation — waves 1–8 done (2026-09-22). `eval` / `f_yaml_parse` design written (2026-09-22; implementation still needs a later gates row)....

- [ ] Category G: bootstrap `global … "$(f_*)"` literals


### 2. `docs/plans/2026/10/02-reinit-performance.md`

Status: partial. Tasks 1–4 are in the tree. Optional lookup cuts and the instance settings override are not. Acceptance still open is under Outstanding.

- [ ] **Instance adaptation, tracked in that instance**


## Awaiting human approval

Open plans that are not an implementation go-ahead. Discussion belongs in the human next-steps file.

- `docs/plans/2026/07/24-yml-structure.md` — plan / accepted for discussion (2026-09-22 gates). Still not implementation go-ahead for loaders or schema merge.
- `docs/plans/2026/07/31-nameref-clarity-candidates.md` — inventory / plan (docs only — no code changes). Reviewed 2026-07-31: suffix renames already landed via array-dict plan; counts/caveats refreshed.
- `docs/plans/2026/09/10-begin-entity-system-with-remote-instances.md` — plan (corrected: contracts vs types; discovery → cache → load). Tasks 1–7 done (`f_entity_load` cache path, discover, generate, `post_init.hook.sh`, type-aware...
- `docs/plans/2026/09/20-builder-kernel-subject.md` — proposed, later. No code. Not in the 2026-09-19 lazy-include order. Not in the [meadows review loop](20-meadows-plan-review-feedback-loop.md). Prefer after...
- `docs/plans/2026/09/22-gitflow.md` — plan / review (not an implementation go-ahead)
- `docs/plans/2026/09/22-workflow.md` — plan / review (not an implementation go-ahead)
- `docs/plans/2026/09/23-host-asc-core-sync.md` — plan / review (not an implementation go-ahead)
- `docs/plans/2026/09/25-concert-order.md` — plan / review (not an implementation go-ahead)
- `docs/plans/2026/09/26-patterns-and-antipatterns.md` — plan / review. The split is chosen. Stubs are on disk. Bodies are not filled. Not an implementation go-ahead.
- `docs/plans/2026/09/27-agent-guidance-from-antipatterns.md` — plan / review. The split is chosen. The generation contract below is part of that choice. Nothing in this note is an implementation go-ahead.
- `docs/plans/2026/09/27-desktop-agent-terminal-reply.md` — plan / review. Discovery for Cursor, Codex, and Claude can proceed. Nothing here is an implementation go-ahead.
- `docs/plans/2026/09/28-agent-instructions-travel.md` — plan / review. Nothing in this note is an implementation go-ahead.
- `docs/plans/2026/11/11-thread-control-before-agent-plan.md` — Draft. Aligned with active-only claims. Not an implementation go-ahead. No unattended or real long-running `agent-plan` operation is authorized by this plan.

## Do not re-run

Status is implemented, done, shipped, or skipped. Open checkboxes in these files are historical.

- `docs/plans/2026/07/24-subject-asc-extensions.md`
- `docs/plans/2026/07/31-array-dict-naming-plan.md`
- `docs/plans/2026/09/04-pdf-generation-improvements.md`
- `docs/plans/2026/09/11-bootstrap-cache-layout-and-invalidation.md`
- `docs/plans/2026/09/12-subject-object-action-entry-points.md`
- `docs/plans/2026/09/17-pdf-graphviz-support.md`
- `docs/plans/2026/09/20-meadows-plan-review-feedback-loop.md`
- `docs/plans/2026/09/22-deprecate-subject-asc-extensions.md`
- `docs/plans/2026/09/22-gates-prune-approved-work.md`
- `docs/plans/2026/09/26-app-prefix-inventory.md`

