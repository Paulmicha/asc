This path reserves the local frozen-results tree for the local system under test.

**Layout:** see the distributed
[test archive specification](../../../../docs/specs/asc/test-archive.md)
(`data/test/frozen/$sut/$scope/$batch/...`). Frozen trees are intended to be
trackable after the ignore-rule cutover; live results under `data/test/result/`
stay gitignored.

**Upgrade:** install/upgrade preserves an existing instance `.gitignore` and
writes `.gitignore.asc-upstream-copy`. Merge upstream frozen un-ignore rules
into the active file, then verify with `git check-ignore -v`. Unscoped legacy
`data/test/frozen/$batch_slug.txt` files are not trusted for PASS lookup.
