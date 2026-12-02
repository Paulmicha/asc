# Reinitialize an ASC instance

Run from the project root after a configuration or action change that leaves generated ASC files stale.

Short answer : run `make reinit`.

This refreshes the generated globals, Make pivots, and lookup caches. See [Apply changes to a running Compose stack](apply-compose-stack-changes.md) when you also need to restart services.
