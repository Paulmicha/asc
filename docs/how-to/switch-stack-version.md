# Switch the active stack version

Run from the ASC project root and replace `foobar-2025` with the version you want to activate.

Switching between stack versions has its own little convenience script, usually followed by an "instance rebuild" action :

```sh
make switch-stack-version 'foobar-2025'
make rebuild
# Or :
asc/instance/switch_stack_version.sh 'foobar-2025'
asc/instance/rebuild.sh
```

The switch reinitializes ASC with the selected version. The rebuild shown in the example is a follow-up when you need to [rebuild the stack](rebuild-compose-stack.md).
