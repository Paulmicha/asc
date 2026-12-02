# Clear the ASC lookup cache

Run `make cc` from the initialized ASC project root to clear lookup artifacts.

TODO rewrite this : lookup artifacts only. `make cc` (`asc/core/cache_clear.sh`) deletes `data/asc/cache/` and **must not** delete `data/asc/globals.sh`, `data/asc/pivots.mk`, or `.env`. Those are instance state: `make reinit` rewrites them; `make uninit` wipes them (and the cache).

See [Reinitialize an ASC instance](reinitialize-instance.md) to refresh generated instance state.
