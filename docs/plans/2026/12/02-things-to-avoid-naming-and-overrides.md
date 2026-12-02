# Things to avoid: concrete-first names and override contracts

> **For agentic workers:** Do not execute until **Status** is `ready` and the
> Contracts section below is accepted. Then use
> superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax for tracking.

**Date:** 2026-12-02  
**Status:** draft (contracts pending acceptance)  
**Scope:** mother (`Documents/asc`) — naming guidance reconciliation; runtime
override path unity; documentation-only install/upgrade preservation  
**Source:** [README Things to avoid](../../../README.md#things-to-avoid) in
`199ab92e`; review of the first plan draft (same day)  
**Related:** [scripts/asc/override/README.md](../../../scripts/asc/override/README.md);
install TODO in `asc/core/install.sh`; upgrade → selected upstream
`asc/core/install.sh` at [upgrade.sh:103](../../../asc/core/upgrade.sh);
[11/06 include vs hook override note](../11/06-simplify-disk-entities-contracts.md);
uncommitted skills + anti-patterns (working tree)

**Goal:** Make the README “Things to avoid” guidance accurate without changing
the meaning of runtime overrides: concrete-first naming as a preference,
unified forward override resolution for code, and optional preservation only
for explicitly supported synced document trees.

**Architecture:** Runtime overrides stay forward-only (selected source path →
counterpart). Install/upgrade may re-apply only allowlisted `docs/…`
counterparts after replacing synced doc trees. Code under `asc/` and
`scripts/asc/contrib/` is never restored from overrides by the installer;
resolvers alone select those swaps. Naming work reconciles already-drafted
skills and anti-patterns with `docs/anti-patterns/asc/tests.md`.

**Tech Stack:** Bash 4+, ASC bootstrap/hooks, shunit2, Markdown skills and
anti-patterns

## Global Constraints

- Mother privacy: generic examples only ([asc-mother-guard](../../../.agents/skills/asc-mother-guard/SKILL.md)).
- README is human-authored: escaped `&lt;proposal-YYYY-MM-DD&gt;` unless a
  direct rewrite is authorized.
- Do not invent a third override root for the target contract.
- Do not mass-rename `test-core` / `test/$action` harness entry points.
- Upgrade behavior is whatever the **selected upstream tree’s** installer
  implements (`cd "$tmp_dir" && bash asc/core/install.sh "$instance_path"`).
  Mother changes do not affect upgrades until that revision is the source.
- YAGNI: no docs runtime viewer; no installer rewrite of `asc/` or contrib
  from overrides.

`$` below is the ASC docs placeholder (`$subject` / `$action`), not a shell
variable.

---

## Contracts (accept before execution)

These replace the first draft’s Task 2–3 assumptions. Status stays `draft`
until each row is accepted or amended.

### C1 — Installer re-apply is documentation-only

| Rule | Detail |
|---|---|
| Allowlist | Only paths under `scripts/asc/override/docs/` whose targets fall in the synced doc trees the installer already replaces: `docs/specs/asc/`, `docs/anti-patterns/asc/`, `docs/anti-patterns/general/`, `docs/anti-patterns/python/`. |
| Mapping | `scripts/asc/override/docs/$rel` → `docs/$rel` (strip the `scripts/asc/override/` prefix only). |
| Non-goals | Do **not** copy override counterparts onto `asc/**` or `scripts/asc/contrib/**`. Runtime code swaps remain resolver-only so removing an override restores upstream selection on the next run without waiting for another upgrade. |
| Upstream visibility | After upgrade, `docs/…` files that were re-applied show the instance version on disk; that is intentional for those allowlisted docs only. |
| Failure | Missing override file: skip. Unwritable target / copy failure: fail the install with a diagnostic naming the paths. Do not half-apply silently. |

### C2 — Forward override mapping (runtime)

Leading-prefix rules, longest match first (no bare substring replace):

| Selected source path | Counterpart |
|---|---|
| `scripts/asc/contrib/$rel` | `scripts/asc/override/contrib/$rel` |
| `asc/$rel` | `scripts/asc/override/$rel` |

| Rule | Detail |
|---|---|
| Why `…/override/contrib/…` | Avoids colliding with `asc/$rel` → `scripts/asc/override/$rel`. The README’s flat “replace leading `scripts/asc/contrib/` with `scripts/asc/override/`” collapses both trees; this plan **disambiguates** and records a README proposal to match. |
| Caller scope | Resolution is always from the **already selected** source path. No reverse map at runtime. |
| Both resolvers | `f_autoload_override` and `f_hook_resolve_source_path` must implement the same prefix table. |
| Collision | A file cannot be both under `asc/` and `scripts/asc/contrib/` with the same relative meaning for one selection; if an ill-formed path matches neither prefix, leave the original path (no override). Do not invent a third prefix. |
| Tests | Cover: `asc/…` hit, `asc/…` miss, `scripts/asc/contrib/…` hit, `scripts/asc/contrib/…` miss, and that an `asc/foo` override does not satisfy a `scripts/asc/contrib/foo` selection (and the reverse). |

### C3 — Legacy `scripts/overrides/` migration

Mother-only `rg` cannot inventory installed instances. Chosen behavior:

| Choice | **Fallback with new-root precedence (recommended)** |
|---|---|
| Lookup order | For a mapped counterpart under C2, if `scripts/asc/override/…` exists, use it. Else if the legacy path under `scripts/overrides/…` exists (same relative suffix the **old** autoload mapping would have used: `asc/$rel` → `scripts/overrides/$rel`), use that and emit a one-line `notice` that the legacy root is deprecated. |
| Collision | If both exist, **new root wins**; no merge; optional `notice` that the legacy file was ignored. |
| Contrib | Legacy autoload never had a clean contrib map; fallback applies only to the historical `asc/` → `scripts/overrides/` shape. Contrib looks only under `scripts/asc/override/contrib/`. |
| Duration | Keep fallback until a later dated decision removes it; document in `scripts/asc/override/README.md`. |
| Rejected alternatives | Silent break with no fallback (loses instance overrides). Installer moving files from `scripts/overrides/` into `scripts/asc/override/` (mutates instance layout during upgrade; out of scope here). |

### C4 — Test isolation and acceptance cases

| Suite | Requirements |
|---|---|
| Resolver / bootstrap | Disposable project fixture (`mktemp` under `data/tmp/…`), not writes into the live instance’s `scripts/asc/override/` or `scripts/overrides/`. Teardown removes only the fixture. Cover actual selection, no-match, both resolvers, C2 prefix pairs, and C3 fallback / precedence. |
| Install | Disposable source + target (existing install-test pattern). Doc override survives install; non-overridden sibling matches upstream; override under `scripts/asc/override/git/…` (or similar code path) does **not** rewrite `asc/git/…` on disk. |
| Upgrade | Drive upgrade through the **selected upstream installer** pattern (`install.sh` invoked from a fixture tree as upgrade does). Assert doc re-apply still works; repeat upgrade twice; assert code override files are left in `scripts/asc/override/` without replacing `asc/` contents; failure path when a doc re-apply copy fails (if testable without root hacks). |

### C5 — Guidance already drafted (Task 1 baseline)

Working tree already contains (uncommitted):

- `.agents/skills/asc-author-code/SKILL.md` — naming preference + inspect resolvers
- `.agents/skills/asc-author-docs/SKILL.md` — docs override not automatic today
- `docs/anti-patterns/asc/abstract_subject_names.md`
- `docs/anti-patterns/general/upstream_synced_edits.md`

Task 1 reconciles those with `docs/anti-patterns/asc/tests.md` and the README
**preference** (not an absolute ban on every `test-$kind` harness action).

---

## Gaps from `199ab92e` (updated)

| README claim | Observed | Gap after review |
|---|---|---|
| Prefer `a11y-test` over `test-a11y` | Uncommitted skills + `abstract_subject_names.md` already state the preference; `tests.md` still shows `test-foobar` harness examples without cross-link | Reconcile preference vs harness examples; no absolute prohibition |
| Prefer override over editing synced files | Dual roots; substring replace; docs example not applied | Unify forward map (C2); migrate legacy root (C3); docs-only re-apply (C1) |
| Upgrade persistence | `upgrade.sh` runs **selected upstream** `install.sh` | Document revision dependence; test via that invocation shape |

---

## File map

| File | Role |
|---|---|
| `.agents/skills/asc-author-code/SKILL.md` | Keep preference wording; point at anti-patterns; no absolute `test-$kind` ban |
| `.agents/skills/asc-author-docs/SKILL.md` | Update once C1 lands (automatic doc re-apply for allowlist) |
| `docs/anti-patterns/asc/abstract_subject_names.md` | Keep; cross-link from `tests.md` |
| `docs/anti-patterns/general/upstream_synced_edits.md` | Update “installer does not reapply” when C1 lands |
| `docs/anti-patterns/asc/tests.md` | Reconcile `test-foobar` examples with concrete-first preference |
| `asc/core/autoload.manual-inc.sh` | C2 + C3 in `f_autoload_override` |
| `asc/core/hook.manual-inc.sh` | Same forward map in `f_hook_resolve_source_path` (shared helper if tiny) |
| `asc/core/install.sh` | C1 doc re-apply only; clear the anti-patterns TODO accordingly |
| `asc/core/upgrade.sh` | No parallel re-apply logic; covered because it calls selected `install.sh` |
| `asc/test/core/bootstrap.test.sh` or new focused file | Disposable-fixture resolver tests (replace in-tree override writes) |
| `asc/test/core/install.test.sh` | Doc allowlist, sibling, non-rewrite of `asc/`, upgrade-shaped second pass |
| `scripts/asc/override/README.md` | C1–C3 as implemented |
| `README.md` | Proposal: Overrides section + contrib disambiguation + docs allowlist |

---

### Task 1: Reconcile naming guidance (skills, anti-patterns, `tests.md`)

**Files:**
- Review/adjust: uncommitted skill + anti-pattern drafts above
- Modify: `docs/anti-patterns/asc/tests.md`
- Test: review against README preference (no shell test)

**Interfaces:**
- Consumes: README Things to avoid; existing `tests.md` harness layout
- Produces: consistent preference language; harness examples still valid under subject `test`

- [ ] **Step 1: Diff the uncommitted skill/anti-pattern set against C5**

Confirm the working-tree wording stays a **preference** (matches
`abstract_subject_names.md`), retains `test-core`, and does not claim automatic
doc overrides until C1 exists.

- [ ] **Step 2: Reconcile `docs/anti-patterns/asc/tests.md`**

Keep `scripts/asc/extend/test/$action` / `make test-$action` as the ASC **test
subject** harness pattern. Add a short note + link to
`abstract_subject_names.md`: when the work is a domain (a11y, perf, …) rather
than a suite under subject `test`, prefer `$domain-test` for **new** names.
Do not rewrite every `test-foobar` example into a prohibition.

- [ ] **Step 3: Align `asc-author-docs` only as far as current truth**

Until C1 ships, keep the skill’s warning that doc override re-apply is not
automatic. After Task 3, update that sentence in the same change set as C1 or
in Task 4.

- [ ] **Step 4: Commit guidance-only set when ready**

```bash
git add .agents/skills/asc-author-code/SKILL.md \
  .agents/skills/asc-author-docs/SKILL.md \
  docs/anti-patterns/asc/abstract_subject_names.md \
  docs/anti-patterns/general/upstream_synced_edits.md \
  docs/anti-patterns/asc/tests.md
git commit -m "$(cat <<'EOF'
docs: reconcile concrete-first naming with test harness examples

EOF
)"
```

---

### Task 2: Shared forward resolver (C2 + C3) with disposable fixtures

**Files:**
- Modify: `asc/core/autoload.manual-inc.sh`
- Modify: `asc/core/hook.manual-inc.sh`
- Modify or add: focused tests under `asc/test/core/` (do not write live override trees)
- Modify: `scripts/asc/override/README.md`

**Interfaces:**
- Consumes: selected relative source path
- Produces: counterpart path or original; optional deprecation `notice` on legacy hit

- [ ] **Step 1: Failing tests in a disposable fixture**

Build a temp project tree with controlled files, e.g.:

```text
$fixture/asc/sample.inc.sh
$fixture/scripts/asc/contrib/sample/x.inc.sh
$fixture/scripts/asc/override/sample.inc.sh          # core hit
$fixture/scripts/asc/override/contrib/sample/x.inc.sh  # contrib hit
$fixture/scripts/overrides/sample.inc.sh             # legacy only cases
```

Assert through both `f_autoload_override` and `f_hook_resolve_source_path`
(after sourcing bootstrap from the fixture or invoking helpers with paths
relative to that tree — follow existing install-test isolation patterns; do
**not** `mkdir` under the mother instance’s `scripts/asc/override/`).

Cases: core hit, core miss, contrib hit, contrib miss, cross-tree non-hit,
legacy fallback when new root absent, new root wins when both exist.

Run focused suite — expect FAIL until Step 2.

- [ ] **Step 2: Implement shared prefix mapping + legacy fallback**

Extract a tiny helper (name TBD, e.g. `f_override_counterpart_path`) used by
both resolvers. Longest-prefix rules from C2; fallback from C3. Replace
`${p_path/asc/…}` substring logic.

- [ ] **Step 3: Re-run focused resolver tests — expect PASS**

- [ ] **Step 4: Document C2/C3 in `scripts/asc/override/README.md`**

- [ ] **Step 5: Commit**

```bash
git add asc/core/autoload.manual-inc.sh asc/core/hook.manual-inc.sh \
  asc/test/core/*.sh scripts/asc/override/README.md
git commit -m "$(cat <<'EOF'
fix(override): unify forward mapping and legacy fallback

EOF
)"
```

---

### Task 3: Documentation-only re-apply on install (C1)

**Files:**
- Modify: `asc/core/install.sh`
- Modify: `asc/test/core/install.test.sh`
- Modify: `docs/anti-patterns/general/upstream_synced_edits.md`
- Modify: `.agents/skills/asc-author-docs/SKILL.md` (automatic allowlist now true)

**Interfaces:**
- Consumes: `$instance/scripts/asc/override/docs/**` after synced doc trees are replaced
- Produces: copies onto `$instance/docs/**` only when the target is under the allowlist

- [ ] **Step 1: Failing install/upgrade-shaped tests**

1. Disposable target; seed
   `scripts/asc/override/docs/anti-patterns/python/dependencies.md` with a
   marker; also seed a code override
   `scripts/asc/override/git/init.hook.sh` (or another harmless path) with a
   marker.
2. Run `bash asc/core/install.sh "$target"` from the mother (and a second case
   that mimics upgrade: run install from a copied upstream fixture tree into
   the target).
3. Expect: doc target contains marker; non-overridden doc sibling matches
   upstream; `asc/git/init.hook.sh` (or chosen path) still matches upstream
   bytes (code override **not** flattened onto `asc/`).
4. Repeat install/upgrade-shaped run; doc marker still present; still no
   `asc/` rewrite from code overrides.
5. Optional: force a re-apply failure (e.g. chmod) and assert non-zero install.

Run — expect FAIL until Step 2.

- [ ] **Step 2: Implement allowlisted doc re-apply in `install.sh`**

After the synced `dirs` loop, walk only
`$p_instance_path/scripts/asc/override/docs/` and copy onto
`$p_instance_path/docs/…` when the destination is under the allowlist.
Refuse or skip paths that would write outside that allowlist.
Replace the TODO about preserving anti-pattern edits with a pointer to this
behavior.

- [ ] **Step 3: Confirm upgrade needs no duplicate walker**

`upgrade.sh` already invokes the selected tree’s `install.sh`; mother-side
duplicate logic is wrong. Note in the plan status that instances only gain C1
when upgrading **from a revision that contains it**.

- [ ] **Step 4: Update `upstream_synced_edits.md` + `asc-author-docs`**

State that allowlisted doc counterparts under `scripts/asc/override/docs/` are
re-applied by install/upgrade from a revision that includes C1; code overrides
are not.

- [ ] **Step 5: Re-run install tests — expect PASS; commit**

```bash
git add asc/core/install.sh asc/test/core/install.test.sh \
  docs/anti-patterns/general/upstream_synced_edits.md \
  .agents/skills/asc-author-docs/SKILL.md
git commit -m "$(cat <<'EOF'
fix(install): re-apply allowlisted doc overrides only

EOF
)"
```

---

### Task 4: README proposal for Overrides + Things to avoid

**Files:**
- Modify: `README.md` (proposal tags unless authorized)
- Modify: `scripts/asc/override/README.md` (final cross-links)

- [ ] **Step 1: Escaped proposal beside #### Overrides**

Cover: shared forward map; `contrib/` disambiguation; legacy fallback; docs
allowlist re-apply; explicit statement that code overrides are not written
back onto `asc/` or contrib during install; upgrade uses the selected
upstream installer revision.

- [ ] **Step 2: Commit docs**

---

### Task 5: Verification

- [ ] Focused resolver + install suites PASS  
- [ ] Optional `make test-core` — record pass/skip  
- [ ] Mother privacy scan on the diff  
- [ ] Set plan **Status:** `completed` with evidence  

---

## Out of scope

- Renaming `test-core` or archive scopes `test/core`
- Installer flattening of code overrides onto `asc/` or contrib
- Automatic migration moving `scripts/overrides/` → `scripts/asc/override/`
- Runtime documentation loader
- Changing Diátaxis / documentation-spec path naming
- Assuming mother HEAD behavior on upgrades from older tags

## Self-review (against the static review)

1. Installer no longer remaps runtime overrides onto `asc/` / contrib — C1.  
2. Forward map uses leading prefixes + `override/contrib/` disambiguation; both
   resolvers tested — C2.  
3. Legacy root has an explicit fallback + precedence decision — C3.  
4. Tests use disposable fixtures; upgrade-shaped and repeated runs listed — C4.  
5. Task 1 starts from uncommitted skills/anti-patterns and reconciles
   `tests.md` without an absolute `test-$kind` ban — C5.

## Acceptance gate

Reply with amendments or “contracts accepted” (optionally noting a different
C3 choice). Only then set **Status:** `ready` and pick inline vs
subagent-driven execution.
