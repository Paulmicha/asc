---
name: asc-sync
description: "Transition ASC state when requested. Use for upstream installation or upgrades, regeneration after discovery changes, or advancing an instance's established work records."
---

# Synchronize ASC state

Use [asc-state](../asc-state/SKILL.md) to establish what is current, what is
stale, and which state the user wants to change. Confirm the source, target,
owner, and intended scope before choosing an action. Updating shared ASC
files, regenerating local outputs, synchronizing a remote target, and
advancing a work record each have their own entry points and effects.

| Requested change | Use |
| --- | --- |
| Install a reviewed local ASC tree into an existing directory | From the source checkout use the installed contract for `core-install`. The installer reads the source working tree. |
| Adopt an upstream version | From the target use `core-upgrade` after reviewing the installed launcher and selected source installer. Select the intended branch or tag and record the actual revision. Verify a prepared local tree before reusing it. |
| Initialize or refresh local discovery and globals | Use `init` for a cold instance or `reinit` to regenerate an initialized instance. Check settings carried forward from `.env` and any init hooks. Review `uninit` cleanup hooks before returning to a cold state. |
| Synchronize an application, remote instance, host, or data | Use [asc-actions-priority](../asc-actions-priority/SKILL.md) to find the target-specific action. Resolve the direction, endpoint, and effects before running it. |
| Advance agent work | Update the authorized source plan or established work record with observed results, then use the instance's writer for any derived view. Human gate fields require the applicable human decision. |

## Adopt shared changes

Use the [install and upgrade guide](../../../README.asc.md#install-or-upgrade-asc).
Inspect target differences, including untracked and ignored files inside
replaceable trees. Preserve needed files before replacement and keep local
adaptations at instance-owned paths. Review the permissions action and hooks
the installer will run. The installed launcher and the selected source
installer can belong to different revisions.

After copying, review the active `Makefile`, `.gitignore`, and
`.asc_extensions_ignore` against any `*.asc-upstream-copy` files. Integrate
the relevant defaults into the active files, regenerate, and verify the
effective actions, configuration, and target behavior. Record the adopted
revision and evidence. If any step fails, inspect what already changed
before retrying. Apply the
[shared contract migration guide](../../../docs/how-to/asc/migrate-a-shared-contract.md)
when adoption also changes a stored layout or interface.

Tree inventories can help compare versions. Use them to inspect drift and
use the reviewed install and regeneration path for adoption. The generic
incremental sync actions are still incomplete. When taking a reusable fix
upstream, apply [asc-mother-guard](../asc-mother-guard/SKILL.md) before
transferring client-derived material.
