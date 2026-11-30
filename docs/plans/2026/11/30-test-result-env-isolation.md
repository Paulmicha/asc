# Test-result instance + scope path contract

Status: draft

**Date:** 2026-11-30  
**Revised:** 2026-11-30 (path contract choice; README vs writer; browser out of slice)  
**Scope:** mother (`asc/test/`, `.gitignore`, README proposals, shared skills/docs)  
**Authorization:** draft only. Ratify open decisions before implementation. Execution needs a direct instruction or applicable gate.

Separate follow-up from [30-core-doc-dump-stub-regressions.md](./30-core-doc-dump-stub-regressions.md).

**Privacy:** inspired by a private instance review of writer/reader layout drift. No client names, hostnames, or instance paths. Instance-owned resume filters stay in their repositories unless a later mother attempt format is ratified.

## Goal

Ratify and implement a **new** default path contract for gitignored live test archives and trackable frozen archives, keyed like DB dumps (`local` vs `$remote_id`), then `$scope`, then suite/slug. Update the writer, status lookup, ignore rules, README (escaped proposals), skills, and local path READMEs. This is **not** “bring the writer into alignment with the old README `$scope/$test_filename.md` sketch”; that sketch and the batch writer were already two stories.

## Observed context (do not conflate)

| Source | What it describes |
| --- | --- |
| [README workflow table](../../../../README.md) (~L500) | `$scope` = `$subject/$action` or `$subject/$object/$action`. Sidecar column sketches Markdown paths `data/test/result/$scope/$test_filename.md` (and frozen). Adjacent [proposal-2026-11-28](../../../../README.md) already says the table sketches possible layouts and that the **current** archive uses [batch directories](../../../../data/test/result/local/README.md). |
| [Batch writer](../../../../asc/test/test.opt-inc.sh) `f_test_results_batch_begin` (~L100) | Slug = normalized batch-directory **basename** + hash of that path. Writes `output.txt`, `summary.yml`, case `*.txt`, temps under `data/test/result/${test_results_slug}/` — **no** instance segment, **no** `$scope` segment. |
| [result local README](../../../../data/test/result/local/README.md) | `local/` is a **reserved placeholder**; generated results are not written there today. |
| [Status reader](../../../../asc/test/test.opt-inc.sh) `f_test_results_case_status` (~L399) | Falls back to unscoped `data/test/frozen/${slug}.txt`. A PASS is trusted only with `evidence: case-v1` and a matching case entry. Isolation fixtures must plant **valid marked** frozen evidence so the cross-instance risk is real. |
| [Browser summary helper](../../../../asc/test/test.opt-inc.sh) `f_test_results_write_browser_tree` (~L470) | Separate layout: `data/test/result/${kind}/${p_env}.txt` (**kind** before instance id). Does **not** establish an instance-first + `$scope` contract. |
| [DB dumps](../../../../asc/extensions/db/global.vars.sh) | Host layout uses `…/local/…` and `…/$remote_id/…` under `ASC_DB_DUMPS_DIR` — the instance-qualifier pattern this plan mirrors for test trees. |

## Naming guideline (supports this plan)

[Path naming for docs/ and data/](../../../specs/asc/documentation.md#path-naming-for-docs-and-data):
plural collection names under `docs/`; singular subject pivots under `data/`;
role-based names deeper in. That supports **keeping** the singular pivots
`data/test/result/` and `data/test/frozen/` while making instance (`local` /
`$remote_id`) and batch (`$scope` / `$test_suite_or_slug`) segments explicit. It
does **not** by itself settle segment order or require individual Markdown
result files. Do not rename these pivots for plural/singular cosmetics.

## Proposed path contract (choice to ratify)

Default (gitignored) live results under the existing singular pivot:

```text
data/test/result/local/$scope/$test_suite_or_slug/*
data/test/result/$remote_id/$scope/$test_suite_or_slug/*
```

Frozen runs (same shape; **intended not gitignored** so committed evidence can live here — today’s mother `.gitignore` still ignores frozen contents except README placeholders; cutover must change that policy):

```text
data/test/frozen/local/$scope/$test_suite_or_slug/*
data/test/frozen/$remote_id/$scope/$test_suite_or_slug/*
```

### Token meanings

| Token | Meaning |
| --- | --- |
| `local` | Local project instance (same role as `data/db/dumps/local/…`). |
| `$remote_id` | Remote/instance qualifier (same role as dump trees under a remote id — not the browser `kind`). |
| `$scope` | `$subject/$action` or `$subject/$object/$action` (README definition). |
| `$test_suite_or_slug` | Suite identity and/or batch slug segment under that scope (exact encoding is an open decision: keep today’s basename-hash slug, suite stem only, or a documented hybrid). |

Batch artifacts under that directory remain the writer’s files (`summary.yml`, `output.txt`, `${suite}.${case}.txt`, temps, etc.) unless a separate decision changes formats. The Markdown `$test_filename.md` workflow sketch is **not** the batch writer’s on-disk format.

### Ignore policy

| Tree | Intended policy after cutover |
| --- | --- |
| `data/test/result/**` | Remain **gitignored** (keep tracked README placeholders as today). |
| `data/test/frozen/**` | **Trackable** (not gitignored), aside from any explicit noise rules. Adjust [.gitignore](../../../../.gitignore) accordingly. |

### Browser summaries — out of this slice

`f_test_results_write_browser_tree` and its consumers stay on `data/test/result/${kind}/${p_env}.txt` until a **follow-up** either aligns them to `…/local|remote_id/$scope/…` or documents a permanent exception. This plan’s cutover does **not** rewrite that helper. Goal language below means every **batch archive** write (begin / case flush / end / status lookup / frozen fallback), not every function under `test.opt-inc.sh`.

## Out of scope

- Instance freeze/`finish:` implementation in this repository.
- Attempt provenance in the core writer (see open decisions) unless ratified as a mother format.
- Browser tree helper cutover (follow-up).
- Doc dispatch / dump alias (sibling plan), except citing dumps as the path-pattern precedent.

## Open decisions (must close before coding)

1. **Encode `$test_suite_or_slug`** — keep basename+hash slug under the new prefix; suite-only; or hybrid. One layout only after cutover.
2. **How `$scope` is supplied** — derive from batch path / action registration; caller argument; global. Must be stable for the same batch.
3. **How `$remote_id` vs `local` is selected** — explicit argument; `INSTANCE` / remote globals; default `local` when unset.
4. **Legacy migration** — first read of flat `data/test/result/${slug}/` or unscoped `data/test/frozen/${slug}.txt`: discard or unknown; never silent cross-instance merge.
5. **Frozen fallback** — after cutover, only `data/test/frozen/{local|$remote_id}/$scope/$test_suite_or_slug/…` (or the single file form chosen under that prefix). Remove unscoped frozen lookup. Fixture: valid `evidence: case-v1` PASS under the wrong instance or unscoped path must **not** yield PASS for another instance.
6. **Attempt / resume rules** — qualify as instance-owned reader requirements **or** define mother attempt records. Env/instance scoping alone does not prove “latest attempt PASS”.
7. **Concurrency** — unsupported for two writers on the same final directory (lock) **or** run-id isolation under the suite/slug segment.
8. **Reports tree** — `data/test/report/…` already has proposed `local` / remote placeholders in the README table; include in this cutover or defer explicitly (default: **defer**, same as browser).

### Acceptance (this slice can prove)

| Case | Expected |
| --- | --- |
| Same scope+slug, `local` vs `$remote_id` | Distinct roots; no shared summary/case files |
| Valid `evidence: case-v1` PASS only under wrong instance / unscoped frozen | Lookup for the other instance does not return PASS |
| After cutover | No new batch-archive writes under flat `data/test/result/${slug}/` |
| Second concurrent writer same final dir | Rejected or isolated per decision 7 |
| `.gitignore` | New result paths ignored; frozen paths under the new shape are trackable |

## Architecture

- One cutover for batch archive producers/consumers listed in the file map.
- README: escaped `&lt;proposal-2026-11-30&gt;` blocks beside workflow, data-convention, and test-results passages (human text preserved).
- Skills / documentation spec: short pointers to the ratified contract — do not duplicate long inventories.
- Instance resume stays in extend; call shared path helpers.

## File map (provisional)

| Path | Role |
| --- | --- |
| `asc/test/test.opt-inc.sh` | Batch begin / flush_case / end / case_status; path helpers; frozen policy; lock or run-id |
| `asc/test/core/test_results*.test.sh` | Isolation, marked frozen leak, cutover, concurrency |
| `.gitignore` | result ignored; frozen trackable under new shape |
| `data/test/result/local/README.md`, `data/test/frozen/local/README.md` | Document contract |
| `README.md` | Escaped proposals (workflow, data table, test results) |
| `.agents/skills/asc-author-docs/SKILL.md` (and code skill if needed) | Pointer to path contract |
| `docs/specs/asc/documentation.md` | Brief sidecar note if needed |

**Do not create:** dual permanent writer layouts; attempt-based skip claims without attempt records; silent README rewrite outside proposal delimiters.

## Implementation tasks (after decisions)

### Task 0: Ratify open decisions

- [ ] Lock tokens, slug encoding, scope/remote selection, legacy, frozen, attempt ownership, concurrency, reports deferral.
- [ ] Status → `ready` only after that ratification.

### Task 1: Path helpers + isolation fixtures

- [ ] Resolve/list helpers for `(instance_qualifier, scope, test_suite_or_slug)`.
- [ ] Two qualifiers, same scope+slug → distinct paths.

### Task 2: Batch writer cutover

- [ ] Update `batch_begin`, `flush_case`, `batch_end` (temps), `case_status` together.
- [ ] Assert no writes to flat `data/test/result/${slug}/`.
- [ ] Frozen: only new-shape paths; fixture with **valid case-v1** PASS in unscoped/wrong-qualifier frozen must not authorize the other qualifier.
- [ ] Concurrency per decision 7.
- [ ] Focused suite in a disposable fixture.

### Task 3: Ignore rules

- [ ] Adjust `.gitignore` so live results stay ignored and frozen under the new shape is trackable; keep README placeholders as required.
- [ ] `git check-ignore -v` fixtures for representative result and frozen paths (positive and negative).

### Task 4: Docs and skills

- [ ] Escaped README proposals (dated) for workflow sidecars, data-convention examples, and Test results section — state proposed vs observed writer until code ships.
- [ ] Update result/frozen local READMEs.
- [ ] Thin skill / documentation-spec pointers.
- [ ] Optional follow-up issue/plan note for browser helper alignment.

### Task 5: Privacy gate

- [ ] Search mother diff for client-identifying strings. Exclude `asc/vendor/**`.

## Safety notes

- Do not claim the batch writer already matches the README Markdown sketch.
- Do not claim attempt-accurate resume from path isolation alone.
- Closing unscoped frozen PASS (with real case-v1 evidence in the fixture) is mandatory before ratification.
- Changing frozen from ignored to trackable can surface large trees in `git status` on existing checkouts — call out migration for operators.

## Open tasks

- [ ] Ratify Task 0
- [ ] Implement Tasks 1–4
- [ ] Browser helper follow-up (align or permanent exception)

## What was done

- Split this work from the doc/dump/stub plan.
- Review revision: frozen/attempt/concurrency/cutover strengthened.
- **Path-contract revision:** ratified *direction* toward `local|$remote_id` / `$scope` / `$test_suite_or_slug`; explicitly not “align to old README md sketch”; browser helper out of slice; dumps cited as pattern precedent; ignore policy for frozen called out; marked case-v1 fixture required.
- Linked shared path-naming guideline (plural `docs/` categories, singular `data/` pivots); keeps `data/test/result|frozen/` and does not force Markdown leaf files.

## References

- [test.opt-inc.sh](../../../../asc/test/test.opt-inc.sh)
- [README.md](../../../../README.md) (workflow ~L431/L510; data table ~L732; test results ~L835)
- [data/test/result/local/README.md](../../../../data/test/result/local/README.md)
- [data/test/frozen/local/README.md](../../../../data/test/frozen/local/README.md)
- [27-test-archive-consistency.md](./27-test-archive-consistency.md)
- [30-core-doc-dump-stub-regressions.md](./30-core-doc-dump-stub-regressions.md)
- [ASC documentation specification](../../../specs/asc/documentation.md)
- [asc-mother-guard](../../../../.agents/skills/asc-mother-guard/SKILL.md)
