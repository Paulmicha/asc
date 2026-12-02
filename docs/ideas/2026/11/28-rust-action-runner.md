# A Rust action runner for ASC

| Field | Value |
|---|---|
| Date | 2026-11-28 |
| Status | Idea for discussion; no implementation or migration is approved. |
| Scope | An ASC action runner, a possible Rust DSL interpreter, and ideas for restricted agent access; not implementing GNU Make. |
| Evidence | Static inspection of this checkout; no compatibility audit or runtime test was performed for this idea. |

## Intent

Explore whether a small Rust program could invoke ASC actions in place of Make.
The actions, Bash bootstrap, hooks, and extension model would remain ASC's
responsibility. The runner would give users a direct command interface and pass
arguments to the selected action without routing them through Make goals.

For illustration, `asc-run service-run` could invoke the existing service action.
`asc-run` is a placeholder name, not a selected command or an existing program.

## Current behavior

The [root Makefile](../../../../Makefile) describes Make as a provider of
shortcuts, rather than a compilation tool. During initialization,
[`f_make_generate`](../../../../asc/make/generate.sh) discovers action entry
points and writes Make targets and a pivot cache. The generated targets call
[`call_wrap.make.sh`](../../../../asc/make/call_wrap.make.sh), which handles
arguments and checks whether they collide with other entry points. Individual
test-case targets also use generated registration.

Some entry points must work before initialization. They are defined in
[`default.mk`](../../../../asc/make/default.mk), including `init`, `setup`,
hooks, and the `ds` carrier. The root Makefile also supports project-specific
includes through `ASC_MAKE_INC` and `scripts/asc/extend/custom.mk`. The
[README](../../../../README.md) describes the action naming and initialization
model. These observations do not establish how every ASC instance uses Make.

## Proposed direction

The [README's tree-cache sketch](../../../../README.md#yaml-codec-for-state--tree-cache-diff)
also mentions a possible Rust interpreter for YAML-driven rendering and
synchronization. The [tree writer](../../../../data/asc/README.md#tree-snapshots)
produces text path inventories today. A discovery format for the runner and a
state format for rendering or synchronization each need a contract of their own.

Introduce an ASC-specific runner alongside Make, then migrate only after its
behavior has been checked against real projects. Initially, reuse the existing
ASC discovery logic or a suitable output from it rather than independently
reimplementing extension selection and precedence in Rust. The runner would
resolve an action and invoke its existing script with an argument vector,
preserving each argument as received from the calling shell. This could remove
the Make-specific argument reconstruction and target collision restrictions
for calls through the new interface.

This is a direction to investigate, not a settled interface. In particular,
existing calls that use ASC's Make escaping conventions would need an explicit
migration or compatibility decision; the new runner should not silently decode
ordinary arguments as though they had passed through Make.

## A Rust DSL interpreter and restricted entry points

A further possibility is to implement the ASC DSL interpreter itself in Rust,
parse a request into structured calls, and map each call to an ASC entry point.
A policy layer could then decide which calls an agent may request, with which
arguments and under which execution constraints. This resembles a firewall for
ASC actions: it would evaluate structured operations against policy rather than
rely only on filtering text. A WAF is an analogy for the policy function, not a
claim that HTTP or web-application rules are involved.

For example, one agent might be allowed to list local information while another
may also run selected tests. A policy could consider the agent identity, action,
arguments, target environment, and resource limits. Default-deny, explicit
grants, and a record of allowed and denied requests are possibilities to explore.
Action names alone may be too coarse: an allowed action may accept a dangerous
argument, call another action, execute a shell or arbitrary program, or reach a
remote system. Policies would need to cover those indirect capabilities too.

The current [DSL specification](../../../specs/asc/dsl.md) describes the
interpreter as intended for trusted callers; resolved actions run with the
caller's privileges. A Rust parser or an allowlist by itself would not change
that. It is also not established that every ASC call currently goes through the
DSL: scripts and Make targets can be invoked directly. Therefore, making the
interpreter a meaningful enforcement point would require an independently
enforced boundary around the agent and its processes, so they cannot bypass it
by running scripts, Make, a shell, or another tool directly.

Possible arrangements include a restricted agent environment and a separate
broker that authenticates the agent, applies policy, and launches permitted
actions in a suitably constrained execution environment. The broker, its
policy, action mappings, scripts, credentials, and relevant configuration
would need protection from modification by the restricted agent. Isolation
would also need to account for filesystem access, environment variables,
network access, process creation, inherited credentials, and the privileges of
child processes. The appropriate operating-system or container mechanisms and
their supported platforms remain open questions.

The interaction with existing actions needs particular care. An action may use
hooks or invoke other scripts directly; restricting only the initial request
does not automatically constrain what that action subsequently does. A later
investigation should identify which actions can be safely exposed, which need
stronger isolation or redesign, and whether internal calls need mediation.
This is a possible security architecture, not a promise that existing ASC
actions are sandboxed or that a Rust implementation alone would sandbox them.

A pure Rust interpreter would also need an explicit compatibility study against
the existing DSL's grammar, binding and resolution behavior, error handling,
and execution semantics. Whether it replaces the Bash interpreter, coexists
with it, or exposes a smaller restricted language is undecided.

## Compatibility work to investigate

- **Discovery:** preserve active extension selection, overrides, precedence,
  collision handling, generated names, and individual test-case entry points.
  Decide when discovery runs and how stale or missing cached state is handled.
- **Cold start:** make initialization and setup available before generated
  state exists, including a decision on the default action with no arguments.
- **Custom Makefiles:** inventory project includes and extension Makefiles.
  A dedicated runner would not automatically understand arbitrary Make syntax,
  prerequisites, variables, recipes, or command-line options. Decide how each
  supported use migrates or continues to use Make.
- **Callers and DSL:** inventory documentation, scripts, CI, and other callers
  of `make`, including the current `make dsl` interface. Decide whether the
  runner offers a direct DSL interface and how existing callers transition.
- **Process behavior:** preserve interactive input and output, exit status,
  signals, environment, working directory, and argument boundaries; establish
  the intended behavior for unknown actions and conflicting names.
- **Installation:** decide how binaries are built, distributed, upgraded, and
  found on supported hosts, and how initialization works before installation.
  Choose a command name; an executable named `asc` needs to coexist with the
  existing `asc/` directory.

## Alternatives and tradeoffs

| Approach | Benefit | Cost or limitation |
|---|---|---|
| Rust runner alongside Make | Direct argument handling and a path to a purpose-built CLI; gradual migration. | Adds a compiler and binary release lifecycle, and two interfaces during transition. |
| Bash dispatcher alongside Make | Uses ASC's existing language and distribution model; may solve the same entry-point problem with fewer new dependencies. | Still needs a carefully defined discovery, argument, and compatibility contract. |
| Keep Make | Avoids a new runtime and migration. | Retains the current Make carrier's argument and target constraints. |
| General Make replacement | Could target broader Make compatibility. | Much larger scope; not justified by ASC's action-dispatch need without further evidence. |

Rust is a candidate, not a decision. Compare it with a small Bash dispatcher
against actual requirements before committing to a new toolchain.

## Suggested evaluation

1. Inventory Make entry points and callers in representative ASC instances,
   including custom recipes and cold-start workflows.
2. Define the intended command and discovery contract, including compatibility
   boundaries and the behavior of arguments that match action names.
3. Trial a small runner alongside Make with existing discovery and scripts.
4. Compare behavior for cold and initialized instances, overrides, test cases,
   arguments containing spaces and special characters, interactive actions,
   failures, signals, DSL calls, and project-specific tasks.
5. Decide whether the benefits justify maintaining and distributing the runner,
   and only then plan any migration or retirement of Make.

## Open questions

- Which current Make limitations matter most: argument handling, portability,
  discoverability, startup time, or something else?
- Must existing `make` invocations continue unchanged, and for how long?
- Which project-specific Make features must remain available?
- Should discovery remain in Bash permanently, or eventually move to the runner?
- Which platforms and installation methods must the runner support?
- What agent identities and trust boundaries are available, and who controls
  policy and its updates?
- Which actions and argument combinations are safe to expose to each class of
  agent, including the capabilities of their hooks and child processes?
- Should restricted agents use the full DSL or a smaller subset, and should a
  complete multi-call program be authorized before any call executes?
- What isolation, resource limits, audit records, and denial behavior would be
  needed, and how would attempts to bypass the broker be tested?

Nothing in this idea changes ASC behavior or authorizes implementation.
