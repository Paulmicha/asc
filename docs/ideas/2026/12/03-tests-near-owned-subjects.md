# Place tests near the subjects they exercise

Status — idea for discussion

Could ASC reduce the concentration of unrelated tests under `asc/core/tests/`
by placing them beside the subjects they exercise? For example, move
`asc/core/tests/extensions.test.sh` to `asc/core/test/extensions.test.sh`.
The more specific subject would lead the path, with `test/` describing the
role of the files below it. This applies the reasoning in the README's
[over-concentration guidance](../../../../README.md#over-concentration-in-too-abstract-choices-of-words)
to test locations; that passage discusses naming and does not itself prescribe
this directory layout.

## Goal: a lightweight core heartbeat

**Fan things out. Lighter core default suites. More opt-in tests, lighter core
defaults.** Tests owned by an ignored extension can leave the default run and
run when that extension is enabled or its tests are explicitly selected.
Record their ownership and how to opt in; their absence from the default run
is an intended outcome, not a loss of coverage.

After the refactor, `test-core` should be a quick, lightweight heartbeat for
essential ASC health. Existing core and extension `test-core` hook
implementations may partially remain where their checks fit that purpose.
Decide which checks qualify based on their cost and purpose; a later plan should
define and measure a useful time budget and expected dependencies.

Fan out substantial or non-trivial testing to suitable subject-owned actions
and active paths, alongside the implementations they exercise. These tests
need their own discoverable entry points and suitable data sidecar paths, so
they can be run and inspected independently. A separate broader aggregate may
be useful, but running all substantial suites through the heartbeat would
defeat its quick-check goal.

**Preserve complete coverage** means: keep a coverage ledger of ownership and
disposition, and keep reachable opt-in entry points for suites that leave the
default run. It does **not** mean every suite must remain in default
`test-core` or in a broader aggregate’s default selection.

Follow the owning action's scope and the applicable data conventions for its
sidecars. For batch archives, the current contract remains
`data/test/result/$sut/$scope/$batch/` and the corresponding
`data/test/frozen/$sut/$scope/$batch/`: `$scope` comes from the public action,
not automatically from the test file's new directory. Other sidecars should
follow their own producer and data-path conventions. Any new or changed path
is a proposal until its producer, readers, ignore rules, and existing evidence
have been reconciled.

## Measurements (disposable only)

Timing and similar measurements must run in a **disposable checkout or
fixture**, not against the live mother work tree as the system under mutation.
Current `test-core` includes suites that modify checkout files and generated
state; those side effects make live-tree timings unreliable and unsafe for
planning numbers.

Every recorded measurement should note at least: instance/configuration
identity, enabled extensions, archive setting (on/off/default), and warm vs
cold startup. Do not invent timings. Use numbers only after a disposable
measurement pass records them with those conditions. Until a proposed smoke set
exists, timings of selected existing suites are **proxies**, not final
heartbeat duration. See the plan’s measurement note.

## Broader aggregate: contract before name

A broader aggregate should be defined by its **selected configuration** first
(which public test actions it invokes, and how enabled or explicitly selected
extensions participate), **then** named. Do **not** create an `asc` subject
solely to mint a provisional `asc-test` name. Avoid names that imply ignored
extensions are included; the name should describe the **selected set**.
Discovery should establish which public actions can be invoked and under what
selection rules. The aggregate need not exist to prove a subject pilot such as
`yml-test`.

Do **not** assume that every extension’s tests belong in the aggregate by
default. Ignored-extension suites may remain intentional opt-in absences from
both the heartbeat and a broader default selection, as long as the ledger
records owner, how to run, and selection conditions.

Drafted behavioral contract (proposal):
[Aggregate contract (proposal)](../../../plans/2026/12/03-tests-near-owned-subjects.md#aggregate-contract-proposal)
in the plan.

## Coverage ledger

A coverage ledger should distinguish at least:

1. **Where a test is owned** (proposed or verified owner / path)
2. **How to run it** (public action, hook path, or other entry)
3. **Whether it runs by default** (heartbeat / broader default / opt-in)

Moving a suite to an opt-in extension entry is an **intentional selection
change**, not missing coverage.

## Stage 0 direction (given)

Recorded direction for planning and measurement, without waiting for every
implementation choice:

- Lighter core defaults; more opt-in tests
- Leave the builder placeholder and its current heartbeat contribution
  untouched
- Read-only discovery, ledger, and disposable measurement may proceed now
- **`yml-test` pilot implemented** (`asc/yml/test.sh` +
  `asc/yml/test/parser.test.sh`). Consumer YAML cases stay in
  `asc/core/tests/yml.test.sh` until destinations are ready; record proposed
  opt-in on the ledger
- Broader aggregate: **settle selected-configuration contract before name**;
  YAML pilot may prove action + archive scope independently if naming takes
  longer
- Other design choices that still need a contract remain **proposals until
  verified or chosen**

## Why explore this

`asc/core/tests/` currently gathers tests for bootstrap, hooks, Git, YAML,
remote database behavior, and other subjects. That makes the broad `test/core`
category a meeting place for otherwise unrelated work. Locating tests with
their owning implementation could make ownership, navigation, and changes to a
subject easier to follow. The example is a proposed destination, not a claim
that every file in the existing directory belongs under `asc/core/test/`.

Some tests span several subjects or exercise a whole stack. Their natural home
may be a shared integration-test location, rather than forcing a single owner.
Determine ownership from what each suite tests; do not rename existing public
actions merely to make the paths look consistent.

## Current behavior

[`asc/core/test.sh`](../../../../asc/core/test.sh) exposes `make core-test`
and calls the `test/core` hook. The
[core hook](../../../../asc/core/tests.hook.sh) executes the
`asc/core/tests` batch; enabled extensions can contribute their own batches via
the same hook. The [batch runner](../../../../asc/test/test.opt-inc.sh) lists
test files in its supplied directory, while individual Make targets are
generated by discovering cases associated with an action's batch directory.
Consequently, moving files alone would leave them outside the existing core
batch and individual-target discovery.

The generated `data/asc/cache/test-cases.sh` maps individual target names to
their batch, file stem, runner information, and scope. A generated target
represents a test **file**; `test_*` functions inside it are individual test
cases. The registry is currently used for target dispatch, so a new layout
needs a deliberate discovery and dispatch design rather than simply deleting
that cache. See the [test simplification plan](../../../plans/2026/12/01-test-simplification.md)
and the [test archive specification](../../../specs/asc/test-archive.md).

## Directions to investigate

- **Subject-owned batches:** place suites in each subject's `test/` directory
  and expose substantial batches through subject-owned actions. Keep only
  lightweight checks in the core heartbeat. Determine how discovery and
  individual targets learn about each contributor.
- **Separate broad aggregate with explicit suite paths:** provide a distinct
  entry point for the substantial subject-owned suites, with a declared list
  of files or directories. Assess the inventory's maintenance cost and how it
  interacts with existing extension hooks.
- **Convention-based discovery:** find subject-owned test directories from
  active ASC paths. This may reduce explicit registration, but must define
  enabled extensions, overrides, duplicates, ordering, and failure behavior.

These are alternatives to evaluate, not a selected implementation. Prefer the
least machinery that preserves useful broader and individual workflows while
keeping `test-core` quick.
Check existing hooks, discovery conventions, and builder templates before adding
a new registration mechanism.

## Questions and consequences

- What is the appropriate home for cross-cutting suites and their fixtures?
  Some tests contain references to `asc/core/tests/`, including the DSL probe
  fixture; paths, documentation, and direct invocations must be inventoried.
- Should existing `make core-test-$stem` targets remain compatible? If tests
  with the same stem belong to different subjects, how are collisions handled?
  Preserve enough mapping to avoid guessing ownership by splitting a target on
  hyphens.
- Which existing core and extension contributions are heartbeat checks, and
  where should the others run? Define ordering and exit status for each entry
  point; discovery must not silently omit a suite or run it twice.
- The archive uses the action scope and a batch identity derived from the batch
  directory. Moving or splitting batches can change result and frozen-evidence
  identities, partial reruns, and fallback behavior. Decide whether continuity
  is required and how to handle old evidence; do not silently reuse it under a
  different identity.
- How should generated pivots and the test-case cache be regenerated and
  invalidated after a move, including in existing ASC instances? Update links,
  examples, templates, fixtures, and any dependent tooling as appropriate.
- Can subject-owned test directories be mistaken for active actions or affect
  overrides and hook discovery? Check the actual discovery rules before
  settling the layout.

## What a later change should demonstrate

Inventory and classify the current suites before moving them, including enabled
extension contributions. Account for pre-refactor coverage via the ledger and
reachable entry points (default and opt-in), rather than requiring every suite
to remain in `make core-test` or in a broader aggregate’s default selection.
Measure the heartbeat in a disposable checkout against its agreed budget with
configuration conditions recorded, and exercise representative individual
targets, duplicate stems, missing suites, failures, sidecar paths, and
archive/partial-rerun behavior. Verify direct suite invocation and fixtures
after relocation. Document any intentional target or evidence migration
separately; this idea authorizes no file moves or implementation changes.
