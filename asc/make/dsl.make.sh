#!/usr/bin/env bash

##
# Hardcoded `make dsl` carrier.
#
# The DSL expression is read from E in the process environment so it
# is never a Make goal. That keeps colliding recipes (for example `debug`) from
# interpolating the expression as unquoted shell. Bound argv is not carried by
# Make in this slice — use asc/dsl.sh / f_asc_dsl with `--`.
#
# Does not run f_make_unescape : literal ∓, =, and \$ stay as supplied.
#
# @see asc/make/default.mk
# @see docs/specs/asc/dsl.md
#
# @example
#   E='slug(foobar)' make dsl
#   E="slug('a b')" make dsl
#   E='path/to/prog.dsl.txt' make dsl
#

. asc/bootstrap.sh

[[ ! -v E ]] && throw << TXT
  Error in $BASH_SOURCE line $LINENO: E is unset.

  Pass the DSL expression or *.dsl.txt path through the environment,
  not as a Make goal :
    E='slug(foobar)' make dsl
    E='path/to/prog.dsl.txt' make dsl

  For caller argv bindings, use the direct script :
    asc/dsl.sh 'slug(p1)' -- 'Foo Bar'
    asc/dsl.sh path/to/prog.dsl.txt -- 'Foo Bar'

  -> Aborting (1).
TXT

asc/dsl.sh "$E"
exit $?
