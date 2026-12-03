#!/usr/bin/env bash

##
# Implements hook -s 'git' -a 'commit' -p 'pre'.
#
# ASC workflow pre phase for the `commit` pivot. Prepares `GIT_MSG` and related
# local push preparation / review inputs for a local project instance. This is
# not the native Git `pre-commit` event and must not invoke that event's
# listener. Native Git events use `$name.git-hook.sh` via
# `hook -c 'git-hook.sh'` (for example `asc/git/pre-commit.git-hook.sh`).
#
# TODO Wave 2: implement GIT_MSG (and related) preparation for local push
# preparation and review. Do not treat this phase as "require a message and run
# `git commit`".
#
