#!/usr/bin/env bash

##
# Rotates log files in data/log when they exceed a size threshold.
#
# Also rotates files still under legacy data/logs/ while that directory
# exists, so writers started before the singular-path cutover keep
# receiving rotation. New launches write under data/log/ only. This
# action does not move or delete legacy files; operators complete the
# cutover after stopping logged jobs (see data/log/README.md).
#
# @param 1 [optional] String : make entry point name. Rotates all logs if omitted.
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

if [[ ! -d data/log && ! -d data/logs ]]; then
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

if [[ -n "$p_entry" ]]; then
  p_entry=${p_entry#'e:'}

  for p_log_dir in data/log data/logs; do
    [[ -d "$p_log_dir" ]] || continue
    f_log_rotate_file "${p_log_dir}/${p_entry}.txt"
  done

  exit 0
fi

shopt -s nullglob

for p_log_dir in data/log data/logs; do
  [[ -d "$p_log_dir" ]] || continue

  log_files_arr=("${p_log_dir}"/*.txt)

  for p_log_file in "${log_files_arr[@]}"; do
    case "$p_log_file" in
      *.sidecar.txt) continue;;
    esac

    f_log_rotate_file "$p_log_file"
  done
done
