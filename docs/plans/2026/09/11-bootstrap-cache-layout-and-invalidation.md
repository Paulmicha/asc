# Bootstrap cache layout, `make cc` semantics, and stamp invalidation

**Later README update (2026-12-01):** the README places discovery state at
`data/asc/active.sh` and `data/asc/active.tree.txt`, outside the cache, with
the stamp under `data/asc/cache/core/`. The layout and lifecycle descriptions
below record the earlier plan; do not use its `cache/core/active.sh` path as
the current README contract. Verify the implementation and `cc` behavior before
using this historical plan for further work.

| Field | Value |
|-------|--------|
| **Date** | 2026-09-11 |
| **Status** | implemented (stamp + `core/active.sh` + `cache/hook/<key>.sh`; lazy opt-inc still follow-up) |
| **Scope** | ASC repo `/home/paul/Documents/asc` — bootstrap, lookup cache, `make cc` / `make reinit` / `make uninit`. Not entity YAML merge, not bash-yaml swap. |
| **Related** | `asc/bootstrap.sh`; `asc/core/cache_clear.sh`; `asc/core/hook.inc.sh` (`hook()` cache); `asc/core/global_write.sh`; `asc/make/make.inc.sh` (`f_make_generate`); README § Data dirs / instance init; `docs/plans/2026/09/10-begin-entity-system-with-remote-instances.md` (`data/asc/cache/entities/`); **follow-up (do not mix in):** [11-lazy-opt-inc-and-entry-point-extraction.md](11-lazy-opt-inc-and-entry-point-extraction.md) |
| **Constraint (decided)** | **`make cc` stays “wipe lookup only”.** `data/asc/globals.sh` and `data/asc/pivots.mk` stay where they are and are **not** deleted by `cc`. |
| **Lifecycle** | Shipped (stamp + `core/active.sh` + `cache/hook/`). Do not treat this as permission for a cache-tree rewrite. Shrinking what bootstrap **parses** is the **follow-up split**, not this file. |

---

## Context

Warm bootstrap already skips `f_asc_extend` when `data/asc/cache/asc.sh` exists, and skips hook **lookup** when `data/asc/cache/hook.*.sh` exists. It still always:

1. Sources the six core includes (`utils` — then named `core_utils` — plus `core`, `global`, `hook`, `autoload`, `yml`).
2. Sources `data/asc/globals.sh` if present.
3. Sources primitives cache (`asc.sh`) or rebuilds via `f_asc_extend`.
4. Runs `hook` `pre_bootstrap` / `alias` / `bootstrap` (lookup cached; **bodies still run**).
5. Sources every path in `ASC_INC`.

`make cc` (`asc/core/cache_clear.sh`) is `rm -rf data/asc/cache`. It does **not** touch globals or `pivots.mk`. `make uninit` / setup purge those separately. Cache is **existence-only**: add an extension, action, or ignore line and nothing rebuilds until a human runs `cc`.

That stale-cache hole is the real performance/correctness gap. Renaming files without a stamp is cosmetics.

Hook cache files today look like `hook._s_asc_a_bootstrap_v_v1_asc.sh` — flattened `"$@"` after variant-value substitution and `f_str_sanitize_var_name`. Debug (`-d`) is part of the raw argv key, so debug vs normal duplicates entries.

---

## Confirmed: `make cc` = lookup only

**Decision:** `cc` deletes disposable **discovery / lookup** artifacts under `data/asc/cache/`. It must **not** delete:

- `data/asc/globals.sh` (instance env, sourced every bootstrap)
- `data/asc/pivots.mk` (Make include, `-include` from root `Makefile`)
- `.env`

| | Pros | Cons |
|---|---|---|
| **Keep cc = lookup only (picked)** | Next `make $subject-$action` still has targets and env. Matches today’s `cache_clear.sh` vs `uninit.sh` split. Agents can `cc` after adding a hook without a full reinit. | Humans must still `reinit` when **entry points or globals** change. Two wipe commands to remember. |
| **cc wipes everything generated** (rejected) | One “reset generated state” button. | `make cc` then `make core-test` has no instance targets until reinit. Easy to strand a tree. Mixes lookup cache with instance state. |

**Implication:** `global.vars.sh` and `pivots.mk` **do not** move under `data/asc/cache/core/`. If they lived there, today’s `rm -rf data/asc/cache` would violate this constraint unless `cache_clear.sh` grew a fragile allowlist.

---

## Target layout (after implementation)

```text
data/asc/
  global.vars.sh              ← unchanged (instance state; reinit/uninit)
  pivots.mk                   ← unchanged (Make include; reinit/uninit)
  cache/
    core/
      active.sh               ← today: cache/asc.sh (primitives + ASC_INC list)
      stamp                   ← NEW (see “Best performance win”)
    hook/                     ← today: cache/hook.*.sh (flat in cache/)
      <canonical-key>.sh
    pivots.sh                 ← unchanged role (cc wipes; regenerated at init)
    test-cases.sh             ← unchanged role
    entities/                 ← entity load cache (cc already wipes this)
    …                         ← other lookup caches (remote ids, etc.)
```

`make cc` remains `rm -rf data/asc/cache` (or equivalent: wipe `core/`, `hook/`, `entities/`, `pivots.sh`, …). Globals and pivots stay.

---

## Decisions

Each subsection: options, pros/cons, **pick**. Lightest option that still fixes the problem wins.

### 1. Two bootstrap paths (bare vs warm)

Already half-true (`global.vars.sh` optional; `asc.sh` miss → `f_asc_extend`). Make the split explicit in `bootstrap.sh`, **not** a second entry file.

| Option | Pros | Cons |
|---|---|---|
| **A — One `bootstrap.sh`, two branches (picked)** | No new include graph. Cold: core includes + `f_asc_extend`. Warm: source `active.sh` + globals. Same three `hook` calls on both paths in v1 (see below). | Bare vs warm is only stamp / `active.sh`; cold init still pays three lookups. |
| **B — `bootstrap.bare.sh` + `bootstrap.warm.sh`** | Clear files. | Two sources of truth; every caller still `. asc/bootstrap.sh`; more to keep in sync. |
| **C — Concatenate core `*.inc.sh` + primitives into one `active.sh` blob** | Fewer `source` parses on warm path. | Editing `hook.inc.sh` does nothing until `cc`. Hostile to ASC development. Blob size grows with every function. **Rejected** (not lightweight in *maintenance*). |

**Pick A.** Bare vs warm is an `if [[ -f cache/core/active.sh ]]` (plus stamp — §3). Do not skip sourcing the six core includes on warm: they are small; skipping them requires the blob.

Cold path must remain enough to run `make init` (core utils, `f_asc_extend`, hook lookup without instance variants if needed).

#### Bare-path hooks (`pre_bootstrap` / `alias` / `bootstrap`)

When `data/asc/globals.sh` is missing (`make uninit` then `make init`), those three calls still run today with empty `STACK_VERSION` / `PROVISION_USING`.

| Option | Pros | Cons |
|---|---|---|
| **Skip `alias` + `bootstrap`, keep `pre_bootstrap`** | Matches an earlier sketch (“skip hooks that need instance vars”). | Split is arbitrary: the only `pre_bootstrap` in-tree is compose-variant, so it does not match on bare anyway. |
| **Run all three (picked v1)** | No init surprise. Same as today. Stamp work does not change which hooks fire. | Three extra lookups on a rare cold path (noise next to `f_asc_extend`). |
| **Skip all three until globals exist** | Cleaner “no instance hooks until instance”. | Behavior change to verify; a future bootstrap hook could be required for `make init`. |

**Pick v1: run all three** on bare and warm. Checked against ASC, ATB, and IGS (and home): real `alias` / `bootstrap` / `pre_bootstrap` files are almost all variant-specific (`.compose.hook.sh`); empty variants do not load them; generic files (e.g. drush `alias.hook.sh`) no-op without `SERVER_DOCROOT`.

**Reevaluate later** (not this slice): skip all three on bare (cleanest later option) **or** skip `alias` + `bootstrap` and keep `pre_bootstrap`, if real-world init or a new hook needs a different split. Gate: `make uninit` then `make init` on a compose-enabled instance (ATB / IGS), not only this repo (compose is ignored here).

### 2. Where primitives live (`asc.sh` → `core/active.sh`)

| Option | Pros | Cons |
|---|---|---|
| **A — `data/asc/active.sh` (picked)** | Groups “core lookup” next to planned `cache/entities/`. Name says “this instance’s active primitives”. | Path churn: bootstrap, tests, docs, `make cc` messages. |
| **B — Keep `data/asc/cache/asc.sh`** | Zero rename cost. | Opaque; `cache/` root stays a junk drawer. |
| **C — Also move `pivots.mk` → `cache/core/pivots.mk` and globals → `cache/core/global.vars.sh`** | One “generated” tree. | **Conflicts with cc = lookup only** unless clear is rewritten with exceptions. Makefile `-include` path change. **Rejected.** |

**Pick A** only. Makefile keep `-include data/asc/pivots.mk`. Bootstrap keep `. data/asc/globals.sh`.

### 3. Best performance win: discovery stamp (picked to implement first)

**This is the performance/correctness win.** Existence-only cache is why people run `cc` “just in case” and why new hooks/extensions are invisible.

**What the stamp is for:** decide whether `active.sh` and the **hook lookup** tree are still valid. Not whether hook *file contents* changed (a cache hit still `. "$src"`; edits apply). Not whether `env.yml` changed (that is reinit / globals).

**Stamp file:** `data/asc/cache/core/stamp` (one line or a few: checksum or `mtime` tuple).

**Inputs (discovery only, not file bodies).** Compute **after** sourcing `data/asc/globals.sh` when that file exists (`HOST_TYPE` / `INSTANCE_TYPE` / `STACK_VERSION` select the ignore file):

- **Instance identity:** `HOST_TYPE`, `INSTANCE_TYPE`, `STACK_VERSION`, and the **selected** `.asc_extensions_ignore` path (`f_asc_extensions_ignore_load` last-wins among unprefixed + `.$HOST_TYPE` / `.$INSTANCE_TYPE` / `.$STACK_VERSION` combinations). Reinit that only changes instance type must miss even when ignore-file mtimes are unchanged.
- **Ignore file mtimes:** that selected path; `.asc_extensions_ignore` if present; `asc/.asc_subjects_ignore`
- **Directory mtimes** (add/remove **children**): `asc/`, `asc/extensions/`, `scripts/asc/`, `scripts/asc/contrib/`, `scripts/asc/extend/`
- Do **not** hash `.asc_actions*` / `.asc_subjects` / `_append` (none in ATB, IGS, home, or this repo). Nested new `*.hook.sh` / `$subject/$action.sh` stay a v1 hole (`cc` or v1.1 `find`).
- optional light `find` of `*.inc.sh` / `*.hook.sh` **path + mtime** (names appearing/disappearing), **not** hashing contents — **v1.1 only**

On bootstrap, after core includes **and** globals (if present):

1. If no `core/active.sh` → cold: `f_asc_extend`, write `active.sh` + stamp, continue.
2. If `active.sh` exists and stamp **matches** → source it (warm).
3. If stamp **mismatches** → `f_asc_extend`, rewrite `active.sh`, **delete `cache/hook/` only** (not globals, not `pivots.mk`), rewrite stamp.

| Option | Pros | Cons |
|---|---|---|
| **A — Stamp vs instance identity + named ignore files + listed dir mtimes (picked v1)** | A handful of `stat`s. Catches enable/disable extension, ignore-list edits, new child under `asc/` / `extensions/` / `scripts/asc/` (IGS `deployment.inc.sh` case) / contrib / extend. No `find` on every `make`. | Misses a **new `*.hook.sh` / `*.sh` action inside an existing subject** (parent dir mtime may not change on all FS when a nested file is added). Those still need `cc` or v1.1. New `$subject/$action.sh` also needs `reinit` for `pivots.mk`. |
| **B — A + cheap `find` of hook/inc/action names+mtimes, checksum** | Catches new action/hook files. Still no content hash. | One `find` per bootstrap (~tens of ms on this tree). Heavier than A. **v1.1 if A is too deaf.** |
| **C — Compare every hook cache file mtime to every matching `*.hook.sh`** | Precise. | Can cost as much as a lookup miss. Defeats the cache. **Rejected.** |
| **D — Keep existence-only + document `make cc`** | Zero code. | Status quo; stale cache is the bug we are fixing. **Rejected as the end state.** |

**Pick A for v1** (lightest that fixes the usual “I toggled an extension / ignore file” case; stamped dirs include `asc/` and `scripts/asc/` after checking ATB / IGS / home). If nested new hooks stay invisible in practice, add **B** (still no content hashing).

Do **not** rebuild `global.vars.sh` or `pivots.mk` on stamp mismatch.

### 4. Hook cache path scheme

Today: `data/asc/cache/hook.${sanitized_argv}.sh` with variant **values** substituted into the key (correct: `local` vs `prod` must differ).

| Option | Pros | Cons |
|---|---|---|
| **A — `cache/hook/<canonical-key>.sh` from **parsed** flags, not `"$@"` (picked)** | One builder. Readable enough (`s-asc.a-bootstrap.v-v1.asc.sh`). Drop `-d` and `-w` from key (debug / warmup ≠ different matches). Multi-value join with **`,`** (comma): `-s 'site instance'` → `s-site,instance`. Missing filters omitted. `-t` / `-r` stay in the key (`-c` is a filter, not a flag). No extra `mkdir` per miss beyond `cache/hook/`. Tests glob `cache/hook/*nftaschhnc*`. | Not a directory tree per subject. Long filenames if many variants (same risk as today). Comma is legal on Linux; **always quote** the cache path (`"$hook_cache_file"`) so IFS never splits. |
| **B — Nested `$subject/$action/$variants.sh` plus six layout rules** (original sketch) | Nice to browse by subject. Can `rm -rf hook/foo` if that were a single subject. | `-s` is often **several** subjects. Six layouts to keep in sync. `mkdir -p` on every miss. Tests and `cc` partial wipes get messier. **Heavier than A for little lookup gain.** |
| **C — Leave flat `cache/hook.*` names as today** | No path migration. | Opaque; `-d` duplicates; `"$@"` order-sensitive. Stamp (§3) still works. |

**Pick A.** Values stay in the key. The different hook calls arguments get separated by a dot. Canonical order: `s`, `a`, `p`, `v`, `e`, `c`, then flags `t`/`r`. Never `-d` or `-w` in the key. Never six different directory shapes. Multi-subject / multi-action / multi-variant lists use **comma** as separator.

Example:

```text
data/asc/cache/hook/s-asc.a-bootstrap.v-v1,asc.sh
data/asc/cache/hook/s-site,instance.a-fs_perms_set.p-pre.v-v1,local,dev.sh
data/asc/cache/hook/a-global.c-vars.sh.t.sh
```

### 5. What `cc` deletes vs what init writes

Unchanged policy, restated so layout changes do not silently expand `cc`:

| Artifact | `make cc` | `make reinit` / init | `make uninit` |
|---|---|---|---|
| `data/asc/active.sh` | **keep** | rewrite on stamp miss | wipe (`purge_list_arr`) |
| `cache/core/stamp` | wipe | rewrite | wipe (via cache dir) |
| `cache/hook/` | wipe | refill on next hook miss / warmup | wipe |
| `cache/pivots.sh`, `cache/test-cases.sh`, `cache/entities/` | wipe | rewrite at init | wipe |
| `data/asc/globals.sh` | **keep** | rewrite | wipe |
| `data/asc/pivots.mk` | **keep** | rewrite | wipe |
| `.env` | **keep** | rewrite | wipe |

After `cc`, next bootstrap is a **stamp miss** (`active.sh` may still exist, stamp does not): `f_asc_extend` once, rewrite `active.sh`, then hook lookups refill. Make targets and env remain. `make uninit` must remove `data/asc/active.sh` explicitly because it no longer lives under `data/asc/cache/`.

### 6. What not to do (on purpose)

| Idea | Why not (v1) |
|---|---|
| Concatenate six core includes into `active.sh` | Maintenance cost &gt; parse savings. |
| `find` + content hash of every hook on each bootstrap | Cache becomes a slower miss. |
| Move globals / `pivots.mk` into `cache/core/` | Breaks cc = lookup only. |
| Second bootstrap script | Duplicate graph. |
| Per-hook nested dirs for every flag combination | Complexity without faster hits. |
| Rebuild pivots.mk when stamp mismatches | Wrong artifact; needs `f_make_generate` + full instance. That is reinit. |
| Skip `pre_bootstrap` / `alias` / `bootstrap` on bare (v1) | Safe default is run all three (today). Reevaluate later — §1. |
| Split kernel / `ASC_INC` into `*.opt-inc.sh`, or move one-shot `f_*` into `$subject/$action.sh` | Parse-cost work. **Follow-up:** [11-lazy-opt-inc-and-entry-point-extraction.md](11-lazy-opt-inc-and-entry-point-extraction.md). Alias / `pre_bootstrap` / `bootstrap` still run on warm path; mixing that into stamp is how those hooks break without a lookup miss. |

---

## Out of scope here (follow-up plan)

This plan does **not** change which functions exist after `. asc/bootstrap.sh`. Warm path still sources the six kernel files and every `ASC_INC` path (~9k lines).

Lazy `*.opt-inc.sh` (caller opt-inc + hook-seeded colocated files), demoting fat utils / `ASC_INC` subjects, and continuing the 2026-09-11 “keep vs dedicated entry point vs drop” drill across leftover core + extensions: **[11-lazy-opt-inc-and-entry-point-extraction.md](11-lazy-opt-inc-and-entry-point-extraction.md)**. Implement that **after** stamp + `core/active.sh` + hook keys.

---

## Recommended implementation order (minimal)

Do **not** ship layout + stamp + hook-key rewrite as one ball of mud if a smaller slice lands the win.

1. **Stamp + rebuild primitives + wipe `cache/hook*` on mismatch** (paths can stay `asc.sh` / `hook.*` for this step). This is the **best performance/correctness win**.
2. Rename `asc.sh` → `cache/core/active.sh`; send hook files to `cache/hook/`. Update bootstrap, tests, docs.
3. Canonical hook key from parsed flags; drop `-d` and `-w` from the key.
4. Document bare vs warm in `bootstrap.sh` comments (same file, two branches). **v1: still run `pre_bootstrap` / `alias` / `bootstrap` on bare.** Do not skip them in this slice. Reevaluate skip-all-three (or skip `alias`+`bootstrap`) later — see §1.

v1.1 only if needed: stamp input **B** (`find` names+mtimes of `*.hook.sh` / `*.inc.sh` / action `*.sh`).

---

## Tests (when implementing)

- Stamp match: do not call `f_asc_extend` (spy: `active.sh` mtime unchanged; or a counter).
- Ignore-file touch: next bootstrap rewrites `active.sh`, hook lookup dir empty or regenerated.
- `make cc`: `global.vars.sh` and `pivots.mk` still present; `cache/` gone; next bootstrap recreates `core/active.sh`.
- Hook cache: same `-s/-a/-v` with and without `-d` or `-w` share one file (after step 3). `-t` / `-r` remain distinct keys.
- Existing `asc/core/tests/hook.test.sh` / `global.test.sh`: update globs (`cache/hook/*nftaschhnc*` vs `cache/hook.*nftaschhnc*`).

---

## Open tasks

- [x] Implement stamp v1 (decision 3A) against current paths or against `core/active.sh` if rename is done in the same change.
- [x] Rename primitives cache + hook dir (decisions 2A, 4A).
- [x] Canonical hook key; exclude `-d` and `-w`.
- [ ] Later (not v1): reevaluate skipping `pre_bootstrap` / `alias` / `bootstrap` on bare (skip all three, or skip `alias`+`bootstrap` only). Evidence from ATB / IGS / home: they currently no-op on empty variants. Revisit if a compose-enabled `make uninit` + `make init` needs a different split.
- [x] README `#### ASC cache` (currently TODO): document cc vs reinit vs this layout.
- [ ] v1.1 find-based stamp if nested new hooks stay stale.
- [ ] After this lands: [11-lazy-opt-inc-and-entry-point-extraction.md](11-lazy-opt-inc-and-entry-point-extraction.md) (opt-inc / `ASC_INC` shrink / entry-point sweep). Do not start it in the stamp change.

---

## Summary pick

| Topic | Pick |
|---|---|
| `make cc` | Lookup only (`data/asc/cache/`). Globals + `pivots.mk` stay. |
| Best performance win | **Discovery stamp** (instance identity + selected ignore path + named ignore mtimes + dir mtimes of `asc/`, `asc/extensions/`, `scripts/asc/`, contrib, extend). Mismatch → `f_asc_extend` + wipe hook lookup only. |
| Layout | `cache/core/active.sh` + `cache/hook/<canonical-key>.sh`. No nested six-layout tree. No globals/mk under `cache/`. |
| Bootstrap | One file, bare vs warm branches. **v1: same three hooks on both paths.** Reevaluate bare skip later (§1). No concatenated lib blob. |
| Hook key | Parsed flags; drop `-d` and `-w`. Keep `-t` / `-r`. |
| Weight | Stamp first; rename second; fancy hook directories never (v1). |
| Not this PR | Lazy `*.opt-inc.sh` / moving leftover `f_*` into entry points — see follow-up plan. |
