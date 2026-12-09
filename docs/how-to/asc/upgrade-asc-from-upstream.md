# Upgrade ASC from upstream

Run this from the ASC project root you want to upgrade. To use your own working
tree as the source, see
[Install ASC from a local checkout](install-asc-from-local-checkout.md).

`core-upgrade` creates (or reuses) a temporary shallow clone of the ASC mother
repo from the [public github repo](https://github.com/Paulmicha/asc), then runs
that tree's installer against the **current** instance path. The installer
copies shared files and **re-initializes** the instance.

Because upgrade calls the installer with only the instance path, omitted
variant arguments preserve existing `.env` values for `DNA`, `STACK_VERSION`,
`INSTANCE_TYPE`, and `HOST_TYPE`, and also keep `PROVISION_USING` and
`ASC_APPS`. An upgrade must not silently reset those instance-specific values.
Instance-owned files the installer already protects remain protected; review any
new `*.asc-upstream-copy` counterparts after the run.

```sh
make core-upgrade
# Or :
asc/core/upgrade.sh

# Reuse an existing data/tmp/upstream-asc tree without re-downloading :
make core-upgrade n
# Keep that temporary tree after success :
make core-upgrade n k
```

`ASC_BRANCH` selects the remote branch or tag (default `main`).
