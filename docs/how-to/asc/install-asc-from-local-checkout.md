# Install ASC from a local checkout

From the source ASC project root, pass the path to an existing target directory. The installer replaces shared ASC files in that directory.

This can run from any ASC project instance, and it will use the local state of ASC core files in the git work tree as a source to overwrite a manually hardcoded list of dirs and files in the given path to any other ASC project instance.

```sh
# Synchronize (replace) another project instance files from the current local
# instance ASC "mother" paths only.
make core-install path/to/folder
# Or :
asc/core/install.sh path/to/folder
```

To use the public upstream repository as the source, see [Upgrade ASC from upstream](upgrade-asc-from-upstream.md).
