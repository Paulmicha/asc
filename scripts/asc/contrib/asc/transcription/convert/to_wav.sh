#!/usr/bin/env bash

##
# Converts given audio or video file to wav format.
#
# Generic core default (tested on debian-13 only for now).
# Stem is ${file%.*}.wav so .ogg, .mp4, and other ffmpeg-readable inputs work.
#
# @example
#   make convert-to-wav path/to/my/file.mp4
#   # Or :
#   asc/extensions/transcription/convert/to_wav.sh path/to/my/file.mp4
#   # Yields :
#   path/to/my/file.wav
#

. asc/bootstrap.sh

p_file="$1"

[[ ! -f "$p_file" ]] && throw "
Error in $BASH_SOURCE line $LINENO - missing file :
  '$p_file'
Aborting (1).
"

notice "Processing: '$p_file' ..."

export file="$p_file"
export wav_file="${p_file%.*}.wav"

if [[ -f "$wav_file" ]]; then
  notice "Already exists: '$wav_file'"
  notice "Processing: '$p_file' : done."

  exit 0
fi

notice "Converting to '$wav_file' ..."

hook_ms -s 'convert' -a 'to_wav' -v 'HOST_OS HOST_TYPE INSTANCE_TYPE'

[[ ! -f "$wav_file" ]] && CODE=2 throw "
Error in $BASH_SOURCE line $LINENO - failed to convert '$p_file' to '$wav_file'.
Aborting (2).
"

notice "Converting to '$wav_file' : done."
notice "Processing: '$p_file' : done."
