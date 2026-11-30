#!/usr/bin/env bash

##
# Verifies installation into project paths from the current ASC tree.
#
# @requires asc/vendor/shunit2
# @see asc/test/core.sh
#

. asc/bootstrap.sh

##
# Absolute and relative instance paths must receive the upstream directories.
#
test_install_copies_upstream_to_instance_paths() {
  local test_dir target relative_target dir status
  test_dir="$(mktemp -d "$PWD/data/tmp/install-test.XXXXXX")"
  mkdir -p "$test_dir/absolute target" "$test_dir/relative target"
  relative_target="${test_dir#"$PWD/"}/relative target"
  printf 'local settings\n' > "$relative_target/.asc_extensions_ignore"

  for target in "$test_dir/absolute target" "$relative_target"; do
    mkdir -p "$target/asc"
    mkdir -p "$target/data/test/frozen/local" "$target/data/test-results/frozen" "$target/data/test/report/local"
    printf 'old\n' > "$target/asc/old"
    printf 'local\n' > "$target/AGENTS.md"
    printf 'current frozen evidence\n' > "$target/data/test/frozen/local/result.txt"
    printf 'legacy frozen evidence\n' > "$target/data/test-results/frozen/result.txt"
    printf 'saved report\n' > "$target/data/test/report/local/report.txt"
    printf 'local readme\n' > "$target/data/test/report/local/README.md"
    bash asc/core/install.sh "$target" > "$test_dir/output" 2>&1
    status=$?
    assertEquals "installation succeeds for $target: $(cat "$test_dir/output")" 0 "$status"

    for dir in asc docs/specs/asc scripts/asc/contrib/asc \
      .agents/skills/asc-actions-priority .agents/skills/asc-author-code \
      .agents/skills/asc-author-docs .agents/skills/asc-mother-guard; do
      diff -qr "$dir" "$target/$dir" > /dev/null
      assertEquals "source copied to $target/$dir" 0 "$?"
    done

    for file in Spectral/Spectral-Regular.ttf SourceSans3/SourceSans3-Regular.ttf SourceCodePro-Powerline-Awesome-Regular.ttf; do
      cmp -s "data/doc/fonts/$file" "$target/data/doc/fonts/$file"
      assertEquals "PDF font installed: $file" 0 "$?"
    done

    assertFalse 'old core is replaced' "[ -f '$target/asc/old' ]"
    cmp -s AGENTS.asc.md "$target/AGENTS.asc.md"
    assertEquals 'shared instructions are copied' 0 "$?"
    assertEquals 'instance instructions are preserved' 'local' "$(cat "$target/AGENTS.md")"
    assertEquals 'current frozen evidence is preserved' 'current frozen evidence' "$(cat "$target/data/test/frozen/local/result.txt" 2>/dev/null)"
    assertEquals 'legacy frozen evidence is preserved' 'legacy frozen evidence' "$(cat "$target/data/test-results/frozen/result.txt" 2>/dev/null)"
    assertEquals 'test report is preserved' 'saved report' "$(cat "$target/data/test/report/local/report.txt" 2>/dev/null)"
    assertEquals 'existing sidecar is preserved' 'local readme' "$(cat "$target/data/test/report/local/README.md")"
    cmp -s data/test/result/local/README.md "$target/data/test/result/local/README.md"
    assertEquals 'missing result sidecar is installed' 0 "$?"
    cmp -s data/log/README.md "$target/data/log/README.md"
    assertEquals 'missing log sidecar is installed' 0 "$?"
    cmp -s data/doc/fixtures/graphviz-er.md "$target/data/doc/fixtures/graphviz-er.md"
    assertEquals 'missing document fixture is installed' 0 "$?"
    cmp -s scripts/asc/local/README.md "$target/scripts/asc/local/README.md"
    assertEquals 'missing local scripts sidecar is installed' 0 "$?"

    if [[ "$target" == "$relative_target" ]]; then
      assertEquals 'existing extension settings are preserved' 'local settings' "$(cat "$target/.asc_extensions_ignore")"
    else
      assertEquals 'default extension settings are installed' "$(cat .asc_extensions_ignore)" "$(cat "$target/.asc_extensions_ignore" 2>/dev/null)"
    fi
  done

  rm -rf "$test_dir"
}

##
# Upgrade applies the same instance-owned file handling as installation.
#
test_upgrade_copies_reference_files_and_preserves_local_configuration() {
  local test_dir target upstream status
  test_dir="$(mktemp -d "$PWD/data/tmp/upgrade-test.XXXXXX")"
  target="$test_dir/instance"
  upstream="$target/data/tmp/upstream-asc"
  mkdir -p "$upstream" "$target/asc" "$target/data/test/report/local"
  printf 'saved report\n' > "$target/data/test/report/local/report.txt"
  mkdir -p "$target/data/doc/fonts/Spectral" "$upstream/data"
  printf 'local font\n' > "$target/data/doc/fonts/Spectral/Spectral-Bold.ttf"
  mkdir -p "$upstream/data/doc" "$upstream/data/test/result/local" "$upstream/data/log"
  cp -a data/doc/fonts data/doc/fixtures "$upstream/data/doc/"
  cp data/test/result/local/README.md "$upstream/data/test/result/local/README.md"
  cp data/log/README.md "$upstream/data/log/README.md"
  cp -a asc "$target/"
  cp -a asc docs scripts .agents AGENTS.asc.md AGENTS.md README.md .asc_extensions_ignore .gitignore Makefile "$upstream/"
  printf 'local settings\n' > "$target/.asc_extensions_ignore"
  printf 'local ignore\n' > "$target/.gitignore"
  printf 'fix-perms:\n\t@bash asc/instance/fix_perms.sh\n' > "$target/Makefile"
  printf 'local instructions\n' > "$target/AGENTS.md"

  (cd "$target" && bash asc/core/upgrade.sh n k) > "$test_dir/output" 2>&1
  status=$?
  assertEquals "upgrade succeeds: $(cat "$test_dir/output")" 0 "$status"
  assertEquals 'local extension settings preserved' 'local settings' "$(cat "$target/.asc_extensions_ignore")"
  assertEquals 'local ignore preserved' 'local ignore' "$(cat "$target/.gitignore")"
  assertEquals 'local Makefile preserved' "$(printf 'fix-perms:\n\t@bash asc/instance/fix_perms.sh')" "$(cat "$target/Makefile")"
  assertEquals 'local instructions preserved' 'local instructions' "$(cat "$target/AGENTS.md")"
  assertEquals 'local font preserved' 'local font' "$(cat "$target/data/doc/fonts/Spectral/Spectral-Bold.ttf")"
  cmp -s "$upstream/data/doc/fonts/Spectral/Spectral-Regular.ttf" "$target/data/doc/fonts/Spectral/Spectral-Regular.ttf"
  assertEquals 'missing PDF font installed on upgrade' 0 "$?"
  assertEquals 'test report preserved' 'saved report' "$(cat "$target/data/test/report/local/report.txt" 2>/dev/null)"
  cmp -s "$upstream/data/test/result/local/README.md" "$target/data/test/result/local/README.md"
  assertEquals 'missing result sidecar installed on upgrade' 0 "$?"

  for file in .asc_extensions_ignore .gitignore Makefile; do
    cmp -s "$upstream/$file" "$target/$file.asc-upstream-copy"
    assertEquals "upstream copy of $file is available" 0 "$?"
  done

  cmp -s "$upstream/README.md" "$target/README.asc.md"
  assertEquals 'upstream README is available' 0 "$?"
  rm -rf "$test_dir"
}

. asc/vendor/shunit2/shunit2
