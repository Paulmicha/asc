# Set private globals for a local instance

Create `.env-local.yml` at the project root and add the local values using the `env.yml` syntax.

If you need local, "private" *readonly* values that must NOT be checked out in any git repo, the following file can be used : `.env-local.yml` (same as `env.yml` but with a single dot prefix).

The default `.gitignore` covers `.env-local.yml` and its variants. If your instance uses its own ignore rules, check them before adding local values. See [private global lookup paths](../../../README.md#git-ignored-private-globals) for variant filenames. [Reinitialize the instance](reinitialize-instance.md) to regenerate its globals.
