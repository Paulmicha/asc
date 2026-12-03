# Agnostic Shell Controller (ASC)

ASC gives a project a stable shell interface for development and operations. An
**action** such as `service-run` names an operation. The instance chooses how to
carry it out through its enabled extensions, configuration, and hooks. People
and agents can use the same entry point across projects even when the underlying
command or backend changes.

Keep ASC thin. Use plain scripts, delegate work to the tools that perform it,
and add abstractions where they give callers a stable contract. Use English for
canonical labels and simple, scoped names for actions. ASC can support a
single repository or a development stack that manages separate application
repositories.

## Contents

- [Which README to use](#which-readme-to-use)
- [Actions, extensions, and hooks](#actions-extensions-and-hooks)
- [Initialize and inspect an instance](#initialize-and-inspect-an-instance)
- [Documentation and data sidecars](#documentation-and-data-sidecars)
- [Tests and retained evidence](#tests-and-retained-evidence)
- [Install or upgrade ASC](#install-or-upgrade-asc)
- [Bring a reusable change back to the mother repository](#bring-a-reusable-change-back-to-the-mother-repository)

## Which README to use

The public ASC upstream repository, called the **mother repository**, maintains
ASC's shared concepts, defaults, and reusable implementations. Its human-authored
`README.md` is authoritative for ASC's purpose and intended behavior.
`README.asc.md` is the portable edition prepared in the mother repository and
copied as-is into each instance's "dev stack" checkout. Use the installed
`README.asc.md` as the local reference for the shared model. It reflects the
version installed there. When behavior differs, inspect the active configuration
and the implementation in that checkout before acting.

An instance's own `README.md` describes its project, environment, workflows, and
local decisions. Use its `AGENTS.md` as the entry point for local agent
instructions, with a pointer to the shared [AGENTS.asc.md](AGENTS.asc.md).
Shared specifications and skills describe more detailed contracts. For changes
to the mother repository's main `README.md`, propose wording alongside the
human-authored text unless a direct rewrite is authorized. Instances set their
own editing rules for their main READMEs.

## Actions, extensions, and hooks

An action lives in a subject directory or in that subject's optional object
subdirectory. `service/run.sh` gives `service-run` and
`host/dependency/install.sh` gives `host-dependency-install`. The subject is the
namespace, and the object groups related actions within it. A discoverable
action uses a non-hidden name with a single `.sh` suffix. Put globals and hook
implementations at subject level. Object directories group actions.

ASC discovers actions and implementations in these locations, from shared to
project-specific.

| Location | Owner and role |
| --- | --- |
| `asc/$subject/` | Shared core and operations common to ASC instances. |
| `asc/extensions/$extension/$subject/` | Opt-in core extensions, including shared interfaces and broadly reusable implementations. |
| `scripts/asc/contrib/asc/$extension/$subject/` | ASC-maintained optional implementations, commonly specific to a tool or backend. |
| `scripts/asc/contrib/$vendor/$extension/$subject/` | Reusable extensions owned by another vendor or maintainer. |
| `scripts/asc/extend/$subject/` | Instance-owned actions, globals, and hook implementations. |

The root `.asc_extensions_ignore` or its selected variant lists disabled
extensions. Use an extension name for core extensions and `$vendor/$extension`
for contrib. `.asc_subjects_ignore` filters subjects within an extension point.
Check the instance's active configuration before relying on an extension.

A **hook call** defines an extension point. A **hook implementation** supplies
behavior for that call, often in a `*.hook.sh` file. The call can qualify lookup
with variable names such as `STACK_VERSION`, `PROVISION_USING`, `HOST_TYPE`,
or `INSTANCE_TYPE`. Their values select candidate filename variants. Calls may
use readonly globals or values set for that invocation. They can also select
other file types, such as YAML configuration, when the caller requests them.

- `hook` sources matching implementations in lookup order. Use it when several
  implementations are meant to participate.
- `hook_ms` selects one implementation. It ranks the discovery location first,
  then path and filename specificity within that location. With equal rank and
  specificity, the later candidate wins. Project-root candidates participate
  when the call explicitly enables root lookup.
- A file override substitutes a selected implementation. Use project hook
  implementations for normal customization. Where an existing file must be
  replaced, check the resolver in the installed version and verify which file
  actually runs. For files under `asc/`, the current `hook` resolver uses
  `scripts/asc/override/`. The autoload resolver used by `hook_ms` hook bodies
  and bootstrap includes uses `scripts/overrides/`. A lookup-only result can
  show the original candidate before substitution.

Keep backend commands, formats, and dependencies with the concrete extension.
For example, `cron` owns the abstract operations and `crontab` supplies one
backend. A generic change must preserve selection of another backend and the
call's intended behavior when no backend matches. Let the project or host's
package manager provision third-party tools. Consult the builder templates,
shared coding guidance, and applicable anti-patterns through
[AGENTS.asc.md](AGENTS.asc.md).

## Initialize and inspect an instance

Work from the "dev stack" root containing `asc/bootstrap.sh`, referred to
as `$PROJECT_DOCROOT`. ASC uses Bash 4 or newer. Git supports installation and
repository inventories, and GNU Make provides convenient entry points. Some
operations also require the selected backend's tools. The instance README
explains its prerequisites, local configuration, and application setup.

1. Configure the instance using its `env*.yml` files and local `.env-local*.yml`
   layers, as documented by the project. Globals declared in active
   `global.vars.sh` files are aggregated at initialization. ASC globals are
   readonly when loaded in a normal bootstrapped shell. Values exported by an
   action or loader for the current operation can be mutable.
2. Use `make init` for initial configuration. Use `make reinit` after changes
   affecting discovery or global values, including an ASC upgrade. Reinit
   regenerates local ASC state and carries forward selected instance settings.
   Check the effective values after regeneration. Application setup, service
   lifecycle, and remote deployment have their own entry points.
3. Prefer an existing instance action for the operation. Use
   `make list-entry-points`, `make list-extensions`, and `make hook-debug` as
   applicable. Inspect the selected script, its hooks, and the actual target.
   Use the Make shortcut where it preserves the invocation's arguments. Use
   the direct script when the action calls for it or exact argument handling
   requires it.

Bootstrap loads the shared shell environment and eager `*.inc.sh` includes. It
also loads applicable `*.opt-inc.sh` files for a caller or hook implementation.
A `*.manual-inc.sh` file needs an explicit source. Use optional includes for
code needed only by particular callers.

`.env`, `data/asc/globals.sh`, `data/asc/pivots.mk`, and `data/asc/cache/` are
regenerable state. Change source configuration or implementations and then
regenerate. Inspect `data/asc/active.sh`, `data/asc/cache/pivots.sh`, and
`data/asc/pivots.mk` when available. Cross-check them with the source tree and
extension settings when discovery may be stale. `make tree-write` writes two
indented path inventories. The default mother `.gitignore` ignores them;
check the instance's active ignore rules, which may leave them
commit-able. `data/asc/cache/not-gitignored.tree.txt`
lists existing tracked and untracked files visible to Git under its standard
exclusions. `data/asc/active.tree.txt` starts from that inventory, applies the
selected extension ignore file, drops `.asc_subjects_ignore` files and root
`.vscode/`, and includes existing standard Git hooks under `.git/hooks/`. At
each level, directories come before files, and dot-prefixed names come first
within each group. Names are sorted case-insensitively, with byte order
breaking ties. Applying incremental upgrades from inventory diffs remains a
proposal. The Bash [DSL](docs/specs/asc/dsl.md) has a working subset and a
draft broader contract. It is currently a work in progress.

## Documentation and data sidecars

Keep durable requirements in living specifications, exploratory work in
`docs/ideas/`, decisions in `docs/decisions/`, and dated work and verification in
`docs/plans/`. A substantial change may iterate through those records and
reviews. A small change can use a shorter path. Read status and evidence before
relying on a proposal or plan. Keep shared contracts usable with the files
installed into an instance. Put project-specific instructions, plans, and
operational details in the owning project. See the
[documentation specification](docs/specs/asc/documentation.md).

Agents use the same actions, scopes, and instance instructions as people. Put
durable decisions and verification in the relevant Markdown record. Keep raw
client transcripts and run output in the owning instance's permitted storage.
Consult the shared [agent work](docs/specs/asc/agent-work.md) and
[agent plans](docs/specs/asc/agent-plans.md) specifications when working on
those interfaces. Their proposals and gate statuses describe the maturity of
the workflows. A plan marked `ready` still needs the applicable authorization.

Use plural document collections under `docs/` and singular subject namespaces
for new top-level `data/` pivots. Deeper segments describe their role, as in
`data/test/result/` and `data/doc/fonts/`. Follow the action's subject and any
relevant object or scope when laying out sidecars. Add a host, instance, or
system-under-test qualifier where the action's contract needs one.

One action can read tracked source configuration and write ignored data. With
the Compose extension in generate mode, `compose-write` uses the `stack/compose`
lookup. The default `DC_YML_VARIANTS` qualifies it by stack version, host type,
and instance type. The selected source YAML supplies the generated root
`compose.yml`. With the remote extension, `remote-definitions-update` selects
`remote_instances*.yml` using host and instance types, and writes generated
`data/instance/remote/$remote_id.sh` definitions. Loaders use them to set
`REMOTE_INSTANCE_*` values. Refresh validates ownership before replacing
existing definitions. Resolve the configured target before using a remote
action. A host can run several instances and the same project can have local
and remote instances.

Check the active producers, consumers, ignore rules, and files on disk before
moving data. Some installed versions still use older paths. For database dumps,
`ASC_DB_DUMPS_DIR` and, where applicable, `ASC_DB_DUMPS_DIR_C` are the operative
host and container paths. Current YAML loading accepts older `base_path` and
`base_path_c` keys as fallbacks when their corresponding `dir` or `dir_c` keys
are unset or empty. The alias supplies configuration values. Moving dumps
requires reconciling the files, mounts, readers, writers, and runbooks. Check
that all of them resolve the intended path and database before relying on a
backup or restore.

## Tests and retained evidence

`make test-core` exercises the shared harness and tests registered by enabled
extensions. An instance's tests cover its own actions and application behavior.
A successful core or fixture test only establishes what it exercised. Record
acceptance against the actual instance, revision, and target, especially for
browser, service, and remote behavior.

The current batch-archive contract uses `data/test/result/$sut/$scope/$batch/`
for live results and `data/test/frozen/$sut/$scope/$batch/` for retained results.
The system under test (`$sut`) is `local` or a configured remote ID **relative
to the archive owner**. An explicit remote target must resolve to that remote
ID. A missing remote identity or explicitly empty SUT is an error. `$scope`
comes from the entry-point action, including for individual cases. Browser
summaries still use `data/test/result/$kind/$instance_id.txt`.

Track only evidence chosen for retention and reviewed for its owning repository.
Check the active `.gitignore` after upgrades so live results stay ignored and
eligible frozen files are trackable. The archive computes outcomes from
assertion and lifecycle records. An incomplete run cannot establish a pass or
revive a stale frozen pass for that suite. After a partial rerun or a Git
conflict in frozen evidence, regenerate summaries from the evidence and state.
Use the [test archive specification](docs/specs/asc/test-archive.md) for the
exact layout, compatibility rules, and trust model.

## Install or upgrade ASC

ASC is distributed as a selected tree of files into each "dev stack"
checkout. Each instance reviews and records its own adoption. Use one of these
entry points.

| Entry point | Source and destination |
| --- | --- |
| `make core-install <instance-path>` or [the install script](asc/core/install.sh) | Run from the reviewed ASC source checkout. The source is its working tree, including local changes. The destination is the named, existing directory. Use a mother checkout and a disposable target to test unpublished shared changes. |
| `make core-upgrade` or [the upgrade script](asc/core/upgrade.sh) | Run from the instance being upgraded. The current launcher shallow-clones the public mother repository and runs the selected tree's installer on that instance. `ASC_BRANCH` selects a branch or tag and defaults to `main`. The launcher can also reuse a prepared tree under `data/tmp/upstream-asc/`. Verify its revision and local changes before reusing it. |

Inspect both the launcher already installed in the target and the installer in
the source you are adopting. Older launchers and source trees can differ. The
current ownership model is below. A directory replacement can erase even
untracked files within that directory. With the current launcher, pass `n` to
reuse an existing temporary tree and `k` as the second argument to keep the
tree after a successful install.

| Ownership | Treatment |
| --- | --- |
| Shared ASC package | The installer replaces whole trees including `asc/`, `scripts/asc/contrib/asc/`, `docs/specs/asc/`, shared anti-pattern groups (`asc`, `general`, and `python`), and named shared skill directories. Shared agent instructions are refreshed in `AGENTS.asc.md`. The portable README is intended to be refreshed from the source's `README.asc.md`. Older installers used the source's `README.md`. |
| Active instance configuration | An existing `Makefile`, `.gitignore`, and `.asc_extensions_ignore` stays active. The installer writes the corresponding `*.asc-upstream-copy` reference files for manual integration. A fresh target receives the defaults for missing files. |
| Project files | Root `README.md`, existing `AGENTS.md`, instance-specific skills and docs, `scripts/asc/extend/`, and other vendors' contrib trees belong to the instance. The installer seeds `AGENTS.md` only when missing. Local customization belongs outside the shared directories that are replaced. |
| Data and shared assets | The installer supplies selected missing sidecar READMEs and fixtures, and missing fonts from a shared manifest. Existing files at those paths stay instance-owned and may need a documentation or asset update. Generated state, credentials, dumps, reports, and frozen evidence belong to the instance. |

Before installing, record the source revision and inspect the target for local
divergences in replaceable directories, including untracked or ignored files.
Keep a recoverable copy of anything the target needs. Reconcile reusable fixes
with the mother and move local adaptations to their instance-owned extension
points. Review the target's permissions hooks because installation invokes
`make fix-perms`. A failed install may have already copied or replaced files.
Inspect the resulting state before retrying.

After installing, review the diff and merge relevant defaults into the **active**
configuration. Preserve local requirements when integrating the reference copies.
Run `make reinit` from the target, confirm action and hook resolution and the
resolved configuration, then run the focused checks that cover changed
workflows. Confirm retained data and any app-repository boundaries. Record the
source revision and what was verified in the instance before treating it as
adopted. An ASC upgrade updates the development stack's shared files.
Application migrations and deployment follow the instance's own procedures.

## Bring a reusable change back to the mother repository

Changes flow in both directions. An instance provides evidence of a gap. The
mother repository owns the reusable fix. Instances adopt a reviewed mother
revision and verify the fix with their own configuration. That round trip makes
the improvement survive the next upgrade.

1. **Identify the contract.** Reproduce the gap in the source instance and
   inspect the corresponding mother code and specs. Decide whether it belongs
   to a generic action, a concrete reusable backend, or the instance. Keep the
   instance's regression checks and application adaptations in that instance.
2. **Prepare a public change.** Confirm which repository owns the destination.
   Read the source instance's privacy instructions and use its existing privacy
   search procedure. Rebuild the minimum reusable change against the mother
   sources with neutral fixtures, a focused regression check, and any required
   updates to the shared contract. If the source privacy procedure is
   unavailable, pause the client-derived transfer. See the
   [ASC mother guard](.agents/skills/asc-mother-guard/SKILL.md).
3. **Review the complete change before publication.** Check the proposed text
   and the actual staged and unstaged diffs, including deletions and intended
   new files. Apply the source instance's search as directed by its procedure
   and review the patch, tests, fixtures, and publication text as an outside
   reader. Client names, tickets, domains, paths, emails, credentials, system
   inventories, agreements, private search lists, and identifiable examples
   stay in the owning instance. Combinations of otherwise ordinary details
   can identify a client. For a machine-local path, a neutral key from the
   [file registry extension](asc/extensions/file_registry/) can refer to its
   locally stored value.
4. **Verify the return trip.** Exercise the generic contract in the mother
   checkout with neutral data. Install the selected mother tree into a
   suitable test instance, regenerate state, and run the instance-owned
   regression checks. When the reviewed change is available upstream, instances
   can adopt it through the upgrade path above and record their own acceptance.
