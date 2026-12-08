---
name: asc-state
description: "Determine the effective state of an ASC instance or its agent work. Use to diagnose cold, warm, or stale initialization, resolve the active configuration, or identify the current task, role, and evidence."
---

# Inspect ASC state

Start at the root containing `asc/bootstrap.sh`. Read the instance `README.md`
and `AGENTS.md`, then use the [portable ASC README](../../../README.asc.md).
Confirm the checkout, revision, local changes, and intended target. If an app
has its own Git checkout, establish its revision and status independently.

## Instance state

1. Identify the selected `env*.yml`, machine-private layers, active global
   declarations, and extension ignore file. Use configured values for host,
   instance type, stack version, and provisioning to trace the specific lookup.
   Treat `DNA` as an instance label. Inspect each hook call for the variant
   names and order it actually uses. Keep private values out of reports.
2. Inspect `data/asc/active.sh`, `data/asc/cache/core/stamp`,
   `data/asc/globals.sh`, `data/asc/cache/pivots.sh`, `data/asc/pivots.mk`, and
   `.env` as relevant. **Cold** means initialization outputs are absent.
   **Warm** means generated outputs match current inputs. **Stale** means an
   output disagrees with the sources, including a partly initialized instance
   missing expected outputs. A fresh discovery stamp alone cannot establish
   that globals and Make entry points are current.
3. Confirm the resolved action and hook in the target checkout. A path on disk,
   a cached match, or a zero status from an unregistered Make target is
   insufficient evidence. Use [asc-actions-priority](../asc-actions-priority/SKILL.md)
   to select an inspection action. Inspection actions that bootstrap ASC may
   refresh discovery caches. Read files directly when the task requires a
   read-only assessment.

## Agent work state

- Follow the explicit assignment and applicable instance instructions. An
  instance entry point, variant, or sidecar can select a role only if the
  instance documents how that input is interpreted. `DNA`, a filename, or an
  `asc://` string alone does not select a role or grant permission.
- Read the current task or named plan step, its status and applicable human
  gate, then check the revision and evidence they refer to. Treat next-steps
  files and derived indexes as pointers to those records. Keep readiness,
  authorization, execution status, and verified outcome distinct.
- Where relevant, check the actual thread record, log, or test archive. A
  thread exit or a retained pass for an earlier revision establishes only
  that earlier observation. Report missing or conflicting evidence explicitly.

Use [asc-sync](../asc-sync/SKILL.md) for a requested transition. For the status
of agent tooling, see [agent work](../../../docs/specs/asc/agent-work.md) and
[agent plans](../../../docs/specs/asc/agent-plans.md).
