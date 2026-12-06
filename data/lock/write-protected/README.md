# data/lock/write-protected

Like `data/build/tpl`, this folder acts as a "docroot swap".

The matching is done by appending the desired file relative path from PROJECT_DOCROOT with the `data/lock/write-protected` prefix.

If we compare with the builder template instanciation pattern :

|  | target path | matching path |
|--|-------------|---------------|
| Builder templates | `scripts/asc/extend/foobar/toto.sh` | `data/build/tpl/scripts/asc/extend/foobar/toto.sh.yml` |
| Lock | `scripts/asc/extend/foobar/toto.sh` | `data/lock/write-protected/scripts/asc/extend/foobar/toto.sh.yml` |
