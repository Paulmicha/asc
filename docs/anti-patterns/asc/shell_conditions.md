---
description: Every ASC shell condition must avoid coding styles that are not coherent with the builder extension canonical examples.
globs: '*.sh'
---

Use short-circuit guards for one simple condition and one action. Use a
multi-line `if` when branches or multiple actions need explicit control flow.
Preserve the resulting status and the behavior of `set -e` and callers.

# Anti-pattern example (don't)

```sh
if [[ -z "$p_path" ]]; then
  throw "Error in $BASH_SOURCE line $LINENO: path required."
fi
```

# Correct example (do)

```sh
[[ -z "$p_path" ]] && throw \
  "Error in $BASH_SOURCE line $LINENO: path required."
```
