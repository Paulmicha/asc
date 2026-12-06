# data/lock

Like `data/build/tpl`, the data sidecar folder `data/lock` acts as a "docroot swap".

The matching is done by appending the desired relative path from PROJECT_DOCROOT with the `data/lock` prefix.

If we compare with the builder template instanciation pattern :

|  | target path | matching path |
|--|-------------|---------------|
| Builder templates | `scripts/asc/extend/foobar/toto.sh` | `data/build/tpl/scripts/asc/extend/foobar/toto.sh.yml` |
| Folder lock | `scripts/asc/extend/foobar` | `data/lock/scripts/asc/extend/foobar.yml` |
| File lock | `scripts/asc/extend/foobar/toto.sh` | `data/lock/scripts/asc/extend/foobar/toto.sh.yml` |
