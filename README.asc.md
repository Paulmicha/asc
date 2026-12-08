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
- [Documentation](#documentation)
- [File structure](#file-structure)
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
  actually runs. For files under `asc/`, replace the leading `asc/` with
  `scripts/asc/override/` for both hook and autoloaded files. A lookup-only
  result can show the original candidate before substitution.

Keep backend commands, formats, and dependencies with the concrete extension.
For example, `cron` owns the abstract operations and `crontab` supplies one
backend. A generic change must preserve selection of another backend and the
call's intended behavior when no backend matches. Let the project or host's
package manager provision third-party tools. Consult the builder templates,
shared coding guidance, and applicable anti-patterns through
[AGENTS.asc.md](AGENTS.asc.md).

## Subject-oriented convention ("*the ASC way*")

[Atomic Design](https://atomicdesign.bradfrost.com/chapter-2/) vocabulary must be reserved for front-end work, otherwise the overlap would turn the prose in some projects too hard to follow (the *Go* game and internet *domain names squatting* analogies come with a disambiguation price), so we need our own designations of a similar pattern for thinking about and talking about "standard parts" of projects using ASC.

ASC core already ships special low-level (high-genericity) function names like hook(), global(), str(), tpl(), gen(), doc(), error(), throw(), notice(), commit(), push(), fork(), etc.

`error()` dispatches instance pre/main/post error hooks and returns the effective
`$p_code`; `throw()` calls it and exits with that status. Inputs are positionals
(`$p_args`, `$p_code`, `$p_lv`, `$p_handler`, `$p_variants`). The default
`printf` handler writes `$p_args` to stderr. Handle `error()`'s nonzero status
explicitly when the caller needs to clean up or propagate it. Custom instance
throw hooks must be migrated to error hook names to be selected by this
dispatcher.

By comparison with *Atomic Design*, this is roughly how ASC organizes and thinks about projects :

1. scripts / any "active" file ~ atoms
1. functions ~ molecules
1. "wrappers" ~ organisms
1. instance ~ templates
1. host ~ pages

It always matters to follow ASC subject-oriented convention for refactoring work because it allows for a better separation of responsabilities across implementations, in a very broad sense.

## Physical North pole

The "North pole" of any kind of designation (choice of word) must remain a traçable reference of the entity being addressed in simple english (DSL, filesystem path, symlink, ramfs, network drives, mount points, hardware - laptop, pendrive, etc).

As an example, for linux home dir project instances (see the [`DNA` global](asc/core/global.vars.sh) preset value : `home`), ASC encourages a git branching convention suffixed by a machine model identifying string, for example on my laptop :

`debian-13-X580GD`

with a "parent" git branch continuously updated named :

`debian-13`

in order to allow shared synchronization with another laptop in branch :

`debian-13-N750JV`

In this logic, we could even have an even more generic abstraction level with branches like :

- `debian`
- `X580GD`
- `N750JV`

Or even more specific, if the need arises - i.e. in the same family of examples :

- `debian-13-X580GD-paul`
- `debian-13-N750JV-paul`
- `debian-13.8`
- `debian-13.8-X580GD-paul`
- `debian-13.8-N750JV-paul`

## Things to avoid

### Over-concentration in too abstract choices of words

Example of things to avoid :

- `test-a11y`
- `test-lighthouse`
- `test-html`
- `test-https`
- `test-ssh`
- `test-remote`
- `test-scale`
- `test-software`
- `test-hardware`
- `test-perf`

Prefer instead :

- `a11y-test`
- `lighthouse-test`
- `html-test`
- `https-test`
- `ssh-test`
- `remote-test`
- `scale-test`
- `software-test`
- `hardware-test`
- `perf-test`

Substitute `test` with things like `how-to`, `tutorial`, `review`, `sync`, `gap`, `goal`, `issue`, `recap`, `report`, `scan`, `anti-pattern`, etc. You get the idea.

### Editing core ASC ("mother") upstream-synced files directly

Whenever possible, prefer the override mechanism to cleanly separate upstream changes to be backported from local project instance. Ex :

| ASC upstream synced path | Overridden path |
|--------------------------|-----------------|
| `asc/git/init.hook.sh` | `scripts/asc/override/git/init.hook.sh` |
| `docs/anti-patterns/python/dependencies.md` | `scripts/asc/override/docs/anti-patterns/python/dependencies.md` |

Etc.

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

## Documentation

Answers agents usually need when working in any ASC instance. The shared
contract is the [documentation specification](docs/specs/asc/documentation.md).

**Which document is authoritative here?**
The instance `README.md` owns this project's purpose and local decisions. This
`README.asc.md` is the portable ASC recap for the installed version. The mother
`README.md` remains the concept source for ASC itself. When behavior differs,
inspect the active configuration and the scripts in this checkout.

**Where do I start as an agent?**
Read the instance `AGENTS.md`, then the shared [AGENTS.asc.md](AGENTS.asc.md).
Follow the skills those files name for the task: actions priority, ASC code,
ASC docs, and mother guard when contributing upstream. Direct user instructions
override skills.

**Where should this writing go?**

| If the work is… | Put it in… |
| --- | --- |
| Project introduction and local decisions | Instance `README.md` |
| Agent entry instructions | `AGENTS.md` (shared ASC pointer: `AGENTS.asc.md`) |
| Exploration or rough proposal | `docs/ideas/YYYY/MM/DD-subject.md` |
| Task plan, progress, and verification | `docs/plans/YYYY/MM/DD-subject.md` |
| Significant decision and consequences | `docs/decisions/YYYY/MM/DD-subject.md` |
| Living contract or technical reference | `docs/specs/` (`docs/specs/asc/` for shared ASC) |
| Task-oriented how-to | `docs/guides/` or `how-to-subject.md` (existing `docs/how-to/` may stay) |
| Shared "do not do this" record | `docs/anti-patterns/` |
| Durable conclusion worth keeping | The matching Markdown home above |
| Raw transcript, run output, generated evidence | Instance `data/` (respect ignore rules) |

A small change can stay in one plan. Create a separate spec or decision when the
knowledge needs a longer home. Keep shared contracts usable with the files
installed into an instance. Put project-specific detail in the owning project.

**How do tutorial / how-to / reference / explanation fit?**
Use [Diátaxis](https://diataxis.fr/compass/#compass) to choose the reader's
intent. Use the documentation specification to choose the path. Strict Diátaxis
directory names under `docs/` are optional; ASC document homes are not a second
taxonomy to invent beside them.

**What does a status label mean?**
Plans: `draft`, `ready`, `in-progress`, `completed`, `abandoned`, `superseded`.
Specs: `draft`, `current`, `superseded`, `retired`. Decisions: `proposed`,
`accepted`, `superseded`, `rejected`. `ready` means prepared for review or
execution; it does not grant authorization. Read status and evidence before
treating a proposal as current behavior. Agent workflow maturity lives in the
[agent work](docs/specs/asc/agent-work.md) and
[agent plans](docs/specs/asc/agent-plans.md) specs.

**May I edit an upstream-synced file in this instance?**
Prefer an instance-owned counterpart or override over patching a path the next
upgrade replaces. Reusable ASC fixes belong in the mother when authorized. See
[upstream_synced_edits](docs/anti-patterns/general/upstream_synced_edits.md).

**Where do generated sidecars and dumps land?**
New shared paths prefer plural collections under `docs/` and singular subject
pivots under `data/`, with deeper segments named for their role. Follow the
action's subject, object, and scope; add a host, instance, or system-under-test
qualifier when the contract needs one. Compose generate mode writes root
`compose.yml` from the selected `stack/compose` YAML. Remote definitions land
in `data/instance/remote/$remote_id.sh`. Database dumps use `ASC_DB_DUMPS_DIR`
(and `ASC_DB_DUMPS_DIR_C` in-container); older YAML `base_path` keys remain
fallbacks when `dir` keys are empty. Check producers, consumers, mounts, and
ignore rules before moving data.

## File structure

North-pole map for traveling across ASC instances. Paths are relative to
`$PROJECT_DOCROOT` (the checkout that contains `asc/bootstrap.sh`). Two spaces
indent each level; `/` marks a directory. At each level, directories come
before files, and dot-prefixed names come first within each group. Dollar
placeholders mark layouts that vary by instance. This sketch is orientation,
not a claim that every path exists in every checkout. `make tree-write` writes
a filtered inventory in `data/asc/active.tree.txt`: existing Git-visible paths
after the selected extension ignore filter, plus existing standard Git hooks
under `.git/hooks/`. It is not a full filesystem listing and not a view of
action discovery. Discovery reads the filesystem and applies subject, action,
and object selection rules, so a Git-ignored action can still be discovered
while absent here, and a path dropped only by `.asc_subjects_ignore` can still
appear in the snapshot. The inventory also omits many generated data and
configuration paths shown in this map. Inspect the filesystem when you need
the files that are actually present.

```txt
.agents/                                  ← default, generic ASC rules for agents
  skills/
    $skill_name/
      SKILL.md
.git/                                     ← project git repository
  hooks/                                  ← local instance git ↔ ASC hooks wiring
    $git_hook
$app_dir/                                 ← [optional, nested git repos] application trees (per ASC_APPS / env.yml)
asc/                                      ← [$subject/$action ext.point] ASC core (update = replace folder)
  $subject/                               ← active subject and its actions, hooks and includes
    $object/
      $action.sh
    $action.$variant.hook.sh
    $action.hook.sh
    $action.sh
    $subject.inc.sh
    $subject.opt-inc.sh
    global.vars.sh
  core/                                   ← low-level, "kernel" functions & utilities
    autoload.manual-inc.sh
    cache_clear.sh
    dsl.manual-inc.sh
    global.vars.sh
    hook.manual-inc.sh
    install.sh
    sync.sh
    test.sh                               ← make core-test
    tests/                                ← core batch suites (*.test.sh)
      $suite.test.sh
    uninstall.sh
    upgrade.sh
  doc/                                    ← markdown-related functions & markdown to pdf generation
  extensions/                             ← bundled extensions (opt-in via ignore file)
    $extension/                           ← [$subject/$action ext.point] core asc extension
      $subject/
      .asc_subjects_ignore                ← [$subject/$action ext.point] blacklisted subfolder(s)
      global.vars.sh
    agent/
    compose/
    cron/
    db/
    file_registry/
    remote/
    remote_asc/
    remote_db/
  git/                                    ← git hooks integration + utilities
    $git_operation.hook.sh
    pre-commit.git-hook.sh
    pre_commit.hook.sh
    write_hooks.sh                        ← make git-write-hooks; native → *.git-hook.sh
  host/                                   ← host provision, registry, vitals
  instance/                               ← core unprefixed entry points (generic init, setup, etc)
    tree/
      write.sh
    $git_operation.sh
    error.printf.hook.sh
    init.sh
    list_extensions.sh
    notice.echo.hook.sh
    notice.sh
    rebuild.sh
    reinit.sh
    rere.sh
    setup.sh
    throw.sh
    uninit.sh
  log/                                    ← [wip] TODO refactor in progress
  make/                                   ← default.mk + call_wrap
    call_wrap.make.sh
    default.mk
    dsl.make.sh
    generate.sh
  test/                                   ← shared harness (hooks, includes, helpers)
    core.hook.sh                          ← runs f_test_batch_exec 'asc/core/tests'
    result.archive.hook.sh
    test.opt-inc.sh
    test_results.opt-inc.sh
  thread/                                 ← [wip] TODO refactor in progress
  vendor/                                 ← shunit2, bash-yaml, katex, mermaid js + licenses
  .asc_subjects_ignore                    ← [$subject/$action ext.point] blacklisted subfolder(s)
  bootstrap.sh                            ← sourced in all entry points: loads bash functions and globals
  dsl.sh                                  ← DSL entry point
  escape.sh                               ← custom script that escapes args for use in make shortcuts
data/                                     ← runtime / generated (mostly gitignored)
  $scope/                                 ← time-recurrent or long-process files by action scope
    $year/
      $month/
        $day/
          $time.$topic.md
  asc/                                    ← [git-ignored] generated files for this instance
    cache/                                ← core ASC cache files (hooks & autoload-related)
      core/
        stamp
      hook/
        $hook_key.sh
      not-gitignored.tree.txt
      pivots.sh
      test-cases.sh
    registry/                             ← [optional] contains keyed "file-based store" values
    active.sh                             ← generated active discovery state
    active.tree.txt                       ← generated active tree snapshot
    globals.sh                            ← current local instance generated (readonly) ENV vars
    pivots.mk                             ← current local instance generated make entry points
  build/                                  ← builder hydration / pattern sidecars
    pattern/
      README.md
    tpl/
      README.md
  cron/                                   ← cron-related runtime data
  db/                                     ← database-related runtime data
    dumps/                                ← database dumps by source and database (git-ignored except local README.md)
      $dump_source/
        $db_id/
          $dump_file
  doc/                                    ← document generation data
    fixtures/
    fonts/
      SHARED.manifest
  host/                                   ← host-related runtime data
    local/
  instance/                               ← local and generated remote instance data
    local/
    remote/                               ← generated definitions (git-ignored except README.md)
      $remote_id.sh
    remote_ids.sh                         ← [git-ignored] generated remote instance IDs
    remote_refresh_failed                 ← [git-ignored] remote refresh failure marker
  lock/                                   ← lock docroot-swap sidecar
    README.md
  log/                                    ← wrapper log output (git-ignored except README.md; see also log-rotate)
    $pivot.sidecar.txt
    $pivot.txt
  private/                                ← [optional, git-ignored] default place for private files
  test/                                   ← test results, frozen evidence and reports
    $archive/                             ← result (git-ignored) or frozen (trackable) batch archives, grouped by system under test and scope
      $sut/
        $scope/
          $batch/
            attempts/
              $run_id/
                $suite/
                  $case/
                    assertion-$assertion_number.yml
                    case.yml
            state/
              $suite
            batch.yml
            lock
            output.txt
            summary.yml
    report/                               ← reserved for reports (git-ignored except local README.md)
    result/                               ← also contains browser summaries by kind and instance (git-ignored except local README.md)
      $kind/
        $instance_id.txt
  thread/                                 ← wrapper thread state (git-ignored except README.md)
    $pivot.lock
    $pivot.yml
  tmp/                                    ← [optional] default place for temporary files (git-ignored except README.md)
docs/                                     ← Used by .agents/skills and humans
  anti-patterns/                          ← Synced from ASC upstream repo
    $domain/
      $topic.md
  asc/                                    ← ASC reference material
    dsl.md
  how-to/                                 ← task-oriented guidance
    asc/
      $topic.md
  ideas/                                  ← dated exploration and proposals
    $year/
      $month/
        $day-$topic.md
  plans/                                  ← dated work plans and records
    $year/
      $month/
        $day-$topic.md
  specs/                                  ← living specifications and technical reference
    asc/                                  ← shared ASC specifications
      agent-work.md
      documentation.md
      dsl.md
      test-archive.md
    $topic.md
scripts/                                  ← project scripts and overrides
  asc/                                    ← ASC contribution and project extension roots
    contrib/                              ← contributed extensions by vendor
      $vendor/                            ← yields : $vendor.$ext exclusions patterns in .asc_extensions_ignore
        $extension/                       ← [$subject/$action ext.point] contrib asc extension
          $subject/
      asc/                                ← ASC ships its own "contrib" extensions
    extend/                               ← [$subject/$action ext.point] project-specific implementations
      $subject/
      instance/                           ← [optional] active dir allowing unprefixed entry points
    local/                                ← manual debug scripts (git-ignored except README.md)
    override/                             ← counterparts of selected files under asc/
      $source_path
.$variant.asc_extensions_ignore           ← [optional] conditional disabled extensions
.asc_extensions_ignore                    ← lists disabled core and contrib extensions
.asc_extensions_ignore.asc-upstream-copy  ← [git-ignored] upstream copy for review
.editorconfig                             ← coding styles standardization
.env                                      ← [git-ignored] generated current local instance ENV vars
.env-local.$variant.yml                   ← [optional, git-ignored] conditional (hook-based) secret ENV vars (hardcoded)
.env-local.yml                            ← [optional, git-ignored] secret ENV vars (hardcoded)
.gitignore                                ← files excluded from Git tracking
.gitignore.asc-upstream-copy              ← [git-ignored] upstream copy for review
AGENTS.asc.md                             ← shared ASC guidance for agents
AGENTS.md                                 ← local instance instructions for agents
compose.override.yml                      ← [git-ignored, optional] project Compose overrides
compose.yml                               ← [git-ignored, optional] project Compose configuration
env.$variant.yml                          ← [optional] conditional (hook-based) global env vars declaration
env.yml                                   ← this project instance global env vars declaration
gates.$variant.yml                        ← [optional, agent-related] conditional (hook-based) human changelog approvals
gates.yml                                 ← [optional, agent-related] this project instance human changelog approvals
Makefile                                  ← project Make entry point
Makefile.asc-upstream-copy                ← [git-ignored] upstream copy for review
NEXT_STEPS.$variant.md                    ← [optional] conditional instance next steps
NEXT_STEPS.agent.$variant.md              ← [optional, agent-related] conditional agent next steps
NEXT_STEPS.agent.md                       ← [optional, agent-related] agent next steps
NEXT_STEPS.md                             ← [optional] instance next steps
README.asc.md                             ← shared ASC recap for project instances
README.md                                 ← project introduction and ASC concepts
remote_instances.$variant.yml             ← [optional] conditional remote instance declarations
remote_instances.yml                      ← [optional] remote instance declarations
SPECIMEN.env.yml                          ← copy to env.yml (and/or more specific variants)
SPECIMEN.gates.yml                        ← [optional] copy to gates.yml (or more specific variants)
```

**Variable legend**

| Variable | Meaning |
|---|---|
| `$PROJECT_DOCROOT` | Project instance root, the base for the tree and ASC actions. |
| `$subject`, `$object`, `$action` | Active subject directory, optional action subgroup, and script basename. |
| `$scope`, `$pivot` | Slash-delimited archive/action scope and its Make entry-point name. Entry `asc/core/test.sh` → pivot `core-test` and archive `$scope` `core/test` (`ASC_TEST_SCOPE`). Older `test/core` archive trees remain read-only compatibility paths. |
| `$vendor`, `$extension` | Contribution namespace and extension directory name. |
| `$variant` | A selected variant or dot-separated sequence of variant values. Valid values and ordering depend on the lookup. |
| `$source_path`, `$hook_key` | Resolver-specific path below an override root, such as `git/init.hook.sh` for a core hook, and the generated cache key for a hook lookup. |
| `$git_hook`, `$git_operation` | Native Git event such as `pre-commit` and ASC workflow operation such as `commit`. |
| `$skill_name`, `$domain`, `$topic` | Skill directory, anti-pattern category, and document or record basename. |
| `$year`, `$month`, `$day`, `$time` | Date and time components in `YYYY/MM/DD` and `HH.MM.SS.MS` formats. |
| `$app_dir`, `$ASC_APPS` | Application checkout path, such as `site`, and the global listing the app identifiers. |
| `$DNA`, `$E` | Instance role label and expression or program-file input to `make dsl`. |
| `$remote_id`, `$dump_source`, `$db_id`, `$dump_file` | Remote instance identifier, dump origin (`local` or a remote identifier), database identifier, and dump filename. |
| `$archive`, `$sut`, `$batch` | `result` or `frozen`, the system under test relative to the archive owner, and the batch directory basename combined with a path hash. |
| `$run_id`, `$suite`, `$case`, `$assertion_number` | Suite attempt identifier, suite stem, test function name, and six-digit assertion sequence. |
| `$kind`, `$instance_id` | Browser summary kind and the instance identifier used for its filename. |
| `$HOME`, `$FILE_REGISTRY_HOST_LEVEL_PATH` | Host home directory and the configurable host registry root. |

Generated state (do not hand-edit): `.env`, `data/asc/globals.sh`,
`data/asc/pivots.mk`, and `data/asc/cache/*`. Change sources, then `make reinit`
or the relevant writer.

## Tests and retained evidence

`make core-test` exercises the shared harness and tests registered by enabled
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
| Shared how-to | The installer refreshes `docs/how-to/asc/migrate-a-shared-contract.md`; other how-to files remain instance-owned. |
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
