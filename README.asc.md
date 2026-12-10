# Agnostic Shell Controller (ASC)

ASC organizes a project's shell vocabulary around concrete subjects. An
action such as `service-run` names the subject and the operation, so people
can follow the same terms across code, hooks, sidecars, documentation, and
skills. Enabled extensions, configuration, and hook variants determine how
the instance performs the operation. The entry point can stay stable as a
tool, environment, or host changes. ASC keeps the shell layer thin and
delegates the work to the tools that perform it.

ASC supports a single project checkout or a development stack that manages
separate application repositories. Start at the root containing
`asc/bootstrap.sh` (`$PROJECT_DOCROOT`). Use the project's own instructions to
find its application checkouts and choose the target environment.

Keep the setup reproducible from versioned configuration and concrete names
that point to the relevant path, operation, or host. Use local variant values
for host-specific differences and private layers for machine-specific secrets.
This keeps a shared setup portable across machines and usable offline where
its dependencies allow it.

## Which README to use

- The instance's `README.md` explains the project, its setup, and local
  decisions. Its `AGENTS.md` gives agent instructions and points to the shared
  [ASC instructions](AGENTS.asc.md).
- The public upstream repository (the **mother repository**) owns ASC's
  shared concepts. Its human-authored main README describes the intended
  model. This portable guide ships as `README.asc.md` from the selected
  source tree and explains how to use that model in an instance.
- Use the installed specs for detailed contracts. Check the effective
  configuration, selected action, and hooks to establish what actually runs
  in this checkout. Historical plans, proposals, and snapshots can explain
  differences between the intended contract and the installed version.

## Subject-oriented convention

Choose a concrete English name for the subject being acted on. Add an object
when it groups related actions within the subject. Use the same terms in
prose and skills so readers can recognize the scope in each place.

| Action path relative to its discovery root | Scope | Make entry point |
| --- | --- | --- |
| `log/wrap.sh` | `log/wrap` | `log-wrap` |
| `instance/tree/write.sh` | `instance/tree/write` | `tree-write` (shortcut) |

The usual Make names are `$subject-$action` and
`$subject-$object-$action`. The slash-delimited scope stays tied to the action
path, even when Make uses a shorter name. Check the active entry-point mapping
for shortcuts, collisions, and extension selection.

For example, `log-wrap` looks up the `write` hook under subject `log`. When
the lookup selects the filesystem implementation `asc/log/write.fs.hook.sh`,
it stores a transcript under `data/log/$scope/`. For a wrapped `tree-write`
action, that scope is `instance/tree/write`. The write hook uses the `fs`
variant when its lookup includes `WRITER` and that variable is set to `fs`.
Check the effective list because the instance's `DEFAULT_VARIANTS` can omit `WRITER`. See the
[log sidecar reference](data/log/README.md).

Use the subject to find or name related docs within the collection that fits
their purpose. Use the producer's contract to resolve exact data paths and
qualifiers. See the [documentation specification](docs/specs/asc/documentation.md#organize-by-subject).

## Initialize and inspect an instance

Use Bash 4 or newer and Git. GNU Make provides the shortcuts shown below.
Initialize the development stack in its Git checkout so the tree inventory
can be generated. Install any backend prerequisites listed in the instance
README.

1. Review the instance's `env*.yml` files, local `.env-local*.yml` layers,
   and extension settings. Active `global.vars.sh` files declare globals.
   Initialization combines the declarations and selected data layers.
   Use the private layers for machine-local values and check the active
   ignore rules before writing secrets.
2. Run `make init` for a cold instance. It generates discovery state, globals,
   and Make entry points, then runs applicable initialization hooks and sets
   permissions. Configured hooks can clone required application checkouts.
   Use the project's setup instructions to provision the stack.
   The standard `make setup` also starts configured services and runs
   installation hooks, which can create or import databases and install
   application dependencies.
3. After a change to discovery or configuration, run `make reinit` in an
   initialized instance. It clears ASC caches and reruns initialization
   while carrying forward selected values from `.env`. Check the effective
   values afterward, especially when you intended to change a carried value.
   `make uninit` removes generated state and invokes extension cleanup hooks.
   Inspect those hooks before using it.
4. Find available operations with `make make-list-entry-points` and
   `make list-extensions` after initialization. Use `make globals-lp` to
   inspect global lookup paths and `make hook-debug` to preview a particular
   hook lookup. Confirm the resolved script, arguments, and target before
   running it. Use the direct script when the Make wrapper cannot preserve
   the required arguments. Verify registration because the default Makefile
   can return success for an unregistered target.

**Cold** means the instance has yet to initialize or its init outputs were
removed. **Warm** means those outputs match their inputs. **Stale** means some
generated state disagrees with its inputs. Bootstrap can refresh the active
discovery snapshot and hook caches even while globals or Make targets still
need regeneration. Edit source files and regenerate rather than changing
`.env`, `data/asc/globals.sh`, `data/asc/pivots.mk`, or the discovery caches
by hand.

## Actions, extensions, and hooks

An action uses a non-hidden name with a single `.sh` suffix. Object
directories group actions. Globals and discoverable hook implementations
belong at the subject level.

| Discovery root | Ownership |
| --- | --- |
| `asc/$subject/` | Shared core |
| `asc/extensions/$extension/$subject/` | Shared optional extension |
| `scripts/asc/contrib/asc/$extension/$subject/` | ASC-maintained contributed extension |
| `scripts/asc/contrib/$vendor/$extension/$subject/` | Another maintainer's contributed extension |
| `scripts/asc/extend/$subject/` | Instance-owned actions, globals, and hooks |

The selected root `.asc_extensions_ignore` file or one of its variants lists
disabled extensions. Core entries use `$extension` and contributed entries
use `$vendor/$extension`. Subject, object, and action discovery can apply
additional rules such as `.asc_subjects_ignore`, `.asc_objects_ignore`, and
`.asc_actions_ignore`. Check both the sources and the generated entry-point
list when a file exists but the expected action is missing.

A **hook call** defines an extension point. A **hook implementation**, usually
a `*.hook.sh` file, supplies behavior. The caller names the variant variables
to use, and their values qualify the lookup. `DNA` is an instance label with
default `instance`. Labels such as `mother`, `host`, and `remote` can
distinguish roles of a checkout. The default `DEFAULT_VARIANTS` global contains
`DNA STACK_VERSION INSTANCE_TYPE HOST_TYPE`. Read the call to find its actual
variant list and order.

- `hook` sources the matches in lookup order. `hook_ms` chooses one,
  ranking locations before path and filename specificity. An exact tie
  goes to the later candidate. A caller can also opt into project-root lookup.
- Extend behavior with an instance hook or action. For a replacement, check
  the caller's resolver and verify the file actually sourced. Current hook
  and autoload resolution can substitute a counterpart under
  `scripts/asc/override/` for a selected path under `asc/`. A lookup preview
  may show the candidate before substitution. Shared documentation has no
  equivalent automatic override in the current installer.
- Bootstrap loads matching eager `*.inc.sh` files and applicable
  `*.opt-inc.sh` files. Source `*.manual-inc.sh` files explicitly. Before
  creating or reviewing an action, use the builder templates and applicable
  anti-pattern records through the [ASC instructions](AGENTS.asc.md).

Keep backend commands, formats, and dependencies in the corresponding
extension. For example, the `cron` interface can delegate to a `crontab`
implementation. Verify the generic action with the relevant backend and
check what happens when no implementation matches.

## Documentation

| What you need | Where to look |
| --- | --- |
| Project setup and local decisions | Instance `README.md`, then local guides |
| Shared contract or maintained technical reference | `docs/specs/asc/` |
| Task procedure or learning material | The instance's guides, how-tos, or tutorials |
| Exploration, a dated work record, or a durable decision | `docs/ideas/`, `docs/plans/`, or `docs/decisions/`, where the instance uses them |
| A known mistake to avoid | `docs/anti-patterns/` |

Use the [documentation specification](docs/specs/asc/documentation.md) for
path conventions, status labels, and document homes. Substantial work can
move from idea to specification, plan, and implementation with review at
each step. A small change can go from a short plan to execution. Put durable
decisions in the appropriate document and link to the relevant evidence.

For agent work, follow the [shared skill routes](AGENTS.asc.md#asc-skills).
The local assignment and instance instructions determine which role applies.
Check the current plan step, any applicable human gate, and the evidence it
names. A `ready` plan or a next-steps entry describes work under consideration.
Record authorization and verified outcomes using the instance's actual
workflow. See the [agent plans](docs/specs/asc/agent-plans.md) and
[agent work](docs/specs/asc/agent-work.md) specs for observed and proposed
behavior.

## File structure

Paths are relative to the development stack root. Optional paths depend on
the instance and its extensions.

| Path | What it contains |
| --- | --- |
| `asc/`, `scripts/asc/contrib/asc/` | Shared implementation |
| `scripts/asc/extend/`, `scripts/asc/override/` | Local extensions and supported replacement files |
| `scripts/asc/contrib/$vendor/` | Contributions from the named maintainer |
| `env*.yml`, `.env-local*.yml` | Instance configuration and private local layers |
| `.env`, `data/asc/globals.sh` | Generated globals, readonly when loaded by normal ASC bootstrap |
| `data/asc/active.sh`, `data/asc/cache/core/stamp` | Active discovery snapshot and stamp |
| `data/asc/cache/pivots.sh`, `data/asc/pivots.mk` | Discovered and generated action mappings |
| `data/asc/cache/hook/` | Cached hook lookups |
| `docs/`, `.agents/skills/` | Documentation and skills, with named shared paths refreshed by install |
| `data/$subject/` | Sidecars owned by an ASC subject or an instance workflow |

`make tree-write` writes `data/asc/cache/not-gitignored.tree.txt` from
existing tracked and nonignored untracked paths. The filtered
`data/asc/active.tree.txt` applies the selected extension ignore file and
shows existing standard Git hooks. Use the inventories to compare trees.
Use discovery state and the resolver to answer what can actually run. A
Git-ignored action may still be discovered.

## Data and evidence

Use plural document collections under `docs/` and singular subject pivots
under `data/`. Deeper data segments follow their role. Check the effective
producer, consumers, path overrides, and ignore rules before moving an
existing sidecar. For a shared path or interface migration, use the
[shared contract migration guide](docs/how-to/asc/migrate-a-shared-contract.md).

- The filesystem log writer captures combined output in
  `data/log/$scope/YYYY/MM/DD/HH.MM.SS.MS.$entry.txt`. Rotation handles earlier
  layouts as well. Thread wrappers keep per-entry YAML state and locks under
  `data/thread/`. Check the record and output before acting on an old process
  state. [Logs](data/log/README.md) · [Threads](data/thread/README.md)
- When remote and database extensions are enabled, generated remote instance
  definitions can appear under `data/instance/remote/`. Resolve the dump
  location through `ASC_DB_DUMPS_DIR` and container counterpart
  `ASC_DB_DUMPS_DIR_C` where applicable. Keep credentials, private sidecars,
  and dumps within the owning instance. Where the file registry is enabled,
  a registry key can refer to a machine-local path from shared code or docs.
- Use the [test archive specification](docs/specs/asc/test-archive.md) for
  live batches under `data/test/result/$sut/$scope/$batch/` and retained batches
  under `data/test/frozen/$sut/$scope/$batch/`. The system under test (`$sut`)
  is `local` or a configured remote ID relative to the archive owner. Scope
  comes from the action path, such as `core/test`. Browser summaries have
  their own `data/test/result/$kind/$instance_id.txt` layout.

### Tests and retained evidence

`make core-test` exercises core and the test hooks registered by enabled
extensions. Use the instance's tests for its own actions and applications.
Record acceptance for the actual revision, configuration, and target.
Track only frozen evidence selected for retention and reviewed for the owning
repository. After partial reruns or a conflict in frozen records, rebuild
summaries from the evidence and lifecycle state. An incomplete attempt
cannot establish a pass. Check the active ignore rules after an upgrade so
live results stay ignored and eligible frozen files remain trackable.

## Install or upgrade ASC

| Entry point | Where to run it and what it uses |
| --- | --- |
| `make core-install <instance-path> [DNA] [STACK_VERSION] [INSTANCE_TYPE] [HOST_TYPE]` or the [install script](asc/core/install.sh) | From the reviewed source checkout. It reads the source working tree, including local changes, copies files into the named existing directory, then initializes that target. Optional args after the path set the default `DEFAULT_VARIANTS` globals in list order. Omitted values keep existing `.env` settings on an initialized instance; otherwise init applies the usual defaults. |
| `make core-upgrade` or the [upgrade script](asc/core/upgrade.sh) | From the instance. It uses a shallow clone of the mother repository and runs that tree's installer with only the instance path, so existing variant globals are preserved. `ASC_BRANCH` selects a branch or tag, defaulting to `main`. With a reviewed tree already at `data/tmp/upstream-asc/`, pass `n` to reuse it and `k` as the second argument to keep it after success. |

Inspect the target's installed launcher and the selected source's installer.
The current launcher sanitizes `ASC_BRANCH`, so check the resulting name if
the branch or tag contains characters such as `/`.
For the current installer, the root `README.md`, existing `AGENTS.md`,
instance extensions, and local skills outside the named shared directories
belong to the instance. Install refreshes `README.asc.md`, `AGENTS.asc.md`,
and the shared migration guide. It replaces whole shared trees such as
`asc/`, `scripts/asc/contrib/asc/`, `docs/specs/asc/`, named anti-pattern
groups, and the shared skill directories listed in the installer. It also
supplies selected missing sidecars, fixtures, and manifest-listed fonts.
A successful install leaves the target initialized (`.env`,
`data/asc/globals.sh`, `data/asc/pivots.mk`, and related generated state). If
the target is not a Git work tree yet, install runs `git init` before that
initialization so default hook wiring has `.git/hooks`. If initialization
fails after the copy, the installer exits nonzero (status 9) and leaves that
partial state for inspection. See
[Install ASC from a local checkout](docs/how-to/asc/install-asc-from-local-checkout.md).

1. Record the source revision and inspect the target for local divergences
   and untracked or ignored files in replaceable trees. Keep a recoverable
   copy of anything the instance needs. Review the target's `fix-perms`
   action and its hooks before installing. If an install fails, inspect the
   resulting state before trying again.
2. Review the diff after installation. Existing `Makefile`, `.gitignore`,
   and `.asc_extensions_ignore` stay active. Integrate relevant changes
   from any `*.asc-upstream-copy` files without discarding local settings.
3. Regenerate local state and verify the intended action, hook, and
   configuration. Run focused checks in the target instance and record the
   adopted revision and results. Follow the instance's procedures for
   application migrations, deployments, and remote synchronization.

For reusable fixes, reproduce the gap in the instance and find the contract
and owner in the mother sources. Keep client-specific evidence and adaptations
in the client checkout. Apply the
[mother guard](.agents/skills/asc-mother-guard/SKILL.md) before transferring any
client-derived material. Verify the shared change with neutral fixtures and
test the adoption in an instance.

## Current limits

- The [Bash DSL](docs/specs/asc/dsl.md) implements pivot calls and
  newline-separated programs. Its Make carrier reads the expression or
  `*.dsl.txt` path from `E`. Broader combinators, sandbox integration, and
  treating `asc://` strings as executable input remain proposals.
- The tree writer produces comparison inventories. Applying incremental
  upgrades through tree diffs and the generic `*-sync` stubs is unfinished.
  Inspect the specific host, remote, application, or data action before
  relying on it.
- Role selection and review conventions can be implemented by an instance's
  own workflow. Many agent plan, permission, and sandbox actions in the
  shared extension are stubs. Use the actual permission and isolation
  controls of the runner or host. The presence of a Make name or a workflow
  record is insufficient evidence that a control was applied.
- Builder templates and stack lifecycle actions cover existing conventions.
  Coverage varies by template, backend, and instance. Inspect the selected
  implementation before using it for an unfamiliar target.
