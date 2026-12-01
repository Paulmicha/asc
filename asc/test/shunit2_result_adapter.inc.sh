#!/usr/bin/env bash

##
# Optional shUnit2 result-capture adapter (no ASC bootstrap required).
#
# Sourced by the vendored shUnit2 runner when ASC_TEST_ADAPTER points here and
# ASC_TEST_RESULT_CAPTURE=1. Writes framed events to ASC_TEST_EVENT_FILE.
#

_asc_seq_=0
_asc_phase_=''
_asc_capture_failed_=0

# Nested shUnit2 processes inherit capture env; only the process that first
# loaded the adapter for this event file may emit.
if [ -z "${ASC_TEST_CAPTURE_PID:-}" ]; then
  ASC_TEST_CAPTURE_PID=$$
  export ASC_TEST_CAPTURE_PID
elif [ "$$" != "${ASC_TEST_CAPTURE_PID}" ]; then
  ASC_TEST_RESULT_CAPTURE=0
fi

_asc_test_capture_enabled() {
  [ "${ASC_TEST_RESULT_CAPTURE:-0}" = 1 ] \
    && [ -n "${ASC_TEST_EVENT_FILE:-}" ] \
    && [ "$$" = "${ASC_TEST_CAPTURE_PID:-}" ]
}

##
# Emit one framed event line: v1 seq type phase case outcome pid [message]
#
_asc_test_emit() {
  _asc_type_=$1
  _asc_phase_arg_=${2:-}
  _asc_case_=${3:-}
  _asc_outcome_=${4:-}
  _asc_msg_=${5:-}

  _asc_test_capture_enabled || return 0

  _asc_seq_=`expr ${_asc_seq_} + 1`
  _asc_msg_=`printf '%s' "${_asc_msg_}" | tr '\n\t' '  '`

  if [ -n "${_asc_msg_}" ]; then
    printf 'v1 %s %s %s %s %s %s %s\n' \
      "${_asc_seq_}" "${_asc_type_}" "${_asc_phase_arg_}" "${_asc_case_}" \
      "${_asc_outcome_}" "$$" "${_asc_msg_}" >>"${ASC_TEST_EVENT_FILE}" \
      || _asc_capture_failed_=1
  else
    printf 'v1 %s %s %s %s %s %s\n' \
      "${_asc_seq_}" "${_asc_type_}" "${_asc_phase_arg_}" "${_asc_case_}" \
      "${_asc_outcome_}" "$$" >>"${ASC_TEST_EVENT_FILE}" \
      || _asc_capture_failed_=1
  fi
}

_asc_test_emit_capture_fail() {
  _asc_test_emit capture_fail - - - 'adapter_write_failed'
}
