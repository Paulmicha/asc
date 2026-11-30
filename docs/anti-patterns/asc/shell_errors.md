---
description: Errors must always give feedback and provide enough contextual information to be self-explainable.
globs: '*.sh'
---

Errors must provide details where they originate. In bootstrapped contexts,
use `throw` for fatal errors when its exit, hooks and status fit the contract;
its default handler writes to stderr and its default exit code is 1. Preserve
required status codes, cleanup, recoverable returns and postconditions. In
other contexts use an available error path that gives feedback on stderr.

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
