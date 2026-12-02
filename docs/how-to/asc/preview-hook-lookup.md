# Preview hook lookup paths for a semver variant

Run this from the ASC project root. Export `toto` before running the example so the hook lookup receives the variable. `hook-debug` prints the lookup paths without sourcing the hook implementations.

Finally, **semver** suffixes will automatically produce "regressive" lookup paths, for example :

```sh
toto=foobar-1.2.3
make hook-debug s:stack a:service_add v:toto
```

Yields (from fewer to more variant tokens = from least to most "specific") :

- `*/stack/service_add.hook.sh`
- `*/stack/service_add.foobar.hook.sh`
- `*/stack/service_add.foobar-1.hook.sh`
- `*/stack/service_add.foobar-1.2.hook.sh`
- `*/stack/service_add.foobar-1.2.3.hook.sh`
