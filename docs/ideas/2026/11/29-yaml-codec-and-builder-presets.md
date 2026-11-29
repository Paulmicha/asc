# A YAML codec and builder presets for instance synchronization

| Field | Value |
|---|---|
| Date | 2026-11-29 |
| Status | Idea for discussion |
| Intent | Derive a reusable ASC design pattern from sharing instance data between machines. Implement the pattern through builder file and folder templates, with ready-to-use presets shipped in ASC core. |
| First candidate | Remote instance declarations and their existing YAML variants. |
| Evidence | Current implementations were inspected in the ASC mother checkout. The codec, builder presets, and two-checkout experiment below are proposed. |

## Start with two laptops

Consider two laptops with separate checkouts of one private ASC project. Both
need the same catalog of remote instances. Either laptop may add a remote ID,
update a host or remote docroot, or retire a declaration. Each laptop also has
its own credentials, local paths, and generated ASC files. The application files
and database dumps live on their respective remote instances or in a shared
artifact store and can be fetched independently.

Today the project can version the maintained `remote_instances.yml` in its
private repository. Both laptops pull the source and run
`make remote-definitions-update` with the `remote` extension enabled. ASC
selects the most specific `remote_instances*.yml` using `HOST_TYPE` and
`INSTANCE_TYPE`. It reads a single matching file. Inside that file, `includes`
fills fields from named blocks. ASC regenerates owned
`data/instance/remote/<id>.sh` files locally and invalidates the remote ID list.
The refresh can be run independently of `make reinit`.
[Catalog lookup and refresh](../../../../asc/extensions/remote/remote.inc.sh#L410) · [Refresh action](../../../../asc/extensions/remote/remote/definitions_update.sh) · [Remote lifecycle](../../../plans/2026/11/27-remote-lifecycle-ownership.md)

This workflow exposes a candidate pattern. A small, reviewable declaration
travels between instances. Each instance selects its applicable variant and
builds its local outputs. The builder can make the whole arrangement repeatable
by supplying the declaration templates, their layout, and fixtures that show
how selection, regeneration, and synchronization fit together.

| Material | Proposed source and lifecycle |
|---|---|
| Shared authored data | The project owns remote IDs, remote paths, and the intended variant files. Git is sufficient to distribute and merge these declarations between checkouts of the same project. |
| Instance-local inputs | Each laptop supplies its local globals, paths, SSH identity, and credentials through its existing local configuration. The catalog carries the remote identity and references needed by its contract. [Local globals](../../../../README.md#git-ignored-private-globals) |
| Generated definitions and caches | Each checkout regenerates its executable remote definitions and rebuilds the ID list locally. The generator's ownership and collision rules apply there. [Generated-file ownership](../../../plans/2026/11/27-remote-lifecycle-ownership.md#ownership) |
| Remote payloads | Applications, file directories, and database dumps retain their existing ownership and transfer actions. A shared catalog gives both laptops the same remote identifiers for those actions. [Remote files](../../../../asc/extensions/remote/remote/files_dir_sync_from.sh) · [DB dumps](../../../../asc/extensions/remote_db/remote/db_download.sh) |

## What the YAML codec would do

Here, a **YAML codec** is the contract for reading maintained YAML into a
structured representation and writing a supported representation back to YAML.
The remote extension remains responsible for the meaning of remote IDs, fields,
variants, and generated outputs. ASC already has `f_yaml_parse`, which yields
shell assignments, and a remote-specific YAML-to-Bash compiler. A proposed
codec would give the builder and a comparison tool structured values to work
with, including a clear account of what an encode/decode round trip preserves.
[Current YAML parser](../../../../asc/yml/yml.inc.sh#L86) · [Remote definition fields](../../../../asc/extensions/remote/remote.inc.sh#L836)

- **Decode and validate.** Identify which declaration was selected and validate
  the supported data before preparing writes. Keep the authored form, including
  named includes, available alongside its resolved view. This lets a comparison
  identify a changed shared SSH block while showing which remote IDs it affects.
  An export would read that authored form to retain includes and variant
  boundaries that are flattened during local generation.
- **Compare meaning.** Compare by stable remote ID and field, with scope for the
  selected variant. Report added and removed IDs, changed values, and conflicts.
  A change to a host inside an existing YAML file is visible here even when the
  path inventory is identical. A variant-scoped difference also needs the names
  of the source files selected on each side.
- **Encode an explicit form.** The first format choice is between emitting the
  existing domain YAML and emitting a separate, versioned exchange document for
  selected data. Prefer the existing `remote_instances*.yml` shape for the first
  preset. Decide separately how a canonical export handles comments, ordering,
  omitted fields, explicit empty values, and unknown fields. Semantic round trips
  and human editing have different preservation requirements.
- **Hand off to the owning action.** Once an accepted change reaches a project,
  the existing refresh action compiles the selected declaration into local
  outputs. Rendering or comparing values can happen before that step. Each
  codec operates on its declared data shape, with commands and remote actions
  invoked by their existing entry points when requested.

One practical first contract is **authored YAML → validated values → proposed
files or a change report → explicit apply → domain refresh**. Git can continue
to transport the authored files. For exchange between separate instances,
choose which source is authoritative for the selected data. A target-only
record could be a local addition or the result of an upstream deletion. A
shared base or an explicit ownership rule gives the comparison enough context
to tell those cases apart. Preview should report collisions and changed target
files before applying an accepted change. The existing host core sync draft
provides a related report-first example for a different set of managed files.
[Host core sync draft](../../../plans/2026/09/23-host-asc-core-sync.md#completion)

## A full design pattern in builder templates

The proposal is to create a full **Atomic Design–like ASC design pattern** and
implement it as builder file and folder templates. The levels below adapt Brad
Frost's composition model to ASC. They describe relationships between pieces of
the same example. A rendered project configuration and its tests can expose a
gap in a field or template and lead to a change at that level.
[README builder direction](../../../../README.md#design-patterns--dos--howtos-tutorials) · [Atomic Design methodology](https://atomicdesign.bradfrost.com/chapter-2/)

| Atomic Design level | ASC counterpart | Remote catalog example |
|---|---|---|
| Atoms | Individual fields and small string or file fragments, each with a meaning and a way to validate it. | Remote ID, host, domain, SSH port, or remote docroot. The codec needs to preserve their supported types and distinguish an omitted field from an explicit value where the contract does. |
| Molecules | A named group of fields or a small reusable file template with one purpose. | A shared SSH block or application defaults under `includes`. A fixture can check that an explicit value in a remote record takes precedence over an included value. |
| Organisms | A coherent ASC declaration composed from those groups, with an owner and an existing consumer. | One remote record assembles its own host and named defaults. A remote catalog groups records by ID and feeds the existing `remote` extension. |
| Templates | Parameterized builder file and folder templates that assemble a supported layout. | A file template renders one `remote_instances.yml`. A folder template can render the base catalog, complete variant catalogs, documentation, and optional fixtures in their expected relative locations. |
| Pages | Concrete rendered configurations ready to review and use in an ASC project. | Two disposable project checkouts render or receive the same catalog, select a base or variant as intended, and each generate working local definitions. A real project's concrete YAML belongs in that project's private repository. |

This gives the README's proposed `str`, `tpl`, and `gen` levels concrete work.
`str` can render a small fragment. `tpl` can render a single declaration file.
`gen` can assemble a named pattern from file and folder templates with a
declared set of inputs and outputs. The builder already ships authoring
templates for actions, hooks, includes, and tests. The named rendering entry
points are placeholders today. A preset should exercise only the rendering
behavior needed for its files and include an example of the resulting layout.
[Existing authoring templates](../../../../asc/extensions/builder/subject/) · [Rendering entry points](../../../../asc/extensions/builder/instance/) · [Superseded generator plan](../../../plans/2026/09/22-make-generate.md)

### Ready-to-use presets shipped in ASC core

The mother can ship selectable presets with the builder extension, in the same
way ASC core ships exemplar implementations and test fixtures. A ready-to-use
preset should have clear inputs, neutral defaults or fixture values, exact
expected outputs, and a small usage note. Its fixture should render and work
in a disposable project without contacting a real remote. Selecting a preset
for a real project should require the project to supply its own values.

| Initial preset | What it would produce | What would demonstrate readiness |
|---|---|---|
| Shared remote catalog | An authored `remote_instances.yml` with a remote record and optional named defaults. | The rendered file is accepted by the existing refresh action. Two checkouts receiving it resolve the same remote ID and shared fields. |
| Remote catalog with variants | A base file plus an explicitly selected complete variant, such as `remote_instances.local.yml`, with a note showing applicable `HOST_TYPE` and `INSTANCE_TYPE` combinations. | Existing hook specificity chooses the intended full file. Removing the variant selects the base on the next refresh. Shared defaults within a file use the existing `includes` rules. |
| Remote catalog folder template | The selected catalog files together with an explanation of what travels, what regenerates, and how to verify the output. Include optional local test fixtures and expected results. | A staged render shows every output path. The same inputs produce the same outputs. An existing edited project file is reported as a conflict until the project owner chooses how to integrate it. The fixtures exercise the existing loader after refresh. |

For example, a project choosing the local variant might preview these three
project-relative output paths before accepting the folder render.

```text
remote_instances.yml
remote_instances.local.yml
docs/guides/remote-catalog.md
```

The two YAML files describe the base and local catalogs. The guide explains how
to confirm which file the local checkout selects and when to refresh. A
file-only preset can write the base declaration by itself.

Ship the generic inputs, templates, and examples under the builder's maintained
template sources. A materialized project file is owned by the receiving
project. A later preset revision can be compared against the project's version
with both versions visible. Keep presets selectable so installing the mother
supplies the pattern without adding active root-level catalog variants to an
instance. Keep test registration and test cases in ASC's current test layouts.
[Core test registration template](../../../../asc/extensions/builder/subject/core.hook.tpl.sh) · [Core test case template](../../../../asc/extensions/builder/subject/core/test_case.test.tpl.sh)

### Treat preset coverage like test coverage

Completion can be judged against a named set of recurring ASC patterns. Tests
show which behaviors are protected. Presets show which supported configurations
an instance can create from a maintained example. For each covered pattern,
track its file or folder template, required inputs, meaningful variants, owning
action, and checks for the rendered result. A prose example or a template stub
counts as work in progress. Coverage for remote declarations is complete for the
chosen scope when the base, variant selection, and refresh lifecycle can all be
reproduced from the presets.

Start with remote catalogs, then compare the experience with another real
candidate such as `env.yml` variants or deployable test fixtures. The second
case can show which pieces truly recur across domains before ASC adds a shared
schema or more builder behavior. The existing remote lifecycle tests cover
parts of the consumer contract, including fallback when a variant is removed.
New preset tests would connect that evidence to materialized templates.
[Remote variant test](../../../../asc/extensions/remote/test/core/remote_lifecycle.test.sh#L86) · [Builder test stub](../../../../asc/extensions/builder/test/core/template.test.sh)

## How this relates to tree snapshots and the DSL

`make tree-write` already produces indented path inventories. They can help
review which paths were added, removed, or filtered by an extension selection.
A typed catalog comparison can also find value changes within a path. A future
manifest for synchronizing file contents would need to carry an agreed managed
scope and a way to identify a content revision. The need for that information
comes from the consumer. The indentation, serialization, and storage format
can follow once the consumer has a defined contract.
[README synchronization discussion](../../../../README.md#synchronization) · [Current tree snapshots](../../../../data/asc/README.md#tree-snapshots)

For incremental updates, the useful first unit is the domain refresh. A change
to the remote catalog can refresh remote definitions alone. Action additions,
hook lookup changes, and global configuration edits affect different generated
outputs. Broader incremental reinitialization can build on a record of which
inputs affect which outputs. The existing discovery stamp remains a separate
bootstrap mechanism. [Discovery stamp](../../../../asc/core/core.manual-inc.sh#L293) · [Instance initialization](../../../../asc/instance/instance.inc.sh#L254)

The codec describes and compares state. The builder materializes an exemplar
configuration. The DSL interprets calls and sequences actions. A direct runner
would resolve one action and pass its argv. A future workflow can use the DSL
or a runner to request a refresh through the existing action interface. The
action catalog needed by a runner has its own discovery contract, including
entry-point eligibility and generated test cases. The first preset can be
evaluated with the present Bash and Make entry points while the runner language
and any future DSL port are discussed separately.
[DSL runner separation plan](../../../plans/2026/11/29-dsl-runner-separation.md) · [Rust action runner idea](28-rust-action-runner.md)

## First evaluation

1. Render a neutral base catalog and one complete variant into a disposable ASC
   checkout. Record which files came from the preset and what remains local.
2. Transfer the authored YAML to a second checkout through a local test Git
   repository. Configure both checkouts to select the same source and use the
   existing refresh action. Compare the resulting shared remote IDs and fields.
3. Change the host of one remote in place, then separately add and remove an
   ID. Check that the comparison sees each semantic change. Check variant
   selection and fallback by adding and then removing a more specific file.
4. Give the second checkout a local edit at an intended output path. Preview
   the synchronization or render and verify that it reports the overlap. Test
   the existing remote refresh collision behavior separately using an unowned
   generated-output path. [Ownership check](../../../../asc/extensions/remote/remote.inc.sh#L793)
5. Rerun the render and refresh with the same inputs and compare the results.
   Confirm that credentials, local-only settings, and actual remote payloads
   remain outside the exchanged catalog. Use the fixtures to document the
   supported preset scope and any unresolved case.

The main decisions for review are where reusable presets live in the builder,
what the first codec round trip promises, and whether any use case needs an
exchange format beyond the existing YAML files. The two-checkout experiment
gives each of those decisions a concrete example.
