---
description: Prefer short-circuit guards for simple ASC shell conditions when their status and control flow are appropriate.
globs: '*.sh'
---

Use short-circuit guards for one simple condition and one action. Use a
multi-line `if` when branches or multiple actions need explicit control flow.
Preserve the resulting status and the behavior of `set -e` and callers. The
examples below assume a subsequent command or an otherwise unused status; a
false `if` without an else returns zero, while a false `&&` guard returns
nonzero. Keep the `if` where that difference matters.

`throw` exits the current shell after dispatching error hooks, while `error`
dispatches those hooks and returns a nonzero status. `notice` returns after its
own hooks. Handle `error` explicitly when the caller needs cleanup or recovery;
prefer `notice` only when continuation is intended.

# Anti-pattern example (don't)

## 1. Multiline condition when inline `||` or `&&` suffices

```sh
if [[ -z "$p_path" ]]; then
  throw "Error in $BASH_SOURCE line $LINENO: path required."
fi
```

## 2. Multiline condition when a short-circuit guard and multiline diagnostic suffice

```sh
if ! (cd "$tmp_dir" && bash asc/core/install.sh "$instance_path"); then
  echo >&2
  echo "Error in $BASH_SOURCE line $LINENO: unable to install ASC from '$tmp_dir'." >&2
  echo "-> Aborting (2)." >&2
  echo >&2
  exit 2
fi
```

## 3. Print any feedback without notice()

```sh
echo
echo "[stage2-setup] setting up $db_id DB ..."

f_db_setup "$db_id"

echo "[stage2-setup] setting up $db_id DB : done."
```

# Correct example (do)

## 1. Use inline syntax

Situate the exception message with this format :
Error in `$BASH_SOURCE` line `$LINENO`: path required.

```sh
[[ -z "$p_path" ]] && throw \
  "Error in $BASH_SOURCE line $LINENO: path required."
```

## 2. Pass the multiline diagnostic as a `throw` argument

`throw` / `error` take the diagnostic as `$p_args`. The default printf hook
prints `$p_args` and does not read stdin, so a heredoc into `throw` yields a
blank diagnostic. Pass the message as a quoted argument, and pass status as
`$p_code` when it must differ from the default `1`.

```sh
(cd "$tmp_dir" && bash asc/core/install.sh "$instance_path") || throw \
  "Error in $BASH_SOURCE line $LINENO: unable to install ASC from '$tmp_dir'." \
  2
```

Both the amount of text of the feedback or the amount of code to wrap determine
where line breaks occur :

```sh
(\
  cd "$tmp_dir"
  echo 'testing multiple lines of wrapped code'
  bash asc/core/install.sh "$instance_path" \
) || throw "
Error in $BASH_SOURCE line $LINENO: unable to install ASC from '$tmp_dir' with
longer feedback lines ; anything, including indenting, must work fine.
  Example of indented feedback line.
" 2
```

This applies to DSL calls too :

```sh
(\
  asc/dsl.sh "

ext-sync
cache-sync
data-sync
skills-sync
host-sync
remote-hosts-sync
stack-sync

"
) || throw "
Error in $BASH_SOURCE line $LINENO: unable to install ASC from '$tmp_dir' with
longer feedback lines ; anything, including indenting, must work fine.
  Example of indented feedback line.
" 2
```

Multi-line feedback enclosed in `"` quotes start and end with a blank line by design.

## 3. Choose feedback by category

Do not treat every `echo` as a mechanical `notice` or `throw` swap. Classify
by purpose and consumer. The older “stdout → notice, stderr → throw” blanket
is superseded by these categories:

| Category | Prefer |
|---|---|
| Bootstrapped stdout human feedback (progress / status; continuation intended; hooks acceptable) | `notice "…"` |
| Fatal diagnostic (exit the current shell once `throw` is available) | Quoted `throw "…"`; set `CODE=N` when status is not 1 |
| Recoverable stderr then `return` (caller continues) | Consider `error` with explicit status propagation after site-by-site review |
| Nonfatal warning / skip that continues successfully | Use `error` without returning if the feedback belongs on stderr; otherwise use `notice`, or discard feedback that does not need to exist |
| Machine-readable / protocol / generated output | Retain direct `printf` / redirects; never `notice` / `error` / `throw` |
| Prompts / interactive terminal UI | Retain direct shell I/O (`read -p`, confirmation text) |
| Pre-bootstrap / incomplete load | Context-appropriate direct stderr/exit until utils (and thus `notice`/`throw`) are available |
| `notice` / `error` output hooks and `hook()` dispatcher validation errors | Retain direct output / stderr+`return`; calling the dispatcher recursively recurses |

`error` returns nonzero even when the warning is nonfatal. Handle that status
so the caller continues successfully, including under `set -e`. Review hook
effects, consumers and output contracts before changing or discarding feedback.

Eligible human stdout progress and a fatal failure in the same bootstrapped
action can still look like:

```sh
notice "[stage2-setup] setting up $db_id DB ..."

f_db_setup "$db_id" || throw \
  "Error in $BASH_SOURCE line $LINENO: f_db_setup() failed."

notice "[stage2-setup] setting up $db_id DB : done."
```
