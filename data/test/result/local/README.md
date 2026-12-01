This tracked file reserves the `local/` path for the local system under test.

**Layout:** see the distributed
[test archive specification](../../../../docs/specs/asc/test-archive.md)
(`data/test/result/$sut/$scope/$batch/...`). Live results are Git-ignored aside
from this README placeholder.

Assertion leaves and lifecycle records (`event-v1`) are the source of truth;
summaries are derived. Partial suite reruns replace the attempted suite’s
generation; other suites stay untouched.
