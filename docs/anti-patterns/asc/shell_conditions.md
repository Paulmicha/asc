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

`throw` and `notice` share the same short-circuit conditional shape, but they
are not drop-in substitutes: `throw` exits the current shell, while `notice`
returns. Prefer `notice` in that shape only when continuation is intended.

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

`throw` exports `ARGS` from its arguments. The default echo hook prints
`ARGS` and does not read stdin, so a heredoc into `throw` yields a blank
diagnostic. Pass the message as a quoted argument, and set `CODE` when the
exit status must differ from the default `1`.

```sh
(cd "$tmp_dir" && bash asc/core/install.sh "$instance_path") || CODE=2 throw \
  "Error in $BASH_SOURCE line $LINENO: unable to install ASC from '$tmp_dir'."
```

Both the amount of text of the feedback or the amount of code to wrap determine
where line breaks occur :

```sh
(\
  cd "$tmp_dir"
  echo 'testing multiple lines of wrapped code'
  bash asc/core/install.sh "$instance_path" \
) || CODE=2 throw "
Error in $BASH_SOURCE line $LINENO: unable to install ASC from '$tmp_dir' with
longer feedback lines ; anything, including indenting, must work fine.
  Example of indented feedback line.
"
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
) || CODE=2 throw "
Error in $BASH_SOURCE line $LINENO: unable to install ASC from '$tmp_dir' with
longer feedback lines ; anything, including indenting, must work fine.
  Example of indented feedback line.
"
```

Multi-line feedback enclosed in `"` quotes start and end with a blank line by design.

## 3. Deprecate echo everywhere in a systematic refactor

We must now use `notice` instead, everwhere echo (deprecated) was used to output
to *stdout* (but not *stderr*, in which case, we must use `throw` instead).

```sh
notice "[stage2-setup] setting up $db_id DB ..."

f_db_setup "$db_id" || throw \
  "Error in $BASH_SOURCE line $LINENO: f_db_setup() failed."

notice "[stage2-setup] setting up $db_id DB : done."
```
