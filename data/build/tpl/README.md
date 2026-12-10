# data/build/tpl

This folder acts as a "docroot swap", like overrides, but it is used to generate files from templates.

The matching is done by appending the desired file relative path from PROJECT_DOCROOT with the `data/build/tpl` prefix.

If we compare the builder template instanciation pattern with the overrides pattern :

|  | target path | matching path |
|--|-------------|---------------|
| Overrides | `asc/git/init.hook.sh` | `scripts/asc/override/asc/git/init.hook.sh` |
| Builder templates | `scripts/asc/extend/foobar/toto.sh` | `data/build/tpl/scripts/asc/extend/foobar/toto.sh.yml` |

In the example above, running :

```sh
make tpl asc/extensions/builder/subject/action.tpl.sh scripts/asc/extend/foobar/toto.sh
```

Will generate (overwrite) file `scripts/asc/extend/foobar/toto.sh`from the template file `asc/extensions/builder/subject/action.tpl.sh` using (by default) the "docroot swapped" hydration data from `data/build/tpl/scripts/asc/extend/foobar/toto.sh.yml`.

That Yaml file provides the values used to hydrate the template, and the variables parsing works like the PROJECT_DOCROOT `env.yml` (+ optional variants) file(s).

In our example, the template file contains :

```txt
#!/usr/bin/env bash

##
# {{ docblock }}
#
# @example
#   {{ example }}
#

{{ slot }}

```

Providing a "hydration data file" like :

```yml
docblock: Foobar Toto docblock lines go here.
example: tpl-render(docblock_example,foobar-toto)
slot: 'echo "Hello world"'
```

Would generate the file `scripts/asc/extend/foobar/toto.sh` with contents :

```sh
#!/usr/bin/env bash

##
# Foobar Toto docblock lines go here.
#
# @example
#   make foobar-toto
#   # Or :
#   scripts/asc/extend/foobar/toto.sh
#

echo "Hello world"

```
