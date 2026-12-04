
##
# Default ASC tasks.
#
# Uses a "call wrap" script as an entry point to any other ASC script.
#
# @see asc/make/call_wrap.make.sh
#
# It forwards escaped arguments to maintain the possibility to use values (in
# single quotes) with space, $, ", etc.
#
# Like :
# $ make drush ev '$test = "Hello Drupal php"; print $test;'
#
# @example
#   # Initialize current project instance = trigger "instance init" :
#   make
#   make init # <- Alternative call (the 'init' task is the default).
#
#   # Print lookup paths used for globals aggregation during instance init.
#   make globals-lp
#
#   # Print lookup paths for the ASC hook call :
#   # hook -s 'instance' -a 'stop' -v 'PROVISION_USING HOST_TYPE'
#   make hook-debug s:instance a:stop v:PROVISION_USING HOST_TYPE
#
#   # Print result of the "most specific" hook call variant :
#   make hook-debug ms s:instance a:stop v:PROVISION_USING HOST_TYPE
#
#   # Trigger "instance start" manually :
#   make hook s:instance a:start
#
#   # Print lookup paths for "instance start" using PROVISION_USING variant :
#   make hook-debug s:instance a:start v:PROVISION_USING
#   # Same but using more variants :
#   make hook-debug s:instance a:start v:STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE
#
#   # Run low-level ASC base-stack tests (core + enabled extensions) :
#   make test-core
#
#   # DSL (expression / *.dsl.txt path) is a Make goal :
#   E='slug(foobar)' make dsl
#   E='path/to/prog.dsl.txt' make dsl
#

.PHONY: init init-debug setup hook hook-debug globals-lp debug dsl

# `make dsl` must be the only goal. Companion goals (including `debug`) still run
# their own recipes and would see `dsl` as a reserved MAKECMDGOALS value. Stray
# expression goals are refused here so they cannot be interpolated as shell.
# @see docs/specs/asc/dsl.md
# @see docs/plans/2026/09/22-make-ds.md
ifneq ($(filter dsl,$(MAKECMDGOALS)),)
  asc_dsl_other_goals := $(filter-out dsl,$(MAKECMDGOALS))
  ifneq ($(asc_dsl_other_goals),)
    $(error make dsl: do not combine with other Make goals (refusing: $(asc_dsl_other_goals)). Use: E='<expression>' make dsl)
  endif
endif

init:
	@ asc/make/call_wrap.make.sh asc/instance/init.sh $(MAKECMDGOALS)

init-debug:
	@ asc/make/call_wrap.make.sh asc/instance/init.sh $@ -d -r $(filter-out $@,$(MAKECMDGOALS))

setup:
	@ asc/make/call_wrap.make.sh asc/instance/setup.sh $(MAKECMDGOALS)

# Expression from E only (not MAKECMDGOALS). @see asc/make/dsl.make.sh
dsl:
	@ asc/make/dsl.make.sh

hook:
	@ asc/make/call_wrap.make.sh asc/make/hook.make.sh $(MAKECMDGOALS)

hook-debug:
	@ asc/make/call_wrap.make.sh asc/make/hook.make.sh $@ -d -t $(filter-out $@,$(MAKECMDGOALS))

globals-lp:
	@ asc/make/call_wrap.make.sh asc/core/global_lookup_paths.make.sh $(MAKECMDGOALS)

debug:
	@ echo "debug MAKECMDGOALS (escaped) = $(MAKECMDGOALS)";
	@ asc/make/call_wrap.make.sh asc/make/echo.make.sh $(MAKECMDGOALS)
