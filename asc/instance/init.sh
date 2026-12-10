#!/usr/bin/env bash

##
# Instance initialization process ("instance init").
#
# Uses env.yml files.
# @see f_instance_init() in asc/instance/instance.inc.sh
#
# @param -n String : DNA global value.
#   Defaults to the global default 'instance' when omitted with -y.
# @param -s String : STACK_VERSION global value.
#   Defaults to the global default 'v1' when omitted with -y.
# @param -t String : INSTANCE_TYPE global value.
#   Defaults to the global default 'dev' when omitted with -y.
# @param -h String : HOST_TYPE global value.
#   Defaults to the global default 'local' when omitted with -y.
# @param -a String : ASC_APPS space-separated list.
# @param -p String : PROVISION_USING global value.
# @param -o String : PROJECT_DOCROOT absolute path.
# @param -y Boolean (flag) : bypass interactive prompts.
# @param -r Boolean (flag) : dry run without writing generated state.
#
# @example
#   # Calling this script without any arguments will use prompts in terminal
#   # to provide values for every globals.
#   asc/instance/init.sh
#   # Or :
#   make init
#
#   # Initializes given stack version without prompts (i.e. default values) :
#   asc/instance/init.sh -s 'myproject-2024' -y
#   # Or :
#   make init -- -s 'myproject-2024' -y
#
#   # Init with DNA and instance type = prod :
#   asc/instance/init.sh -n 'home' -t 'prod' -y
#   # Or :
#   make init -- -n 'home' -t 'prod' -y
#
#   # Init with host type = remote :
#   asc/instance/init.sh -h 'remote' -y
#   # Or :
#   make init -- -h 'remote' -y
#

# This action can be (re)launched after local instance was already initialized,
# and in this case, we cannot have 'readonly' variables automatically loaded
# during ASC bootstrap -> so we use that var as a flag to avoid it.
# @see asc/bootstrap.sh
ASC_BS_SKIP_GLOBALS=1

. asc/bootstrap.sh

f_instance_init "$@"
