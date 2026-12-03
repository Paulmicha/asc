Reserved for ASC log files by convention. The
[logged wrapper](../../asc/log/log.wrap.sh) writes command transcripts and
sidecars here (`$pivot.txt`, `$pivot.sidecar.txt`). That output is Git-ignored
in the mother checkout except this README.

## Legacy `data/logs/` cutover

New launches write under `data/log/` only. Files already under `data/logs/`
are preserved. [log-rotate](../../asc/log/rotate.sh) still rotates both
directories while `data/logs/` exists, so a process started before the upgrade
keeps receiving rotation on its open path.

Operator cutover:

1. Stop logged jobs (and any other writers) that still hold `data/logs/` paths.
2. Move retained files into `data/log/` when desired, or leave them in place.
3. New launches use `data/log/` automatically.
4. Remove empty `data/logs/` once idle (no writers, nothing left to keep).

Do not truncate or delete active logs without operator intent. Rotation renames
oversized files in place; it does not migrate or remove the legacy directory.
