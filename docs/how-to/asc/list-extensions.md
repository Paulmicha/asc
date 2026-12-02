# List ASC extensions

Run from the ASC project root. Pick one of the commands for the filter you need.

The `make list-extensions` allows to inspect what's in current project instance :

```sh
# List enabled extensions only (default) :
make list-extensions
# Or :
asc/instance/list_extensions.sh

# List all extensions (enabled + disabled) :
make list-extensions 'a'
make list-extensions 'all'
# Or :
asc/instance/list_extensions.sh 'a'
asc/instance/list_extensions.sh 'all'

# List disabled extensions only :
make list-extensions 'd'
make list-extensions 'disabled'
# Or :
asc/instance/list_extensions.sh 'd'
asc/instance/list_extensions.sh 'disabled'
```
