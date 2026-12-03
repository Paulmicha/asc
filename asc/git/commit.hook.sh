#!/usr/bin/env bash

##
# Implements hook -s 'git' -a 'commit'.
#
# ASC workflow main phase for the `commit` pivot. Continues local push
# preparation and review after optional pre-phase `GIT_MSG` prep
# (`pre_commit.hook.sh`). This is not a native Git event listener; those use
# `$name.git-hook.sh` via `hook -c 'git-hook.sh'`.
#
# TODO Wave 2: fill the preparation / review contract. Do not assume this phase
# must run `git commit` with a required message.
#
