# Core doc dispatch, dump-path alias, and empty-action stubs

Status: in-progress (Task 4 dump-path alias delivered 2026-12-01; Tasks 1–3 doc/hook and Task 5 stubs still open; plan not fully ratified)

**Date:** 2026-11-30  
**Revised:** 2026-12-01 (dump-alias slice executed independently)  
**Scope:** mother (`asc/`, shared docs)  
**Authorization:** dump-alias slice executed under Wave A direct instruction. Remaining slices (doc dispatch, empty-action stubs) still need ratification before execution.

Generic remediation for three core regressions: `doc` format dispatch and argv/status forwarding; YAML dump `base_path` vs operative `ASC_DB_DUMPS_DIR`; discoverable empty actions that exit 0. Derived from a private instance review; client names, hostnames, and instance paths stay out of this tree.

**Out of scope:** env-isolated test-result writer (see sibling [30-test-result-env-isolation.md](./30-test-result-env-isolation.md)); instance `env.yml` pins, evidence trees, certificates, extend wrappers, and resume filters.

**Privacy:** source material was client-derived. The source instance had no separate privacy search list beyond the shared mother-guard skill (limit noted). This plan was written with neutral examples only. Before commit or publication, search the mother diff for client identifiers; a hit stops delivery.

## Goal

Make `doc` select formats and forward payload argv with defined failure precedence that holds on cold and warm hook caches; make dump YAML legacy keys alias into the operative `DIR` / `DIR_C` globals without moving files; make empty discoverable cache/data actions fail closed without leaving `core-sync` reporting success after those failures.

## Architecture

Three slices in one plan, plus a required `hook()` status fix that `doc` pre/post depend on. Doc changes stay in `asc/doc/` plus focused tests with stub exporters (no real PDF). Dump alias runs during globals aggregation before assign/write. Stubs fail closed; `asc/core/sync.sh` is updated so unsupported steps cannot be masked by later DSL success.

## Design

### A — Doc dispatch

#### Format selection

- `EXT` is the format-hook action: `hook_ms -s 'doc' -a "$EXT"`.
- Align shipped hook filenames with that lookup: `asc/doc/<ext>.hook.sh` (today `doc.pdf.hook.sh`, `doc.txt.hook.sh`, and `doc.dsl.hook.sh` do not match `-a pdf|txt|dsl`; dry-run finds nothing).
- Consume a trailing argv token as format only when all of:
  1. `EXT` was **unset in the caller’s environment on entry** to this `doc()` invocation (see sticky `EXT` below)
  2. the token matches `^[a-z][a-z0-9_-]*$`
  3. a `hook_ms` dry-run for `-s doc -a <token>` finds an implementation (extension formats work without a hardcoded allowlist)
- If `EXT` is already set on entry, do not consume a trailing token; all argv stay payload.
- Literal text ending in a format name: one argument (`doc "export to pdf"`), or set `EXT` explicitly for that call so the last word is not selected.
- No dry-run match → leave argv unchanged; default `EXT=txt` for this call only.

#### Sticky `EXT` across repeated `doc()` calls

`doc()` must not leave a prior call’s `EXT` stuck in the shell so the next call skips format selection.

**Contract:**

1. On entry, snapshot whether `EXT` was set (`${EXT+x}`) and its value.
2. Selection and hooks use a per-call effective format (positional token, entry `EXT`, or default `txt`).
3. On exit (success or failure, short of `throw`/shell exit), restore the entry snapshot: put back the previous value, or `unset EXT` if it was unset on entry.
4. Test: in one shell, `doc "a" pdf` then `doc "b"` (no format token) must select default `txt` for the second call, not retain `pdf`.

#### Payload through hook scope

- Before hooks, set scoped array `DOC_ARGV` from the remaining payload.
- Keep string `ARGS` as a compatibility join of that array for custom hooks that still read it.
- Shipped PDF and DSL hooks expand `"${DOC_ARGV[@]}"` (distinct argv; empty elements preserved).
- New hooks should use `DOC_ARGV`; `ARGS` is compatibility-only.

#### Failure precedence (requires `hook()` status change)

| Stage | Behavior |
| --- | --- |
| pre fails | skip format and post; return pre status |
| format fails | still run post (cleanup); return **format** status even if post also fails |
| format OK, post fails | return post status |
| both OK | return 0 |

A local `rc=$?` around today’s `hook` **cannot** meet this table:

- **Cold cache miss:** `hook()` sources bodies, then `cat > data/asc/cache/hook/…` succeeds, so even the last body’s failure is replaced by the cache write ([hook.manual-inc.sh](../../../../asc/core/hook.manual-inc.sh) ~L454–L495).
- **Warm cache hit:** `. "$hook_cache_file"` then bare `return` (~L245–L246) — status depends on the last command in the generated cache, not an aggregated contract.
- **Multiple implementations:** only the last sourced body’s status is visible unless aggregation is explicit.

##### Feasible dispatch/status change (in scope)

Amend **`hook()`** (non-dry-run) so that:

1. While sourcing each matched **hook body** (not merely opt-incs), record statuses.
2. **First nonzero** among those bodies is the stage result (earlier failure is not masked by a later success).
3. After writing the cache file, **`return` that aggregated status** (cache write must not clobber it).
4. Generated warm-cache script must apply the same aggregation when sourced (e.g. capture each `.` status; end with `return` of first nonzero), so cold and warm behave alike.
5. Opt-inc seeding: failures in opt-incs are out of band for this doc table unless they abort sourcing; document whether opt-inc failure participates (default for this plan: **hook bodies only**).

`hook_ms` already sources a single winner after dry-run; keep capturing its status for the format stage. Still test format under cold/warm **lookup** caches used by the dry-run/`hook -t` path as applicable.

`throw` in a hook still exits the shell (existing contract).

Bash note: status-capturing contexts can suppress `errexit` inside functions on the left of `||`; tests must exercise that.

#### Examples

Use `asc/instance/doc.sh` only (not `asc/doc/doc.sh`, which does not exist).

#### Verification (stub exporter only — no real PDF)

Assert exact argc/argv (spaces, separate options, empty arguments, format token removed), default vs explicit `EXT`, sticky-`EXT` restore across two calls in one shell, no-match trailing token, dry-run-based selection, and failure precedence for:

- cold cache miss and warm cache hit
- multiple pre (and post) implementations: first fails / second succeeds → stage fails; first succeeds / second fails → stage fails with second’s code (first nonzero wins — if first succeeded, second’s nonzero is the first nonzero)

Direct entry point: exact exporter / stage status. Make: nonzero when the exporter fails (exact code may differ at the Make boundary).

### B — Dump path alias

Keep default `ASC_DB_DUMPS_DIR=data/db/dumps`. Do not move dump files.

Operative keys: `dir` / `dir_c` → `ASC_DB_DUMPS_DIR` / `ASC_DB_DUMPS_DIR_C`. Legacy keys: `base_path` / `base_path_c` → `ASC_DB_DUMPS_BASE_PATH` / `ASC_DB_DUMPS_BASE_PATH_C`.

#### Precedence (configuration sources)

1. **Init argument** for `ASC_DB_DUMPS_DIR` / `ASC_DB_DUMPS_DIR_C` when **nonempty**.
2. Else **YAML `dir` / `dir_c` with effective nonempty value after all YAML layers** (last nonempty assignment for that key wins). Load order: `f_instance_yaml_config_load` (ASC env hooks, then root `env*.yml`, then `.env-local*.yml`).
3. Else **YAML legacy `base_path` / `base_path_c` with effective nonempty value** (last nonempty for that key) → alias into `dir` / `dir_c` **before** assign and write.
4. Else **core default**.

**Empty vs declared:** a key that is merely *declared* empty does **not** win. Alias and precedence use the **effective nonempty value** after all layers. Example: earlier file sets nonempty `base_path`; later file sets `dir: ""` (or empty) → treat `dir` as absent → alias from `base_path`. Conversely, nonempty `dir` anywhere that remains the last nonempty `dir` beats any `base_path`.

Do **not** use “was the key present in YAML?” alone, and do **not** use “is `ASC_DB_DUMPS_DIR` set after assign?” (core default always fills it).

Expand help text on `ASC_DB_DUMPS_DIR` so consumers and compose mounts are documented as using `DIR` / `DIR_C`, not `BASE_PATH`.

#### Compose mount

Mother compose sources checked for this plan do not define an `ASC_DB_DUMPS_*` bind mount. Do **not** claim that changing `dir_c` alone changes every generated compose file. Verify any mount only in a disposable fixture that actually interpolates those variables, or state that the mount is instance-supplied.

#### Migration note

No files move. After upgrade and env regeneration, an instance that already sets only nonempty `base_path` will make `DIR` consumers look in that directory. That is a deliberate compatibility change and must be called out when shipped.

#### Verification

Disposable globals/env fixtures; read back generated `data/asc/globals.sh` and `.env` for host and container keys:

- defaults
- legacy-only nonempty
- nonempty `dir` winning over `base_path`
- cross-file: earlier `dir`, later only `base_path` → keep `dir`
- cross-file: earlier nonempty `base_path`, later **empty** `dir` → alias from `base_path` (empty does not block)
- init argument winning when nonempty

No live database restore.

### C — Empty discoverable actions and `core-sync`

**In scope:** `asc/cache/sync.sh` (empty), `asc/data/flush.sh`, `asc/data/rotate.sh`, `asc/data/update.sh` (empty), and `asc/data/sync.sh` (bootstraps, TODO, exits 0) if it remains discoverable; plus caller [asc/core/sync.sh](../../../../asc/core/sync.sh).

**Out of scope:** inventing real cache/data sync behavior; unrelated TODOs such as `instance/replay.sh`.

#### Per-action contract

Keep pivot names discoverable; each stub **fails closed** (nonzero exit, short stderr “unsupported” / “not implemented”). Direct script and Make entry points: nonzero, message present, no data mutation.

#### `core-sync` caller contract (required)

`asc/core/sync.sh` runs a DSL program that includes `cache-sync` and `data-sync`. The DSL **continues after nonzero and returns the last call’s status** ([dsl.manual-inc.sh](../../../../asc/core/dsl.manual-inc.sh) ~L857–L876). Fail-closed stubs alone can therefore print errors while `core-sync` still exits 0 if a later step succeeds.

**Decision for this plan:**

1. Stubs remain fail-closed when invoked directly.
2. Change `asc/core/sync.sh` so unsupported stub steps cannot yield a successful overall status. Choose **one** and record it in What was done:
   - **Preferred:** omit `cache-sync` and `data-sync` from the `core-sync` DSL program until those actions have real behavior; keep other steps; document the omission; **or**
   - **Alternative:** keep them in the program but drive the program with **fail-fast** or **worst-status** aggregation (not raw DSL last-status), so any stub failure makes `core-sync` nonzero.
3. **Integration fixture:** run `core-sync` (or the same program under test harness) with stub implementations in place; assert remaining sync steps still run or are skipped per the chosen policy; assert **final status is nonzero** if any included stub step fails; assert final status is 0 when stub steps are omitted and the remaining steps succeed (fixture may stub later steps that need network/host).

## File map

| Path | Role |
| --- | --- |
| `asc/core/hook.manual-inc.sh` | Aggregate hook-body status; warm cache returns same contract |
| `asc/doc/doc.opt-inc.sh` | Format selection, `DOC_ARGV` / `ARGS`, EXT restore, stage precedence |
| `asc/doc/doc.pdf.hook.sh` → `asc/doc/pdf.hook.sh` (and txt/dsl peers) | Filename alignment + `"${DOC_ARGV[@]}"` |
| `asc/doc/doc.dsl.hook.sh` → `asc/doc/dsl.hook.sh` | Same |
| `asc/doc/doc.txt.hook.sh` → `asc/doc/txt.hook.sh` | Same |
| `asc/instance/doc.sh` | Examples / comments only if needed |
| `asc/extensions/db/global.vars.sh` | Help text for `ASC_DB_DUMPS_DIR` |
| `asc/core/global.manual-inc.sh` and/or YAML load path | Alias using effective nonempty values |
| `asc/cache/sync.sh`, `asc/data/{flush,rotate,update,sync}.sh` | Fail-closed stubs |
| `asc/core/sync.sh` | Omit stubs or aggregate status (see Design C) |
| `asc/core/install.sh`, `data/doc/fonts/SHARED.manifest` | Manifest-only shared fonts; no recursive font tree dump |
| `asc/test/core/` (new or extended suites) | Doc (cold/warm/multi); dump alias; stubs; core-sync; install fonts + link scan |

**Do not create:** real PDF export in tests; dump file migrations; instance-only env pins in this repository.

## Implementation tasks

### Task 1: `hook()` status aggregation (prerequisite for doc pre/post)

**Files:** `asc/core/hook.manual-inc.sh`; extend hook tests.

- [ ] **1.1** Failing tests: cold miss — last body fails, cache write succeeds, `hook` must return nonzero; warm hit — same aggregation; two bodies — first fails second succeeds → nonzero (first failure); first succeeds second fails → nonzero.
- [ ] **1.2** Implement aggregation for hook bodies; warm-cache contents mirror it; cache write does not clobber return status.
- [ ] **1.3** Focused hook suite PASS.

### Task 2: Doc format selection, payload array, sticky EXT

**Files:** `asc/doc/doc.opt-inc.sh`; rename hook files; PDF/DSL/TXT bodies.

- [ ] **2.1** Failing tests: trailing format with dry-run match; explicit entry `EXT` blocks consumption; no-match leaves argv; `"export to" pdf` vs `"export to pdf"`; spaces; empty argv elements; format token removed; **two `doc()` calls in one shell** (first `pdf`, second default `txt`).
- [ ] **2.2** Implement selection + `DOC_ARGV` + compatibility `ARGS` + EXT snapshot/restore.
- [ ] **2.3** Rename hooks to `asc/doc/{txt,pdf,dsl}.hook.sh`; forward `"${DOC_ARGV[@]}"`.
- [ ] **2.4** Fix examples to `asc/instance/doc.sh`.
- [ ] **2.5** Focused suite PASS.

### Task 3: Doc failure precedence on cold/warm caches

**Files:** `asc/doc/doc.opt-inc.sh`; stub pre/format/post fixtures.

- [ ] **3.1** Failing tests for the precedence table with **cold and warm** caches and **multiple** pre/post implementations.
- [ ] **3.2** Wire `doc()` stages to aggregated `hook` / `hook_ms` statuses; format failure still runs post; return format status preferentially.
- [ ] **3.3** Make entry point: nonzero when stub exporter fails (exact code may differ).

### Task 4: Dump-path alias

**Files:** globals/YAML path; `asc/extensions/db/global.vars.sh`; fixtures.

- [x] **4.1** Failing fixtures for Design B rows, including **empty later `dir` + nonempty `base_path` → alias**.
- [x] **4.2** Implement using **effective nonempty** values after all layers (not key presence alone).
- [x] **4.3** Read back `data/asc/globals.sh` and `.env` for host and container keys.
- [x] **4.4** Record compose-mount scope in What was done.
- [x] **4.5** Migration note when implementing.

### Task 5: Fail-closed stubs + `core-sync`

**Files:** stub actions; `asc/core/sync.sh`; integration test.

- [ ] **5.1** Per-action: Make + direct entry points currently exit 0 → expect nonzero + message after fix.
- [ ] **5.2** Implement fail-closed stub bodies.
- [ ] **5.3** Apply Design C decision (omit from DSL **or** fail-fast/worst-status wrapper).
- [ ] **5.4** Integration fixture: remaining sync steps + **final status** when stubs fail or are omitted.

### Task 6: Installer — shared font manifest + distributed-link check

**Files:** `asc/core/install.sh`; `data/doc/fonts/SHARED.manifest`; `asc/test/core/install.test.sh`.

**Fonts:** `cp -Rn data/doc/fonts/.` can copy instance-owned or generated files when `core-install` runs from a non-mother source tree. Copy **only** paths listed in `SHARED.manifest` (with `cp -n`). Fixture: place an extra file under the source `data/doc/fonts/` that is **not** in the manifest; after install into a disposable target, that file must be absent.

**Distributed links:** skills that name the archive contract, `docs/specs/asc/test-archive.md`, and installed `data/test/*/local/README.md` must not markdown-link mother-only plans. Durable archive contract lives in `docs/specs/asc/test-archive.md`. After install, scan **those** files for markdown links to `docs/plans/` (or `../plans/`) and fail on hits. Broader cleanup of historical plan links inside other installed specs is out of this task.

- [x] **6.1** Manifest-owned font copy; extra-file fixture PASS (`SHARED.manifest` + install loop).
- [x] **6.2** Post-install link scan on archive guidance files PASS (skills + `test-archive.md` + result/frozen READMEs).
- [x] **6.3** `bash asc/test/core/install.test.sh` — 3 tests OK (2026-11-30).

### Task 7: Privacy gate before delivery

- [ ] Search the mother diff for client-identifying strings. Exclude `asc/vendor/**`. Report path + category on a hit; do not publish until clean.
- [ ] Re-read final plan and commit message for indirect identification.

## Safety notes

- No live `restore-last` or database import as ordinary verification.
- No real PDF export unless explicitly requested; use stub exporters.
- Do not move or delete dump files on disk.
- Changing `hook()` return status can affect other callers; Task 1 tests must cover multi-body aggregation, and any intentional “ignore hook failure” callers need a brief inventory note if found.
- `core-sync` must not report success when an included sync step failed.

## Open tasks

- [ ] Re-ratify remaining slices (doc dispatch / hook status / empty-action stubs) before executing Tasks 1–3 and 5
- [x] Dump-path alias (Task 4) landed independently under Wave A instruction (2026-12-01)
- [ ] Update Status → complete only when remaining slices land
- [ ] Track remaining acceptance on the ratified sibling [30-test-result-env-isolation.md](./30-test-result-env-isolation.md) (ratified with parent 2026-12-01; cutover/implementation followed — do not treat unchecked tasks there as passed)
- [ ] Task 7 privacy gate before mother commit/publication of this slice

## What was done

- Captured design after scope **B** selection; scrubbed client identifiers.
- **2026-11-30 review revision:** hook cold/warm multi-body status change in scope; sticky EXT restore; dump empty-vs-declared clarified to effective nonempty; stubs + `core-sync` final-status decision and integration fixture; Status returned to `draft` pending re-ratify.
- **Install gaps:** Task 6 — shared font manifest (no recursive font dump); post-install scan so distributed guidance does not link mother-only `docs/plans/`.
- **2026-12-01 Task 4 (dump-path alias) — independent of doc/stub slices:**
  - `f_instance_yaml_alias_db_dumps_paths` at end of `f_instance_yaml_config_load` rewrites `yaml_parsed_globals` using last effective nonempty `dir`/`dir_c`, else aliases from `base_path`/`base_path_c`; drops empty/malformed dir declarations (empty quoted YAML can produce a non-evalable `NAME=(…)` form).
  - Help text on `ASC_DB_DUMPS_DIR` / `DIR_C` documents operative DIR keys (not BASE_PATH).
  - Fixtures: `asc/test/core/db_dumps_alias.test.sh` — initially 7/7 OK (defaults, legacy-only, dir wins, cross-file keep dir, empty dir does not block, init arg wins, disposable init writes `.env` + `globals.sh`).
  - **Compose-mount scope:** mother compose sources still do not define an `ASC_DB_DUMPS_*` bind; mounts remain instance-supplied. Migration: no dump files move; after upgrade + env regen, legacy-only nonempty `base_path` makes DIR consumers look in that directory.
  - File boundaries: no shared hooks with doc dispatch (`asc/doc/`, `hook()` status) or empty-action stubs (`cache`/`data` sync).
  - **2026-12-01 follow-up:** alias no longer splits on semicolons inside quoted values (quote-aware ` ; ` separator). Extra fixture covers an unrelated semicolon-bearing URL through the YAML load path. See [01-yaml-semicolon-and-notice-scope.md](../12/01-yaml-semicolon-and-notice-scope.md).

## References

- [doc.opt-inc.sh](../../../../asc/doc/doc.opt-inc.sh)
- [doc.pdf.hook.sh](../../../../asc/doc/doc.pdf.hook.sh) (to be renamed)
- [hook.manual-inc.sh](../../../../asc/core/hook.manual-inc.sh) (`hook`, `hook_ms`, cache write)
- [asc/core/sync.sh](../../../../asc/core/sync.sh)
- [dsl.manual-inc.sh](../../../../asc/core/dsl.manual-inc.sh) (last-status sequencing)
- [global.manual-inc.sh](../../../../asc/core/global.manual-inc.sh)
- [instance.inc.sh](../../../../asc/instance/instance.inc.sh) (`f_instance_yaml_config_load`)
- [db global.vars.sh](../../../../asc/extensions/db/global.vars.sh)
- Sibling: [30-test-result-env-isolation.md](./30-test-result-env-isolation.md)
- [ASC documentation specification](../../../specs/asc/documentation.md)
- [asc-mother-guard](../../../../.agents/skills/asc-mother-guard/SKILL.md)
