#!/usr/bin/env bash

##
# Verifies installation into project paths from the current ASC tree.
#
# @requires asc/vendor/shunit2
# @see asc/core/test.sh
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
    mkdir -p "$target/docs/how-to/asc"
    if [[ "$target" != "$relative_target" ]]; then
      printf 'old guide\n' > "$target/docs/how-to/asc/migrate-a-shared-contract.md"
    fi
    printf 'local guide\n' > "$target/docs/how-to/asc/local-guide.md"
    mkdir -p "$target/.agents/skills/asc-upstream-sync" "$target/.agents/skills/custom-skill"
    printf 'old ASC content\n' > "$target/.agents/skills/asc-upstream-sync/old"
    printf 'instance skill\n' > "$target/.agents/skills/custom-skill/SKILL.md"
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

    cmp -s docs/how-to/asc/migrate-a-shared-contract.md "$target/docs/how-to/asc/migrate-a-shared-contract.md"
    assertEquals 'shared migration guide is refreshed' 0 "$?"
    assertEquals 'neighboring instance guide is preserved' 'local guide' \
      "$(cat "$target/docs/how-to/asc/local-guide.md")"

    cmp -s AGENTS.asc.md "$target/AGENTS.asc.md"
    assertEquals 'shared instructions are copied' 0 "$?"
    assertTrue 'required upstream sync skill is installed' \
      "[ -f '$target/.agents/skills/asc-upstream-sync/SKILL.md' ]"
    assertFalse 'old ASC skill contents are replaced' \
      "[ -f '$target/.agents/skills/asc-upstream-sync/old' ]"
    assertEquals 'instance skill is preserved' 'instance skill' \
      "$(cat "$target/.agents/skills/custom-skill/SKILL.md")"
    assertEquals 'instance instructions are preserved' 'local' "$(cat "$target/AGENTS.md")"
    assertEquals 'current frozen evidence is preserved' 'current frozen evidence' "$(cat "$target/data/test/frozen/local/result.txt" 2>/dev/null)"
    assertEquals 'legacy frozen evidence is preserved' 'legacy frozen evidence' "$(cat "$target/data/test-results/frozen/result.txt" 2>/dev/null)"
    assertEquals 'test report is preserved' 'saved report' "$(cat "$target/data/test/report/local/report.txt" 2>/dev/null)"
    assertEquals 'existing sidecar is preserved' 'local readme' "$(cat "$target/data/test/report/local/README.md")"

    cmp -s data/test/result/local/README.md "$target/data/test/result/local/README.md"
    assertEquals 'missing result sidecar is installed' 0 "$?"

    cmp -s data/log/README.md "$target/data/log/README.md"
    assertEquals 'missing log sidecar is installed' 0 "$?"

    cmp -s data/lock/README.md "$target/data/lock/README.md"
    assertEquals 'missing lock sidecar is installed' 0 "$?"

    cmp -s data/doc/fixtures/graphviz-er.md "$target/data/doc/fixtures/graphviz-er.md"
    assertEquals 'missing document fixture is installed' 0 "$?"

    cmp -s scripts/asc/local/README.md "$target/scripts/asc/local/README.md"
    assertEquals 'missing local scripts sidecar is installed' 0 "$?"

    if [[ "$target" == "$relative_target" ]]; then
      assertEquals 'existing extension settings are preserved' 'local settings' "$(cat "$target/.asc_extensions_ignore")"
    else
      assertEquals 'default extension settings are installed' "$(cat .asc_extensions_ignore)" "$(cat "$target/.asc_extensions_ignore" 2>/dev/null)"
    fi

    # Archive contract guidance must not markdown-link mother-only plans.
    # (Other installed specs may still cite plans historically; that is a
    # separate cleanup. This check covers skills + test-archive + sidecars.)
    assertTrue 'distributed test-archive spec is installed' \
      "[ -f '$target/docs/specs/asc/test-archive.md' ]"
    plans_link_hits="$(grep -n -E '\]\([^)]*(docs/plans/|\.\./plans/)[^)]*\)' \
      "$target/docs/specs/asc/test-archive.md" \
      "$target/.agents/skills/asc-author-code/SKILL.md" \
      "$target/.agents/skills/asc-author-docs/SKILL.md" \
      "$target/data/test/result/local/README.md" \
      "$target/data/test/frozen/local/README.md" \
      2>/dev/null || true)"
    assertEquals "no plan markdown links in archive guidance for $target: $plans_link_hits" \
      '' "$plans_link_hits"
  done

  rm -rf "$test_dir"
}

##
# Font install copies only SHARED.manifest entries, not extra source-tree files.
#
test_install_does_not_copy_unmanifested_fonts() {
  local test_dir source target status

  test_dir="$(mktemp -d "$PWD/data/tmp/install-fonts-test.XXXXXX")"
  source="$test_dir/source-asc"
  target="$test_dir/instance"
  mkdir -p "$target" "$source"
  cp -a asc docs scripts .agents AGENTS.asc.md AGENTS.md README.md README.asc.md \
    .asc_extensions_ignore .gitignore Makefile "$source/"
  mkdir -p "$source/data/doc" "$source/data/test/result/local" \
    "$source/data/test/frozen/local" "$source/data/test/report/local" \
    "$source/data/log" "$source/data/lock" "$source/data/asc" "$source/data/cron" \
    "$source/data/db/dumps/local" "$source/data/host/local" \
    "$source/data/instance/local" "$source/data/thread" \
    "$source/scripts/asc/local"
  cp -a data/doc/fonts data/doc/fixtures "$source/data/doc/"
  cp data/test/result/local/README.md "$source/data/test/result/local/"
  cp data/test/frozen/local/README.md "$source/data/test/frozen/local/"
  [[ -f data/test/report/local/README.md ]] && cp data/test/report/local/README.md "$source/data/test/report/local/"
  cp data/log/README.md "$source/data/log/"
  cp data/lock/README.md "$source/data/lock/"
  [[ -f data/asc/README.md ]] && cp data/asc/README.md "$source/data/asc/"
  [[ -f data/cron/README.md ]] && cp data/cron/README.md "$source/data/cron/"
  [[ -f data/db/dumps/local/README.md ]] && cp data/db/dumps/local/README.md "$source/data/db/dumps/local/"
  [[ -f data/host/local/README.md ]] && cp data/host/local/README.md "$source/data/host/local/"
  [[ -f data/instance/local/README.md ]] && cp data/instance/local/README.md "$source/data/instance/local/"
  [[ -f data/thread/README.md ]] && cp data/thread/README.md "$source/data/thread/"
  [[ -f scripts/asc/local/README.md ]] && cp scripts/asc/local/README.md "$source/scripts/asc/local/"

  printf 'not-shared\n' > "$source/data/doc/fonts/instance-only.ttf"

  assertFalse 'precondition: instance-only font is not in manifest' \
    "grep -qx 'instance-only.ttf' '$source/data/doc/fonts/SHARED.manifest'"

  (cd "$source" && bash asc/core/install.sh "$target") > "$test_dir/output" 2>&1
  status=$?

  assertEquals "install from source with extra font: $(cat "$test_dir/output")" 0 "$status"
  assertFalse 'unmanifested font must not be installed' \
    "[ -f '$target/data/doc/fonts/instance-only.ttf' ]"
  assertTrue 'shared font still installed' \
    "[ -f '$target/data/doc/fonts/Spectral/Spectral-Regular.ttf' ]"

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
  mkdir -p "$target/docs/how-to/asc"
  printf 'old guide\n' > "$target/docs/how-to/asc/migrate-a-shared-contract.md"
  printf 'local guide\n' > "$target/docs/how-to/asc/local-guide.md"
  printf 'saved report\n' > "$target/data/test/report/local/report.txt"
  mkdir -p "$target/data/doc/fonts/Spectral" "$upstream/data"
  printf 'local font\n' > "$target/data/doc/fonts/Spectral/Spectral-Bold.ttf"
  mkdir -p "$upstream/data/doc" "$upstream/data/test/result/local" \
    "$upstream/data/log" "$upstream/data/lock"
  cp -a data/doc/fonts data/doc/fixtures "$upstream/data/doc/"
  cp data/test/result/local/README.md "$upstream/data/test/result/local/README.md"
  cp data/log/README.md "$upstream/data/log/README.md"
  cp data/lock/README.md "$upstream/data/lock/README.md"
  cp -a asc "$target/"
  cp -a asc docs scripts .agents AGENTS.asc.md AGENTS.md README.md README.asc.md \
    .asc_extensions_ignore .gitignore Makefile "$upstream/"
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
  cmp -s "$upstream/docs/how-to/asc/migrate-a-shared-contract.md" "$target/docs/how-to/asc/migrate-a-shared-contract.md"
  assertEquals 'shared migration guide refreshed on upgrade' 0 "$?"
  assertEquals 'neighboring instance guide preserved on upgrade' 'local guide' \
    "$(cat "$target/docs/how-to/asc/local-guide.md")"
  assertEquals 'local font preserved' 'local font' "$(cat "$target/data/doc/fonts/Spectral/Spectral-Bold.ttf")"

  cmp -s "$upstream/data/doc/fonts/Spectral/Spectral-Regular.ttf" "$target/data/doc/fonts/Spectral/Spectral-Regular.ttf"
  assertEquals 'missing PDF font installed on upgrade' 0 "$?"
  assertEquals 'test report preserved' 'saved report' "$(cat "$target/data/test/report/local/report.txt" 2>/dev/null)"

  cmp -s "$upstream/data/test/result/local/README.md" "$target/data/test/result/local/README.md"
  assertEquals 'missing result sidecar installed on upgrade' 0 "$?"

  cmp -s "$upstream/data/lock/README.md" "$target/data/lock/README.md"
  assertEquals 'missing lock sidecar installed on upgrade' 0 "$?"

  for file in .asc_extensions_ignore .gitignore Makefile; do
    cmp -s "$upstream/$file" "$target/$file.asc-upstream-copy"
    assertEquals "upstream copy of $file is available" 0 "$?"
  done

  cmp -s "$upstream/README.asc.md" "$target/README.asc.md"
  assertEquals 'upstream README.asc.md is available' 0 "$?"

  rm -rf "$test_dir"
}

##
# Fresh install receives mother ignore rules that ignore result payloads and
# leave hierarchical frozen trees trackable (git check-ignore -q).
#
test_install_gitignore_fresh_install_intended_ignore_policy() {
  local test_dir target status probe

  test_dir="$(mktemp -d "$PWD/data/tmp/install-ignore-fresh.XXXXXX")"
  target="$test_dir/instance"
  mkdir -p "$target"

  bash asc/core/install.sh "$target" > "$test_dir/output" 2>&1
  status=$?

  assertEquals "fresh install succeeds: $(cat "$test_dir/output")" 0 "$status"
  assertTrue 'fresh install writes .gitignore' "[ -f '$target/.gitignore' ]"

  cmp -s .gitignore "$target/.gitignore"
  assertEquals 'fresh install copies mother .gitignore' 0 "$?"

  git -C "$target" init -q
  mkdir -p \
    "$target/data/test/result/local/batch/demo" \
    "$target/data/test/result/preprod/batch/demo" \
    "$target/data/test/frozen/local/batch/demo"
  touch \
    "$target/data/test/result/local/README.md" \
    "$target/data/test/result/local/batch/demo/case.yml" \
    "$target/data/test/result/preprod/batch/demo/case.yml" \
    "$target/data/test/frozen/local/batch/demo/case.yml" \
    "$target/data/test/frozen/local/README.md"

  for probe in \
    data/test/result/local/batch/demo/case.yml \
    data/test/result/preprod/batch/demo/case.yml; do
    git -C "$target" check-ignore -q "$probe"
    assertEquals "fresh install ignores result payload: $probe" 0 "$?"
  done

  for probe in \
    data/test/result/local/README.md \
    data/test/frozen/local/README.md \
    data/test/frozen/local/batch/demo/case.yml; do
    git -C "$target" check-ignore -q "$probe"
    assertNotEquals "fresh install keeps trackable: $probe" 0 "$?"
  done

  rm -rf "$test_dir"
}

##
# Upgrade preserves a stale ignore file; after merging the upstream copy into
# the active .gitignore, check-ignore matches the intended frozen policy.
#
test_upgrade_gitignore_post_merge_intended_ignore_policy() {
  local test_dir target upstream status probe

  test_dir="$(mktemp -d "$PWD/data/tmp/install-ignore-upgrade.XXXXXX")"
  target="$test_dir/instance"
  upstream="$target/data/tmp/upstream-asc"
  mkdir -p "$upstream" "$target/asc"
  mkdir -p "$upstream/data/doc" "$upstream/data/test/result/local" "$upstream/data/log"
  cp -a data/doc/fonts data/doc/fixtures "$upstream/data/doc/"
  cp data/test/result/local/README.md "$upstream/data/test/result/local/README.md"
  cp data/log/README.md "$upstream/data/log/README.md"
  cp -a asc "$target/"
  cp -a asc docs scripts .agents AGENTS.asc.md AGENTS.md README.md README.asc.md \
    .asc_extensions_ignore .gitignore Makefile "$upstream/"
  printf 'local settings\n' > "$target/.asc_extensions_ignore"
  # Pre-cutover-style ignore: entire data/test tree ignored (frozen not trackable).
  printf '/data/test/\n' > "$target/.gitignore"
  printf 'fix-perms:\n\t@bash asc/instance/fix_perms.sh\n' > "$target/Makefile"
  printf 'local instructions\n' > "$target/AGENTS.md"

  (cd "$target" && bash asc/core/upgrade.sh n k) > "$test_dir/output" 2>&1
  status=$?

  assertEquals "upgrade succeeds: $(cat "$test_dir/output")" 0 "$status"
  assertEquals 'stale ignore preserved before merge' '/data/test/' "$(cat "$target/.gitignore")"

  cmp -s "$upstream/.gitignore" "$target/.gitignore.asc-upstream-copy"
  assertEquals 'upstream ignore copy written' 0 "$?"

  git -C "$target" init -q
  mkdir -p \
    "$target/data/test/frozen/local/batch/demo" \
    "$target/data/test/result/local/batch/demo"
  touch \
    "$target/data/test/frozen/local/batch/demo/case.yml" \
    "$target/data/test/result/local/batch/demo/case.yml"
  git -C "$target" check-ignore -q data/test/frozen/local/batch/demo/case.yml
  assertEquals 'before merge, stale ignore still ignores frozen' 0 "$?"

  # Operator merge: activate upstream ignore rules.
  cp -f "$target/.gitignore.asc-upstream-copy" "$target/.gitignore"

  mkdir -p \
    "$target/data/test/result/local/batch/demo" \
    "$target/data/test/result/preprod/batch/demo" \
    "$target/data/test/frozen/local/batch/demo"
  touch \
    "$target/data/test/result/local/README.md" \
    "$target/data/test/result/local/batch/demo/case.yml" \
    "$target/data/test/result/preprod/batch/demo/case.yml" \
    "$target/data/test/frozen/local/batch/demo/case.yml"

  for probe in \
    data/test/result/local/batch/demo/case.yml \
    data/test/result/preprod/batch/demo/case.yml; do
    git -C "$target" check-ignore -q "$probe"
    assertEquals "post-merge ignores result payload: $probe" 0 "$?"
  done

  for probe in \
    data/test/result/local/README.md \
    data/test/frozen/local/batch/demo/case.yml; do
    git -C "$target" check-ignore -q "$probe"
    assertNotEquals "post-merge keeps trackable: $probe" 0 "$?"
  done

  rm -rf "$test_dir"
}

##
# Fresh install initializes the target: globals, pivots.mk, and registered gacp.
#
test_install_runs_setup_only_for_cold_target() {
  local test_dir target status

  test_dir="$(mktemp -d "$PWD/data/tmp/install-lifecycle.XXXXXX")"
  target="$test_dir/instance"
  mkdir -p "$target/scripts/asc/extend/instance"
  cat > "$target/scripts/asc/extend/instance/post_setup.custom-dna.hook.sh" <<'EOF'
printf '%s\n' "$DNA" >> setup-runs
EOF

  bash asc/core/install.sh "$target" custom-dna v2 dev local > "$test_dir/cold.out" 2>&1
  status=$?
  assertEquals "cold setup succeeds: $(cat "$test_dir/cold.out")" 0 "$status"
  assertEquals 'setup hook runs with supplied DNA' 'custom-dna' "$(cat "$target/setup-runs" 2>/dev/null)"

  # A missing generated file makes an initialized target stale, not cold.
  rm -f "$target/data/asc/pivots.mk"
  bash asc/core/install.sh "$target" replacement-dna > "$test_dir/stale.out" 2>&1
  status=$?
  assertEquals "stale reinit succeeds: $(cat "$test_dir/stale.out")" 0 "$status"
  assertEquals 'reinit does not run setup hooks again' 'custom-dna' "$(cat "$target/setup-runs" 2>/dev/null)"
  assertEquals 'reinit applies explicit DNA' 'replacement-dna' \
    "$(grep -E '^DNA=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'reinit preserves omitted stack version' 'v2' \
    "$(grep -E '^STACK_VERSION=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertTrue 'reinit regenerates pivots' "[ -f '$target/data/asc/pivots.mk' ]"

  rm -rf "$test_dir"
}

test_install_initializes_fresh_target_with_default_variants() {
  local test_dir target status gacp_recipe

  test_dir="$(mktemp -d "$PWD/data/tmp/install-init-fresh.XXXXXX")"
  target="$test_dir/instance"
  mkdir -p "$target"

  bash asc/core/install.sh "$target" > "$test_dir/output" 2>&1
  status=$?

  assertEquals "fresh install+init succeeds: $(cat "$test_dir/output")" 0 "$status"
  assertTrue 'fresh install writes .env' "[ -f '$target/.env' ]"
  assertTrue 'fresh install writes data/asc/globals.sh' "[ -f '$target/data/asc/globals.sh' ]"
  assertTrue 'fresh install writes data/asc/pivots.mk' "[ -f '$target/data/asc/pivots.mk' ]"

  assertEquals 'fresh DNA default' 'instance' \
    "$(grep -E '^DNA=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'fresh STACK_VERSION default' 'v1' \
    "$(grep -E '^STACK_VERSION=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'fresh INSTANCE_TYPE default' 'dev' \
    "$(grep -E '^INSTANCE_TYPE=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'fresh HOST_TYPE default' 'local' \
    "$(grep -E '^HOST_TYPE=' "$target/.env" | head -1 | cut -d= -f2-)"

  assertTrue 'pivots.mk registers gacp' \
    "grep -qE '^\\.PHONY: gacp$' '$target/data/asc/pivots.mk'"
  gacp_recipe="$(make -C "$target" -n gacp 2>/dev/null || true)"
  assertTrue "gacp is not the Makefile catch-all no-op: $gacp_recipe" \
    "printf '%s' \"$gacp_recipe\" | grep -q 'call_wrap.make.sh'"

  rm -rf "$test_dir"
}

##
# Supplied DEFAULT_VARIANTS-order args become the effective initialized globals.
#
test_install_applies_supplied_variant_values() {
  local test_dir target status

  test_dir="$(mktemp -d "$PWD/data/tmp/install-init-variants.XXXXXX")"
  target="$test_dir/spaced target"
  mkdir -p "$target"

  bash asc/core/install.sh "$target" home v2 prod remote > "$test_dir/output" 2>&1
  status=$?

  assertEquals "install with variants succeeds: $(cat "$test_dir/output")" 0 "$status"
  assertEquals 'supplied DNA' 'home' \
    "$(grep -E '^DNA=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'supplied STACK_VERSION' 'v2' \
    "$(grep -E '^STACK_VERSION=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'supplied INSTANCE_TYPE' 'prod' \
    "$(grep -E '^INSTANCE_TYPE=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'supplied HOST_TYPE' 'remote' \
    "$(grep -E '^HOST_TYPE=' "$target/.env" | head -1 | cut -d= -f2-)"

  assertTrue 'globals.sh reflects DNA' \
    "grep -q \"DNA=\\\"home\\\"\\|DNA='home'\\|readonly DNA=\\\"home\\\"\\|DNA=home\" '$target/data/asc/globals.sh'"
  assertTrue 'pivots.mk exists after supplied variants' \
    "[ -f '$target/data/asc/pivots.mk' ]"

  rm -rf "$test_dir"
}

##
# Reinstall into an initialized instance without args preserves variant values.
#
test_install_preserves_existing_variant_values_when_omitted() {
  local test_dir target status

  test_dir="$(mktemp -d "$PWD/data/tmp/install-init-preserve.XXXXXX")"
  target="$test_dir/instance"
  mkdir -p "$target"

  bash asc/core/install.sh "$target" custom-dna keep-stack custom-type custom-host \
    > "$test_dir/output-first" 2>&1
  assertEquals "first install succeeds: $(cat "$test_dir/output-first")" 0 "$?"

  printf 'compose\n' > "$target/.asc_extensions_ignore"
  # Force a non-default provision value into .env for preservation check.
  if grep -q '^PROVISION_USING=' "$target/.env"; then
    sed -i 's/^PROVISION_USING=.*/PROVISION_USING=compose/' "$target/.env"
  else
    printf 'PROVISION_USING=compose\n' >> "$target/.env"
  fi

  bash asc/core/install.sh "$target" > "$test_dir/output-second" 2>&1
  status=$?

  assertEquals "reinstall without args succeeds: $(cat "$test_dir/output-second")" 0 "$status"
  assertEquals 'preserved DNA' 'custom-dna' \
    "$(grep -E '^DNA=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'preserved STACK_VERSION' 'keep-stack' \
    "$(grep -E '^STACK_VERSION=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'preserved INSTANCE_TYPE' 'custom-type' \
    "$(grep -E '^INSTANCE_TYPE=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'preserved HOST_TYPE' 'custom-host' \
    "$(grep -E '^HOST_TYPE=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'preserved PROVISION_USING' 'compose' \
    "$(grep -E '^PROVISION_USING=' "$target/.env" | head -1 | cut -d= -f2-)"

  rm -rf "$test_dir"
}

##
# Upgrade caller keeps instance-specific variant values when install gets no args.
#
test_upgrade_preserves_existing_variant_values() {
  local test_dir target upstream status

  test_dir="$(mktemp -d "$PWD/data/tmp/upgrade-init-preserve.XXXXXX")"
  target="$test_dir/instance"
  upstream="$target/data/tmp/upstream-asc"
  mkdir -p "$upstream" "$target"

  bash asc/core/install.sh "$target" mother-dna mother-stack mother-type mother-host \
    > "$test_dir/output-seed" 2>&1
  assertEquals "seed install succeeds: $(cat "$test_dir/output-seed")" 0 "$?"

  mkdir -p "$upstream/data/doc" "$upstream/data/test/result/local" \
    "$upstream/data/log" "$upstream/data/lock"
  cp -a data/doc/fonts data/doc/fixtures "$upstream/data/doc/"
  cp data/test/result/local/README.md "$upstream/data/test/result/local/README.md"
  cp data/log/README.md "$upstream/data/log/README.md"
  cp data/lock/README.md "$upstream/data/lock/README.md"
  cp -a asc docs scripts .agents AGENTS.asc.md AGENTS.md README.md README.asc.md \
    .asc_extensions_ignore .gitignore Makefile "$upstream/"

  (cd "$target" && bash asc/core/upgrade.sh n k) > "$test_dir/output" 2>&1
  status=$?

  assertEquals "upgrade succeeds: $(cat "$test_dir/output")" 0 "$status"
  assertEquals 'upgrade preserved DNA' 'mother-dna' \
    "$(grep -E '^DNA=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'upgrade preserved STACK_VERSION' 'mother-stack' \
    "$(grep -E '^STACK_VERSION=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'upgrade preserved INSTANCE_TYPE' 'mother-type' \
    "$(grep -E '^INSTANCE_TYPE=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertEquals 'upgrade preserved HOST_TYPE' 'mother-host' \
    "$(grep -E '^HOST_TYPE=' "$target/.env" | head -1 | cut -d= -f2-)"
  assertTrue 'upgrade regenerated pivots.mk' "[ -f '$target/data/asc/pivots.mk' ]"

  rm -rf "$test_dir"
}

##
# Initialization failure returns status 9 and leaves the partial install visible.
#
test_install_reports_initialization_failure() {
  local test_dir target status

  test_dir="$(mktemp -d "$PWD/data/tmp/install-init-fail.XXXXXX")"
  target="$test_dir/instance"
  mkdir -p "$target/scripts/asc/override/asc/git"
  # Instance-owned override survives the shared-tree replace and forces init to
  # fail after files are copied (git init hook runs during instance init).
  cat > "$target/scripts/asc/override/asc/git/init.hook.sh" <<'EOF'
#!/usr/bin/env bash
throw "Forced initialization failure for install regression." 42
EOF

  bash asc/core/install.sh "$target" > "$test_dir/output" 2>&1
  status=$?

  assertEquals "init failure exits 9: $(cat "$test_dir/output")" 9 "$status"
  assertTrue 'failure diagnostic names initialization' \
    "grep -qi 'initialization failed' '$test_dir/output'"
  assertTrue 'partial state: shared asc/ was still installed' \
    "[ -d '$target/asc/core' ]"
  assertTrue 'forced failure message is visible' \
    "grep -q 'Forced initialization failure' '$test_dir/output'"

  rm -rf "$test_dir"
}

##
# Missing target path keeps the pre-throw status contract (exit 2).
#
test_install_rejects_nonexistent_target() {
  local test_dir status

  test_dir="$(mktemp -d "$PWD/data/tmp/install-missing-target.XXXXXX")"

  bash asc/core/install.sh "$test_dir/does-not-exist" > "$test_dir/output" 2>&1
  status=$?

  assertEquals "nonexistent target exits 2: $(cat "$test_dir/output")" 2 "$status"
  assertTrue 'nonexistent target diagnostic names the missing path' \
    "grep -q 'new instance folder path does not exist' '$test_dir/output'"

  rm -rf "$test_dir"
}

##
# A failing directory copy must surface as installer status 6.
#
test_install_rejects_failed_directory_copy() {
  local test_dir target bin status

  test_dir="$(mktemp -d "$PWD/data/tmp/install-cp-fail.XXXXXX")"
  target="$test_dir/instance"
  bin="$test_dir/bin"
  mkdir -p "$target" "$bin"

  cat > "$bin/cp" <<'EOF'
#!/usr/bin/env bash
if [[ "$1" == '-r' && "$2" == 'asc' ]]; then
  exit 1
fi
exec /bin/cp "$@"
EOF
  chmod +x "$bin/cp"

  PATH="$bin:$PATH" bash asc/core/install.sh "$target" > "$test_dir/output" 2>&1
  status=$?

  assertEquals "failed directory copy exits 6: $(cat "$test_dir/output")" 6 "$status"
  assertTrue 'failed directory copy diagnostic mentions unable to copy' \
    "grep -q \"unable to copy the new sources from 'asc'\" '$test_dir/output'"

  rm -rf "$test_dir"
}

##
# cp may report success without creating the required directory; postcondition fails.
#
test_install_rejects_copy_success_without_required_directory() {
  local test_dir target bin status

  test_dir="$(mktemp -d "$PWD/data/tmp/install-dir-postcond.XXXXXX")"
  target="$test_dir/instance"
  bin="$test_dir/bin"
  mkdir -p "$target" "$bin"

  cat > "$bin/cp" <<'EOF'
#!/usr/bin/env bash
if [[ "$1" == '-r' && "$2" == 'asc' ]]; then
  exit 0
fi
exec /bin/cp "$@"
EOF
  chmod +x "$bin/cp"

  PATH="$bin:$PATH" bash asc/core/install.sh "$target" > "$test_dir/output" 2>&1
  status=$?

  assertEquals "missing directory postcondition exits 6: $(cat "$test_dir/output")" 6 "$status"
  assertFalse 'noop directory copy must not create asc' "[ -d '$target/asc' ]"

  rm -rf "$test_dir"
}

##
# cp may report success without creating AGENTS.asc.md; file postcondition fails.
#
test_install_rejects_copy_success_without_required_file() {
  local test_dir target bin status

  test_dir="$(mktemp -d "$PWD/data/tmp/install-file-postcond.XXXXXX")"
  target="$test_dir/instance"
  bin="$test_dir/bin"
  mkdir -p "$target" "$bin"

  cat > "$bin/cp" <<'EOF'
#!/usr/bin/env bash
if [[ "$1" == '-f' && "$2" == 'AGENTS.asc.md' ]]; then
  exit 0
fi
exec /bin/cp "$@"
EOF
  chmod +x "$bin/cp"

  PATH="$bin:$PATH" bash asc/core/install.sh "$target" > "$test_dir/output" 2>&1
  status=$?

  assertEquals "missing file postcondition exits 7: $(cat "$test_dir/output")" 7 "$status"
  assertFalse 'noop AGENTS.asc.md copy must leave the file absent' \
    "[ -f '$target/AGENTS.asc.md' ]"

  rm -rf "$test_dir"
}

##
# Upgrade maps a failing selected-source installer to status 2.
#
test_upgrade_maps_install_failure_to_status_2() {
  local test_dir target upstream status

  test_dir="$(mktemp -d "$PWD/data/tmp/upgrade-install-fail.XXXXXX")"
  target="$test_dir/instance"
  upstream="$target/data/tmp/upstream-asc"
  mkdir -p "$upstream/asc/core" "$target/asc"
  cp -a asc "$target/"
  printf '%s\n' '#!/usr/bin/env bash' 'exit 1' > "$upstream/asc/core/install.sh"
  chmod +x "$upstream/asc/core/install.sh"

  (cd "$target" && bash asc/core/upgrade.sh n k) > "$test_dir/output" 2>&1
  status=$?

  assertEquals "upgrade maps install failure to 2: $(cat "$test_dir/output")" 2 "$status"
  assertTrue 'upgrade failure diagnostic names the upstream tree' \
    "grep -q \"unable to install ASC from 'data/tmp/upstream-asc'\" '$test_dir/output'"

  rm -rf "$test_dir"
}

. asc/vendor/shunit2/shunit2
