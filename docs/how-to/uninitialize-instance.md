# Uninitialize an ASC instance

Run from the ASC project root to return the instance to its cold state.

This one is the easiest : just run `make uninit` and all the volatile (generated) files and dirs are gone.

This clears generated ASC state such as `.env`, `data/asc/globals.sh`, `data/asc/pivots.mk`, and the lookup cache. Enabled extensions can add cleanup through uninit hooks.
