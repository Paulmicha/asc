#!/usr/bin/env bash

##
# Implements hook_ms -a 'transcribe' -v 'HOST_OS HOST_TYPE INSTANCE_TYPE'
#
# Generic core default for abstract make transcribe (tested on debian-13 only for now).
# Easy to override: scripts/asc/extend/<subject>/transcribe.hook.sh or
# transcribe.<HOST_OS>.hook.sh.
#
# Reads exported p_* contract from the abstract entry (no re-parse of $@).
# Resolves transcribe.py via subject-free dry-run; requires pipx + faster-whisper
# on the host (software-deps installer is a future plan).
#
# @see asc/extensions/transcription/instance/transcribe.sh
# @see asc/extensions/transcription/transcribe/file.sh
# @see asc/extensions/transcription/transcribe/transcribe.py
#

# Prefer explicit targets when the abstract entry provided them.
if [[ -n "${p_targets:-}" ]]; then
  # shellcheck disable=SC2086
  set -- $p_targets
  for file in "$@"; do
    [[ -f "$file" ]] || continue
    case "$file" in
      *.wav) ;;
      *) continue ;;
    esac

    echo "Processing: '$file' ..."

    existing_txt="${file%.wav}.txt"

    if [[ -f "$existing_txt" ]]; then
      cat "$existing_txt" >> "$agregated_txt"
      echo >> "$agregated_txt"
      continue
    fi

    most_specific_match=''
    hook_ms 'dry-run' -a 'transcribe' -c 'py' -v 'HOST_OS HOST_TYPE INSTANCE_TYPE' -t

    [[ ! -f "$most_specific_match" ]] && CODE=4 throw "
Error in $BASH_SOURCE line $LINENO - no implementation match :

  hook_ms 'dry-run' -a 'transcribe' -c 'py' -v 'HOST_OS HOST_TYPE INSTANCE_TYPE' -t

    HOST_OS = '$HOST_OS'
    HOST_TYPE = '$HOST_TYPE'
    INSTANCE_TYPE = '$INSTANCE_TYPE'

Aborting (4).
"

    if [[ -z "$p_output_lang" ]]; then
      python "$most_specific_match" "$file"
    else
      python "$most_specific_match" "$file" --output-lang "$p_output_lang"
    fi

    [[ $? -ne 0 ]] && CODE=5 throw "
Error in $BASH_SOURCE line $LINENO - non-zero status returned by :
  python '$most_specific_match' '$file'
Aborting (5).
"

    if [[ -f "$existing_txt" ]]; then
      cat "$existing_txt" >> "$agregated_txt"
      echo >> "$agregated_txt"
    fi

    echo "Processing: '$file' : done."
  done
else
# Default: scan p_input_dir for *.wav
find "$p_input_dir" -maxdepth 1 -type f -name "*.wav" -printf "%T@ %p\n" \
  | sort -n \
  | cut -d' ' -f2- \
  | while read -r file
do
  echo "Processing: '$file' ..."

  existing_txt="${file%.wav}.txt"

  if [[ -f "$existing_txt" ]]; then
    cat "$existing_txt" >> "$agregated_txt"
    echo >> "$agregated_txt"
    continue
  fi

  most_specific_match=''
  hook_ms 'dry-run' -a 'transcribe' -c 'py' -v 'HOST_OS HOST_TYPE INSTANCE_TYPE' -t

  [[ ! -f "$most_specific_match" ]] && CODE=4 throw "
Error in $BASH_SOURCE line $LINENO - no implementation match :

  hook_ms 'dry-run' -a 'transcribe' -c 'py' -v 'HOST_OS HOST_TYPE INSTANCE_TYPE' -t

    HOST_OS = '$HOST_OS'
    HOST_TYPE = '$HOST_TYPE'
    INSTANCE_TYPE = '$INSTANCE_TYPE'

Aborting (4).
"

  if [[ -z "$p_output_lang" ]]; then
    python "$most_specific_match" "$file"
  else
    python "$most_specific_match" "$file" --output-lang "$p_output_lang"
  fi

  [[ $? -ne 0 ]] && CODE=5 throw "
Error in $BASH_SOURCE line $LINENO - non-zero status returned by :
  python '$most_specific_match' '$file'
Aborting (5).
"

  if [[ -f "$existing_txt" ]]; then
    cat "$existing_txt" >> "$agregated_txt"
    echo >> "$agregated_txt"
  fi

  echo "Processing: '$file' : done."
done
fi
