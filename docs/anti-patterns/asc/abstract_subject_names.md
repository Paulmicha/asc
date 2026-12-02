---
description: Avoid concentrating unrelated domain-specific scopes under an overly broad subject when choosing new ASC names.
globs: '*.*'
---

Choose a subject that identifies the domain at a useful level of specificity.
Keep the `$subject-$action` or `$subject-$object-$action` grammar. This is a
preference for choosing new names, not a reason to rename existing entry points
or assume that every action under a broad subject is misplaced.
Apply the same reasoning to broad terms such as `review`, `sync`, `gap`,
`goal`, and `issue`, as well as `test`.

# Anti-pattern example (don't)

Use `test-a11y` for accessibility testing or `review-a11y` for an
accessibility review.

# Correct example (do)

Prefer `a11y-test` or `a11y-review` for those scopes. An established harness
entry point such as `test-core` can remain in the `test` namespace.
