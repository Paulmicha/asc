The [logged wrapper](../../asc/log/wrap.sh) writes command transcripts under a
dated path such as
`data/log/$scope/YYYY/MM/DD/HH.MM.SS.MS.$entry.txt` (default `WRITER=fs`),
where `$scope` is the logged entry's `$subject/$action` or
`$subject/$object/$action` pair (for example `instance/restart` or
`service/restart`). Legacy flat files `data/log/$entry.txt` and older dated
captures under `data/log/log/…` may still exist from earlier runs.
[Log rotation](../../asc/log/rotate.sh) renames oversized transcripts in place
for both layouts.
