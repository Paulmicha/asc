This tracked file reserves the `local/` path.

**Observed:** when archiving is enabled, the batch writer uses flat
`data/test/result/$batch_slug/` (`output.txt`, `summary.yml`, case `*.txt`).
The slug is the batch-directory basename plus a hash of that path. Generated
results are Git-ignored. `local/` is not the live write root today.

**Proposed** (see
[30-test-result-env-isolation.md](../../../../docs/plans/2026/11/30-test-result-env-isolation.md)):

`data/test/result/local|$remote_id/$scope/$test_suite_or_slug/*`

Partial runs merge with a previous summary carrying `evidence: case-v1`.
Case status is `UNKNOWN` when the available output cannot attribute the
result to a particular case. See also
[27-test-archive-consistency.md](../../../../docs/plans/2026/11/27-test-archive-consistency.md).
