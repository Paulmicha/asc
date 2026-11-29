# ASC domain-specific language : *DSL* syntax

&lt;proposal-2026-11-27&gt;

Working interface (in this tree; gate acceptance is separate — see
[DSL spec](docs/specs/asc/dsl.md)):

- Direct: `asc/dsl.sh '<expression>'` (in-process: `f_asc_dsl`)
- Make: `ASC_DS_EXPR='<expression>' make ds` — the expression is never a Make goal

Pivot entry points remain ordinary Make actions (not the DSL carrier), e.g.
`start` → `make start` → `asc/instance/start.sh`. Open DSL grammar and
combinators stay in the spec and dated proposals below. **Mark unsupported
examples where they appear:** boolean/named option sketches, `;` / parallel /
pipe combinators, and filename embedding are deferred or proposed — not the
working newline-sequenced pivot/`pN` slice described in the DSL spec.

&lt;/proposal-2026-11-27&gt;

&lt;proposal-2026-11-18&gt;

Older note: `asc/dsl.sh` / `make ds` wiring and Make quoting verification.
Superseded for the lead paragraph by `proposal-2026-11-27`; kept for history.

&lt;/proposal-2026-11-18&gt;

&lt;proposal-2026-11-19&gt;

Older note: same working interface as above (`asc/dsl.sh`, `ASC_DS_EXPR`).
Superseded for section lead by `proposal-2026-11-27`; kept for history.

&lt;/proposal-2026-11-19&gt;

## Arguments

Arguments are specified using `()` and are separated by `,` :

- `slug(foobar,bar,baz)` → `asc/instance/slug.sh 'foobar' 'bar' 'baz'`

Special characters are usually forbidden, but the DSL supports the following custom substitutions :

- if you need to pass the wildcard character `*`, use `%` in the DSL syntax
- Same for `**` : use `%%`

**Positional arguments :**

- `a` = `$@` (all arguments are forwarded "as is")
- `s1` = all arguments are forwarded "as is" after shifting 1 argument
- `s2` = all arguments are forwarded "as is" after shifting 2 arguments, etc.
- `p1` = `$1`
- `p2` = `$2`
- etc.

&lt;proposal-2026-11-18&gt;

The proposed caller binds its argv with
`f_asc_dsl '<expression>' -- "$@"`. `slug(p1)` uses the first bound value
and `slug('p1')` uses the literal string `p1`.

&lt;/proposal-2026-11-18&gt;

**Boolean options :** (shrink all `--` to `-` in prefixed syntax)

&lt;proposal-2026-11-27&gt;

**Unsupported / deferred** in the working interpreter (options slice not landed).
Sketches only:

&lt;/proposal-2026-11-27&gt;

- `b-y` = `-y` = any boolean option prefixed by a single `-`
- `bb-oneline` = `--oneline` = any boolean option prefixed by a double `--`
- `ba` = all boolean options prefixed by a single `-` are forwarded - and ONLY those boolean options
- `bba` = all boolean options prefixed by a double `--` are forwarded - and ONLY those boolean options

**Named options :**

&lt;proposal-2026-11-27&gt;

**Unsupported / deferred** as hyphen-attached sketches; see the 2026-11-19
proposal and DSL spec for the proposed comma / `~` contract. The parser still
rejects `~`.

&lt;/proposal-2026-11-27&gt;

- `o-m-4` = `-m 4` = any named option prefixed by a single `-`
- `oo-max-4` = `--max 4` = any named option prefixed by a double `--`
- `o-max~4` = `-max=4` = any named option prefixed by a single `-` with an `=` sign before the value
- `oo-max~4` = `--max=4` = any named option prefixed by a double `--` with an `=` sign before the value
- `oa` = all named options prefixed by a single `-` are forwarded - and ONLY those named options
- `ooa` = all named options prefixed by a double `--` are forwarded - and ONLY those named options

&lt;proposal-2026-11-19&gt;

**Supersedes** the hyphen-attached Named options sketches above (`o-m-4`,
`oo-max-4`, `oe-max-4`, `ooe-max-4`). Prefer comma-separated literals already
in the grammar, e.g. `pivot(-m,4)` → `-m` then `4`, and `pivot(--max,4)` →
`--max` then `4`. For a single attached `name=value` argv entry, require
`~`: `oe-max~4` → `-max=4`, `ooe-max~4` → `--max=4`, `ooe-output-file~` →
`--output-file=`. Split on the first `~`; empty values and later tildes in
the value are allowed; the value part is literal (`p1` / `%` not expanded
there). Commas separate DSL argument expressions only; space-separated forms
such as `pivot(-q file)` are not accepted. Program text must not contain raw
`=` (including in quotes); pass `=` via bindings or via `~`-generated argv.
Full contract:
[Argument separators and attached option values](docs/specs/asc/dsl.md#argument-separators-and-attached-option-values-proposed-contract)
and [Raw equals character ban](docs/specs/asc/dsl.md#raw-equals-character-ban-proposed-contract).
The current parser still rejects `~` until an options slice lands.

&lt;/proposal-2026-11-19&gt;

## Variables

&lt;proposal-2026-11-27&gt;

**Proposed / unsupported** in the working interpreter (`v-` bindings are
rejected today). Sketches only:

&lt;/proposal-2026-11-27&gt;

**Any bash var in (hook) calling scope :**

Using the `v-` prefix :

- `v-input_file_path` = whatever value the `$input_file_path` bash variable has e.g. in a `hook()` calling scope.

This is useful for the example mentionned below : `*/$subject/transcribe-file(v-input_file_path).pre-index.hook.sh`

## Functions

&lt;proposal-2026-11-27&gt;

**Proposed / unsupported** in the working interpreter (bracketed function calls
are rejected today). Sketches only:

&lt;/proposal-2026-11-27&gt;

**Any (whitelisted) bash function :**

Using `[]` enclosure :

- `[echo(a)]` = calls `echo "$@"`
- `[f_db_clear(foobar)]` = calls `f_db_clear 'foobar'`
- `[f_db_clear(v-DB_NAME)]` = calls `f_db_clear "$DB_NAME"`

The DSL uses subshells for nested cases like `[f_db_clear([slug(p1)])]` :

```sh
f_db_clear "$(slug 'foobar')"
```

&lt;proposal-2026-11-18&gt;

`[f_db_clear(slug(p1))]` shows a listed function receiving stdout from
the `slug` pivot as one argument. The [draft DSL spec](docs/specs/asc/dsl.md#nested-calls-proposed)
covers nested failures and the open function list.

&lt;/proposal-2026-11-18&gt;

## Chaining

&lt;proposal-2026-11-27&gt;

**Unsupported / deferred:** the `;` token and related combinators are not in
the working newline-sequenced slice. Examples below are sketches only.

&lt;/proposal-2026-11-27&gt;

- `[echo(v-baz)];echo(foobar)` = calls `echo "$baz" ; echo 'foobar'`
- `[echo(v-baz)];;echo(foobar)` = calls `echo "$baz" && echo 'foobar'`

&lt;proposal-2026-11-18&gt;

Each listed function or builtin call carries brackets, as in
`[echo(v-baz)];[echo(foobar)]`. Bare call names resolve ASC pivots.

&lt;/proposal-2026-11-18&gt;

## Parallel

&lt;proposal-2026-11-27&gt;

**Unsupported / deferred** combinator sketch:

&lt;/proposal-2026-11-27&gt;

- `[echo(v-baz)]-;-echo(foobar)` = calls `echo "$baz" & echo 'foobar' ; wait`

## Piping

&lt;proposal-2026-11-27&gt;

**Unsupported / deferred** combinator sketch:

&lt;/proposal-2026-11-27&gt;

- `[echo(v-baz)]+grep(foobar)` = calls `echo "$baz" | grep 'foobar'`

## Conditional execution

&lt;proposal-2026-11-27&gt;

**Proposed / unsupported** (`++` fallback is rejected today). Sketch only:

&lt;/proposal-2026-11-27&gt;

- `[echo(v-baz)]++[exit(1)]` = calls `echo "$baz" || exit 1`

&lt;proposal-2026-11-18&gt;

`++` runs a fallback on failure. Use a pivot or a listed function as the
fallback. The interpreter returns status to the embedding, which can
then exit or run cleanup.

&lt;/proposal-2026-11-18&gt;

## Redirecting

&lt;proposal-2026-11-27&gt;

**Proposed / unsupported** redirect sketches:

&lt;/proposal-2026-11-27&gt;

- `[echo(v-baz)]--v-output_file_path` = calls `echo "$baz" > "$output_file_path"`
- `[echo(v-baz)]---v-output_file_path` = calls `echo "$baz" >> "$output_file_path"`

## Iterations (= loops, foreach, for ... in)

&lt;proposal-2026-11-27&gt;

**Proposed / unsupported** iteration sketches:

&lt;/proposal-2026-11-27&gt;

Loop on **array items** :

- `[[echo(v-item)]v-foobar_arr]` yields :

```sh
for item in "${foobar_arr[@]}"; do
  echo "$item"
done
```

Loop on **output lines** (or on anything that can go inside `[]`) :

- `[[echo(v-item)]myfunc]` yields :

```sh
while read -r item; do
  echo "$item"
done < <(myfunc)
```

## Filename-safety

&lt;proposal-2026-11-27&gt;

**Proposed**, not current contract: embedding DSL-like call syntax in a
filename so a simple action or combination is expressed in the path itself.
Multi-OS filename safety (Linux, Windows, iOS) and hook discovery for that
shape are unverified. Example of the proposed idea only:

```text
*/$subject/transcribe-file(v-input_file_path).pre-index.hook.sh
```

Supported grammar and discovery remain open (see also `proposal-2026-11-18`).

&lt;/proposal-2026-11-27&gt;

&lt;proposal-2026-11-18&gt;

The filename example is a proposed hook convention. Its supported grammar
and discovery behavior remain open.

&lt;/proposal-2026-11-18&gt;

## DSL examples

&lt;proposal-2026-11-28&gt;

The examples below include design sketches. Builder `gen` is a stub, nested
workflow expressions are beyond the implemented DSL grammar, and the
`core-sync` script sketches a synchronization workflow. The `prompt` action
is a stub. The `transcribe-file` action lives in the
[contrib transcription extension](scripts/asc/contrib/asc/transcription/transcribe/file.sh).
The [DSL specification](docs/specs/asc/dsl.md#current-implementation) lists the
working interface. The
[Rust action runner](docs/ideas/2026/11/28-rust-action-runner.md) is an idea under
discussion.

&lt;/proposal-2026-11-28&gt;

The authoritative form of expressing one's need is the following :

"In order to achieve X I need: first Task 1, then Task 2, Then e.g. combinations, batch..."

1. Agents skills, or even plans, may be partly or wholly expressed in *.dsl.txt
1. The go game analogy is meant to orient the semantic space strategy in relation to human prose (like domain names, but in occupying names and verbs in this competing space for clever "namespaces"), under this undeerlying question : how is this most eloquently and naively expressed in simple english ?
1. This is where the languages meet : prose and code, pivoted both ways.
1. The preferred words for actions and subjects must be carefully chosen.
1. Puns intended are welcome, if not too heavily.

There may exist guidelines in docs to orient decisions, such as ordering actions by subjects - like (either) :

- `$subject` / `$action`
- `$subject` / `$object` / `$action`

Example :

`db-dump(path/to/foobar.sql.gz)` pivoting to `asc/extensions/db/db/dump.sh`

Above, the path `asc/extensions/db` is the relative DSL "execution context". This could inform sandboxing and general permissions handling.

Other example :

`transcribe-file(path/to/file.mp4)` pivoting to `asc/extensions/transcription/transcribe/file.sh path/to/file.mp4`

Thanks to the magically disappearing `instance` subject (the default subject is the ASC project instance itself, in PROJECT_DOCROOT), you can get minimal things like :

`gen(path/to/foobar.yml)` pivoting to `asc/extensions/builder/instance/gen.sh path/to/foobar.yml`

There are infinite examples of "normal" things like :

`core-sync` pivoting to `asc/core/sync.sh`

In DSL, combinations freely operate :

```txt
report(
  plan-exec(
    plan(
      goal(path/to/foobar.yml)

      idea(path/to/idea-1.md)
      idea(path/to/idea-2.md)
      idea(path/to/idea-3.md)

      need(plan-tests)
      need(plan-skills)
      need(plan-tools)
      need(plan-guardrails)
      need(plan-tasks)

      need(
        decision(
          chat(
            agent-role(reviewer)
            prompt(path/to/foobar.prompt.md)
          )
        )
      )
    )
  )
)
```

Template processing is a good hook implementation opportunity, with any variants
we'd like - take this string for example in hypothetical `path/to/foobar.prompt.md` :

"For the following '{{ subject }}', I need to create a new pivot with variants control for an action : '{{ action }}'."

The prompt itself is a string template, that's why the `prompt` pivot (`asc/extensions/agent/instance/prompt.sh`) exists.

Depending on the selected agent role, it may ultimately produce calls like :

```txt
make model-prompt 'codex' 'gpt-6.1-terra-high' 'worspace-foobar' 'path/to/foobar.prompt.md'
```
