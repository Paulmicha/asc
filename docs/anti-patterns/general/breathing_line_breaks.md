---
description: Use breathing line breaks to make logical groups and blocks of code easy to scan.
globs: '*.sh, *.yml, *.py, *.js, *.jsx, *.php, *.rust, *.go, *.java, *.c, *.cpp'
---

A block of code is something like a condition, any kind of loop or piped
sequence, a subshell wrapper `( ... )`, a `case ... esac` block, a function
declaration, or a generic separation starting with one or more lines of
`#`-commented explanations.

If no line breaks separate lines or blocks of code at the same indentation
level, they are assumed to be grouped by nature or matter. Everything else
needs breathing blank lines before and after:

- Before, unless the indentation level goes up.
- After, unless it is the last line at the current indentation level.

Keep comments together with the code they explain. Other formatting rules
belong in `.editorconfig`.

For a `case ... esac` block with a single option, place the option on the
same line as `case ... in` and omit the final `;;`, as in the correct example
below. Use this shorter form only for single-option cases.

# Anti-pattern example (don't)

```sh
while IFS= read -r font_rel || [[ -n "$font_rel" ]]; do
  [[ -z "$font_rel" || "$font_rel" == \#* ]] && continue
  case "$font_rel" in
    /*|*..*)
      throw "Error in $BASH_SOURCE line $LINENO: invalid font manifest path '$font_rel'."
      ;;
  esac
  font_src="data/doc/fonts/$font_rel"
  [[ -f "$font_src" ]] || throw \
    "Error in $BASH_SOURCE line $LINENO: font manifest entry missing at '$font_src'."
  if [[ "$font_rel" == */* ]]; then
    mkdir -p "$p_instance_path/data/doc/fonts/${font_rel%/*}" || throw \
      "Error in $BASH_SOURCE line $LINENO: unable to create parent for font '$font_rel'."
  fi
  cp -n "$font_src" "$p_instance_path/data/doc/fonts/$font_rel" || throw \
    "Error in $BASH_SOURCE line $LINENO: unable to copy font '$font_rel'."
done < data/doc/fonts/SHARED.manifest
```

# Correct example (do)

```sh
while IFS= read -r font_rel || [[ -n "$font_rel" ]]; do
  [[ -z "$font_rel" || "$font_rel" == \#* ]] && continue

  case "$font_rel" in /*|*..*)
    throw "Error in $BASH_SOURCE line $LINENO: invalid font manifest path '$font_rel'."
  esac

  font_src="data/doc/fonts/$font_rel"

  [[ -f "$font_src" ]] || throw \
    "Error in $BASH_SOURCE line $LINENO: font manifest entry missing at '$font_src'."

  if [[ "$font_rel" == */* ]]; then
    mkdir -p "$p_instance_path/data/doc/fonts/${font_rel%/*}" || throw \
      "Error in $BASH_SOURCE line $LINENO: unable to create parent for font '$font_rel'."
  fi

  cp -n "$font_src" "$p_instance_path/data/doc/fonts/$font_rel" || throw \
    "Error in $BASH_SOURCE line $LINENO: unable to copy font '$font_rel'."
done < data/doc/fonts/SHARED.manifest
```
