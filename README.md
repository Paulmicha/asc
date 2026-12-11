# Agnostic Shell Controller (ASC) 🔤🔠🔡🔢🔣🆒🆓

## Table of contents

<nav>

- [Introduction](#introduction)
- [Overarching goal](#overarching-goal)
  - [Scope](#scope)
  - [Non-goals ("out of scope"s)](#non-goals-out-of-scopes)
- [Purpose](#purpose)
- [How (concepts in brief)](#how-concepts-in-brief)
- [Example project (demo / case study)](#example-project-demo--case-study)
- [Current status of the ASC project](#current-status-of-the-asc-project)
- [Core philosophy](#core-philosophy)
  - [Subject-oriented and Subject-object-oriented convention ("*the ASC way*")](#subject-oriented-and-subject-object-oriented-convention-the-asc-way)
  - [Agnostic stance (first/last served principle)](#agnostic-stance-firstlast-served-principle)
  - [ASC analogies for atoms, molecules, organisms, templates, pages](#asc-analogies-for-atoms-molecules-organisms-templates-pages)
  - [Physical and/or long-term oriented](#physical-andor-long-term-oriented)
  - [Outside in VS inside out](#outside-in-vs-inside-out)
  - [Things to avoid](#things-to-avoid)
    - [Over-concentration in too abstract choices of words](#over-concentration-in-too-abstract-choices-of-words)
    - [Editing core ASC ("mother") upstream-synced files directly](#editing-core-asc-mother-upstream-synced-files-directly)
  - [Skills, Instructions, Capabilities (`AGENTS.md` & `SKILL.md`)](#skills-instructions-capabilities-agentsmd--skillmd)
- [Documentation](#documentation)
  - [Main `README.md` and `README.asc.md`](#main-readmemd-and-readmeascmd)
  - [Convention-agnostic (vs enforcing)](#convention-agnostic-vs-enforcing)
  - [Design patterns vs. Anti-patterns](#design-patterns-vs-anti-patterns)
    - [Design patterns : DOS / HOWTOS, tutorials](#design-patterns--dos--howtos-tutorials)
    - [Anti-patterns : DONTS / GUARDS, "gates"](#anti-patterns--donts--guards-gates)
  - [Correlations between the `data/` and `docs/` files](#correlations-between-the-data-and-docs-files)
  - [REVIEWS, GOALS : Enforcement, "alignment" (drift control), completion / progress](#reviews-goals--enforcement-alignment-drift-control-completion--progress)
  - [Contracts, Living SPECS](#contracts-living-specs)
  - [PLANS : Changes, Implementation Steps, Execution Plans](#plans--changes-implementation-steps-execution-plans)
  - [IDEAS : Comparing Options vs Custom implementations](#ideas--comparing-options-vs-custom-implementations)
  - [ISSUES : Problems, Improvements](#issues--problems-improvements)
  - [NEXT_STEPS : Priorities](#next_steps--priorities)
- [Workflow](#workflow)
  - [Typical steps](#typical-steps)
    - [Non-trivial tasks](#non-trivial-tasks)
    - [Quick mode (one-shots)](#quick-mode-one-shots)
  - [Git workflow](#git-workflow)
    - [Branch names](#branch-names)
    - [What we do in the shadows (of gitignore, not the tv show)](#what-we-do-in-the-shadows-of-gitignore-not-the-tv-show)
  - [Correlations between `data/`, `docs/` and worflow phase](#correlations-between-data-docs-and-worflow-phase)
  - [Synchronization](#synchronization)
    - [Full ASC "mother" (re)install](#full-asc-mother-reinstall)
    - [Incremental updates (based on tree snapshots)](#incremental-updates-based-on-tree-snapshots)
    - [Gradual synchronization](#gradual-synchronization)
- [Data dirs = "data pivots"](#data-dirs--data-pivots)
  - [ASC data convention](#asc-data-convention)
    - [Test results hierarchy in data sidecars paths](#test-results-hierarchy-in-data-sidecars-paths)
  - [ASC state files](#asc-state-files)
  - [ASC cache : `data/asc/cache`](#asc-cache--dataasccache)
  - [Logs : `data/log`](#logs--datalog)
  - [Temporary files : `data/tmp`](#temporary-files--datatmp)
- [Tests](#tests)
  - [Pre and post test suite execution (shunit2) functions](#pre-and-post-test-suite-execution-shunit2-functions)
  - [Test results](#test-results)
- [Code generation (builder extension)](#code-generation-builder-extension)
  - [Rendering : str()](#rendering--str)
  - [Template instanciation : tpl()](#template-instanciation--tpl)
  - [Design patterns instanciation : gen()](#design-patterns-instanciation--gen)
- [Locks](#locks)
- [ASC concepts](#asc-concepts)
  - [General notes](#general-notes)
  - [Vendor (= third-party) libs](#vendor--third-party-libs)
  - [Genericity (scale)](#genericity-scale)
    - [Core](#core)
    - [Extensions](#extensions)
      - [Enabling and disabling extensions](#enabling-and-disabling-extensions)
    - [Overrides](#overrides)
    - [Project-specific implementations](#project-specific-implementations)
  - [Bootstrap (ASC-bootstrapped context)](#bootstrap-asc-bootstrapped-context)
    - [Initial (= cold) VS initialized (= warm) VS "out of sync" (= stale) contexts](#initial--cold-vs-initialized--warm-vs-out-of-sync--stale-contexts)
    - [Always (= eager) VS conditionally (= lazy) sourced includes](#always--eager-vs-conditionally--lazy-sourced-includes)
      - [Exceptions](#exceptions)
      - [Recap](#recap)
  - [State](#state)
    - [Cold → Warm : the initialization process](#cold--warm--the-initialization-process)
    - [Stale → Warm : drift re-alignment](#stale--warm--drift-re-alignment)
    - [(any state) → Cold](#any-state--cold)
    - [Interdependence](#interdependence)
  - [Extension Point](#extension-point)
  - [Active Dir](#active-dir)
  - [Actions = (make) _Entry points_](#actions--make-entry-points)
  - [Environment variables (*env vars*)](#environment-variables-env-vars)
    - [Declaring globals (= constants)](#declaring-globals--constants)
    - [Interactive terminal prompts during (instance) init](#interactive-terminal-prompts-during-instance-init)
    - [Git-ignored, "private" _globals_](#git-ignored-private-globals)
  - [Hooks (and variants)](#hooks-and-variants)
    - [Most specific hooks (`hook_ms()`) lookup and collisions](#most-specific-hooks-hook_ms-lookup-and-collisions)
  - [Hosts](#hosts)
  - [(Projet) Instance(s)](#projet-instances)
  - [ASC discovery recap](#asc-discovery-recap)
  - [ASC domain-specific language : *DSL* syntax](#asc-domain-specific-language--dsl-syntax)
- [Naming convention](#naming-convention)
  - [File names](#file-names)
  - [Coding style](#coding-style)
- [Usage / Getting started](#usage--getting-started)
  - [Prerequisites](#prerequisites)
  - [Placement](#placement)
  - [Step by step](#step-by-step)
  - [Setup parameters](#setup-parameters)
  - [Project stack "lifecycle" entry points](#project-stack-lifecycle-entry-points)
- [File structure](#file-structure)
- [Contributors](#contributors)
- [License](#license)

</nav>

## Introduction

ASC is not a program; it is the “glue” between programs. It is a generic, customizable, extensible toolbox for a wide range of **local development** tasks, with the ambition to serve humans and agentic systems alike.

It allows to set a common, shared vocabulary for anything interacting with the shell. It provides mechanisms allowing to establish "pivots" that represent actions with varying implementations.

The only job of ASC is to serve as a thin layer that :

- **wraps** calls to other CLIs and/or OS-level operations ;
- **sets** a naming convention that persists despite implementation changes, i.e. the *action* `make transcribe-file -- path/to/file.mp4` will remain identical, even when the program(s) used to do the actual transcribing in a project using ASC do ;
- allows to provide **adaptations** to a variety of contextual *variants* such as host types (local, remote), OS (debian, alpine, windows, ios, etc).

## Overarching goal

Like the Go game, but with (make) entry points, (global) env vars, hooks (variants), wrappers (scripts), metadata (yml), and some generic implementations (opt-in).

***Let's make words matter*** 📚

English is the **pivot NL** for labels (canonical spelling — not a make `$subject-$action` pivot). French and Brazilian Portuguese map onto that same English label, then the token. A later Projet Complexe instance may declare its counterpart.

The main README (this file) is authoritative on the meaning associated with ASC concepts and on their "raison d'être" (if, when and where it is deemed necessary to add clarifications).

### Scope

- Thin layer to organize generic (pivot) shell entry points, enforcing a common implementation blueprint for (self-)building by humans and agents alike
- Simple, minimal, self-explanatory
- Delegate as much as possible, but still provide usual, optional (opt-in), generic needs as (overridable) "exemplar" implementation blueprints
- Define things and (implementation) contracts
- Generate simple ASC code from folder or string templates (i.e. `asc/extensions/builder`) to record, standardize and encourage recommended, "exemplar" design patterns
- Provide a complementary "anti-pattern" registry to serve the opposite function (things to avoid, aiming at constant overall code quality improvement)

### Non-goals ("out of scope"s)

- code refactoring
- self-organizing abominable all-orchestrating platform
- complex NL-related or agent-related stuff should be delegated to dedicated project instances
- in fact, anything complex is off limits

## Purpose

ASC organizes (mostly bash) scripts around conventions so you can swap implementations without rewriting every project’s workflow :

- host-level dependencies / provisioning
- credentials and registries
- building / running / stopping / destroying instances (variants per env type)
- generating local app settings
- linting / watching / compiling
- cron / long-running loops
- automated tests
- remote two-way sync
- etc.

## How (concepts in brief)

ASC borrows some designs present in Git and in the [Drupal™](https://drupal.org) project. Those were originally transposed in a minimal fashion for devops-related tasks in Bash, but ASC is far less broad in scope and relies on **filesystem structure** and **naming conventions**. The crux of it is essentially :

| Concept | Summary |
|---------|---------|
| **Globals** | Instance env vars from `env.yml` / `global.vars.sh`, written to `.env` + `data/asc/globals.sh` |
| **Bootstrap** | `. asc/bootstrap.sh` ; eager `*.inc.sh` vs lazy `*.opt-inc.sh` |
| **Instance init** | Aggregates globals, optional git hooks, generates make shortcuts |
| **Actions** | Folders = subjects, files = actions → `data/asc/pivots.mk` |
| **Hooks** | File-based events (e.g. `*.hook.sh`) with variant combinations |

The rest of this README contains a bit more details, hopefully enough to decide whether it fits whatever reason have led your eyes here :)

## Example project (demo / case study)

Here is what I am currently building with it (when I have some free time) :

["_Projet Complexe_", a "second brain" project incorporating agentic task-oriented and knowledge-oriented implementations](data/ideas/2026/08/Projet%20Complexe%202026%20Revival%20(v2)%20-%20ASC,%20Projet%20Complexe%20and%20Projet%20Complexe%20ASC.pdf)

See :

- the corresponding [Projet Complexe ASC stack repo](https://github.com/Paulmicha/projet-complexe-asc)
- and [the UI (Tauri app) repo](https://github.com/Paulmicha/projet-complexe)

## Current status of the ASC project

*Mostly done rewrite* ☢️ to shrink it to bare essentials, rethink things through.

1. [x] ~~Finish describing ASC "core" concepts explicitly~~
1. [x] ~~Stabilize Naming convention~~
1. [x] ~~Stabilize hooks~~
1. [x] ~~Stabilize DSL~~
1. [x] ~~Stabilize Yml~~
1. [x] ~~Refactor Bootstrap~~
1. [x] ~~Refactor core + core extensions~~
1. [x] ~~Refactor tests~~
1. [ ] Complete the Builder core extension
1. [x] Complete all synchronization entry points (instance, host, data)
1. [ ] Stabilize Stack and Host orchestration (containerization, virtualization, etc)
1. [x] Stabilize docs and skills
1. [ ] Stabilize workflow (thread, git branching model, gates)
1. [ ] Complete DSL interpreter with Sandboxing and Permissions (agent IDs)
1. [ ] Agents, Loop controls (for now : Cursor + Codex + Ollama + Ollaya, next : Claude Code)
1. [ ] Tiiny.ai integration

## Core philosophy

ASC revolves around an ubiquitous, very general **subject[-object]-oriented** convention - be it in prose, docs, skills, code :

### Subject-oriented and Subject-object-oriented convention ("*the ASC way*")

&lt;proposal-2026-12-09&gt;

Start with the subject of the work. Carry that name through prose, guides,
skills, actions, hooks, and data so a reader can follow an operation across
them. Read a pivot as `$subject-$action` or `$subject-$object-$action`, with
the object grouping related actions within the subject. Use the active mapping
for shortcuts such as `tree-write`.

The table's pivot tokens are Make entry-point names. The [DSL draft](docs/specs/asc/dsl.md)
describes the current interpreter syntax. An entry point can be discoverable
while its script is still a stub, as with `host-dependency-status`.

&lt;/proposal-2026-12-09&gt;

Examples :

✅ = Active by default  
🚫 = Excluded by default in `.asc_extensions_ignore`  
💭 = fictitious (specimen)

| Examples | Genericity | Default state | `asc://` DSL = `make` entry point | Action scripts | `data/` sidecars | Related `docs/` | Related hooks & variants |
|-------------|------------|-------------------------|--------------|--------------|------------------|-----------------|------------|
| `$subject` / `$action` | Core<br>Core<br>Core<br>Core<br>Core<br>Core<br>Core<br>Core<br>Extension<br>Extension | ✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>🚫<br>🚫 | `log-rotate`<br>`log-wrap`<br>`host-provision`<br>`host-sync`<br>`host-vitals`<br>`data-flush`<br>`data-rotate`<br>`data-sync`<br>`remote-review`<br>`remote-sync` | `asc/`<br>  `log/rotate.sh`<br>  `log/wrap.sh`<br>  `host/provision.sh`<br>  `host/sync.sh`<br>  `host/vitals.sh`<br>  `data/flush.sh`<br>  `data/rotate.sh`<br>  `data/sync.sh`<br>  `extensions/remote/remote/review.sh`<br>  `extensions/remote/remote/sync.sh` | `data/log/README.md`<br>`data/host/local/README.md`<br>`data/asc/README.md` | `docs/how-to/asc/preview-hook-lookup.md`<br>`docs/how-to/asc/enable-or-disable-extension.md`<br>`docs/specs/asc/documentation.md` | <ul><li><code>hook_ms 'dry-run' -s 'log' -a 'write' -v "$p_write_variants"</code><br><code>asc/log/write.fs.hook.sh</code> implements the <code>WRITER=fs</code> variant.</li></ul> |
| `$subject` / `$object` / `$action` | Core<br>Core<br>Core<br>Core<br>Core<br>Core<br>Core<br>Core<br>Extension<br>Extension | ✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>🚫<br>🚫 | `host-dependency-install`<br>`host-dependency-list`<br>`host-dependency-status`<br>`host-dependency-update`<br>`host-instance-discover`<br>`tree-write`<br>`tree-diff`<br>`stack-sync`<br>`remote-instance-review`<br>`remote-instance-sync` | `asc/`<br>  `host/dependency/install.sh`<br>  `host/dependency/list.sh`<br>  `host/dependency/status.sh`<br>  `host/dependency/update.sh`<br>  `host/instance/discover.sh`<br>  `instance/tree/write.sh`<br>  `instance/tree/diff.sh`<br>  `instance/stack/sync.sh`<br>  `extensions/remote/remote/instance/review.sh`<br>  `extensions/remote/remote/instance/sync.sh` | `data/host/local/README.md`<br>`data/instance/local/README.md`<br>`data/asc/README.md` | `docs/how-to/asc/write-active-tree-snapshots.md`<br>`docs/how-to/asc/list-extensions.md`<br>`docs/how-to/asc/enable-or-disable-extension.md` | The selected actions include existing stubs; no specific call/implementation pair is asserted here. |
| `instance` shortcuts | Core<br>Core<br>Core<br>Core<br>Core<br>Core<br>Core<br>Core<br>Core<br>Core | ✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅ | `init`<br>`setup`<br>`start`<br>`stop`<br>`restart`<br>`build`<br>`rebuild`<br>`review`<br>`sync`<br>`uninit` | `asc/instance/`<br>  `init.sh`<br>  `setup.sh`<br>  `start.sh`<br>  `stop.sh`<br>  `restart.sh`<br>  `build.sh`<br>  `rebuild.sh`<br>  `review.sh`<br>  `sync.sh`<br>  `uninit.sh` | `data/instance/local/README.md`<br>`data/asc/README.md` | `docs/how-to/asc/reinitialize-instance.md`<br>`docs/how-to/asc/uninitialize-instance.md`<br>`docs/how-to/asc/apply-compose-stack-changes.md`<br>`docs/how-to/asc/rebuild-compose-stack.md` | <ul><li><code>hook -s 'instance' -p 'pre' -a 'stop' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'</code><br><code>asc/extensions/db/instance/pre_stop.hook.sh</code></li><li><code>hook -s 'instance' -a 'stop' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'</code><br><code>asc/extensions/compose/instance/stop.compose.hook.sh</code></li></ul> |
| Fictitious instance-specific examples | Specifics<br>Specifics<br>Specifics<br>Specifics<br>Specifics<br>Specifics<br>Specifics<br>Specifics<br>Specifics<br>Specifics | 💭<br>💭<br>💭<br>💭<br>💭<br>💭<br>💭<br>💭<br>💭<br>💭 | `a11y-test`<br>`app-review`<br>`com-scan`<br>`html-tutorial`<br>`https-test`<br>`ssh-scan`<br>`tunnel-review`<br>`scale-report`<br>`software-gap`<br>`hardware-scan` | `scripts/asc/extend/`<br>  `a11y/test.sh`<br>  `app/review.sh`<br>  `com/scan.sh`<br>  `html/tutorial.sh`<br>  `https/test.sh`<br>  `ssh/scan.sh`<br>  `tunnel/review.sh`<br>  `scale/report.sh`<br>  `software/gap.sh`<br>  `hardware/scan.sh` | `data/a11y/test/`<br>`data/app/review/`<br>`data/com/scan/`<br>`data/html/tutorial/`<br>`data/https/test/`<br>`data/ssh/scan/`<br>`data/tunnel/review/`<br>`data/scale/report/`<br>`data/software/gap/`<br>`data/hardware/scan/` | `docs/how-to/a11y/test.md`<br>`docs/reviews/app/review.md`<br>`docs/reports/com/scan.md`<br>`docs/tutorials/html/tutorial.md`<br>`docs/how-to/https/test.md`<br>`docs/reports/ssh/scan.md`<br>`docs/reviews/tunnel/review.md`<br>`docs/reports/scale/report.md`<br>`docs/reports/software/gap.md`<br>`docs/reports/hardware/scan.md` | <ul><li><code>hook -s 'a11y' -a 'test' -v "$DEFAULT_VARIANTS"</code><br><code>scripts/asc/extend/a11y/test.instance.hook.sh</code> — illustrative <code>DNA=instance</code> implementation.</li><li><code>hook -s 'app' -a 'review' -v "$DEFAULT_VARIANTS"</code><br><code>scripts/asc/extend/app/review.remote-controller.hook.sh</code> — illustrative <code>DNA=remote-controller</code> implementation.</li></ul> |

### Agnostic stance (first/last served principle)

Potential collisions in filesystem ?

Resolution : first/last served principle (see hooks + variants, `scripts/asc/extend/`, `scripts/asc/override/`). In terms of ASC entity representation, `$subject` may or may not choose to implement that extra level, but nothing prevents collisions by design.

### ASC analogies for atoms, molecules, organisms, templates, pages

[Atomic Design](https://atomicdesign.bradfrost.com/chapter-2/) vocabulary must be reserved for front-end work, otherwise the overlap would turn the prose in some projects too hard to follow (the *Go* game and internet *domain names squatting* analogies come with a disambiguation price), so we need our own designations of a similar pattern for thinking about and talking about "standard parts" of projects using ASC.

We already ship special low-level (high-genericity) function names like hook(), global(), str(), tpl(), gen(), doc(), throw(), notice(), commit(), push(), fork() in ASC core.

By comparison with *Atomic Design*, this is roughly how ASC organizes and thinks about projects :

1. scripts / any "active" file ~ atoms
1. functions ~ molecules
1. "wrappers" ~ organisms
1. instance ~ templates
1. host ~ pages

It always matters to follow ASC subject-oriented convention for refactoring work because it allows for a better separation of responsabilities across implementations, in a very broad sense.

### Physical and/or long-term oriented

The "polarization" of any kind of designation (choice of word) must remain a traçable reference of the entity being addressed in simple english (DSL, filesystem path, symlink, ramfs, network drives, mount points, hardware - laptop, pendrive, etc).

It must strive to reflect a priorization in minimalist, lightweight, offline-first (public VS private) organization.

The overal game is to last long. To reach targeted but feature-complete implementations. **To acknowledge the long-life sustainability of older hardware**.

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

Why not the opposite, e.g. : `N750JV-debian-13` ?

In a sense, ASC isn't really agnostic because it already "squats" an *ideal* (in the sense of what we need to designate and describe, interchangeably between prose and the shell), git-versionned reflection of a certain setup, history, work in progress, goals, etc. - which deserves to be the central pivot of any other hardware (+ variants) combined, as they might not survive physical failure in the future, but the "ideal" implementation remains in git - along with all its (usually *public*) versionned documentation and/or data sidecars.

ASC provides very generic lower-level defaults meant as a kind of "naming & paths design patterns" :

| global | variant values examples | default |
|--------|-------------------------|---------|
| `DNA` | `mother`, `home`, `instance`, `remote-instance`, `remote-controller` + TODO : freeform `asc://` ? | `instance` |
| `DEFAULT_VARIANTS` | any variable in scope | `DNA STACK_VERSION INSTANCE_TYPE HOST_TYPE` |

### Outside in VS inside out

Once again borrowing from the front-end analogies, instead of implementing things "from the outside in" (from the general level down to minute details), "the ASC way" encourages for always starting with the "atomic" seeds from which full pictures eventually, gradually grow - following ASC workflow's iterative process, branching model, etc.

Or, using the codec analogy : a "reverse progressive JPEG" mode of thinking.

### Things to avoid

#### Over-concentration in too abstract choices of words

Example of things to avoid :

- `test-a11y`
- `test-app`
- `test-com`
- `test-lighthouse`
- `test-html`
- `test-https`
- `test-ssh`
- `test-remote`
- `test-tunnel`
- `test-scale`
- `test-software`
- `test-hardware`
- `test-perf`
- `test-vm`
- `test-stack`

Prefer instead :

- `a11y-test`
- `app-test`
- `com-test`
- `lighthouse-test`
- `html-test`
- `https-test`
- `ssh-test`
- `remote-test`
- `tunnel-test`
- `scale-test`
- `software-test`
- `hardware-test`
- `perf-test`
- `vm-test`
- `stack-test`

Substitute `test` with things like `how-to`, `tutorial`, `review`, `sync`, `gap`, `goal`, `issue`, `recap`, `report`, `scan`, `anti-pattern`, `recurse`, `nest`, `wrap`, `log`, etc. You get the idea.

#### Editing core ASC ("mother") upstream-synced files directly

Whenever possible, prefer the override mechanism to cleanly separate upstream changes to be backported from local project instance. Ex :

| ASC upstream synced path | Overridden path* |
|--------------------------|-----------------|
| `asc/git/init.hook.sh` | `scripts/asc/override/asc/git/init.hook.sh` |
| `asc/extensions/compose/compose.inc.sh` | `scripts/asc/override/asc/extensions/compose/compose.inc.sh` |
| `docs/anti-patterns/python/dependencies.md` | `scripts/asc/override/docs/anti-patterns/python/dependencies.md` |

Etc.

* : and local backup copy if the upstream update overwrites your local edits in ASC core files. In such cases, you will have to manually resolve eventual conflicts.

See the *Overrides* section for details.

### Skills, Instructions, Capabilities (`AGENTS.md` & `SKILL.md`)

ASC core (this repo = "mother" ASC repo) contains an `AGENTS.md` document pointing at the following skills :

- `.agents/skills/asc-actions-priority` prioritizes the use of local project instance ASC entry points defined as preferred alternatives compared to custom scripts and commands (e.g. like Docker compose, see the corresponding ASC extension) ;
- `.agents/skills/asc-author-docs` tells which documents are used to describe which rules, constraints, instructions, etc. - and what agents are allowed and not allowed to do in those docs ;
- `.agents/skills/asc-author-code` describes ASC-specific (bash) shell coding styles and design patterns ;
- `.agents/skills/asc-mother-guard` guards against potential privacy-related issues when improvements made on ASC itself is being contributed to this "mother" (*upstream*) repo from other projects using ASC.

&lt;proposal-2026-11-30&gt;

For a simple Bash condition and one action, use a short-circuit guard such as
`[[ -z "$p_path" ]] && throw "path required"`. Handle a failed command directly
with `command || throw "operation failed"` when a fatal `throw` fits the
context. Use `if` for branches or multiple actions, and preserve exit codes,
cleanup, and checks of required results. The shared
[`asc-author-code` skill](.agents/skills/asc-author-code/SKILL.md) details the
context and status constraints; the existing scripts are to be migrated.

&lt;/proposal-2026-11-30&gt;

&lt;proposal-2026-12-04&gt;

`error` dispatches instance pre/main/post error hooks and returns the effective
`CODE`. `throw` calls `error` and exits with that status. The default handler
writes to stderr; hooks can change `CODE`, and an invalid or zero status after
hooks becomes 2. `error` exports mutable hook settings, so localize them in a
caller when needed. Explicitly handle its nonzero status for cleanup or
propagation, and review the call site before changing recoverable diagnostics.

&lt;/proposal-2026-12-04&gt;

&lt;proposal-2026-10-30&gt;

TODO [wip] we need to clarify things for the special use case of eventually turning the linux home dir into an ASC project instance, and more generally, how the eventual customzing of local project instances skills may conflict with eventual ASC upstream updates to be merged into individual project instances.

**The home directory becomes both an ASC instance and the location of user-wide agent configuration.** The distinction is the path and the agent feature involved.

For example, on a laptop, the four ASC skills in [`~/.agents/skills/`](~/.agents/skills) are **available across local workspaces** to Codex and Cursor. Codex sessions see both those home copies and the mother checkout’s project copies. Cursor also documents `~/.agents/skills/` as a global local-machine location. [Cursor skills documentation](https://cursor.com/help/customization/skills)

**Available everywhere does not mean applied in full on every task.** A skill supplies a name and description for discovery; the agent reads its `SKILL.md` when the task calls for it or when instructed to use it. An `AGENTS.md` instruction can make that use mandatory for a particular kind of work. [OpenAI skills documentation](https://developers.openai.com/plugins/concepts/skills)

| Location | Role on this laptop |
|---|---|
| `~/asc/` and `~/AGENTS.md` | Parts of the home-directory ASC instance. Its `AGENTS.md` is project guidance when that instance is in scope; it is not the same thing as Codex’s global instruction file. |
| `~/.agents/skills/` | User-wide skills location for local Codex and Cursor sessions—even in unrelated projects. The ASC skills themselves describe when they apply. |
| Mother `.agents/skills/` | Project copies belonging to the mother checkout. Other ASC instances can have their own project copies. |
| `~/.cursor/rules/` | Separate Cursor user-level rule files. Several currently say `alwaysApply: true`, including ASC-related rules; some of their text limits their applicability to ASC work. Cursor documents these as machine-local user rules, but I haven’t tested their delivery in a fresh Cursor session. [Cursor rules documentation](https://prod.cursor.com/help/customization/rules) |

For **Codex**, the global `AGENTS.md` location is under `~/.codex`; project instructions are discovered from the repository root toward the working directory. Consequently, don’t assume `~/AGENTS.md` is injected into every separate repository under your home directory. In this chat, the instructions injected for the mother checkout are its own project instructions. [OpenAI’s AGENTS.md guidance](https://learn.chatgpt.com/docs/agent-configuration/agents-md)

For the goal of getting mother skills into every ASC instance, the current mother checkout’s [`asc/core/upgrade.sh`](~/Documents/asc/asc/core/upgrade.sh:94) explicitly replaces the four named skill directories in the **instance where the upgrade runs**. If run from the home instance, those destinations are also the user-wide `~/.agents/skills` locations. It also **overwrites that instance’s `AGENTS.md`**, so instance-specific instructions in that file need attention before an upgrade.

The upgrade script `asc/core/upgrade.sh` copies from the selected upstream branch, and the script actually running in an instance may differ from the mother checkout’s current version. A local home copy does not necessarily travel automatically to other machines or Cursor cloud agents; Cursor specifically says `~/.agents/skills/` stays local.

The practical arrangement is therefore: **keep the mother as the maintained source, distribute its skills into each ASC instance, and treat the home instance’s copies as globally discoverable on this laptop.** Project-level copies and `AGENTS.md` remain valuable for other machines, collaborators, and remote agents.

&lt;/proposal-2026-10-30&gt;

## Documentation

At the time of writing (mostly july to october 2026), there seems to be emerging open standards specifically built for AI context and standardized Markdown conventions aiming at constraining and structuring tasks.

ASC attemtps to unify humans and AI agents use of "prose" by using distinct types of documents while leveraging those emergent patterns where appropriate.

The [Diátaxis compass](https://diataxis.fr/compass/#compass) is a useful reference here. It breaks down documentation files into 4 types (*user* can also be an **agent** in our case) :

| If the content… | …and serves the user’s… | …then it must belong to… |
|-----------------|-------------------------|--------------------------|
| informs *action* | *acquisition* of skill | a **tutorial** |
| informs *action* | *application* of skill | a **how-to guide** |
| informs *cognition* | *application* of skill | **reference** |
| informs *cognition* | *acquisition* of skill | **explanation** |

In projects using ASC, we aim to follow this Diátaxis categorization for reader
intent (tutorial / how-to / reference / explanation) whenever a documentation
file under `docs/` is created.

### Main `README.md` and `README.asc.md`

During ASC v1 alpha current cycle, everything is being (re)written, but the goal is :

- `README.md` is written by a human (agent edits are wrapped in `<proposal...>` tags), and **it is the most authoritative source of truth describing how things should be, and how they should work**. This is true in the ASC upstream ("mother") repo **and** in other projects using ASC.
- `README.asc.md` is the copy of the main `README.md` from ASC upstream ("mother") repo meant to travel to every ASC project instances (projects using ASC). It will be copied *as is* in each project's "dev stack" repo.

&lt;proposal-2026-12-06&gt;

Observed conflict (do not treat as decided): the bullet above says `README.asc.md`
is a verbatim copy of this mother `README.md`, while the installed
`README.asc.md` file, `asc/core/install.sh` (`cp -f README.asc.md …`),
`docs/specs/asc/documentation.md`, and the portable file's own
[Which README to use](README.asc.md#which-readme-to-use) section treat it as a
separately maintained portable recap. Shared authoring skills currently echo the
"copy" wording.

Proposed resolution: keep this mother `README.md` as the human-authored
authority, and redefine `README.asc.md` as the **portable recap** the installer
ships into every instance (not an automatic full-file copy of this README).
After acceptance, update the shared skills and any remaining "copy of the main
README" guidance to match. Until then, do not silently rewrite either file into
the other contract.

&lt;/proposal-2026-12-06&gt;

### Convention-agnostic (vs enforcing)

It would be excessive to enforce names such as :

- `docs/tutorial`
- `docs/how-to`
- `docs/reference`
- `docs/explanation`
- `docs/do`
- `docs/dont`

The "gains" of enforcing strict naming and path rules deserves scrutiny. We may never need that level of control at all in the organization of documentation files.

The absence of strict naming and path enforcement rules is the point of seeing pivots as internet domain names, but in a semantic, "scoped" namespace (hence the Go game metaphore). We can formulate it as a guideline :

Whenever possible, the goal is to prefer simple english terms, always striving to choose extension points at their adequate abstraction level. 2 rules for what we refer to as *scope* in ASC instances :

- Action by subject (`$subject` / `$action`) and/or by object (`$subject` / `$object` / `$action`)
- Any verb or thing (as long as properly scoped)

&lt;proposal-2026-11-27&gt;

**Where to put the file** is defined by the ASC
[documentation specification](docs/specs/asc/documentation.md) document homes
(`docs/plans/`, `docs/specs/`, `docs/decisions/`, `docs/guides/`, `docs/ideas/`,
…), not by a mandatory `docs/tutorials` / `docs/howtos` / … tree. Use Diátaxis
to choose the reader intent; use that specification to choose the path. Strict
Diátaxis directory names remain optional and undecided.

&lt;/proposal-2026-11-27&gt;

### Design patterns vs. Anti-patterns

TODO Introduction paragraph. Skills need to be aware of such docs (markdown prose, eventual frontmatter spec). 

#### Design patterns : DOS / HOWTOS, tutorials

Browse [atomic how-to entries](docs/how-to/asc/) for individual ASC operations.

TODO see `asc/extensions/builder` + decide if we need a more "controlled" vocabulary like [Atomic Design](https://atomicdesign.bradfrost.com/chapter-2/).

The builder's job is to implement something like, with `$scope` (variable name as used below) = `"$subject/$action"` or `"$subject/$object/$action"` :

```txt
gen(doc,plan,new,data/$scope/YYYY/MM/DD-$plan_name.data.yml)
```

The builder extension currently provides basic "template hydratation" (in bash), so don't expect miracles. But it currently is distinguished in 3 levels occupying central pivots in our "free for all" namespace squatting system :

- string templates (stdin) = `str` = `asc/extensions/builder/instance/src.sh`
- file templates = `tpl` = `asc/extensions/builder/instance/tpl.sh`
- design patterns = `gen` = `asc/extensions/builder/instance/gen.sh`

The comparison with the Atomic Design methodology works on their shared nested organization.

But how does hydration works ? -> See the section about builder.

&lt;proposal-2026-11-28&gt;

The builder ships [authoring templates](asc/extensions/builder/subject/).
The proposed `str`, `tpl`, and `gen` action files under
`asc/extensions/builder/instance/` are empty. The string path is `str.sh`.
YAML-driven rendering and the `gen(…)` example describe future behavior.

&lt;/proposal-2026-11-28&gt;

#### Anti-patterns : DONTS / GUARDS, "gates"

TODO see `docs/anti-patterns` + decide **how to "wire" these with agents skills**, perhaps as a generic hook that generates skills and/or docs somewhere gitignored (like the `data` folder).

&lt;proposal-2026-09-22&gt;

The project docroot file `gates.yml` is a `hook_ms()` implementation (like `env.yml`) that contains pointers to other docs.

`hook_ms` returns the live gates file. `SPECIMEN.gates.yml` is the anonymized copy model. This checkout uses `gates.core.yml` when `INSTANCE_TYPE` is `core`.

Whenever a human pushes a change to that file, the "next step tasks list" may need to launch new workers.

This is a job for any of those extension points :

- ASC core "agent" extension and contrib provider extensions: the proposed [agent-plan design](docs/ideas/2026/11/10-agent-plan-cursor-codex-ollaya.md) describes the planned chat, readiness, and orchestration entry points and their provider hooks.
- Proposed next-step / priority chaining (DSL + `gates.yml`, storage still open: registry or another store). The former `rules` extension is removed; do not treat it as a live extension point.

TODO settle the "next step tasks list" storage.

Every local ASC project instance takes upstream updates from the ASC mother project instance. One repo shared by several machines keeps a common branch as the buffer they pull and push. A machine branch is a child of that branch, and that machine pulls the buffer current before it pushes. A change shared by those machines moves up onto the buffer. A change shared by every instance moves up into the mother. Example: the linux home-directory instance, branch `debian-13`.

&lt;/proposal-2026-09-22&gt;

### Correlations between the `data/` and `docs/` files

|  | Design patterns : DOS / HOWTOS, tutorials | Anti-patterns : DONTS / GUARDS, "gates" |
|--|-------------------------------------------|-----------------------------------------|
| Docs | todo | todo |
| Sidecars | todo | todo |
| Scopes (abstract pivots) | todo | todo |
| Mutable env vars | todo | todo |
| Variants (hooks) | todo | todo |
| Concrete examples | todo | todo |

Legend :

- scope (DSL) = subject-action or subject-object-action
- `$scope` (variable name as used below) = `"$subject/$action"` or `"$subject/$object/$action"`
- tpl = `asc/extensions/builder/instance/tpl.sh`
- str = `asc/extensions/builder/instance/str.sh`
- gen = `asc/extensions/builder/instance/gen.sh`
- fork* = `asc/extensions/builder/instance/fork.sh`
- branch* = `asc/extensions/builder/instance/branch.sh`
- override* = `asc/extensions/builder/instance/override.sh`
- `$builder` = **tpl** | **str** | **gen** | **fork** | **branch** | **override**

* : cf. "workflow" section.

### REVIEWS, GOALS : Enforcement, "alignment" (drift control), completion / progress

TODO ASC pre- and post-processing hook variants potential.

### Contracts, Living SPECS

Currently, the ASC main README file (this file) is serving as the main source of truth for all ASC-related implementations. It is entirely human-written, with eventual LLM-generated prose clearly delimited by escaped tags like `<proposal-2026-10-02>` and `</proposal-2026-10-02>` for marking what is currently being reviewed and rewritten.

&lt;proposal-2026-10-02&gt;

**Three-Tier Boundary System** : A standard practice within agent specs that categorizes rules into :

- Always do (e.g., run tests before committing)
- Ask first (e.g., deleting a file, adding a new npm package)
- Never do (e.g., rewriting historical git history)

&lt;/proposal-2026-10-02&gt;

### PLANS : Changes, Implementation Steps, Execution Plans

TODO [wip]

### IDEAS : Comparing Options vs Custom implementations

TODO [wip]

### ISSUES : Problems, Improvements

TODO [wip]

### NEXT_STEPS : Priorities

TODO [wip]

## Workflow

ASC allows virtually any combination of actions in any order. This section describes a way to maintain a tight correlation between (living) documentation and (workflow) state as a general organizational guideline.

The default *ASC way* of doing things is following a documentation-based (and/or git-based) cycle in order to keep a dated record of the steps taken, and a state easily kept in sync.

### Typical steps

#### Non-trivial tasks

TODO git branching and/or forking deserves explanation. But the general shape
looks something like a loopable set of steps :

1. Ideation (iterates on `docs/ideas/YYYY/MM/DD-$idea_filename.md` sidecars)
1. Specification (iterates on `docs/specs/**/$spec_filename.md` sidecars)
1. Specification Review
1. Planning (iterates on `docs/plans/YYYY/MM/DD-$plan_filename.md` sidecars)
1. Planning Review
1. Execution (iterates on `data/test/result/$scope/$test_filename.md` and/or `data/test/frozen/$scope/$test_filename.md` sidecars)
1. Execution Review
1. Issues sync
1. Living docs sync
1. Next steps sync

&lt;proposal-2026-11-30&gt;

Proposed live and frozen batch archives (not the observed flat batch-slug
writer): `data/test/result/local|$remote_id/$scope/$test_suite_or_slug/*` and
`data/test/frozen/local|$remote_id/$scope/$test_suite_or_slug/*`, mirroring
dump trees under `local` / `$remote_id`. See the
[test archive specification](docs/specs/asc/test-archive.md).

&lt;/proposal-2026-11-30&gt;

&lt;proposal-2026-12-01&gt;

The batch writer now uses `data/test/result/$sut/$scope/$batch/`; the earlier
flat-path description above is historical. See the
[test archive specification](docs/specs/asc/test-archive.md).

&lt;/proposal-2026-12-01&gt;

TODO there is a tight correlation between documentation and workflow. The idea is to express state using  "snapshots" as filesystem *sidecars* and/or any combination of storage and/or streams etc. of all kinds, all guided by the same underlying (pivots' and hooks') naming convention.

#### Quick mode (one-shots)

1. Planning (iterates on `docs/plans/YYYY/MM/DD-<file_name>.md` sidecars)
1. Execution

### Git workflow

ASC is an agnostic, "free for all" (pivots) namespace squatting system. This applies to subjects, objects, action names, variants, but it is also true for git branch names.

One possibility is to follow industry conventions such as the [Conventional Commits specification](https://www.conventionalcommits.org/en/v1.0.0/) for automation-related advantages around the [Semantic Versioning](https://semver.org/) convention.

It is not, however, enforced by default.

TODO separate extension for Conventional Commits + semver, or core presets ?

#### Branch names

The "main" branch is currently still in a massive rewrite state. But here's the idea at this stage :

- Branch `main` is meant for stability
- Branches like `v1.1.0-alpha` are meant for current merged, up to date work in progress following the Semver convention
- There are no other enforced branch names

Whichever issue system (or any other organizing convention) is in use, those would dictate the branch naming convention.

#### What we do in the shadows (of gitignore, not the tv show)

The default ASC [.gitignore](.gitignore) (TODO should we just generate it instead of manual editing ?) notable rules are :

- any file or folder named with the following prefix : `._` (ex : `scripts/asc/contrib/asc/._penpot`) is ignored; for use cases like a "shadow stash"
- anything inside `data/` is ignored (except ASC default README files and paths)
- same for `scripts/asc/local/`, historically meant for local hardcoded manual tests
- Recent upstream "mother" repo local copies of files to merge (manually for now), such as `.asc_extensions_ignore.asc-upstream-copy`, `.gitignore.asc-upstream-copy`, `Makefile.asc-upstream-copy`
- and also :

```gitignore
# ASC_APPS defaults: nested git repo(s) must be added here (defaults to 'site').
/site

# Excluded environment global variables and other files generated by ASC.
/.env
/.env-local*
/compose.yml
/compose.override.yml
/docker-compose.yml
/docker-compose.override.yml
```

TODO what about NEXT_STEPS.md + variants ?
TODO what about gates.yml + variants ?

&lt;proposal-2026-11-28&gt;

This checkout tracks `gates.core.yml`, `SPECIMEN.gates.yml`, and several
`NEXT_STEPS*.md` files. Their future storage and use are under review in the
[gates and next-steps idea](docs/ideas/2026/11/10-gates-and-next-steps.md).

&lt;/proposal-2026-11-28&gt;

### Correlations between `data/`, `docs/` and worflow phase

Here :

- scope = subject-action or subject-object-action
- thus `$scope` = `"$subject/$action"` or `"$subject/$object/$action"`

| Step | Iterative (loopable) | Docs | Sidecars | Gitignored |
|------|----------------------|------|----------|------------|
| Ideation | ✔️ | `docs/ideas/YYYY/MM/DD-*.md` | `data/chat/**/*.md`, `data/prompt/**/*.md` |  |
| Specification | ✔️ | `docs/specs/**/*.md` | `data/chat/**/*.md`, `data/prompt/**/*.md`  |  |
| Planning | ✔️ | `docs/plans/YYYY/MM/DD-*.md` | `data/chat/**/*.md`, `data/prompt/**/*.md`  |  |
| Execution | ✔️ | `docs/plans/YYYY/MM/DD-$file_name.md` | `data/$scope/review.md` + variants, `data/test/result/$scope/$test_filename.md` and/or `data/test/frozen/$scope/$test_filename.md` | mixed |
| Issues sync | ❌ |  | `data/$scope/issues.md` + variants | ❌ |
| Living docs/sidecars sync | ❌ | `docs/**/*.md` | `data/$scope/*.*` + variants | mixed |
| Next steps sync | ❌ | TODO deprecate `NEXT_STEPS.md` + variants ? | TODO `data/next-steps/**/*.yml` + variants ? | ❌ |

&lt;proposal-2026-11-28&gt;

Use `docs/plans/` (plural) for plans, including quick one-shots. See the
[documentation specification](docs/specs/asc/documentation.md) for the current
document homes and the distinction between maintained documents and sidecars.
The workflow table sketches possible sidecar layouts. The current test archive
uses [batch directories](data/test/result/local/README.md).

&lt;/proposal-2026-11-28&gt;

&lt;proposal-2026-11-30&gt;

Do not read the Execution sidecar cell as the batch writer’s layout. Observed
writer: flat `data/test/result/$batch_slug/` (see
[local README](data/test/result/local/README.md)). Proposed contract:
`data/test/result/local|$remote_id/$scope/$test_suite_or_slug/*` (gitignored)
and the same under `data/test/frozen/` (trackable). Pattern matches
`data/db/dumps/local|…/$remote_id/…`. Spec:
[test-archive.md](docs/specs/asc/test-archive.md).

&lt;/proposal-2026-11-30&gt;

&lt;proposal-2026-12-01&gt;

The Execution cell is a workflow sketch. The batch writer now uses
`data/test/result/$sut/$scope/$batch/`, and frozen evidence uses the matching
path under `data/test/frozen/`. This supersedes the flat-writer description
above; see the [test archive specification](docs/specs/asc/test-archive.md).

&lt;/proposal-2026-12-01&gt;

### Synchronization

The `data` and `docs` dirs can be used to sync things like configurations, default values, fixtures across local and/or remote instances, etc. First, we need to decide what travels - e.g. ASC specs, anti-patterns, etc. This is currently implemented as :

#### Full ASC "mother" (re)install

- [Install ASC from a local checkout](docs/how-to/asc/install-asc-from-local-checkout.md)
- [Upgrade ASC from upstream](docs/how-to/asc/upgrade-asc-from-upstream.md)

#### Incremental updates (based on tree snapshots)

TODO the idea is to avoid doing a full `make reinit` for little specific changes. The active tree could be used for that (in case of ASC upstream mother repo upgrades or any upstream change to be merged into project instances).

[Write active tree snapshots](docs/how-to/asc/write-active-tree-snapshots.md).

&lt;proposal-2026-11-28&gt;

`make tree-write` produces two Git-ignored text inventories described in the
[generated-data reference](data/asc/README.md). A YAML representation, tree
diffing, and synchronization based on those snapshots are still design work.

&lt;/proposal-2026-11-28&gt;

In case of an ASC "mother" upstream local upgrade, a simple diff on the local copies could match specific, "atomic" sidecars application.

TODO detail how this would work + decide format :

1. Either indenting like current format `data/asc/active.tree.txt` - i.e. :

```txt
asc/
  bootstrap.sh
  cache/
    sync.sh
```

2. Or, each line is a full path :

```txt
asc/
asc/bootstrap.sh
asc/cache/
asc/cache/sync.sh
```

We'll need to choose the format most easy to read, lookup, and write (perf).

TODO The "advertising" of mutable *scoped variables* remains something to be specified - something like :

```text
asc/
  instance/
    throw.echo.hook.sh
    throw.sh
      $LV:error
      $CODE:1
      $HANDLER:echo
      $DEFAULT_VARIANTS:LV HANDLER HOST_TYPE
      $ARGS:$@
```

Or :

```text
asc/instance/throw.echo.hook.sh
asc/instance/throw.sh
asc/instance/throw.sh$LV:error
asc/instance/throw.sh$CODE:1
asc/instance/throw.sh$HANDLER:echo
asc/instance/throw.sh$DEFAULT_VARIANTS:LV HANDLER HOST_TYPE
asc/instance/throw.sh$ARGS:$@
```

&lt;proposal-2026-12-04&gt;

The current default is `asc/instance/error.printf.hook.sh`, with
`HANDLER:printf`; `throw` delegates to `error`, which dispatches the hooks.
The examples above use the earlier throw-hook names.

&lt;/proposal-2026-12-04&gt;

Derived from docblocks excerpts in shell scripts or functions themselves, e.g. :

```text
# @var LV : String : log level.
#   Defaults to 'error'.
#
# @var CODE : Integer : exit code.
#   Defaults to 1.
#
# @var HANDLER : String : arbitrary hook variant variable to differenciate how
#   to record (or not) the "exception".
#   Defaults to 'echo'.
#
# @var DEFAULT_VARIANTS : String : space-separated hooks variants' variable names.
#   Defaults to 'LV HANDLER HOST_TYPE'.
#
# @var ARGS : String : all arguments passed (as string).
#   Defaults to "$@".
```

Written in a separate, filtered out copy of `data/asc/active.tree.txt` (where only the entry points and hook implementations remain) :

```txt
data/asc/execution.tree.txt
```

Another separate, filtered out copy of `data/asc/active.tree.txt` :  
`data/asc/core.tree.txt`

It will be used to determine wether some changes need to be made upstream or in local project instances. It controls what really travels both ways.

This, combined with gitignored rules, leads to a minimalist "sync" system, able to tell if some generated files in the data/asc folder needs rebuilding. The diff source can come from either the ASC "mother" upstream repo or from *any* other project "dev stack" repo, tailored to their own ASC project instances (like the [Projet Complexe ASC stack repo](https://github.com/Paulmicha/projet-complexe-asc) example).

#### Gradual synchronization

These may contain hook variants, answering needs such as :

- Does this host (laptop, server) have the necessary software requirements ? (variants : debian, bluefin, pi, synology, tiiny...)
- Are the software requirements met ?
- Is the stack started ?
- Healthchecks ?
- Multiple project instance on the same host (local domains centralized routing) ?
- ASC upstream "mother" repo instanciated on the same host ?
- etc.

This is why the `core-sync` pivot exists (`asc/core/sync.sh`). Here's the crux of it :

```bash
export instance_path="$1"

if [[ -z "$instance_path" ]]; then
  instance_path="$PROJECT_DOCROOT"
fi

if [[ ! -d "$instance_path" ]]; then
  echo >&2
  echo "Error in $BASH_SOURCE line $LINENO: instance path does not exist." >&2
  echo "-> Aborting (1)." >&2
  echo >&2
  exit 1
fi

# Instead of a full, slow "make reinit", target specific diffed trees only.
# "Wireable" as a git hook or anything.
asc/dsl.sh "

ext-sync
cache-sync
data-sync
skills-sync
host-sync
remote-hosts-sync
stack-sync

"

exit $?
```

TODO decide v1 scope for all this :

| Step | Sync action | Docs | Cache | Data (Sidecars) |
|------|-------------|------|-------|-----------------|
| ext-sync | `asc/instance/ext/sync.sh` |  |  | `data/asc/active.tree.txt` |
| cache-sync | `asc/cache/sync.sh` |  | `data/asc/cache/hook/$hook_implementation.*` + variants |  |
| data-sync | `asc/data/sync.sh` |  |  |  |
| skills-sync | `asc/skill/sync.sh` |  |  | `.agents/skills` |
| host-sync | `asc/host/sync.sh` |  |  | `data/host/local`, `data/software`, `data/hardware` |
| remote-hosts-sync | `asc/extensions/remote/remote/host/sync.sh` |  |  | `data/host/$remote_name` |
| stack-sync | `asc/instance/stack/sync.sh` |  |  |  |

## Data dirs = "data pivots"

Files placed in `data/*` are usually writeable per project instance. They are meant for ASC core, contrib and/or custom implementations.

The goal is to preferably aim for mimicking the ASC file structure, swapping the
extension points' relative dirs for `data`.

This applies to both volatile / temporary *and* frozen / deployable filesystem records (or "sidecars"), scoped by ASC project instance by default.

Example :

- Local cache files
- DB dumps
- SQLite / [Turso](https://docs.turso.tech/agentfs/introduction) - like databases
- Doc fixtures
- Doc fonts
- Frozen test results
- Host-level dependencies
- Remote instances bidirectional sync
- etc.

### ASC data convention

The general guideline is this :

- In the same way actions are scoped by subjects (i.e. `$subject` / `$action`), all data read from and written to the local project instance filesystem must be also scoped by the same "by subject" organizing principle (i.e. `data/$subject`).
- For cases like `$subject` / `$object` / `$action`, it follows : `data/$subject/$object`

We must strive to consolidate as much as possible data sidecars with the patterns below - notably $scope.

The ultimate goal is **the ability to reuse almost the same paths with different relative roots**, virtually everywhere - extension points, data sidecars, docs (where appropriate), DSL.

&lt;proposal-2026-11-30&gt;

Path naming: plural collection names for document categories under `docs/`
(`docs/plans/`, `docs/specs/`, `docs/ideas/`); singular subject namespaces for
top-level `data/` pivots (`data/test/`, `data/doc/`, `data/host/`). Deeper
names follow their role (e.g. `data/test/result/`, `data/doc/fonts/`). Guide
new shared paths; do not rename existing paths for spelling alone when
producers, ignore rules, or evidence depend on them. Wrapper logs use
`data/log/` and thread records use `data/thread/`. See the
[documentation specification](docs/specs/asc/documentation.md#path-naming-for-docs-and-data).

&lt;/proposal-2026-11-30&gt;

Examples :

&lt;proposal-2026-12-01&gt;

The table below describes the **desired layout**. Test result and frozen-result examples use the hierarchy defined after the table.

|  | Active dirs | Data pivots | Path pattern | Example |
|--|--|--|--|--|
| Core cache files | `asc/core` | `data/asc/cache` | `data/asc/cache/$area/$entry` | `data/asc/cache/hook/s-asc.a-bootstrap.v-v1,compose.sh`<br>`data/asc/cache/core/active.sh` |
| Doc fixtures | `asc/doc` | `data/doc/fixtures` | `data/doc/fixtures/$file` | `data/doc/fixtures/long-code.md`<br>`data/doc/fixtures/long-code.pdf` |
| Doc fonts | `asc/doc` | `data/doc/fonts` | `data/doc/fonts/$family/$file`<br>`data/doc/fonts/$file` | `data/doc/fonts/Spectral/Spectral-Medium.ttf`<br>`data/doc/fonts/SHARED.manifest` |
| Local test results | `asc/test` | `data/test/result/local` | `data/test/result/local/$scope/$artifact`<br>`data/test/result/local/$scope/$test_batch/$test_suite/$test_case/$artifact` | `data/test/result/local/test/core/summary.yml`<br>`data/test/result/local/test/core/core/utilities/test_archive_partial_merge/assertion-001.txt` |
| Remote test results | `asc/test` | `data/test/result/$remote_id` | `data/test/result/$remote_id/$scope/$artifact`<br>`data/test/result/$remote_id/$scope/$test_batch/$test_suite/$test_case/$artifact` | `data/test/result/preprod/test/core/summary.yml`<br>`data/test/result/preprod/test/core/core/utilities/test_archive_partial_merge/assertion-001.txt` |
| Local frozen test results | `asc/test` | `data/test/frozen/local` | `data/test/frozen/local/$scope/$artifact`<br>`data/test/frozen/local/$scope/$test_batch/$test_suite/$test_case/$artifact` | `data/test/frozen/local/test/core/summary.yml`<br>`data/test/frozen/local/test/core/core/utilities/test_archive_partial_merge/assertion-001.txt` |
| Remote frozen test results | `asc/test` | `data/test/frozen/$remote_id` | `data/test/frozen/$remote_id/$scope/$artifact`<br>`data/test/frozen/$remote_id/$scope/$test_batch/$test_suite/$test_case/$artifact` | `data/test/frozen/preprod/test/core/summary.yml`<br>`data/test/frozen/preprod/test/core/core/utilities/test_archive_partial_merge/assertion-001.txt` |
| Local test reports | `asc/test` | `data/test/report/local` | `data/test/report/local/$scope/$test_batch/$artifact` | `data/test/report/local/test/core/core/report.md` |
| Remote test reports | `asc/test` | `data/test/report/$remote_id` | `data/test/report/$remote_id/$scope/$test_batch/$artifact` | `data/test/report/preprod/test/core/core/report.md` |
| Browser test summaries | `asc/test` | `data/test/result/local`<br>`data/test/result/$remote_id` | `data/test/result/local/$scope/$artifact`<br>`data/test/result/$remote_id/$scope/$artifact` | `data/test/result/local/test/browser/summary.yml`<br>`data/test/result/preprod/test/browser/summary.yml` |
| Local hosts | `asc/host` | `data/host/local` | `data/host/local/$host.yml` | `data/host/local/foobar.local-domain.home.arpa.yml` |
| Remote hosts | `asc/extensions/remote/remote/host` | `data/host/remote` | `data/host/remote/$host.yml` | `data/host/remote/foobar.remote-domain.com.yml` |
| Local project instances | `asc/instance` | `data/instance/local` | `data/instance/local/$instance.yml` | `data/instance/local/foobar.yml` |
| Remote project instances | `asc/extensions/remote` | `data/instance/remote` | `data/instance/remote/$remote_domain/$instance.yml` | `data/instance/remote/foobar.remote-domain.com/foobar.yml` |
| Local database dumps | `asc/extensions/db` | `data/db/dumps/local` | `data/db/dumps/local/$db/$dump_file` | `data/db/dumps/local/default/2024-08-08.17-25-29_local-default.paul.sql` |
| Remote database dumps | `asc/extensions/remote_db` | `data/db/dumps/$remote_id` | `data/db/dumps/$remote_id/$db/$dump_file` | `data/db/dumps/prod/default/2023-10-12.10-09-12_site_foobar.com.sql.gz` |
| Logs | `asc/log` | `data/log` | `data/log/$scope/YYYY/MM/DD/HH.MM.SS.MS.$log_name.txt`<br>`data/log/$scope/$log_name.yml` | todo |

&lt;proposal-2026-12-06&gt;

Default `WRITER=fs` writes
`data/log/$scope/YYYY/MM/DD/HH.MM.SS.MS.$entry.txt`, where `$scope` is the
logged entry's discovery pair (`$subject/$action` or
`$subject/$object/$action` from `sp_pairs_arr`). Examples:
`data/log/make/list_entry_points/2026/12/06/22.47.07.343.make-list-entry-points.txt`,
`data/log/instance/restart/2026/07/17/11.06.55.1234.restart.txt`.
The `$log_name.yml` launch index is still open. Legacy flat
`data/log/$entry.txt` (+ optional sidecars) and older dated captures under
`data/log/log/…` may remain from earlier runs; `log-rotate` still rotates
both layouts by size.

&lt;/proposal-2026-12-06&gt;
| Thread state | `asc/thread` | `data/thread` | `data/thread/$entry.yml`<br>`data/thread/$entry.lock` | `data/thread/run-agent.yml`<br>`data/thread/run-agent.lock` |
| Instance file registry | `asc/extensions/file_registry` | `data/asc/registry` | `data/asc/registry/.$slug.reg` | `data/asc/registry/.software.reg` |
| Host file registry* | `asc/extensions/file_registry` | `$HOME/.local/state/asc/registry`<br>`FILE_REGISTRY_HOST_LEVEL_PATH` allows to override this path. | todo |

* : exception : host-level file registry data dir lives outside the local project instance tree *by design*.

#### Test results hierarchy in data sidecars paths

The hierarchy and examples below describe a desired layout; the implemented
batch archive and its browser-summary exception are described in the
[test archive specification](docs/specs/asc/test-archive.md) and the later
2026-12-01 proposal in this section.

ASC test results are organized by level. Let `$root` stand for either `data/test/result/local` or `data/test/result/$remote_id`; the same hierarchy also applies under `data/test/frozen/local` and `data/test/frozen/$remote_id`.

| Level | Name | Directory | Summary covers |
|--|--|--|--|
| 0 | Entry point | `$root/$scope/` | Its test batches |
| 1 | Test batch | `$root/$scope/$test_batch/` | Its test suites |
| 2 | Test suite | `$root/$scope/$test_batch/$test_suite/` | Its test cases |
| 3 | Test case | `$root/$scope/$test_batch/$test_suite/$test_case/` | Its assertions |
| 4 | Assertion | A leaf file in the test-case directory | One assertion’s evidence |

For example:

```text
data/test/result/local/test/core/                  # entry point: test-core
├── summary.yml
└── core/                                         # batch
    ├── summary.yml
    └── utilities/                                # suite
        ├── summary.yml
        └── test_archive_partial_merge/           # case
            ├── summary.yml
            ├── assertion-001.txt
            └── assertion-002.txt
```

The assertion leaf files are the **source of truth**. Each higher-level summary is derived from the evidence below it, allowing the whole tree to be aggregated from case to entry point. The names `summary.yml` and `assertion-001.txt` illustrate the structure; their exact formats and naming rules remain to be specified.

For frozen results, Git tracks the evidence and its history. When local and upstream leaf changes conflict, they are resolved through Git’s normal merge process. Summaries are then regenerated from the resulting local working tree, including uncommitted additions, edits, and deletions.

`$scope` is `$subject/$action` or `$subject/$object/$action`; `test/core` illustrates the `test-core` entry point. Browser summaries follow the same scoped hierarchy; `test/browser` is an illustrative entry-point scope, not a claim that the action exists. For test archives, `local` and `$remote_id` identify the **system under test**, regardless of where the test runs.

The report-per-batch layout remains a proposed choice. The remote-instance row retains the domain-based layout from your version; its relationship to `$remote_id` and generated remote definitions remains to be settled.

&lt;/proposal-2026-12-01&gt;

&lt;proposal-2026-12-06&gt;

Current checkout mapping (do not rewrite the older archive sketch above until
accepted): Make pivot for `asc/core/test.sh` is `core-test`. Archive `$scope`
is now `core/test` (`ASC_TEST_SCOPE`). The older `test/core` → `test-core`
wording reflected the previous `asc/test/core.sh` entry point and should read
`core/test` → `core-test` once this proposal is accepted. Older
`…/test/core/…` trees remain compatibility paths per
`docs/specs/asc/test-archive.md`.

&lt;/proposal-2026-12-06&gt;

&lt;proposal-2026-11-30&gt;

**Current** means verified in the checkout or its producer; **proposed** means a target layout, not a claim that a writer uses it.

For proposed test paths, `$scope` is `$subject/$action` or `$subject/$object/$action`; the qualifier identifies the **system under test**, regardless of where the test runs. The contract and its status are documented in the [test archive specification](/home/paul/Documents/asc/docs/specs/asc/test-archive.md).

**Gaps**

1. **Test-result isolation and migration are still open.** The proposed local/remote layout needs writer and reader changes, a settled suite/slug encoding, migration handling, and collision checks. `local` is reserved, and remote IDs need validation before use as path components. See the [isolation plan](/home/paul/Documents/asc/docs/plans/2026/11/30-test-result-env-isolation.md).
2. **Frozen evidence is not yet generally trackable under the proposed tree.** The active `.gitignore` currently ignores frozen contents except the local README. Fresh installs and upgrades need separate checks: upgrades preserve the instance’s existing ignore file, so receiving an upstream copy does not itself activate new rules.
3. **Frozen fallback can mix systems under test.** Its current `$batch_slug.txt` path is unscoped. A frozen PASS is trusted only with `evidence: case-v1` and a matching case entry; that safeguard does not provide environment isolation.
4. **Browser summaries are outside the batch cutover.** They need either a follow-up alignment or a documented permanent exception.
5. **Report paths lack a defined producer and artifact contract.** The local README reserves a location, but it does not establish filenames, remote behavior, or generation.
6. **Host and instance examples remain design sketches.** The placeholder READMEs do not establish that the proposed YAML files are generated or consumed. The existing remote instance cache is a separate, flat `.sh` layout.

&lt;/proposal-2026-11-30&gt;

&lt;proposal-2026-12-01&gt;

The preceding test-archive gap descriptions predate the batch archive cutover.
The writer now uses a SUT-qualified root and a basename-plus-hash batch id;
the mother `.gitignore` makes the frozen tree trackable. Existing instances
must merge their own ignore rules on upgrade. Browser summaries and report
paths remain separate from the batch layout. See the
[test archive specification](docs/specs/asc/test-archive.md) for the current
contract and limitations.

&lt;/proposal-2026-12-01&gt;

&lt;proposal-2026-11-27&gt;

Label local and host-qualified frozen/report archive paths as proposed (README
placeholders; tests do not write the example files). Generated remote
definitions today are flat `data/instance/remote/<id>.sh`.

&lt;/proposal-2026-11-27&gt;

&lt;proposal-2026-11-30&gt;

Proposed frozen and live result examples (batch archives):
`data/test/frozen/local/$scope/$test_suite_or_slug/…`,
`data/test/frozen/$remote_id/$scope/$test_suite_or_slug/…`,
`data/test/result/local/$scope/$test_suite_or_slug/…`,
`data/test/result/$remote_id/$scope/$test_suite_or_slug/…`.
Same instance qualifier pattern as `data/db/dumps/local|…/$remote_id/…`.
Observed writer remains flat `data/test/result/$batch_slug/` until that plan
ships. Browser summaries (`data/test/result/$kind/$instance_id.txt`) are a
separate layout outside that cutover.

&lt;/proposal-2026-11-30&gt;

&lt;proposal-2026-12-01&gt;

The preceding flat-writer statement is historical: batch archives now use
`data/test/result/$sut/$scope/$batch/`. Browser summaries remain separate.
See [Test results](#test-results) for the current layout.

&lt;/proposal-2026-12-01&gt;

### ASC state files

```text
data/
  asc/
    active.sh                   ← discovery lists + ASC_INC (stamp-gated)
    active.tree.txt             ← Active files tree snapshot
    core.tree.txt               ← Active ASC core files tree snapshot
    execution.tree.txt          ← Includes mutable env vars, only actions and hooks implementations
    global.sh                   ← instance env (reinit / uninit)
    pivots.mk                   ← Make include (reinit / uninit)
```

### ASC cache : `data/asc/cache`

[Clear the ASC lookup cache](docs/how-to/asc/clear-asc-cache.md).

```text
data/
  asc/
    cache/
      core/
        stamp                   ← discovery inputs (not hook file bodies)
      hook/
        <canonical-key>.sh      ← hook lookup (bodies still sourced from disk)
      pivots.sh
      test-cases.sh
```

### Logs : `data/log`

TODO

- `logged-*` prefix ? (logged-thread, logged-batch...)
- stdout / stderr / both ?

&lt;proposal-2026-12-06&gt;

`log-wrap` selects a write hook via `WRITER` (default `fs` →
`asc/log/write.fs.hook.sh`). Optional `ASC_LOG_WRITER` applies only when
`WRITER` is unset or empty; an explicit `WRITER=fs` wins. The writer exports
`ASC_LOG_FILE` so composed `thread-wrap` records the real capture path.
`notice` keeps `HANDLER` / `LV` / `DEFAULT_VARIANTS` call-local; `error` still exports
them. Optional `ASC_NOTICE_HANDLER` / `ASC_ERROR_HANDLER` follow the same
explicit-wins precedence. Combined stdout+stderr per launch; no new sidecar
in the dated writer.

&lt;/proposal-2026-12-06&gt;

### Temporary files : `data/tmp`

TODO

## Tests

ASC tests are integrated in levels, and ASC core provides its own coverage :

- **entry point** (level 0) : the action itself, ex : `asc/core/test.sh` (`make core-test`).
- test **batch** (level 1) : discovers and run all `*.test.sh` files (the test suites) in given path, ex : `f_test_batch_exec 'asc/core/tests'` in `asc/test/core.hook.sh`.
- test **suite** (level 2) : a test suite is a file named like `$suite.test.sh` in the dir passed as argument to the `f_test_batch_exec()` function. It contains a series of test cases, with or without shunit2 optional oneTimeSetUp() and oneTimeTearDown() operations (opt-in).
- test **case** (level 3) : a single test case is a function named like `test_$case()`, ex : `test_asc_has_essential_globals()` in `asc/core/tests/bootstrap.test.sh`
- **assertions** (level 4) : individual calls to shunit2 functions like `assertFalse()` or `assertTrue()` inside test case functions (see `asc/vendor/shunit2/shunit2`).

&lt;proposal-2026-12-06&gt;

Archive `$scope` for this entry point is now `core/test` (`ASC_TEST_SCOPE`),
matching the action path. Older `…/test/core/…` archive trees stay read-only;
see `docs/specs/asc/test-archive.md`.

&lt;/proposal-2026-12-06&gt;

### Pre and post test suite execution (shunit2) functions

[Set up a shared test suite fixture](docs/how-to/asc/set-up-test-suite-fixture.md).

### Test results

&lt;proposal-2026-11-27&gt;

Test results are written under `data/test/result`. That tree is **Git-ignored**
in the mother (parent `/data` / nested rules); it is not a tracked archive of
unstable-branch status. Workflow may later change where results live; do not
assume commits pick up those files unless an ignore exception says so.

&lt;/proposal-2026-11-27&gt;

&lt;proposal-2026-11-30&gt;

Observed batch archive: `data/test/result/$batch_slug/` (gitignored);
`local/` is only a README placeholder. Proposed:
`data/test/result/local|$remote_id/$scope/$test_suite_or_slug/*` (gitignored)
and `data/test/frozen/local|$remote_id/$scope/$test_suite_or_slug/*`
(**trackable** frozen evidence — requires ignore-rule changes; upgrades must
merge the instance `.gitignore`). Not the same as the workflow table’s older
`$scope/$test_filename.md` sketch. Details:
[test-archive.md](docs/specs/asc/test-archive.md).

&lt;/proposal-2026-11-30&gt;

&lt;proposal-2026-12-01&gt;

The batch writer now stores live results under
`data/test/result/$sut/$scope/$batch/`, with a matching frozen lookup under
`data/test/frozen/`. `$sut` identifies the system under test relative to the
archive owner; `$scope` identifies the entry point; `$batch` combines the batch
directory basename and a hash of its path. A batch contains its output,
summary, suite states, and per-run case and assertion evidence. Partial reruns
replace the executed suite's generation while retaining other suites.

For example, the core batch has this shape (`$run_id` identifies an attempt):

```text
data/test/result/local/test/core/$batch/
├── output.txt
├── summary.yml
├── state/$suite
└── attempts/$run_id/$suite/$case/
    ├── case.yml
    └── assertion-NNNNNN.yml
```

Live results are ignored by the mother `.gitignore`; frozen evidence is
trackable there. Existing instances must merge the upstream ignore rules into
their own `.gitignore`. Browser summaries still use their separate
`data/test/result/$kind/$instance_id.txt` layout. The earlier flat-path
description above is historical. See the
[test archive specification](docs/specs/asc/test-archive.md) for the contract.

&lt;/proposal-2026-12-01&gt;

- Results `data/test/result`
- "Frozen" results `data/test/frozen`
- Reports `data/test/report`

## Code generation (builder extension)

ASC ships the `builder` core extension to orient and enforce certain implementations. It mainly provides 3 functions :

- str() : takes given string or template file path and prints the "hydrated" resulting string
- tpl() : (over)writes given file path based on given template and "(Yaml) hydration data file" (from the default `data/build/tpl` "docroot swap" path)
- gen() : (over)writes multiple files comprising a specifi design pattern

### Rendering : str()

TODO explain + include examples in DSL like : `tpl-render(docblock_example,foobar-toto)`

### Template instanciation : tpl()

The folder `data/build/tpl` acts as a "docroot swap", like overrides, but it is used to generate files from templates.

The matching is done by appending the desired file relative path from PROJECT_DOCROOT with the `data/build/tpl` prefix.

If we compare the builder template instanciation pattern with the overrides pattern :

|  | target path | matching path |
|--|-------------|---------------|
| Overrides | `asc/git/init.hook.sh` | `scripts/asc/override/git/init.hook.sh` |
| Builder templates | `scripts/asc/extend/foobar/toto.sh` | `data/build/tpl/scripts/asc/extend/foobar/toto.sh.yml` |

&lt;proposal-2026-12-10&gt;

The override example above uses `scripts/asc/override/asc/git/init.hook.sh`.

&lt;/proposal-2026-12-10&gt;

In the example above, running :

```sh
make tpl asc/extensions/builder/subject/action.tpl.sh scripts/asc/extend/foobar/toto.sh
```

Will generate (overwrite) file `scripts/asc/extend/foobar/toto.sh`from the template file `asc/extensions/builder/subject/action.tpl.sh` using (by default) the "docroot swapped" hydration data from `data/build/tpl/scripts/asc/extend/foobar/toto.sh.yml`.

That Yaml file provides the values used to hydrate the template, and the variables parsing works like the PROJECT_DOCROOT `env.yml` (+ optional variants) file(s).

In our example, the template file contains :

```txt
#!/usr/bin/env bash

##
# {{ docblock }}
#
# @example
#   {{ example }}
#

{{ slot }}

```

Providing a "(Yaml) hydration data file" like :

```yml
docblock: Foobar Toto docblock lines go here.
example: tpl-render(docblock_example,foobar-toto)
slot: 'echo "Hello world"'
```

Would generate the file `scripts/asc/extend/foobar/toto.sh` with contents :

```sh
#!/usr/bin/env bash

##
# Foobar Toto docblock lines go here.
#
# @example
#   make foobar-toto
#   # Or :
#   scripts/asc/extend/foobar/toto.sh
#

echo "Hello world"

```

### Design patterns instanciation : gen()

It's almost the same as tpl() but it generates more than one file :

```sh
make gen data/build/pattern/2026/12/06/14.33.23.1234-foobar.gen.yml
```

Thanks to a custom Yaml syntax :

```yml
scripts:
  asc:
    extend:
      foobar:
        baz.sh: asc/extensions/builder/subject/action.tpl.sh
        toto.sh: asc/extensions/builder/subject/action.tpl.sh
```

In the example above, the following hydration data files must already exist (must be prepared beforehand) :

- `data/build/tpl/scripts/asc/extend/foobar/baz.sh.yml`
- `data/build/tpl/scripts/asc/extend/foobar/toto.sh.yml`

## Locks

Locks can target folders or files for write-protection, including other data sidecars paths, or even entry points.

- file lock = prevent modification in given file
- folder lock = prevent modification in given folder
- thread lock = prevent any new launch of same thread = thread-wrapped operation
- test lock = prevent any new launch of same test

Like `data/build/tpl`, the data sidecar folder `data/lock` acts as a "docroot swap".

The matching is done by appending the desired relative path from PROJECT_DOCROOT with the `data/lock` prefix.

If we compare with the builder template instanciation pattern :

|  | target path | lock path |
|--|-------------|---------------|
| Builder templates | `scripts/asc/extend/foobar/toto.sh` | `data/build/tpl/scripts/asc/extend/foobar/toto.sh.yml` |
| Folder lock | `scripts/asc/extend/foobar` | `data/lock/scripts/asc/extend/foobar.lock.yml` |
| File lock | `scripts/asc/extend/foobar/toto.sh` | `data/lock/scripts/asc/extend/foobar/toto.sh.lock.yml` |
| Thread lock | `data/thread/instance/build.yml` | `data/lock/data/thread/instance/build.yml.lock.yml` |
| Test batch lock | `asc/core/tests` | `data/lock/asc/core/tests.lock.yml` |
| Test suite lock | `asc/core/tests/autoload.test.sh` | `data/lock/asc/core/tests/autoload.test.sh.lock.yml` |

&lt;proposal-2026-12-06&gt;

Align lock path examples with the distributed `data/lock/README.md` sidecar
(installer ships that file; suffixes there are `.yml`, not `.lock.yml`):

|  | target path | matching path |
|--|-------------|---------------|
| Builder templates | `scripts/asc/extend/foobar/toto.sh` | `data/build/tpl/scripts/asc/extend/foobar/toto.sh.yml` |
| Folder lock | `scripts/asc/extend/foobar` | `data/lock/scripts/asc/extend/foobar.yml` |
| File lock | `scripts/asc/extend/foobar/toto.sh` | `data/lock/scripts/asc/extend/foobar/toto.sh.yml` |

Keep thread and test-batch rows only after the lock implementation confirms
those target shapes.

&lt;/proposal-2026-12-06&gt;

## ASC concepts

TODO Task-oriented vs Knowledge-oriented as an abstract core binarism "namespace squatting" opportunity (implementable by extensions like ollaya).

### General notes

Unless explicitly stated, everything always **must** run from `$PROJECT_DOCROOT`, which is the folder where every project instance using ASC is installed locally (on the host used to work on - or run - the project).

In this README, the `$` prefix always means the following :

- `$subject` : any *active dir* folder representing an ASC *subject*.
- `$object` subfolders are almost identical, but they only support `$action` scripts (**not** hook implementations).
- `$action` are (Bash) shell script files placed in *active dirs* or `$object` subfolders.
- `$extension` are folders containing *active dirs* representing **enabled** extensions only.

### Vendor (= third-party) libs

Vendor libs should generally not be added into ASC project instances repositories. Exceptions live inside ASC core dir `asc/vendor` and exist to support ASC tests (`asc/vendor/shunit2`), minimal bash Yaml support (`asc/vendor/bash-yaml`) and pdf docs generation (`asc/vendor/katex`, `asc/vendor/mermaid.esm.min.mjs`). The recommended way to deal with dependencies is to delegate their setup to tools like pipx, uv, pnpm, cargo, appimage, snap, apt, or even apt, or simply docker and/or docker compose.

### Genericity (scale)

Two axes. This list is **kind**. Lookup lists later (extension points, active dirs, collisions) are **which file wins** — not this scale. `$object` is nesting, not a rung. **Kernel** means the five always-sourced includes, not Core.

1. **Core** = "generic" implementations that are systematically relevant across all projects using ASC (some of which - the core extensions themselves - are opt-in),
1. **Extensions** = namespaced bundles of actions by subjects and/or objects (including contrib, as in the Drupal ecosystem),
1. **Overrides** = file replacements of implementations provided by core and/or extensions (swap a path under `scripts/asc/override/`),
1. **Specifics** = implementations with low or no potential for reuse outside the current project ASC is used for.

#### Core

**Core** implementations include :

- Whatever ASC needs to work the way it does (low-level implementations like globals, shell scripts auto includes, hooks implementations discovery and conflicts resolution, instance and host-related implementations, etc.),
- Wrappers around common shell utilities (threads, logs, cronjobs, etc.),
- Minimal shell-based tests (using `asc/vendor/shunit2`),
- Generic utilities (a few basic shell scripting utilities - arrays, strings, filesystem-related, ssh-related, templating-related, git-related, yml-related - see `asc/vendor/bash-yaml`, etc.),
- A few opt-in extensions :
    - `asc/extensions/agent` : wraps and chains LLMs prompts (with pre- and post- process hooks), and provides generic abstractions to manage things like `SKILL.md` (see [pi](https://github.com/earendil-works/pi)) / `CLAUDE.md` / Cursor rules
    - `asc/extensions/builder` : minimalist ASC "clean" code generator
    - `asc/extensions/compose` : default Docker compose - related implementations
    - `asc/extensions/cron` : generic abstract placeholders for cron-related operations
    - `asc/extensions/db` : generic abstract placeholders (hooks) for database-related operations
    - `asc/extensions/file_registry` : minimalist local file-based key/value store (supports host-level and instance-level scopes). Host scope defaults to `$HOME/.local/state/asc/registry`.
    - `asc/extensions/hardware` : generic abstract placeholders (hooks) for detecting hardware and actions related to firmware, drivers, etc.
    - `asc/extensions/interaction` : generic abstract placeholders (hooks) for interaction-related operations (like triggering input devices actions - e.g. mouse, keyboard, touch events, etc.)
    - `asc/extensions/memory` : generic abstract placeholders (hooks) for memory-related operations (like : find out if and where something is stored, using which storage, etc.)
    - `asc/extensions/remote` : default implementations related to remote communication (ssh, etc)
    - `asc/extensions/remote_asc` : implementations related to remote ASC project instances (sync, init)
    - `asc/extensions/remote_db` : implementations related to remote ASC project instances (DB helpers)
    - `asc/extensions/software` : default implementations for managing software - usually dependencies, i.e. : updates, configuration, (un)installation, etc. (but hardware-specific software should reside in the hardware subject)

#### Extensions

An **extension** is a namespaced bundle under one of these folders (lookup order). `./asc/$subject` is Core. `scripts/asc/extend` is Specifics.

1. `./asc/extensions` — Core, opt-in
1. `./scripts/asc/contrib/asc` — Extension (ASC contrib)
1. `./scripts/asc/contrib/$vendor` — Extension (vendor contrib)

The default extensions provided by the main ASC repo are all *disabled* by default, except for `asc/extensions/file_registry`.

##### Enabling and disabling extensions

- [Enable or disable an ASC extension](docs/how-to/asc/enable-or-disable-extension.md)
- [List ASC extensions](docs/how-to/asc/list-extensions.md)

#### Overrides

An override replaces a file after ASC selects it under `asc/`. To create its
counterpart, replace the leading `asc/` with `scripts/asc/override/`. This
applies to autoloaded includes (`*.inc.sh` and `*.opt-inc.sh`), implementations
selected by `hook` and `hook_ms`, and global declarations selected during
aggregation.

&lt;proposal-2026-12-10&gt;

Prefix the complete project-relative path with `scripts/asc/override/` to
create its counterpart, retaining `asc/`.

&lt;/proposal-2026-12-10&gt;

[Override a regular ASC hook](docs/how-to/asc/override-asc-hook.md).

This overriding mechanism is not to be confused with :

- `env.yml` files : see *env vars*
- `compose.override*.yml` : see (docker) *compose* extension

#### Project-specific implementations

For anything that has low or no reuse potential outside the current project, we can use custom *active dirs* placed in `./scripts/asc/extend`.

### Bootstrap (ASC-bootstrapped context)

A *bootstrapped* context is any shell context that has sourced `asc/bootstrap.sh`.

Sourcing the ASC bootstrap file loads *env vars* and Bash functions in the current *shell scope*, depending on "auto" (= "eager" = files using the `*.inc.sh` double extension), or "lazy" (= files using the `*.opt-inc.sh` double extension) loading of Bash shell script includes *corresponding to the entry point used*.

#### Initial (= cold) VS initialized (= warm) VS "out of sync" (= stale) contexts

There are 3 kinds of bootstrapped contexts :

1. when a project instance is not initialized yet (i.e. before `make init` = `asc/instance/init.sh` has run, also called during `reinit` and/or `setup`),
1. after initialization has run (usually once in a local project instance),
1. and after initialization has run but with some changes that make the cached files outdated (e.g. when some env vars change, or when a new extension is added or removed, etc).

**Initial (= cold)** state is the "out of the box" state (or after `make uninit`). In this state, none of the files above have been generated yet. See `Makefile` and `asc/make/default.mk` to see the default `make` entries that will work in this state (notably `init`, `setup`, and `globals-lp`). If the optional `scripts/asc/extend/custom.mk` file exists, the entries it contains will also work out of the box, before instance (re)init or setup has run.

**Initialized (= warm)** means the generated files listed above exist and correctly match the current local project instance state. The bootstrap runs faster because there is no need for the core discovery mechanisms to run (they just get sourced where appropriate). The hook cache progressively gets more and more complete, i.e. : if any hook call does not yet have a corresponding cache file, the corresponding discovery process runs once and generates the missing cache file.

**"Out of sync" (= stale)** means some or all of the generated files listed above do not correctly match the state of the local project instance discoverable files, `env.yml` files, etc. Running `make reinit` ensures the generated files are in sync again after any impacting modification. The `data/asc/cache/core/stamp` file informs wether something has changed and warrants to reinit the local project instance.

#### Always (= eager) VS conditionally (= lazy) sourced includes

Typical ASC use cases aren't complex or "big" *by design*, but its extensibility mechanisms may easily load relatively big amounts of bash code, potentially mostly unused. That is why there are 2 types of automatic scripts sourcing :

1. **Eager** : all the files using the `*.inc.sh` double extension whose filename matches the parent dir name in *active dirs* and *extension points* (e.g. `asc/instance/instance.inc.sh`, `asc/extensions/compose/compose.inc.sh`, etc) are always loaded. They contain functions that are shared in every bootstrapped context.
1. **Lazy** : files using the `*.opt-inc.sh` double extension are conditionally loaded depending on where the ASC bootstrap include is sourced. This convention allows to load less potentially unused code on every bootstrapped context. This *lazy sourcing* is either based on :
    1. an entry point's `$subject` (= script's parent dir name) and `$action` (= script's file name),
    1. or on a cached hook call.

##### Exceptions

`asc/core/utils.inc.sh` acts like a hub file for other, hardcoded, "pivot" opportunist file and dir names and paths. The filesystem path itself may tell a story in a self-explainable way. That is the pursuit and overall idea of the "synonyms - tokens" gap filling in human - agent communication. Generally, there are no other rules other that what is set in stone in this exclusively human-written root README file of the project.

That is an invitation to get creative. There's a lot of space to explore. This is fundamentally a fun garage project.

`asc/core/utils/` is not a caller dir and has no `*.hook.sh`, so a `*.opt-inc.sh` there is never auto-derived; callers must `.` it.

##### Recap

Here are a few examples to illustrate how this works :

| Bootstrapping context | Type | File | Sourced | Why |
|-----------------------|------|------|---------|-----|
| (any) | eager | `asc/host/host.inc.sh` | ✅ yes | `asc/host` is an *active dir* and `host.inc.sh` matches its name |
| (any) | eager | `asc/extensions/compose/compose.inc.sh` | ✅ yes | `asc/extensions/compose` is an *extension point* and `compose.inc.sh` matches its name |
| (any) | eager | `asc/core/utils/fs.manual-inc.sh` | ✅ yes | The hardcoded kernel "hub" include file `utils.manual-inc.sh` always includes it ; it is not "autoloaded". |
| (any) | manual | `asc/core/utils/fs_compression.manual-inc.sh` | ❌ not unless a caller manually sources it | not a name match, not caller-dir |
| `make remote-db-sync-to` | subject-lazy | `asc/extensions/remote_asc/remote/remote.opt-inc.sh` (when present) or the subject-level include bootstrap resolves for `$ext/remote/db/sync_to.sh` | ✅ when wired | 3-level `$subject/$object/$action` → subject `remote` under `remote_asc`. |
| `make git-write-hooks` | subject-lazy | `asc/extensions/remote_asc/remote_asc/db/db.opt-inc.sh` | ❌ no | Wrong caller. Caller opt-inc only looks next to `BASH_SOURCE[1]`. |

&lt;proposal-2026-11-27&gt;

The lazy-include rows above replace the deleted
`asc/extensions/remote_instance/…` paths. Until subject-level wiring for
`remote-db-*` lands, treat the “✅ when wired” cell as the intended lookup,
not a claim that every checkout already sources `db.opt-inc.sh` automatically.

&lt;/proposal-2026-11-27&gt;

&lt;proposal-2026-11-28&gt;

The three `remote-db-*` actions load their shared `remote/db/db.opt-inc.sh`
explicitly after bootstrap. The generic subject-level lookup is separate
from this wiring. See the
[remote DB loading record](docs/plans/2026/11/27-remote-db-action-loading.md).

&lt;/proposal-2026-11-28&gt;

### State

This is the detailed overview of the transitions between the following states that determine the bootstrap context discussed above :

- initial : **cold**
- initialized : **warm**
- out of sync : **stale**

#### Cold → Warm : the initialization process

This describes what happens during the (instance) **init** = `make init` action is triggered, which also get called during (instance) **setup** = `make setup`.

The "warming" process runs the following operations in that order :

1. generate `data/asc/active.sh` and `data/asc/cache/core/stamp` : discovered **enabled** *extensions* and *active dirs* (before `globals.sh` exists),
1. generate `data/asc/globals.sh` : discovered readonly global env vars (declared in files like `env.yml` and `global.vars.sh`),
1. generate `data/asc/pivots.mk` and `data/asc/cache/pivots.sh` : discovered entry points (= actions) mapped as `make` entries,
1. call `hook -p 'pre' -a 'init'` (*any* subject can implement that hook)
1. call `hook -a 'init' -v 'STACK_VERSION PROVISION_USING HOST_TYPE INSTANCE_TYPE'` (*any* subject can implement that hook)
1. call `hook -s "$subjects instance" -a 'ensure_dirs_exist'` : this is specifically designed to allow extensions create any dirs that are gitignored but required for applications in the local project instance stack to function
1. call `f_instance_set_permissions` reinitializes all project instance files permissions
1. `hook -p 'post' -a 'init'` : includes the generation of a bunch of hardcoded pre-warmed `data/asc/cache/hook/*.sh` cache files.

#### Stale → Warm : drift re-alignment

[Reinitialize the ASC instance](docs/how-to/asc/reinitialize-instance.md).

Specific individual steps may be separately run :

- TODO only reinit env vars
- TODO only rebuild hook cache

Some convenience entry points exist for tasks that usually run together, like `make rere` = `make reinit` then `make restart`.

#### (any state) → Cold

[Uninitialize the ASC instance](docs/how-to/asc/uninitialize-instance.md).

#### Interdependence

TODO document chicken and egg problems like `asc/instance/switch_stack_version.sh` (why it exists)

### Extension Point

An **extension point** (noted "ext.point" in the *File structure* section, or `$extension`, or just `$ext`) designates folders containing *active dir(s)* (see below). It's possible to exclude some sub-folders from the detection mechanism (during *(re)init*) using `.asc_subjects_ignore` files, which are essentially `.gitignore` files for ASC discovery.

&lt;proposal-2026-09-22&gt;

`.asc_subjects_ignore` = names that must **not** become subjects. Do **not** add `$subject/.asc_extensions` (positive nest list never loaded; superseded by `$subject/$object/$action`). See [22-deprecate-subject-asc-extensions.md](docs/plans/2026/09/22-deprecate-subject-asc-extensions.md).

&lt;/proposal-2026-09-22&gt;

**List of extension points** (lookup order, Core → Extension → Specifics) :

1. `./asc` — Core
1. `./asc/extensions/$extension` (ex: `asc/extensions/compose`) — Core, opt-in
1. `./scripts/asc/contrib/asc/$extension` (ex: `scripts/asc/contrib/asc/tesseract`) — Extension
1. `./scripts/asc/contrib/$vendor/$extension` — Extension
1. `./scripts/asc/extend` — Specifics

### Active Dir

An *active dir* is a folder where files following the naming conventions below allow things like :

- auto (= eager = files using the `*.inc.sh` double extension), or lazy (= files using the `*.opt-inc.sh` double extension) loading (= sourcing) of bash shell script includes in ASC-bootstrapped contexts,
- global env vars definitions,
- hook implementations (with variants), including yaml files, python scripts, etc.

These folders are automatically discovered during instance init (and setup). The implementations they contain depend on things like :

- which **extensions** are enabled (using `.gitignore`-like declarations, see `.asc_subjects_ignore` files),
- which **env vars values** are set,
- which **lookup** rung (= "specificity level") the contained implementations have - this determines conflicted "winners",
- and whether they relate to a `$subject` or an `$object` (by subject) given the **entry point** (= `$action`) used.

So, in essence :

> an *active dir* is any `$subject` dir (core, enabled extension, or project-specific).

NB : an additional `$object` subdir may be used for regrouping actions (see _actions_).

**List of active dirs** in lookup order (= most "generic" to most "specific"), i.e. roughly Core → Contrib → Project-specific :

| Rung (~ "specificity level") | Active dir | Example | Meant for |
|------------------------------|------------|---------|-----------|
| 0 | `./asc/$subject/` | `asc/host` | core, low-level, "kernel" |
| 0 (bis) | `./asc/extensions/$extension/$subject/` | `asc/extensions/compose/service` | opt-in core "low-level" generic extensions, "abstract" entry points (= pivots) |
| 1 | `./scripts/asc/contrib/asc/$extension/$subject/` | `scripts/asc/contrib/asc/tesseract/recognize` | opt-in core "concrete", (vendor-, software-, tool-)specific extensions |
| 2 | `./scripts/asc/contrib/$vendor/$extension/$subject/` | (no example yet) | reusable implementations, potentially third-party (contributed) |
| 3 | `./scripts/asc/extend/$subject/` | (this is the ASC "mother" repo, so no project-specific example here) | Project-specific implementations |
| 4 | `./` (project root dir) | `env.yml` | Current project "root" dir is where really prominent things / high impact implementations live (i.e. files like .gitignore, .env, compose.yml, etc.) |

NB : the level 4 rung is not a real active dir, but it is included in the same scale because it can contain some hooks implementations (when the hook call uses the `-r` argument).

### Actions = (make) _Entry points_

ASC actions are any shell scripts placed in *active dirs* with a file name :

- using the `*.sh` extension
- not beginning with a dot
- not using any double extension

There are 2 nesting levels supported for *entry points* (or *actions*) :

- `$subject` / `$action` (ex: `service-run` → `asc/extensions/compose/service/run.sh`)
- `$subject` / `$object` / `$action` (ex: `host-dependency-install` → `asc/host/dependency/install.sh`)

Note that `$object` dirs do not support hook implementations. They are a convenience extra nesting level for grouping *actions* only, otherwise the possible lookup paths list for hooks could get too big.

### Environment variables (*env vars*)

_Env vars_ are (Bash) shell variables containing values that are either :

1. **readonly globals** declared using the `global` bash function that ASC provides, see `asc/core/global.opt-inc.sh` (generated readonly *constants*) ;
1. or **calling-scope mutables** - as in any "normal" shell script.

They aren't the same thing as variables only used inside the scope of a bash function. In these cases, they must be declared as `local` variables, and they must follow the naming conventions detailed below.

On init, *globals* are written to:

- `.env` — Makefile and other tools (like Docker compose)
- `data/asc/globals.sh` — sourced every bootstrap

Mutables (`DB_*`, `REMOTE_INSTANCE_*`, …) are **not** written by `u_global_write`; hooks/loaders set them mid-run.

#### Declaring globals (= constants)

[Declare an ASC global](docs/how-to/asc/declare-global.md).

Here's the list of `env.yml` variants lookup paths available for later files to replace values if needed :

```text
env.$INSTANCE_TYPE.yml
env.$STACK_VERSION.yml
env.$HOST_TYPE.$INSTANCE_TYPE.yml
env.$STACK_VERSION.$HOST_TYPE.yml
env.$STACK_VERSION.$INSTANCE_TYPE.yml
env.$STACK_VERSION.$HOST_TYPE.$INSTANCE_TYPE.yml
```

In the list above, in case of collision, the last file "wins". Ex :

- `env.yml` declares `STACK_VERSION='foobar-2025'`
- `env.local.dev.yml` declares `STACK_VERSION='foobar-2026'`

Result : any "local dev" project instance gets the `foobar-2026` stack. The rest (e.g. `remote` instances, or `prod` local instances, etc.) still stay on the `foobar-2025` stack.

[Switch the active stack version](docs/how-to/asc/switch-stack-version.md).

#### Interactive terminal prompts during (instance) init

- [Control initialization prompts](docs/how-to/asc/declare-global.md#control-initialization-prompts)
- [Append values to an ASC global](docs/how-to/asc/append-global-values.md)
- [List global lookup paths](docs/how-to/asc/list-global-lookup-paths.md)

The declarations found in `env.yml` take precedence over `global.vars.sh`, as they get loaded last during the aggregation process.

#### Git-ignored, "private" _globals_

[Set private globals for a local instance](docs/how-to/asc/set-private-globals.md).

If needed, additional lookup paths are available in order to replace values in the same way as for the `env.yml` file :

```txt
.env-local.$HOST_TYPE.yml
.env-local.$INSTANCE_TYPE.yml
.env-local.$STACK_VERSION.yml
.env-local.$HOST_TYPE.$INSTANCE_TYPE.yml
.env-local.$STACK_VERSION.$HOST_TYPE.yml
.env-local.$STACK_VERSION.$INSTANCE_TYPE.yml
.env-local.$STACK_VERSION.$HOST_TYPE.$INSTANCE_TYPE.yml
```

### Hooks (and variants)

The `hook` function triggers an "event", optionally filtered by **subject(s)**, **action(s)**, **prefix**, and **variant(s)**. It will source all file located in active dirs that match its arguments.

Variants are **combinatory**. They can be *any bash variable* present in the calling scope.

For example, when `PROVISION_USING='compose'` and `INSTANCE_TYPE='dev'`, calling :

```sh
hook -s 'my_subject' -a 'my_action' -v 'PROVISION_USING INSTANCE_TYPE'
```
... will source all of the following bash script files (any that exists) in any *extension point*, here noted `*` :

- `*/my_subject/my_action.hook.sh`
- `*/my_subject/my_action.compose.hook.sh`
- `*/my_subject/my_action.compose.dev.hook.sh`
- `*/my_subject/my_action.dev.hook.sh`

The paths above are all relative to active dirs.

Also note that each argument (except *prefix*) accepts several values by using a space to separate them. E.g. :

```sh
hook -s 'stack service instance app' -a 'start'
```

NB : there is a cache warmup that runs after every "instance init" action, where a bunch of hooks get dry-run in order to pre-generate some usual hook calls in cache. See `asc/instance/post_init.hook.sh`

Here are a few examples. All paths are relative to active dirs, noted `*` below :

```sh
# 1. Providing a single action :
# (given INSTANCE_TYPE='prod')
hook -a 'bootstrap'
# Yields the following lookup paths (ALL includes found are sourced) :
# - */$subject/bootstrap.hook.sh
# - */$subject/bootstrap.prod.hook.sh

# 2. When providing an action + a filter by subject :
# (given INSTANCE_TYPE='prod')
hook -s 'stack' -a 'init'
# Yields the following lookup paths (ALL includes found are sourced) :
# - */stack/init.hook.sh
# - */stack/init.prod.hook.sh

# 3. When providing an action + a filter by 1 or several subjects + 1 or several
# variants filter :
# (given INSTANCE_TYPE='dev' and HOST_TYPE='local')
hook -s 'stack' -a 'init' -v 'HOST_TYPE INSTANCE_TYPE'
# Yields the following lookup paths (ALL includes found are sourced) :
# - */stack/init.hook.sh
# - */stack/init.local.hook.sh
# - */stack/init.local.dev.hook.sh
# - */stack/init.dev.hook.sh

# 4. Extensions filter (-e) :
# (given INSTANCE_TYPE='prod')
hook -e 'foobar' -a 'toto'
# Yields the following lookup paths (ALL includes found are sourced) :
# - asc/extensions/foobar/$subject/toto.hook.sh
# - asc/extensions/foobar/$subject/toto.prod.hook.sh
# - scripts/extensions/asc/foobar/$subject/toto.hook.sh
# - scripts/extensions/asc/foobar/$subject/toto.prod.hook.sh
# - scripts/extensions/contrib/foobar/$subject/toto.hook.sh
# - scripts/extensions/contrib/foobar/$subject/toto.prod.hook.sh

# 5. Prefixes filter (-p) are exclusive by default, which means pure actions are
#   not included. Ex :
# (given INSTANCE_TYPE='prod')
hook -a 'bootstrap' -p 'pre'
# Yields the following lookup paths (ALL includes found are sourced) :
# - */$subject/pre_bootstrap.hook.sh
# - */$subject/pre_bootstrap.prod.hook.sh

# 6. Project root dir additional lookup (-r) with custom extension filter (-c) :
# (given HOST_TYPE='local' and INSTANCE_TYPE='dev')
hook -s 'instance' -a 'env' -c 'yml' -v 'HOST_TYPE INSTANCE_TYPE' -t -r
# Yields the following lookup paths (not sourcing matches because -t flag) :
# - */instance/env.yml
# - */instance/env.local.yml
# - */instance/env.local.dev.yml
# - */instance/env.dev.yml
# - env.yml
# - env.local.yml
# - env.local.dev.yml
# - env.dev.yml
```

[Preview hook lookup paths for a semver variant](docs/how-to/asc/preview-hook-lookup.md).

#### Most specific hooks (`hook_ms()`) lookup and collisions

TODO include `hook_ms()` explanation + score-based specificity calculations example.

### Hosts

TODO

### (Projet) Instance(s)

TODO local vs remote

&lt;proposal-2026-11-27&gt;

Remote instance declarations use a `remote_instances` YAML hook (most specific
`remote_instances*.yml` via `hook_ms`). The working shape is documented on
`f_remote_instances_setup` in `asc/extensions/remote/remote.inc.sh`. Shortened
example (`remote_instances.local.yml`):

```yml
includes:
  common:
    ssh:
      user: paul
      exec_prefix: '[ -f ~/.bashrc ] && . ~/.bashrc ;'
  app:
    docroot: /var/www/app

dev:
  includes: common app
  host: 1.2.3.4
  domain: dev.example.com

prod:
  includes: common app
  host: 5.6.7.8
  domain: example.com
```

`includes` merges named blocks into each remote id. Refresh means
`f_remote_instances_setup` regenerates `data/instance/remote/<id>.sh` from that
YAML — also reached by `make remote-definitions-update` and by the remote
post-init hook when that hook is discoverable. A destination is owned only when
it is a non-symlink regular file containing the exact line
`# ASC generated remote instance`. Refresh replaces owned definitions and leaves
every other file in that directory in place. If a destination already exists and
is not owned, refresh stops before the purge, reports that path, removes
`data/instance/remote_ids.sh`, and leaves `data/instance/remote_refresh_failed`.
Load and enumeration fail while that marker remains. A refresh that finds no
YAML match purges owned definitions only and then clears the marker.

The previous stack-style `front` / `api` / `hostname` tree under this heading
was not a working instance contract.

&lt;/proposal-2026-11-27&gt;

### ASC discovery recap

In the following list, `$ext` means any one of these extension points (paths) :

- the `./asc` dir : core, low-level, "kernel"
- any dir inside `./asc/extensions` : opt-in core "low-level" generic extensions, "abstract" entry points (= pivots)
- any dir inside `./scripts/asc/contrib/asc` : opt-in core "concrete", (vendor-, software-, tool-)specific extensions
- any dir inside `./scripts/asc/contrib/$vendor` : reusable implementations, potentially third-party (contributed)
- and finally, `$ext` can also be the `./scripts/asc/extend` dir itself (Project-specific implementations)

The following naming conventions will get automatically discovered :

- ✅ `$ext/$subject/$action.sh` = (action) script = entry point = pivot
- ✅ `$ext/$subject/$object/$action.sh` = entry points = pivots *regrouped* (by object)
- ✅ `$ext/$subject/global.vars.sh` = constants declarations
- ✅ `$ext/$subject/*.hook.sh` = (default) hook implementations

But not :

- ❌ `$ext/$subject/$object/global.vars.sh`
- ❌ `$ext/$subject/$object/*.hook.sh`

Also, there are cases where hook calls may specify any file extensions, like :

```sh
hook_ms 'dry-run' -s 'stack' -a 'compose' -c 'yml' -v 'DC_YML_VARIANTS' -t
hook_ms 'dry-run' -s 'stack' -a 'compose.override' -c 'yml' -v 'DC_YML_VARIANTS' -t
```

... which would discover the most-specific match among files like :

- `$ext/stack/compose.yml`
- `$ext/stack/compose.override.local.dev.yml`
- etc.

### ASC domain-specific language : *DSL* syntax

TODO refactor in progress, see :

- [`docs/asc/dsl.md`](docs/asc/dsl.md)
- [`docs/ideas/2026/11/28-rust-action-runner.md`](docs/ideas/2026/11/28-rust-action-runner.md)

## Naming convention

### File names

In any ASC-active

- Bash shell includes auto-loaded in ASC-bootstrapped contexts use the double extension `*.inc.sh`
- Lazy-loaded bash shell includes use the double extension `*.opt-inc.sh`

### Coding style

- Function names are prefixed by `f_` (exceptions: global, hook, hookms, tpl)
- Variables storing *positional* argument values are prefixed by `p_`
- Variables storing *options* values are prefixed by `o_`
- Variables storing *boolean* options are prefixed by `b_`
- Variables storing *arrays* use the `_arr` suffix
- Variables storing *associative arrays* use the `_dict` suffix

## Usage / Getting started

### Prerequisites

- Bash **4+** (macOS: install a modern bash via Homebrew and set it as your shell if needed)
- Git
- An existing or new project directory
- [optional] Remote host with Bash 4+ over SSH
- [optional] GNU make

Disclaimer: ASC is primarily tested on Debian-based Linux.

### Placement

Two common layouts:

1. Single “monolithic” repo for the whole project
2. Application code in a separate Git repo (default assumption in this repo’s `.gitignore`)

ASC core (`asc/`) may sit inside the app (same docroot), in a parent “dev stack” repo (usual), or elsewhere on the host. App paths are typically declared per `ASC_APPS` entry (e.g. `SITE_DOCROOT`) via `env.yml`. **All** ASC scripts and `make` targets must be run from `$PROJECT_DOCROOT`.

### Step by step

1. Copy this repo’s files into the chosen docroot (or clone and use as the stack root).
2. Review [`.gitignore`](.gitignore) and adapt it.
3. Enable or disable extensions: edit `.asc_extensions_ignore` (delete a line to **enable** that extension).
4. Copy [`SPECIMEN.env.yml`](SPECIMEN.env.yml) → `env.yml` and edit. Settings that **do not vary** much between instance types belong here (stack version, apps, paths). Use gitignored `.env-local.yml` for machine-private instance env.
5. Optionally implement project-specific things under `scripts/asc/extend/` and overrides (= swap) under `scripts/asc/override/`.
6. Run **instance setup**:

```sh
make setup
# Or:
asc/instance/setup.sh
```

Setup runs, in order:

1. **instance init** — write globals (`.env`, `data/asc/globals.sh`), generate `data/asc/pivots.mk`, optional git hooks, caches
2. **instance start** — start services if hooks implement them
3. **stage2 / post setup hooks** — e.g. create DBs, import dumps, vendor install (extension-defined)

If globals are already `readonly` in the current shell, use a new terminal or `make reinit` instead of `setup` for the init step.

### Setup parameters

From [`asc/instance/setup.sh`](asc/instance/setup.sh):

| Param | Global | Default |
|-------|--------|---------|
| 1 | `INSTANCE_TYPE` | `dev` |
| 2 | `HOST_TYPE` | `local` |
| 3 | `STACK_VERSION` | empty (falls back to global default `v1` on init) |
| 4 | `PROVISION_USING` | `asc` |

Examples:

```sh
make setup
make setup prod
make setup prod remote myproject-2026 compose
```

### Project stack "lifecycle" entry points

This applies to projects using ASC with Docker compose (or any tool(s) sharing the same kind of mechanics).

- [Apply changes to a running Compose stack](docs/how-to/asc/apply-compose-stack-changes.md)
- [Rebuild a Compose stack after editing a Dockerfile](docs/how-to/asc/rebuild-compose-stack.md)

## File structure

Paths are relative to `$PROJECT_DOCROOT`; two spaces indent each level and `/`
marks a directory. At each level, directories precede files; dot-prefixed names
come first in each group, followed by case-insensitive alphabetical order.
Dollar-prefixed patterns describe layouts that can vary by instance, including
optional paths, generated state, and working files. See the
variable legend below and the [active tree snapshots](docs/how-to/asc/write-active-tree-snapshots.md) for the current checkout.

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
    write_hooks.sh
  host/                                   ← host provision, registry, vitals
  instance/                               ← core unprefixed entry points (generic init, setup, etc)
    tree/
      write.sh
    $git_operation.sh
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
  test/                                   ← shunit2 low-level tests suite
    core/
      $suite.test.sh
    core.hook.sh
    core.sh
    result.archive.hook.sh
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

&lt;proposal-2026-12-06&gt;

Replace the stale `asc/test/core.sh` + `asc/test/core/` subtree above with the
paths that exist now, and add the lock / builder data sidecars the installer
ships:

```txt
  core/                                   ← low-level, "kernel" functions & utilities
    …
    install.sh
    test.sh                               ← make core-test
    tests/                                ← core batch suites (*.test.sh)
      $suite.test.sh
    …
  test/                                   ← shared harness (hooks, includes, helpers)
    core.hook.sh                          ← runs f_test_batch_exec 'asc/core/tests'
    result.archive.hook.sh
    test.opt-inc.sh
    test_results.opt-inc.sh
data/
  build/                                  ← builder hydration / pattern sidecars
    pattern/
      README.md
    tpl/
      README.md
  lock/                                   ← lock docroot-swap sidecar
    README.md
```

Hook remains `asc/test/core.hook.sh`; archive scope for new runs is `core/test`.

&lt;/proposal-2026-12-06&gt;

&lt;proposal-2026-12-03&gt;

Native Git events dispatch `*.git-hook.sh` via
`hook -s git -a "$name" -c 'git-hook.sh'`. The README TOC listener is
`asc/git/pre-commit.git-hook.sh`. ASC workflow `hook -a commit -p pre`
resolves to `pre_commit.hook.sh`, prepares `GIT_MSG` (and related) for local
push preparation and review, and must not collide with that native path.
Re-run `make git-write-hooks` (or instance init with `ASC_GIT_HOOKS_WIRED`)
to regenerate installed wrappers after the suffix change. Rename any other
native-event `$name.hook.sh` listeners to `$name.git-hook.sh`. The temporary
`pre-commit-hook.hook.sh` and Wave 1 `pre-commit.hook.sh` native names are
retired.

&lt;/proposal-2026-12-03&gt;

&lt;proposal-2026-09-22&gt;

This checkout's next-steps files are `NEXT_STEPS.core.md` and `NEXT_STEPS.agent.core.md` (`INSTANCE_TYPE` `core`), same variant lookup as `env.yml`.

&lt;/proposal-2026-09-22&gt;

The canonical path for writing files related to time-recurrent or long processes is :

```txt
data/$scope/YYYY/MM/DD/HH.MM.SS.MS.$file_name.md
```

Ex : `data/event/2026/07/17/11.06.55.1234.drush_cron.md`

The `docs/plans/` dir typically contains files like :

```txt
docs/plans/YYYY/MM/DD-$plan_name.md
```

Ex : `docs/plans/2026/07/17-implement-new-ollama-subject.md`

Generated (do not hand-edit):

- `.env`
- `data/asc/globals.sh`
- `data/asc/pivots.mk`
- `data/asc/cache/*`

&lt;proposal-2026-12-02&gt;

ASC gives humans and agents a stable shell vocabulary. A Make pivot names
the operation, an action script dispatches it, and a project or extension
can supply the implementation appropriate to the host and instance. Use
plain English for shared labels. ASC delegates the work to existing tools
wherever possible. See [Scope](#scope)
and the [case study](#example-project-demo--case-study).

- **Discovery and dispatch.** ASC discovers active subjects in core, enabled
  extensions, and project implementations. A subject can group actions under
  an object. Make names use `$subject-$action` or `$subject-$object-$action`.
  `hook` sources matching implementations. `hook_ms` selects one implementation.
  Hook and include overrides use the same `scripts/asc/override/` directory.
  See [ASC discovery recap](#asc-discovery-recap)
  and [Override a regular ASC hook](docs/how-to/asc/override-asc-hook.md).
- **Bootstrap and lifecycle.** Bash bootstrap loads core and eager includes.
  Actions and hooks can load optional includes. Manual includes are sourced
  explicitly by their callers. `env.yml` variants and `global.vars.sh` feed
  instance globals, including `$DNA`, which defaults to `instance`. The
  instance can hold machine-private declarations in `.env-local.yml` variants.
  `init` warms generated state, `reinit` refreshes it, and `uninit` clears it.
  `setup` also starts services and runs later hooks where implemented. Run
  project actions from `$PROJECT_DOCROOT`. The base tools are Bash 4+ and
  Git, with GNU Make for pivots. See [Getting started](#usage--getting-started)
  and the [generated state reference](data/asc/README.md).
- **Install and sync.** `core-install` uses a local source and `core-upgrade`
  uses an upstream checkout. The installer ships `README.asc.md`, shared
  skills, specs, and anti-patterns. Existing project Make and ignore files
  receive `.asc-upstream-copy` counterparts for review. `tree-write` writes
  both text snapshots. The uninstall script is a stub. Snapshot-driven
  incremental sync remains design work. See [Synchronization](#synchronization)
  and [the shared instance recap](README.asc.md).

&lt;proposal-2026-12-08&gt;

- **Install and sync.** `core-install` copies from a local source into an
  existing directory, then initializes that target so generated state such as
  `data/asc/pivots.mk` exists before success. Optional args after the path set
  `DNA`, `STACK_VERSION`, `INSTANCE_TYPE`, and `HOST_TYPE` in that order.
  Omitted values keep an initialized instance's `.env` settings; `core-upgrade`
  calls the installer with only the instance path for the same preservation.
  Init failure after the copy exits nonzero and leaves partial state visible.
  See [Install ASC from a local checkout](docs/how-to/asc/install-asc-from-local-checkout.md)
  and [the shared instance recap](README.asc.md).

&lt;/proposal-2026-12-08&gt;

&lt;proposal-2026-12-10&gt;

For a cold target, `core-install` runs setup, including service startup and
setup hooks. When initialization outputs already exist, it runs reinit instead.

&lt;/proposal-2026-12-10&gt;

- **Git and diagnostics.** ASC's native Git hook scripts dispatch by event name.
  The README table-of-contents implementation now lives in
  `pre-commit-hook.hook.sh` and needs wiring from the generated `pre-commit`
  event. The Git workflow action and hook files are stubs. For shell
  diagnostics, `notice()` dispatches its hooks and returns control to the
  caller. `throw()` dispatches its hooks and exits. See [Git workflow](#git-workflow)
  and the [native hook design note](docs/ideas/2026/12/02-git-workflow-and-native-hooks.md).

&lt;proposal-2026-12-03&gt;

- **Git and diagnostics.** ASC's native Git hook scripts dispatch by event
  name with `-c 'git-hook.sh'`. The README table-of-contents listener is
  `asc/git/pre-commit.git-hook.sh` on the generated `pre-commit` event. ASC
  workflow phases such as `hook -a commit -p pre` use ordinary `*.hook.sh`
  names (`pre_commit.hook.sh`), prepare `GIT_MSG` for local push preparation
  and review, and stay separate from native listeners. Re-run
  `make git-write-hooks` (or init with `ASC_GIT_HOOKS_WIRED`) to upgrade
  installed wrappers; rename other native-event listeners to
  `$name.git-hook.sh`. Other Git workflow action and hook files remain stubs
  outside that restore. For shell diagnostics, `notice()` dispatches its hooks
  and returns control to the caller. `throw()` dispatches its hooks and exits.
  See [Git workflow](#git-workflow) and the
  [native hook design note](docs/ideas/2026/12/02-git-workflow-and-native-hooks.md).

&lt;/proposal-2026-12-03&gt;

&lt;proposal-2026-12-04&gt;

- **Error and throw.** `error()` dispatches error hooks and returns their
  effective status; `throw()` uses the same hooks and exits with that status.
  See the 2026-12-04 proposal under
  [Skills, instructions, capabilities](#skills-instructions-capabilities-agentsmd--skillmd).

&lt;/proposal-2026-12-04&gt;

- **DSL and stack operations.** The Bash DSL accepts pivot calls and
  newline-separated programs, including `.dsl.txt` files. The Make carrier
  is `make dsl` with input in `$E`. The DSL gate is still under discussion.
  For Compose projects using generation, stack YAML implementations feed the
  root Compose files, and an application can live in a separate checkout
  declared through `$ASC_APPS`. See the [DSL spec](docs/specs/asc/dsl.md)
  and [stack lifecycle](#project-stack-lifecycle-entry-points).
- **Hosts, remotes, and sidecars.** Remote YAML declarations feed the
  generated `data/instance/remote/` definitions. The default database dump
  root is `data/db/dumps/`, with local and remote source folders. The host
  file registry defaults to `$HOME/.local/state/asc/registry` and can be
  configured through `$FILE_REGISTRY_HOST_LEVEL_PATH`. Wrapper logs use
  `data/log/` and thread records use `data/thread/`.
  See [Data dirs](#data-dirs--data-pivots),
  [Instances](#projet-instances), and the [thread spec](docs/specs/asc/agent-threads.md).
- **Tests and retained evidence.** Core and enabled extensions can supply
  shUnit2 suites. The batch archive records the system under test, action
  scope, batch, attempt, suite, case, and assertion. Live results are
  Git-ignored and frozen evidence is trackable in the mother checkout.
  Batch summaries are derived from archived evidence. Browser summaries
  use their own path, and `data/test/report/` is reserved for reports.
  See [Tests](#tests) and the [test archive specification](docs/specs/asc/test-archive.md).
- **Docs and workflow.** The mother README defines ASC concepts.
  `AGENTS.md` and skills point agents to instructions and anti-patterns.
  Keep how-tos focused on one operation, specs on lasting contracts, and
  dated ideas and plans on changes. The workflow connects ideation,
  specification, planning, execution and review with sidecars, issues,
  living docs, gates, and next steps. Builder templates supply authoring
  examples. Workflow automation and agent permissions continue to evolve.
  See [Documentation](#documentation), [Typical steps](#typical-steps),
  [Naming convention](#naming-convention), and the [agent work spec](docs/specs/asc/agent-work.md).

**Variable legend**

| Variable | Meaning |
|---|---|
| `$PROJECT_DOCROOT` | Project instance root, the base for the tree and ASC actions. |
| `$subject`, `$object`, `$action` | Active subject directory, optional action subgroup, and script basename. |
| `$scope`, `$pivot` | Slash-delimited action path and its Make entry-point name. For example, `test/core` maps to `test-core`. |

&lt;proposal-2026-12-06&gt;

| `$scope`, `$pivot` | Slash-delimited archive/action scope and its Make entry-point name. Entry `asc/core/test.sh` → pivot `core-test` and archive `$scope` `core/test`. Older `test/core` archive paths are compatibility only. |

&lt;/proposal-2026-12-06&gt;
| `$vendor`, `$extension` | Contribution namespace and extension directory name. |
| `$variant` | A selected variant or dot-separated sequence of variant values. Valid values and ordering depend on the lookup. |
| `$source_path`, `$hook_key` | Resolver-specific path below an override root, such as `git/init.hook.sh` for a core hook, and the generated cache key for a hook lookup. |
| `$git_hook`, `$git_operation` | Native Git event such as `pre-commit` and ASC workflow operation such as `commit`. |

&lt;proposal-2026-12-10&gt;

For an override of `asc/git/init.hook.sh`, the path below the override root is `asc/git/init.hook.sh`.

&lt;/proposal-2026-12-10&gt;

&lt;proposal-2026-12-03&gt;

| `$git_hook`, `$git_operation` | Native Git event such as `pre-commit` (listener `$git_hook.git-hook.sh`) and ASC workflow operation such as `commit` (phases use ordinary `*.hook.sh`, e.g. `pre_commit.hook.sh`). |

&lt;/proposal-2026-12-03&gt;
| `$skill_name`, `$domain`, `$topic` | Skill directory, anti-pattern category, and document or record basename. |
| `$year`, `$month`, `$day`, `$time` | Date and time components in `YYYY/MM/DD` and `HH.MM.SS.MS` formats. |
| `$app_dir`, `$ASC_APPS` | Application checkout path, such as `site`, and the global listing the app identifiers. |
| `$DNA`, `$E` | Instance role label and expression or program-file input to `make dsl`. |
| `$remote_id`, `$dump_source`, `$db_id`, `$dump_file` | Remote instance identifier, dump origin (`local` or a remote identifier), database identifier, and dump filename. |
| `$archive`, `$sut`, `$batch` | `result` or `frozen`, the system under test relative to the archive owner, and the batch directory basename combined with a path hash. |
| `$run_id`, `$suite`, `$case`, `$assertion_number` | Suite attempt identifier, suite stem, test function name, and six-digit assertion sequence. |
| `$kind`, `$instance_id` | Browser summary kind and the instance identifier used for its filename. |
| `$HOME`, `$FILE_REGISTRY_HOST_LEVEL_PATH` | Host home directory and the configurable host registry root. |

&lt;/proposal-2026-12-02&gt;

## Contributors

Project name, ideas & "rock'n'rôle" : [arhkaos](https://github.com/arhkaos)

## License

Apache License 2.0 (see [LICENSE](LICENSE)).
