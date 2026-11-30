---
description: Prefer short-circuit guards for simple ASC shell conditions when their status and control flow are appropriate.
globs: '*.sh'
---

Use short-circuit guards for one simple condition and one action. Use a
multi-line `if` when branches or multiple actions need explicit control flow.
Preserve the resulting status and the behavior of `set -e` and callers. The
examples below assume a subsequent command or an otherwise unused status; a
false `if` without an else returns zero, while a false `&&` guard returns
nonzero. Keep the `if` where that difference matters.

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
