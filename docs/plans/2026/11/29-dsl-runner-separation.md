# Separate ASC action dispatch from DSL interpretation

| Field | Value |
|---|---|
| Date | 2026-11-29 |
| Status | draft |
| Scope | Inventory current behavior, define the action dispatch boundary, and prepare a runner trial. |
| Related | [Rust action runner idea](../../../ideas/2026/11/28-rust-action-runner.md), [DSL specification](../../../specs/asc/dsl.md), [interpreter delivery plan](../09/22-make-ds.md), [newline and file-input slice](19-dsl-line-breaks-and-dsl-txt.md) |
| Authorization | This draft records proposed work. The existing `make ds` gate remains in `discuss` with `approved: "no"` and `go: "no"`. [Gate registry](../../../../gates.core.yml) |

## Goal

Let a direct runner invoke an ASC action by its final pivot name with an
argument vector. Reuse ASC's discovery and precedence rules. Keep the Bash
interpreter responsible for DSL syntax, binding, and sequencing so a runner
trial can proceed independently of a parser port.

## Current implementations

| Responsibility | Behavior in the reviewed checkout |
|---|---|
| Program input | `f_asc_dsl` accepts inline source or a path with the exact `.dsl.txt` suffix. File mode checks snapshot and loaded byte counts and rejects embedded NUL bytes. [Input selection](../../../../asc/core/dsl.manual-inc.sh#L824), [file loader](../../../../asc/core/dsl.manual-inc.sh#L544) |
| Parsing and binding | The parser supports bare pivot names, parenthesized calls, comma-separated arguments, single-quoted literals, unquoted `%` and `%%`, and `pN`, `a`, and `sN` caller-argv bindings. Top-level LF or CRLF sequences calls. Blank lines are ignored and quoted line breaks are data. [Call parser](../../../../asc/core/dsl.manual-inc.sh#L237), [program splitter](../../../../asc/core/dsl.manual-inc.sh#L675) |
| Discovery and resolution | ASC bootstrap loads or rebuilds the active primitives cache. `f_make_list_entry_points` applies pivot naming, synonyms, extension precedence, and collision rules. `f_asc_dsl_resolve` checks hardcoded Make names first, matches discovered final names exactly, and checks the script is executable. The eligible hardcoded set is `init`, `setup`, `hook`, and `globals-lp`. [Bootstrap](../../../../asc/bootstrap.sh#L39), [entry points](../../../../asc/make/make.inc.sh#L194), [DSL resolver](../../../../asc/core/dsl.manual-inc.sh#L24) |
| Execution and diagnostics | `f_asc_dsl` parses, binds, and resolves every call before launching any action. It passes argv to each executable, continues after a nonzero action exit, and returns the last action's status. Preparation errors invoke `throw()`, which exits the current shell or process. [Execution loop](../../../../asc/core/dsl.manual-inc.sh#L842), [diagnostics](../../../../asc/core/utils/shell.manual-inc.sh#L50) |
| Public entry points | A bootstrapped caller can invoke `f_asc_dsl` in-process. `asc/dsl.sh` bootstraps and forwards argv. Both accept bound caller arguments after `--`. `make ds` requires `ds` as the sole Make goal and passes `ASC_DS_EXPR` as one program argument. GNU Make owns its recipe-failure exit status. [Direct script](../../../../asc/dsl.sh), [Make target](../../../../asc/make/default.mk#L46), [Make carrier](../../../../asc/make/ds.make.sh), [status notes](../../../specs/asc/dsl.md#observed-make-carrier) |
| Ordinary Make dispatch | Instance init calls `f_make_generate` to emit `pivots.mk`, the pivot cache, and generated single-test targets. The Make wrapper handles goal collisions and legacy argument decoding. Generated single-test recipes use a registry and pass the target name to the single-case script. [Instance init](../../../../asc/instance/instance.inc.sh#L258), [generation](../../../../asc/make/generate.sh#L36), [Make wrapper](../../../../asc/make/call_wrap.make.sh#L114), [single-case script](../../../../asc/test/single_case.make.sh) |

The generated `test-core-dsl` target was present in this checkout's Make
include. A direct DSL call to that name returned `unknown pivot` because the
resolver uses the discovered script list and Make registers individual test
cases later. Treat this as a compatibility decision for the runner and keep
existing DSL eligibility as the baseline. [DSL resolution](../../../../asc/core/dsl.manual-inc.sh#L124) · [Test-case registration](../../../../asc/make/generate.sh#L193)

The DSL delivery plan owns further grammar work. The current implementation
accepts quoted `=`. The proposed program-text `=` ban, attached `~` options,
`;`, nesting, bracketed functions, variable and YAML bindings, other
combinators, and loops belong to that work. [DSL delivery plan](../09/22-make-ds.md#3-broader-grammar) · [Draft grammar](../../../specs/asc/dsl.md)

### Related consumers

- The WIP `doc.dsl.hook.sh` forwards `$ARGS` as one value to the direct CLI.
  The current `doc` hook lookup selected no implementation for `EXT=dsl` in
  the baseline check. [Doc dispatch](../../../../asc/doc/doc.opt-inc.sh#L44) · [DSL hook](../../../../asc/doc/doc.dsl.hook.sh)
- `core-sync` sketches a program supplied through stdin. The current CLI
  expects its program in argv and reports `missing expression.` for stdin-only
  input. [Sync sketch](../../../../asc/core/sync.sh#L42) · [Argument handling](../../../../asc/core/dsl.manual-inc.sh#L804)
- Replay is a stub and the remote DSL action file is empty. The host alias
  writer still expects `asc/instance/ds.sh` for `ds`. Migration of these consumers
  can be evaluated independently from the direct runner. [Replay](../../../../asc/instance/replay.sh) · [Remote DSL](../../../../asc/extensions/remote_asc/remote/dsl.sh) · [Alias writer](../../../../asc/host/shell/write_aliases.sh#L120)

## Proposed responsibilities

| Component | Contract to prepare |
|---|---|
| ASC discovery and action catalog | Supply final names and invocation details from existing ASC discovery. Account for script-backed pivots, cold-start actions, reserved names, and generated test cases. Specify when discovery runs and how catalog readers handle missing or stale state. |
| Resolver and runner | Resolve a final name to an executable and any arguments required by its entry point. Launch it with caller argv and preserve the agreed process behavior. Keep bootstrap, hooks, and action implementations under ASC ownership. |
| DSL interpreter | Load and parse a program, expand bindings into argv, resolve the complete sequence before dispatch, and own sequencing, diagnostics, and the program result. The Bash implementation provides the compatibility baseline for a possible later port. |
| CLI and Make adapters | Define how each interface receives input and presents diagnostics and status. Keep Make-goal rules, Make escaping, and custom recipes with the Make adapter. |

The action catalog describes callable entry points and their invocation. The
tree writer produces path inventories. Rendering and synchronization based on
those inventories have a separate proposed state format. Restricted-agent
policy and enforcement also need their own contract. The current DSL runs
actions with the caller's privileges.
[Generated state reference](../../../../data/asc/README.md#tree-snapshots) · [Trust model](../../../specs/asc/dsl.md#invocation-and-status-proposed) · [Runner idea](../../../ideas/2026/11/28-rust-action-runner.md)

## Work and acceptance checks

1. **Record the current entry-point inventory.** Trace bootstrap discovery,
   final-name mapping, hardcoded Make recipes, generated test cases, and
   project-specific Make includes. Compare available names in a cold and an
   initialized disposable instance. Record overlaps and differences between
   Make and the DSL, including a reserved-name collision and `test-core-dsl`.
   [Root Makefile](../../../../Makefile) · [Discovery](../../../../asc/make/make.inc.sh#L194)
2. **Define the shared discovery and invocation contract.** Decide which
   entry-point kinds a runner should expose, how cold start works, and how
   missing or stale discovery state is handled. Account for entry points
   with their own argument rules, such as the current `hook` wrapper. Check
   that representative extension selections, overrides, collisions, and test
   registrations have explicit expected results. [Hardcoded names](../../../../asc/make/make.inc.sh#L310) · [Hook wrapper](../../../../asc/make/hook.make.sh#L41)
3. **Trial one-action dispatch alongside Make after review.** Compare a small
   runner against the existing entry points using the probe fixture. Check
   spaces, empty arguments, literal wildcard characters, `=`, `$`, arguments
   that match action names, unknown actions, and exact nonzero status. Check
   working directory, environment, interactive input and output, and signal
   behavior before making a migration decision. [Probe fixture](../../../../asc/test/core/dsl_probe.fixture.sh) · [Runner evaluation](../../../ideas/2026/11/28-rust-action-runner.md#suggested-evaluation)
4. **Verify the Bash DSL boundary before considering a port.** Run
   `asc/test/core/dsl.test.sh`. When adopting shared resolution, retain the
   existing behavior for inline and file input and exact argv binding. Check
   that a preparation error in a later call prevents every dispatch, that an
   action's nonzero exit allows the next call to run, and that the last call
   determines the program status. Verify `make ds` separately from
   the direct CLI and in-process function. [DSL suite](../../../../asc/test/core/dsl.test.sh)

## Baseline evidence

At `0deb3b9`, the existing DSL suite passed all 16 tests. The suite uses a
disposable ASC root and a probe that records argv and call order and returns a
configurable exit status.
Separate checks confirmed the `test-core-dsl` lookup difference, the stdin-only
CLI diagnostic, and the unmatched `doc` DSL hook. The runner trial and
cross-instance compatibility checks are pending. [DSL suite setup](../../../../asc/test/core/dsl.test.sh#L17) · [Probe fixture](../../../../asc/test/core/dsl_probe.fixture.sh)
