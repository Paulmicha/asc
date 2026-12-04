#!/usr/bin/env bash

##
# Implements hook_ms -a 'wav' -v 'HOST_OS HOST_TYPE INSTANCE_TYPE'
#
# Generic core default (tested on debian-13 only for now).
# Transcribes .wav files in p_input_dir to .txt using faster-whisper.
#
# TODO setup (prereqs) doc — pipx + faster-whisper (software-deps future plan).
# TODO [evol] automatically copy files from the $HOME/Downloads dir if the input
# dir is empty.
#
# @see asc/extensions/transcription/transcribe/transcribe.py
# @see asc/extensions/transcription/transcribe/all.sh
#
# @example
#   # Defaults to :
#   #   -l|--output-lang : auto-detect
#   #   -i|--input-dir : "data/media/$(date +"%Y")/$(date +"%m")"
#   make transcribe-all
#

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
