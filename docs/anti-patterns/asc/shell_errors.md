---
description: Errors must always give feedback and provide enough contextual information to be self-explainable.
globs: '*.sh'
---

Errors must provide details where they originate. In bootstrapped contexts,
use `throw` for **fatal** errors when exiting the current shell, hooks, and
status fit the contract; its default handler writes to stderr and its default
exit code is 1. For a recoverable diagnostic, `error` dispatches the same
instance error hooks and returns the effective `$p_code`; explicitly propagate
or handle that nonzero status. For nonfatal warnings or skips, use `error` when
the feedback belongs on stderr, `notice` for other human feedback, or discard it
if it is unnecessary. Handle `error`'s status so execution can continue. Review
each change for output consumers, hook side effects, cleanup, and the caller's
`set -e` behavior. Keep protocol and generated output on direct `printf` /
redirect paths.

# Anti-pattern example (don't)

Don't write to stdout, and don't give feedback without contextual details.

```sh
if [[ -z "$DB_NAME" ]]; then
  echo "Unable to set active DB"
  exit 1
fi
```

# Correct example (do)

```sh
[[ -z "$DB_NAME" ]] && throw \
  "Error in f_db_set() - $BASH_SOURCE line $LINENO: DB_NAME is empty."
```

The general, basic shape for handling scripts or functions errors is :

```sh
# Defaults to : printf '%s\n' "Hello world" >&2 ; exit 1
# @see asc/instance/error.printf.hook.sh
path/to/foobar.sh || throw "Error in $BASH_SOURCE line $LINENO: Hello world"
```

Customize the exit code :

```sh
path/to/foobar.sh || throw "Error in $BASH_SOURCE line $LINENO: Hello world" 3
```

Return instead of exit when in function scope (the final semicolon in curly
braces is mandatory) :

```sh
path/to/foobar.sh || { error "Error in $BASH_SOURCE line $LINENO: Hello world" ; return $? ; }
```

Customize the handler (in this example, a writer hook implementation named
`error.rustrak.hook.sh` needs to exist) :

```sh
path/to/foobar.sh || throw "Error in $BASH_SOURCE line $LINENO: Hello world" 1 error rustrak
```
