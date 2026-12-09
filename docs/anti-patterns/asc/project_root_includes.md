---
description: Source fixed project-local includes using paths relative to the project root.
globs: '*.sh'
---

ASC scripts run from the project root unless explicitly stated otherwise. For a
fixed include in that tree, use its project-relative path; prefixing it with
`$PROJECT_DOCROOT` adds noise without changing the intended location. Use an
appropriate absolute or variable path when the target is outside the project
tree or the caller explicitly runs from another directory.

# Anti-pattern example (don't)

```sh
. asc/bootstrap.sh
. "$PROJECT_DOCROOT/scripts/asc/extend/example/example.manual-inc.sh"
```

# Correct example (do)

```sh
. asc/bootstrap.sh
. scripts/asc/extend/example/example.manual-inc.sh
```
