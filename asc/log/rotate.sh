#!/usr/bin/env bash

##
# Rotates log files in data/log when they exceed a size threshold.
#
# Supports the legacy flat layout (data/log/$entry.txt) and the dated writer
# layout (data/log/$scope/YYYY/MM/DD/HH.MM.SS.MS.$entry.txt). Existing flat
# files are still rotated in place; dated files are rotated beside themselves
# (.1 / .2) the same way. Sidecar *.sidecar.txt files are skipped.
#
# @param 1 [optional] String : make entry point name. Rotates matching logs if
#   given; rotates all eligible logs under data/log when omitted.
# @param 2 [optional] Number : max size in bytes (default: 1048576 = 1 MiB).
#
# @example
#   # All logs :
#   make log-rotate
#   # Or :
#   asc/log/rotate.sh
#
#   # Filtered by make entry point :
#   make log-rotate e:transcribe-all
#   # Or :
#   asc/log/rotate.sh transcribe-all
#

. asc/bootstrap.sh

p_entry="$1"
p_max_bytes="${2:-1048576}"

if [[ ! -d data/log ]]; then
  exit 0
fi

f_log_rotate_file() {
  local p_log_file="$1"
  local p_size=''

  if [[ ! -f "$p_log_file" ]]; then
    return 0
  fi

  p_size="$(stat -c '%s' "$p_log_file" 2>/dev/null || echo 0)"

  if [[ "$p_size" -lt "$p_max_bytes" ]]; then
    return 0
  fi

  p_rotated="${p_log_file}.1"

  if [[ -f "$p_rotated" ]]; then
    mv -f "$p_rotated" "${p_log_file}.2"
  fi

  mv -f "$p_log_file" "$p_rotated"
  touch "$p_log_file"

  notice "Rotated: $p_log_file -> $p_rotated (${p_size} bytes)"
}

f_log_rotate_is_eligible() {
  local p_log_file="$1"

  case "$p_log_file" in
    *.sidecar.txt|*.txt.1|*.txt.2)
      return 1
      ;;
  esac

  [[ "$p_log_file" == *.txt ]]
}

if [[ -n "$p_entry" ]]; then
  p_entry=${p_entry#'e:'}

  # Legacy flat capture path.
  f_log_rotate_file "data/log/${p_entry}.txt"

  # Dated writer paths: …/HH.MM.SS.MS.$entry.txt
  while IFS= read -r -d '' p_log_file; do
    f_log_rotate_is_eligible "$p_log_file" || continue
    f_log_rotate_file "$p_log_file"
  done < <(find data/log -type f -name "*.${p_entry}.txt" -print0 2>/dev/null)

  exit 0
fi

while IFS= read -r -d '' p_log_file; do
  f_log_rotate_is_eligible "$p_log_file" || continue
  f_log_rotate_file "$p_log_file"
done < <(find data/log -type f -name '*.txt' -print0 2>/dev/null)
