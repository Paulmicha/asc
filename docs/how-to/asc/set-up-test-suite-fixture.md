# Set up a shared test suite fixture

Add the setup function to the shUnit2 suite. Add teardown when the fixture needs cleanup, and replace the placeholder with the commands for the fixture.

Test suites can implement the following special functions picked up by shunit2 :

```sh
oneTimeSetUp() {
  # This runs ONCE before any test starts.
  :
}
```

```sh
oneTimeTearDown() {
  # Only when teardown is needed (purge, cleanup). Omit if empty.
  :
}
```

See the embedded vendor [shunit2 README](../../../asc/vendor/shunit2/README.md) for additional details.
