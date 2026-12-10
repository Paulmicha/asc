---
description: Prefer positional arguments stored in local variables to exported mutable variables for shell function inputs.
globs: '*.sh'
---

Pass a function's inputs as positional arguments and assign them to local
`p_` variables. This makes the inputs explicit at the call site and avoids
leaving exported settings in the caller's scope or passing them to unrelated
child processes. Document supported arguments with `@param`.

Bash locals are dynamically scoped: functions and sourced hooks called from
the function can still see and change them. Use an explicit, documented
contract when hooks need to share or modify state; local variables do not make
that state private from those hooks.

# Anti-pattern example (don't)

```sh
##
# Processes an item.
#
# @var ITEM : String : item to process.
#
f_item_process() {
  export ITEM="${ITEM:-default}"
  printf '%s\n' "$ITEM"
}

ITEM='example'
f_item_process
```

# Correct example (do)

```sh
##
# Processes an item.
#
# @param 1 [optional] String : item to process. Defaults to 'default'.
#
f_item_process() {
  local p_item="${1:-default}"
  printf '%s\n' "$p_item"
}

f_item_process 'example'
```

Existing functions may expose scoped variables as part of their public or hook
interface. Prefer positional `p_` inputs for new functions and for migrations
that can update callers, hooks, defaults, variant selection, status handling,
and docs together. Do not assume that a local variable is exported to child
processes or that replacing a scoped variable is behavior-preserving.

For a broader migration checklist, see
[Migrate a shared ASC contract](../../how-to/asc/migrate-a-shared-contract.md).

`error()` / `throw()` take positionals `$p_args` `$p_code` `$p_lv`
`$p_handler` `$p_variants`. Error hooks read `$p_args` and may assign
`$p_code`. `notice()` still uses call-local scoped settings (`ARGS`,
`HANDLER`, `LV`, `DEFAULT_VARIANTS`) until a similar coordinated cutover.
