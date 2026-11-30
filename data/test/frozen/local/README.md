This path is reserved for the proposed local frozen-results layout.

**Observed:** the status reader tries unscoped
`data/test/frozen/$batch_slug.txt` when there is no live summary and requires
`evidence: case-v1` to trust results. Writing a new live summary removes the
matching frozen fallback under today’s rules.

**Proposed** (see
[30-test-result-env-isolation.md](../../../../docs/plans/2026/11/30-test-result-env-isolation.md)):

`data/test/frozen/local|$remote_id/$scope/$test_suite_or_slug/*`

Frozen trees are intended to be **trackable** (not gitignored) after that
cutover; live results under `data/test/result/` stay gitignored. See also
[27-test-archive-consistency.md](../../../../docs/plans/2026/11/27-test-archive-consistency.md).
