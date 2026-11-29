This tracked file reserves the `local/` path. The current test archive writes
`output.txt` and `summary.yml` under `data/test/result/$batch_slug/` when
archiving is enabled. The slug contains the batch name and a hash of its path.
The generated results are Git-ignored in the mother checkout.

Partial runs merge with a previous summary carrying `evidence: case-v1`.
Case status is `UNKNOWN` when the available output cannot attribute the
result to a particular case. See the
[test archive record](../../../../docs/plans/2026/11/27-test-archive-consistency.md).
