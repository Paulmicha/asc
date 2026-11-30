# Test-result env isolation and reader hooks

Status: draft

**Date:** 2026-11-30  
**Revised:** 2026-11-30 (stronger isolation and evidence contracts)  
**Scope:** mother (`asc/test/`, shared test archive docs)  
**Authorization:** draft only. Design below is provisional; ratify open decisions before implementation. Execution needs a direct instruction or applicable gate.

Separate follow-up from [30-core-doc-dump-stub-regressions.md](./30-core-doc-dump-stub-regressions.md). Generic core writer contract so batch archives can be isolated by environment (and related run identity), with hooks so instance readers can follow without forking core under `core-upgrade`.

**Privacy:** inspired by a private instance review of writer/reader layout drift. No client names, hostnames, or instance paths. Instance-owned resume filters and extend readers stay in their repositories; this plan only covers reusable mother contracts.

## Goal

Define and implement an **environment-scoped** path contract for every core test-archive write (summary, case output, temps), close cross-environment PASS leaks through unscoped frozen fallback, expose stable path helpers for readers, and state concurrency and attempt-evidence limits honestly.

## Context (observed in mother)

- Current writer: [test.opt-inc.sh](../../../../asc/test/test.opt-inc.sh) — batch root `data/test/result/${test_results_slug}/` for `summary.yml`, case `*.txt`, and `.summary.*` temps; slug from batch name + path hash ([local README](../../../../data/test/result/local/README.md)).
- Case writer: `f_test_results_flush_case` (~L302) writes under the same unscoped root.
- Status lookup: `f_test_results_case_status` (~L406) falls back to **unscoped** `data/test/frozen/${slug}.txt` when the env-specific summary is missing — a PASS there can authorize decisions for any environment that shares the slug.
- Recent consistency work: [27-test-archive-consistency.md](./27-test-archive-consistency.md). That plan left other project-instance compatibility out of scope.
- Gap: no environment segment; frozen fallback is cross-env; no attempt identity in the writer; concurrent writers to the same batch root can truncate output and race the summary merge.

## Out of scope

- Implementing instance freeze/`finish:` filters in this repository.
- Re-tracking historical evidence trees or allowlists.
- Changing dump paths or doc dispatch (sibling plan).
- Claiming mother proves “latest attempt PASS” without a defined attempt record (see Open decisions).

## Open decisions (must close before coding)

1. **Canonical path shape** — proposed default: `data/test/result/<env>/<batch-slug>/` for **all** batch artifacts (`summary.yml`, `${suite}.${case}.txt`, `.summary.*` temps). `<env>` from an explicit caller-supplied or global environment id (align naming with existing browser `…/${kind}/${p_env}.txt` helpers where practical). Alternatives: embed env in the slug; add a run-id segment under env. Pick one layout; do not leave two live writer layouts.
2. **Default when env is unset** — proposed: documented sentinel (e.g. `local` or `default`); never omit the segment; never write the pre-isolation flat root after cutover.
3. **Hook surface for readers** — proposed: helpers that resolve summary path, case output path, and batch root for `(env, batch-slug)`, and list roots for `env`. Prefer extending `f_test_results_*`.
4. **Legacy summary migration** — on first read of a pre-isolation summary, discard or import as unknown; do not silently merge cross-env.
5. **Frozen fallback (P1)** — must choose one; recommended **R1**:
   - **R1 (recommended):** stop using unscoped `data/test/frozen/${slug}.txt` for status lookup once env isolation ships. If a frozen fallback remains, it must be **env-scoped** (`data/test/frozen/<env>/…` or under the env batch tree) and only consulted for that env. Unscoped frozen PASS must **not** authorize a skip or PASS result for another environment.
   - **R2:** keep unscoped frozen but treat any hit as `UNKNOWN` / insufficient (never PASS/FAIL/SKIP for skip decisions).
   - **R3:** remove frozen fallback entirely from `f_test_results_case_status`.
   - **Required fixture:** env A missing summary; unscoped (or other-env) frozen contains PASS for the slug/case → lookup for env B must **not** yield PASS.
6. **Resume / attempt evidence (P2)** — the rules that need “latest explicit attempt” and per-attempt PASS are **not** satisfied by env-scoping the current writer alone. The writer replaces case output and merges a summary; it does not define attempt identity, ordering, or interrupted-run durability.
   - **Recommended for ratification:** qualify those attempt rules as **requirements for an instance-owned reader** (or a later mother slice) that records its own attempt evidence. This mother plan delivers **env path isolation**, helpers, frozen policy, cutover of all write paths, and concurrency policy — not attempt provenance.
   - **Alternative:** extend this plan to define attempt id, storage, ordering (including interrupted runs), and wire the writer before Status → `ready`. Do not mix unlabeled promises.
7. **Concurrency (P2)** — proposed default: **unsupported** for two writers sharing the same `(env, batch-slug)` root. Enforce with an exclusive lock (fail second writer) or equivalent. If concurrency is required instead, add run-id isolation under env and update helpers; do not leave truncation/`mv` races undocumented.

### Env-isolation acceptance (mother can prove)

| Case | Expected |
| --- | --- |
| Same batch name/hash, two envs | Distinct roots; no shared summary or case files |
| PASS only under env A (or unscoped frozen) | Lookup / skip decision for env B does not see PASS |
| After cutover | No new writes under the old flat `data/test/result/${slug}/` layout |
| Second concurrent writer same env+slug | Rejected or isolated per decision 7 |

### Attempt / resume rules (instance or later mother slice)

Document for instance authors only until decision 6’s alternative is chosen:

1. Select the results root for **that environment** explicitly.
2. Determine the **current attempt** from **that reader’s** attempt evidence (not assumed present in core summary alone).
3. Skip only on explicit current PASS for selected env + attempt.
4. Do not treat “summary has suite and no `FAIL` line” as PASS.

## Architecture

- One cutover: every writer path (`batch_begin`, `flush_case`, `batch_end` temps, status lookup, frozen policy) moves together.
- Instance resume/freshness stay in extend; they call shared path helpers and supply their own attempt evidence unless a later mother attempt format exists.
- `core-upgrade` replaces `asc/` — lasting instance-only logic must not live only under `asc/test/`.

## File map (provisional)

| Path | Role |
| --- | --- |
| `asc/test/test.opt-inc.sh` | All write/lookup paths; helpers; frozen policy; lock or run-id |
| `asc/test/core/test_results*.test.sh` (or new suite) | Isolation, frozen leak, cutover, concurrency fixtures |
| `data/test/result/local/README.md` | Document new layout and concurrency/frozen rules |
| Optional README proposal | Only if concept text must change; escaped proposal delimiters |

**Do not create:** instance extend resume code here; a permanent dual writer layout without a removal date; attempt-based skip claims without an attempt record.

## Implementation tasks (after decisions)

### Task 0: Ratify open decisions

- [ ] Record path shape, unset-env default, hook names, legacy policy, **frozen choice (R1/R2/R3)**, **attempt ownership vs mother attempt format**, and **concurrency enforcement**.
- [ ] Status → `ready` only after that ratification.

### Task 1: Path helpers and isolation fixtures

- [ ] Helpers for summary, case file, batch root, list-by-env.
- [ ] Failing tests: two envs, same batch name/hash → distinct paths; helpers match writer.

### Task 2: Writer cutover (every output path)

- [ ] Update together: `f_test_results_batch_begin`, `f_test_results_flush_case`, `f_test_results_batch_end` (including `mktemp` under the env batch root), and `f_test_results_case_status`.
- [ ] Assert fixtures write **no** files under the old flat `data/test/result/${slug}/` layout (summary, case txt, temps).
- [ ] Legacy first-load policy for pre-isolation summaries.
- [ ] Apply frozen decision; fixture: PASS in unscoped/other-env frozen must not yield PASS for the env under test.
- [ ] Concurrency: lock or run-id per decision 7; fixture for second writer.
- [ ] Focused suite PASS in a disposable fixture (no live remote/DB).

### Task 3: Documentation

- [ ] Update `data/test/result/local/README.md`; cross-link consistency plan.
- [ ] State clearly what mother proves (env isolation) vs what instances must record (attempts) unless decision 6 alternative ships.
- [ ] README proposal only if mother concept text must change.

### Task 4: Privacy gate

- [ ] Search mother diff for client-identifying strings before commit. Exclude `asc/vendor/**`.

## Safety notes

- Do not claim instance retention cutover or attempt-accurate resume from env-scoping alone.
- Prefer extend for instance-only readers; mother changes must remain generic.
- Archive self-tests must not write outside their temp root (consistency plan).
- Closing the frozen cross-env PASS path is mandatory before ratification.

## Open tasks

- [ ] Ratify open decisions (Task 0), especially frozen, attempt ownership, concurrency
- [ ] Implement Tasks 1–3
- [ ] Coordinate with any instance plan that adopts the new roots and supplies attempt evidence

## What was done

- Split env-isolation writer work out of the doc/dump/stub regression plan.
- **2026-11-30 review revision:** frozen fallback cross-env PASS called out with R1–R3; attempt/resume rules qualified as instance-owned unless a mother attempt format is added; writer cutover includes `flush_case` and temps; concurrency policy required; acceptance table limited to what env isolation can prove.

## References

- [test.opt-inc.sh](../../../../asc/test/test.opt-inc.sh) (`flush_case` ~L302; `case_status` frozen fallback ~L406)
- [data/test/result/local/README.md](../../../../data/test/result/local/README.md)
- [27-test-archive-consistency.md](./27-test-archive-consistency.md)
- [30-core-doc-dump-stub-regressions.md](./30-core-doc-dump-stub-regressions.md)
- [ASC documentation specification](../../../specs/asc/documentation.md)
- [asc-mother-guard](../../../../.agents/skills/asc-mother-guard/SKILL.md)
