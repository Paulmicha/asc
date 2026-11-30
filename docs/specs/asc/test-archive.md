# Test archive paths

Status: draft

Living contract for ASC test batch archives under `data/test/`. Copied to
project instances with `docs/specs/asc/` on install/upgrade. Implementation
steps and ratification checklists stay in the mother repository’s dated plans
tree (not installed with this file).

Label **observed** versus **proposed**. Do not treat a proposed path as what
the writer writes until the cutover ships.

## Path naming

Follow [path naming for docs/ and data/](documentation.md#path-naming-for-docs-and-data):
keep the singular pivots `data/test/result/` and `data/test/frozen/`. Deeper
segments name roles (instance qualifier, `$scope`, suite/slug). This does not
require Markdown leaf files.

## Observed (current writer)

| Item | Behavior |
|---|---|
| Live batch root | `data/test/result/$batch_slug/` — slug = batch-dir basename + hash of that path |
| Artifacts | `output.txt`, `summary.yml`, `${suite}.${case}.txt`, `.summary.*` temps |
| `data/test/result/local/` | README placeholder only; not the live write root |
| Frozen fallback | Unscoped `data/test/frozen/$batch_slug.txt`; PASS trusted only with `evidence: case-v1` and a matching case entry |
| Browser summaries | Separate: `data/test/result/$kind/$instance_id.txt` — outside the batch-archive cutover |

The README workflow table’s `$scope/$test_filename.md` sketch is not the batch
writer layout.

## Proposed batch-archive contract

Live results (**gitignored**):

```text
data/test/result/local/$scope/$test_suite_or_slug/*
data/test/result/$remote_id/$scope/$test_suite_or_slug/*
```

Frozen (**intended trackable** after ignore-rule cutover):

```text
data/test/frozen/local/$scope/$test_suite_or_slug/*
data/test/frozen/$remote_id/$scope/$test_suite_or_slug/*
```

Same instance-qualifier pattern as `data/db/dumps/local/…` and
`data/db/dumps/$remote_id/…`.

| Token | Meaning |
|---|---|
| `local` | **Reserved** qualifier for the local project instance as system under test (SUT). |
| `$remote_id` | Qualifier for a remote SUT (not the browser `kind`, not “where the agent ran”). |
| `$scope` | `$subject/$action` or `$subject/$object/$action`. |
| `$test_suite_or_slug` | Suite and/or batch identity under that scope (encoding ratified at implementation). |

### Instance qualifier (proposed rules)

The qualifier names the **system under test**, not the machine that happens to
run the harness.

1. Default qualifier is `local` when the SUT is the local project instance.
2. When the SUT is a remote instance, use that remote’s id as the qualifier —
   including when tests are executed on a remote host against that SUT.
3. `local` is reserved. A remote whose configured id is exactly `local` must be
   rejected or remapped before path use (no silent collision with the local
   tree).
4. Valid path component: match `^[a-zA-Z0-9][a-zA-Z0-9._-]*$` (no empty string,
   `/`, `\`, `..`, or other path separators). Invalid values must fail closed
   before any filesystem write.
5. Two distinct remote ids produce two distinct roots for the same
   `$scope/$test_suite_or_slug`.

### Ignore policy (proposed)

| Tree | Policy |
|---|---|
| `data/test/result/**` | Remain gitignored (README placeholders may stay tracked). |
| `data/test/frozen/**` | Trackable after cutover (aside from explicit noise rules). |

**Fresh install:** receive mother `.gitignore` (or equivalent) that matches the
table.

**Upgrade:** install/upgrade **preserves** an existing instance `.gitignore` and
only writes `.gitignore.asc-upstream-copy`. Frozen evidence can stay ignored
until the instance merges upstream ignore rules. Operators must verify the
**active** ignore file, not only the mother tree. See the mother implementation
plan for migration steps and separate fresh-install vs upgrade checks.

### Browser summaries

Out of the batch-archive cutover until a follow-up aligns or documents a
permanent exception.

## Related

- [documentation specification](documentation.md) (document homes, path naming)
- Mother-only implementation checklist: dated plan
  `30-test-result-env-isolation` under the mother’s plans tree (not installed)
