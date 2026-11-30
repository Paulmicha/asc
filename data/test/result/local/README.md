This tracked file reserves the `local/` path.

**Observed:** when archiving is enabled, the batch writer uses flat
`data/test/result/$batch_slug/` (`output.txt`, `summary.yml`, case `*.txt`).
The slug is the batch-directory basename plus a hash of that path. Generated
results are Git-ignored. `local/` is not the live write root today.

**Proposed:** see the distributed
[test archive specification](../../../../docs/specs/asc/test-archive.md)
(`data/test/result/local|$remote_id/$scope/$test_suite_or_slug/*`).

Partial runs merge with a previous summary carrying `evidence: case-v1`.
Case status is `UNKNOWN` when the available output cannot attribute the
result to a particular case.
