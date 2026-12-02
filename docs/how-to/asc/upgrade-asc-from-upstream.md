# Upgrade ASC from upstream

Run this from the ASC project root you want to upgrade. To use your own working tree as the source, see [Install ASC from a local checkout](install-asc-from-local-checkout.md).

The alternative is to create a temporary git shallow clone of the ASC "mother" repo from the [public github repo](https://github.com/Paulmicha/asc) as a source for the same result, in which case, use the `upgrade` action :

```sh
make core-upgrade
# Or :
asc/core/upgrade.sh
```
