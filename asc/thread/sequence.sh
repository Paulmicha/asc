#!/usr/bin/env bash

##
# Ordered make steps joined with && (default) or ;.
#
# @param * String : e:<entry> [a:<arg> …] [join:&&|;] …
#
# @example
#   make thread-sequence e:transcribe-all e:test-asc
#   make chain join:; e:a e:b
#   asc/thread/sequence.sh e:site-cr e:site-composer a:install e:api-cr
#

. asc/bootstrap.sh

f_thread_parse_e_args "$@" || throw "Aborting (1)."

f_thread_run_sequence
exit $?
