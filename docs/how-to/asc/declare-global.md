# Declare an ASC global

There are 2 ways to customize or add globals :

1. by editing `env.yml` configuration files. Various names can be used so later lookup files **replace** values between instance types, and the YAML syntax is then transformed into globals declarations (and/or `f_instance_init()` arguments). You can see an example file in this repo's docroot : `SPECIMEN.env.yml`, which you can rename to `env.yml` (or `.env-local.yml`) to quickly get started.
1. by providing `global.vars.sh` file(s) in active dirs.

The `env.yml` method is meant for simple declarations, while `global.vars.sh` allow things like deferred and/or conditional assignments, dynamic values, and plain bash scripting.

## Control initialization prompts

By default, when "instance init" runs (= `make init` = `asc/instance/init.sh`, also called during `reinit`), if the `-y` flag is not used, every global will trigger a terminal prompt (i.e. `read`) in order to manually input or confirm the default value.

If all you need is a constant, the following syntax will not prompt for user input in terminal during *instance init* :

```sh
global MY_CONSTANT_VALUE "the value"
```

The same declaration using the `env.yml` method can be done in the following *strictly equivalent* ways :

```yaml
my:
  constant:
    value: the value
```

```yaml
my_constant:
  value: the value
```

```yaml
my_constant_value: the value
```

And if you need to always prompt for input during *instance init* (when the `-y` flag is not set), use only the 1st argument :

```sh
global MUST_INPUT_ON_INIT
```

The declaration determines whether initialization asks for a value. The `-y` option suppresses prompts. See [List global lookup paths](list-global-lookup-paths.md) to check which declarations your instance sees.
