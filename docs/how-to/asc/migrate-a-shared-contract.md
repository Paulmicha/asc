# Migrate a shared ASC contract

Use this checklist when changing an action path, stored-data layout, shell
function interface, or hook contract. Its purpose is to carry the intended
change through the surfaces that produce, consume, and document it.

1. Establish the intended outcome and identify the current contract. Separate
   the user's requested change from compatibility constraints and unresolved
   design choices. A partial migration is not complete simply because the old
   behavior has been restored.
2. Trace producers and consumers, including composed wrappers, hook calls and
   implementations, variant selection, defaults, status handling, tests, and
   installed copies of guidance. For path changes, also inspect discovery,
   metadata, rotation, installer sidecar lists, and test archive scopes where
   they apply. Check the actual implementation rather than assuming all paths
   moved with the producer.
3. Plan the cutover across those surfaces. For existing data, identify whether
   readers and maintenance actions still support old layouts, whether migration
   is necessary, and how to preserve data. Record unresolved decisions as
   such; do not turn a temporary placeholder into the intended contract.
4. Update the contract and its callers together, or clearly report what remains
   incomplete and why. When work is split, establish ownership and reconcile
   the combined changes against the original outcome. Escalate a material
   contract decision rather than silently choosing one.
5. Verify default and explicit overrides, missing implementations, failures,
   and composed behavior as applicable. Tests that temporarily remove a real
   file must restore its original presence or absence, including on failure or
   interruption. Inspect test side effects before running focused checks and
   an appropriate integrated check.
6. Update living guidance and installation inputs to match the verified
   behavior; preserve historical records as history. Distinguish observed
   behavior, intended behavior, and proposals. Report verification and any
   remaining compatibility or documentation gaps.

For shell function inputs and dynamically scoped hooks, see the
[shell function parameters anti-pattern](../../anti-patterns/asc/shell_function_parameters.md).
For test archive scope and compatibility, see the
[test archive specification](../../specs/asc/test-archive.md). For the current
log layout and retained legacy files, see the [log README](../../../data/log/README.md).
