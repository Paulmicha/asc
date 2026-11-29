This path is reserved for the proposed local frozen-results layout. The
current status reader tries `data/test/frozen/$batch_slug.txt` when there is
no live summary and requires `evidence: case-v1` to trust its results.
Writing a new live summary removes the matching frozen fallback. See the
[test archive record](../../../../docs/plans/2026/11/27-test-archive-consistency.md).
