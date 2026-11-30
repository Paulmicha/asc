This path is reserved for the proposed local frozen-results layout.

**Observed:** the status reader tries unscoped
`data/test/frozen/$batch_slug.txt` when there is no live summary and requires
`evidence: case-v1` to trust results. Writing a new live summary removes the
matching frozen fallback under today’s rules.

**Proposed:** see the distributed
[test archive specification](../../../../docs/specs/asc/test-archive.md)
(`data/test/frozen/local|$remote_id/$scope/$test_suite_or_slug/*`). Frozen
trees are intended to be trackable after the ignore-rule cutover; live results
under `data/test/result/` stay gitignored. Upgrades preserve an existing
instance `.gitignore` until operators merge upstream rules.
