#!/usr/bin/env bash

##
# Command-line entry point for the ASC custom DSL.
#
# @example
#   asc/dsl.sh 'slug(foobar)'
#   asc/dsl.sh 'slug(p1)' -- 'Foo Bar'
#   asc/dsl.sh path/to/prog.dsl.txt
#   E='slug(foobar)' make dsl
#   E='path/to/prog.dsl.txt' make dsl
#

. asc/bootstrap.sh

f_asc_dsl "$@"
