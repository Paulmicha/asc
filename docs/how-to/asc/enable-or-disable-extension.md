# Enable or disable an ASC extension

Edit `.asc_extensions_ignore` : like `.gitignore` files, it lists *disabled extensions* (extensions *not* listed in there are *enabled*). Each line must be either :

- an extension dir name in `asc/extensions` (e.g. `db`, `workflow`, `rules`, etc.),
- or a namespace-prefixed contrib extension dir name in `scripts/asc/contrib` (e.g. `asc/arcadedb`, `asc/docling`, `asc/ollama`, etc. - where the prefix is the `$vendor/` name).

Add its entry to disable it or remove the entry to enable it. If a variant of `.asc_extensions_ignore` is selected for the instance, edit that file. Use [List ASC extensions](list-extensions.md) to check the extension name and [Reinitialize an ASC instance](reinitialize-instance.md) to refresh generated entry points.
