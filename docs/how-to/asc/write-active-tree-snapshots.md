# Write active tree snapshots

Run from the ASC project root in a Git checkout.

See `data/asc/active.tree.txt` - currently :

```sh
make tree-write
```

The action writes `data/asc/active.tree.txt` and `data/asc/cache/not-gitignored.tree.txt`. See the [generated-data reference](../../../data/asc/README.md) for what each inventory contains.

At each level, directories come before files, and dot-prefixed names come
first within each group. Names are sorted case-insensitively, with byte order
breaking ties.
