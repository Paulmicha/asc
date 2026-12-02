---
description: Avoid losing instance-specific changes by editing upstream-synced files without considering their replacement and override mechanism.
globs: '*.*'
---

In a project instance, prefer a supported local override for an instance-specific
change to a file replaced by an ASC upgrade. Inspect the actual caller, path
mapping, and install or upgrade behavior before relying on a counterpart.
An override replaces a selected implementation; it is not another lookup slot.
Reusable upstream changes belong in the mother when that is authorized.

# Anti-pattern example (don't)

Edit a synced anti-pattern document in place in an instance and assume the
change will survive an upgrade.

# Correct example (do)

Keep the instance-specific guidance in an instance-owned location and make its
use explicit when no automatic document override exists. The README illustrates
`scripts/asc/override/docs/`, but this ASC source tree's installer replaces
synced document trees without reapplying those counterparts. An upgrade uses
the selected upstream tree's installer, which may differ. For code, verify which
resolver the selected caller uses and test that its override is actually selected.
