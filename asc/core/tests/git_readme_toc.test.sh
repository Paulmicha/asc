#!/usr/bin/env bash

##
# pre-commit refreshes README.md's table of contents and stages it.
#
# @requires asc/vendor/shunit2
# @see f_git_pre_commit_readme_toc() in asc/git/pre-commit.git-hook.sh
#
# @example
#   asc/core/tests/git_readme_toc.test.sh
#

ASC_BS_SKIP_GLOBALS=1
. asc/bootstrap.sh
PROJECT_DOCROOT="$PWD"

unset git_hook_args
unset git_hook_args_nb
# shellcheck disable=SC1091
. asc/git/pre-commit.git-hook.sh

f_git_readme_toc_repo() {
  local dir

  dir="$(mktemp -d)"
  git -C "$dir" init -q
  printf '%s\n' "$dir"
}

test_git_readme_toc_updates_staged_nav() {
  local dir readme rc

  dir="$(f_git_readme_toc_repo)"
  readme="$dir/README.md"

  cat >"$readme" <<'EOF'
# Title

## Table of contents

<nav>

- [Old](#old)

</nav>

## Hello
EOF

  git -C "$dir" add -- README.md
  f_git_pre_commit_readme_toc "$dir"
  rc=$?

  assertEquals 'toc refresh exits 0' 0 "$rc"
  assertTrue 'nav lists the heading' "grep -q '^- \[Hello\](#hello)$' '$readme'"
  assertTrue 'updated README is staged' \
    "git -C '$dir' diff --quiet -- README.md && git -C '$dir' diff --cached --name-only -- README.md | grep -qx README.md"

  rm -rf "$dir"
}

test_git_readme_toc_updates_clean_tracked_readme() {
  local dir readme rc

  dir="$(f_git_readme_toc_repo)"
  readme="$dir/README.md"

  cat >"$readme" <<'EOF'
# Title

## Table of contents

<nav>

- [Old](#old)

</nav>

## Hello
EOF

  git -C "$dir" add -- README.md
  git -C "$dir" -c user.email='test@example.com' -c user.name='test' \
    -c commit.gpgsign=false -c core.hooksPath=/dev/null \
    commit -q -m 'init'

  f_git_pre_commit_readme_toc "$dir"
  rc=$?

  assertEquals 'clean README refresh exits 0' 0 "$rc"
  assertTrue 'nav lists the heading' "grep -q '^- \[Hello\](#hello)$' '$readme'"
  assertTrue 'TOC fix is staged' \
    "git -C '$dir' diff --quiet -- README.md && git -C '$dir' diff --cached --name-only -- README.md | grep -qx README.md"

  rm -rf "$dir"
}

test_git_readme_toc_skips_unstaged_edits() {
  local dir readme before

  dir="$(f_git_readme_toc_repo)"
  readme="$dir/README.md"

  printf '%s\n' '# Title' '' '<nav>' '' '</nav>' '' '## Hello' >"$readme"
  git -C "$dir" add -- README.md
  git -C "$dir" -c user.email='test@example.com' -c user.name='test' \
    -c commit.gpgsign=false -c core.hooksPath=/dev/null \
    commit -q -m 'init'
  printf '%s\n' 'local note' >>"$readme"
  before="$(cat "$readme")"

  f_git_pre_commit_readme_toc "$dir"

  assertEquals 'unstaged README edits are left alone' "$before" "$(cat "$readme")"

  rm -rf "$dir"
}

test_git_readme_toc_skips_partially_staged_readme() {
  local dir readme before

  dir="$(f_git_readme_toc_repo)"
  readme="$dir/README.md"

  cat >"$readme" <<'EOF'
# Title

## Table of contents

<nav>

- [Old](#old)

</nav>

## Hello
EOF

  git -C "$dir" add -- README.md
  git -C "$dir" -c user.email='test@example.com' -c user.name='test' \
    -c commit.gpgsign=false -c core.hooksPath=/dev/null \
    commit -q -m 'init'

  # Index gains one heading; working tree keeps a further unstaged edit.
  cat >"$readme" <<'EOF'
# Title

## Table of contents

<nav>

- [Old](#old)

</nav>

## Hello

## Staged
EOF
  git -C "$dir" add -- README.md
  printf '%s\n' '' '## Unstaged' >>"$readme"
  before="$(cat "$readme")"

  f_git_pre_commit_readme_toc "$dir"

  assertEquals 'partially staged README is left alone' "$before" "$(cat "$readme")"
  assertTrue 'index still holds the staged heading' \
    "git -C '$dir' diff --cached -- README.md | grep -q '## Staged'"
  assertFalse 'index was not refreshed with a regenerated nav' \
    "git -C '$dir' show :README.md | grep -q '^- \[Hello\](#hello)$'"

  rm -rf "$dir"
}

test_git_readme_toc_skips_when_readme_is_not_staged() {
  local dir readme before

  dir="$(f_git_readme_toc_repo)"
  readme="$dir/README.md"

  cat >"$readme" <<'EOF'
# Title

<nav>

</nav>

## Hello
EOF
  before="$(cat "$readme")"
  f_git_pre_commit_readme_toc "$dir"

  assertEquals 'unstaged README is left alone' "$before" "$(cat "$readme")"

  rm -rf "$dir"
}

test_git_write_hooks_zero_args_set_a_count() {
  local dir script rc

  dir="$(mktemp -d)"
  # shellcheck disable=SC1091
  . asc/git/write_hooks.sh
  f_git_write_hooks 'pre-commit' "$dir" >/dev/null
  script="$dir/pre-commit"

  local needle rc

  needle='git_hook_args_nb="$#"'
  grep -F -q -- "$needle" "$script"
  rc=$?

  assertEquals 'wrapper records the argument count' 0 "$rc"

  bash -c 'git_hook_args_nb="$#"; git_hook_args=("$@"); [[ -n "${git_hook_args_nb+x}" && "$git_hook_args_nb" == 0 ]]'
  rc=$?

  assertEquals 'zero git arguments still set the count' 0 "$rc"

  rm -rf "$dir"
}

test_git_readme_toc_skips_when_nav_is_missing() {
  local dir readme before

  dir="$(f_git_readme_toc_repo)"
  readme="$dir/README.md"

  printf '%s\n' '# Title' '' '## Hello' >"$readme"
  before="$(cat "$readme")"
  git -C "$dir" add -- README.md
  f_git_pre_commit_readme_toc "$dir"

  assertEquals 'README without nav is left alone' "$before" "$(cat "$readme")"

  rm -rf "$dir"
}

test_git_readme_toc_fails_when_staging_fails() {
  local dir readme rc bin real_git

  dir="$(f_git_readme_toc_repo)"
  readme="$dir/README.md"
  real_git="$(command -v git)"
  bin="$dir/bin"

  cat >"$readme" <<'EOF'
# Title

## Table of contents

<nav>

- [Old](#old)

</nav>

## Hello
EOF
  git -C "$dir" add -- README.md

  mkdir -p "$bin"
  cat >"$bin/git" <<EOF
#!/usr/bin/env bash
if [[ "\$1" == '-C' && "\$3" == 'add' ]]; then
  exit 1
fi
exec $(printf '%q' "$real_git") "\$@"
EOF
  chmod +x "$bin/git"

  PATH="$bin:$PATH" f_git_pre_commit_readme_toc "$dir"
  rc=$?

  assertEquals 'staging failure returns 1' 1 "$rc"
  assertTrue 'renderer still rewrote the working tree' \
    "grep -q '^- \[Hello\](#hello)$' '$readme'"
  assertFalse 'failed add left the refresh unstaged' \
    "git -C '$dir' diff --quiet -- README.md"

  rm -rf "$dir"
}

test_git_readme_toc_leaves_unrelated_unstaged_files() {
  local dir

  dir="$(f_git_readme_toc_repo)"

  cat >"$dir/README.md" <<'EOF'
# Title

<nav>

</nav>

## Hello
EOF
  printf 'keep\n' >"$dir/notes.txt"
  git -C "$dir" add -- README.md
  f_git_pre_commit_readme_toc "$dir"

  assertFalse 'unrelated unstaged file stays out of the index' \
    "git -C '$dir' diff --cached --name-only -- notes.txt | grep -qx notes.txt"
  assertTrue 'notes.txt remains untracked or unstaged' \
    "git -C '$dir' status --porcelain -- notes.txt | grep -Eq '^\?\?|^ [MADRC]'"

  rm -rf "$dir"
}

# Each writer case runs in a subshell: writer failures intentionally exit.
f_git_wire_fixture() {
  cd "$wire_tmp" || exit 1
  PROJECT_DOCROOT="$wire_tmp/instance"
  SITE_DOCROOT="$wire_tmp/instance/site"
  APP_DOCROOT="$wire_tmp/legacy"
  git init -q "$PROJECT_DOCROOT"
  git init -q "$SITE_DOCROOT"
  git init -q "$APP_DOCROOT"
  mkdir -p "$PROJECT_DOCROOT/asc"
  # Generated wrappers call hook -s git -a <event> -c git-hook.sh. Require that
  # action and custom suffix before sourcing the listener.
  {
    printf '%s\n' 'hook() {'
    printf '%s\n' '  local action="" custom=""'
    printf '%s\n' '  while [ "$#" -gt 0 ]; do'
    printf '%s\n' '    case "$1" in'
    printf '%s\n' '      -a) action="$2"; shift 2;;'
    printf '%s\n' '      -c) custom="$2"; shift 2;;'
    printf '%s\n' '      -s|-p|-v|-e) shift 2;;'
    printf '%s\n' '      -*) shift;;'
    printf '%s\n' '      *) shift;;'
    printf '%s\n' '    esac'
    printf '%s\n' '  done'
    printf '%s\n' '  [[ "$action" == "pre-commit" && "$custom" == "git-hook.sh" ]] || return 1'
    printf '  . %q\n' "$wire_source/asc/git/pre-commit.git-hook.sh"
    printf '%s\n' '}'
  } > "$PROJECT_DOCROOT/asc/bootstrap.sh"
  printf '%s\n' '# Title' '<nav>' 'old' '</nav>' '## New' > "$PROJECT_DOCROOT/README.md"
  git -C "$PROJECT_DOCROOT" add README.md
  . "$wire_source/asc/git/write_hooks.sh"
}

f_git_wire_case() (
  f_git_wire_fixture
  case "$1" in
    invalid) f_git_write_hooks 'pre-commit my-site:pre-commit' ;;
    explicit) f_git_write_hooks 'pre-commit site:pre-commit' "$PROJECT_DOCROOT/.git/hooks" ;;
    missing) SITE_DOCROOT=''; f_git_write_hooks 'pre-commit site:pre-commit' ;;
    collision)
      ln -s "$SITE_DOCROOT" alias
      APP_DOCROOT=alias
      f_git_write_hooks 'site:pre-commit app:pre-commit'
      ;;
    instance_collision)
      SITE_DOCROOT="$PROJECT_DOCROOT/."
      f_git_write_hooks 'pre-commit site:pre-commit'
      ;;
    alias)
      cd "$PROJECT_DOCROOT" || exit 1
      APP_DOCROOT=site
      f_git_write_hooks 'site:pre-commit'
      test -x "$SITE_DOCROOT/.git/hooks/pre-commit"
      ;;
    context)
      f_git_write_hooks 'site:pre-commit'

      cp "$PROJECT_DOCROOT/README.md" before_readme
      cp "$PROJECT_DOCROOT/.git/index" before_index

      (cd "$SITE_DOCROOT" && bash .git/hooks/pre-commit) || exit $?
      cmp before_readme "$PROJECT_DOCROOT/README.md" || exit 1
      cmp before_index "$PROJECT_DOCROOT/.git/index"
      ;;
    merge)
      f_git_write_hooks 'pre-commit asc:pre-commit'
      grep -qx "git_hook_context='asc'" "$PROJECT_DOCROOT/.git/hooks/pre-commit" || exit 1
      f_git_write_hooks 'asc:pre-commit pre-commit'
      grep -qx "git_hook_context='asc'" "$PROJECT_DOCROOT/.git/hooks/pre-commit"
      ;;
    bare)
      f_git_write_hooks 'pre-commit' "$SITE_DOCROOT/.git/hooks"
      grep -qx "git_hook_context=''" "$SITE_DOCROOT/.git/hooks/pre-commit"
      ;;
    cleanup|unmarked|write_failure|chmod_failure)
      printf '%s\n' '# automatically generated during "instance init"' '# edited body' \
        > "$APP_DOCROOT/.git/hooks/pre-commit"
      case "$1" in
        unmarked) printf '%s\n' '# custom' > "$APP_DOCROOT/.git/hooks/pre-commit" ;;
        write_failure) mkdir "$PROJECT_DOCROOT/.git/hooks/pre-commit" ;;
        chmod_failure) chmod() { return 1; } ;;
      esac

      f_git_write_hooks 'pre-commit'
      ;;
  esac
)

test_git_wire_validation_precedes_writes() {
  local wire_source="$PWD" wire_tmp mode rc

  for mode in invalid explicit missing collision instance_collision; do
    wire_tmp="$(mktemp -d)"

    f_git_wire_case "$mode" >/dev/null 2>&1
    rc=$?
    case "$mode" in invalid|explicit) assertEquals "$mode" 2 "$rc" ;; *) assertEquals "$mode" 1 "$rc" ;; esac
    assertFalse 'no instance hook written' "test -e '$wire_tmp/instance/.git/hooks/pre-commit'"
    assertFalse 'no app hook written' "test -e '$wire_tmp/instance/site/.git/hooks/pre-commit'"

    rm -rf -- "$wire_tmp"
  done
}

test_git_wire_contexts_and_path_alias() {
  local wire_source="$PWD" wire_tmp mode

  for mode in alias context merge bare; do
    wire_tmp="$(mktemp -d)"

    f_git_wire_case "$mode" >/dev/null
    assertEquals "$mode" 0 "$?"

    rm -rf -- "$wire_tmp"
  done
}

test_git_wire_legacy_cleanup_requires_success() {
  local wire_source="$PWD" wire_tmp mode rc

  for mode in cleanup unmarked write_failure chmod_failure; do
    wire_tmp="$(mktemp -d)"

    f_git_wire_case "$mode" >/dev/null 2>&1
    rc=$?
    case "$mode" in
      write_failure|chmod_failure) assertEquals "$mode fails" 1 "$rc" ;;
      *) assertEquals "$mode succeeds" 0 "$rc" ;;
    esac

    if [[ "$mode" == cleanup ]]; then
      assertFalse 'marked edited legacy hook removed' "test -e '$wire_tmp/legacy/.git/hooks/pre-commit'"
    else
      assertTrue 'legacy hook preserved' "test -f '$wire_tmp/legacy/.git/hooks/pre-commit'"
    fi

    rm -rf -- "$wire_tmp"
  done
}

##
# Real generated wrapper + real hook lookup in an isolated ASC checkout.
# Asserts the native commit refreshes README and records the pre-commit action.
#
test_git_readme_toc_native_commit_uses_generated_hook() {
  local dir status committed

  mkdir -p data/tmp
  dir="$(mktemp -d "$PWD/data/tmp/git-toc-native.XXXXXX")" || fail 'mktemp failed'

  cp -a asc "$dir/"
  [[ -f .asc_extensions_ignore ]] && cp .asc_extensions_ignore "$dir/"

  (
    cd "$dir" || exit 1
    git init -q
    cat >README.md <<'EOF'
# Title

## Table of contents

<nav>

- [Old](#old)

</nav>

## Hello
EOF
    printf 'side\n' >notes.txt
    git add -- README.md
    export PROJECT_DOCROOT="$dir"
    # shellcheck disable=SC1091
    . asc/bootstrap.sh
    # shellcheck disable=SC1091
    . asc/git/write_hooks.sh
    f_git_write_hooks 'pre-commit' >/dev/null
    grep -Fq "hook -s 'git' -a \"pre-commit\" -c 'git-hook.sh'" .git/hooks/pre-commit \
      || exit 10
    grep -Fq "git_hook_context=''" .git/hooks/pre-commit || exit 11
    git -c user.email='test@example.com' -c user.name='test' \
      -c commit.gpgsign=false commit -q -m 'native toc'
  )
  status=$?

  assertEquals "native generated-hook commit succeeds ($status)" 0 "$status"

  committed="$(git -C "$dir" show HEAD:README.md)"

  assertTrue 'committed README lists Hello' \
    "printf '%s\n' \"$committed\" | grep -q '^- \[Hello\](#hello)$'"
  assertFalse 'unrelated unstaged notes.txt stayed out of the commit' \
    "git -C '$dir' ls-tree -r --name-only HEAD | grep -qx notes.txt"
  assertTrue 'hook lookup cache records pre-commit git-hook' \
    "ls \"$dir\"/data/asc/cache/hook/s-git.a-pre-commit*c-git-hook.sh*.sh >/dev/null 2>&1"

  rm -rf "$dir"
}

##
# Render failure must abort Git both on a cold lookup and after a cache hit.
#
test_git_readme_toc_native_commit_aborts_on_render_failure() {
  local dir status

  mkdir -p data/tmp
  dir="$(mktemp -d "$PWD/data/tmp/git-toc-fail.XXXXXX")" || fail 'mktemp failed'

  cp -a asc "$dir/"
  [[ -f .asc_extensions_ignore ]] && cp .asc_extensions_ignore "$dir/"

  (
    cd "$dir" || exit 1
    git init -q
    cat >README.md <<'EOF'
# Title

<nav>

</nav>

## Hello
EOF
    git add -- README.md
    export PROJECT_DOCROOT="$dir"
    # shellcheck disable=SC1091
    . asc/bootstrap.sh
    # shellcheck disable=SC1091
    . asc/git/write_hooks.sh
    f_git_write_hooks 'pre-commit' >/dev/null

    # Cold lookup: replace toc.sh before the first commit.
    printf '%s\n' '#!/usr/bin/env bash' 'exit 1' >asc/doc/md/toc.sh
    chmod +x asc/doc/md/toc.sh
    if git -c user.email='test@example.com' -c user.name='test' \
      -c commit.gpgsign=false commit -q -m 'cold fail'; then
      exit 20
    fi

    git -c user.email='test@example.com' -c user.name='test' \
      -c commit.gpgsign=false -c core.hooksPath=/dev/null \
      commit -q -m 'seed'

    # Warm cache: restore a working toc once so lookup can cache, then break it.
    cat >asc/doc/md/toc.sh <<'EOF'
#!/usr/bin/env bash
. asc/bootstrap.sh
exit 0
EOF
    chmod +x asc/doc/md/toc.sh
    # Force a no-op successful pre-commit to populate the hook cache.
    git -c user.email='test@example.com' -c user.name='test' \
      -c commit.gpgsign=false commit --allow-empty -q -m 'warm cache' \
      || exit 21
    test -f data/asc/cache/hook/s-git.a-pre-commit*c-git-hook.sh*.sh \
      || ls data/asc/cache/hook/s-git.a-pre-commit*c-git-hook.sh*.sh >/dev/null \
      || exit 22

    cat >README.md <<'EOF'
# Title

<nav>

</nav>

## World
EOF
    git add -- README.md
    printf '%s\n' '#!/usr/bin/env bash' 'exit 1' >asc/doc/md/toc.sh
    chmod +x asc/doc/md/toc.sh
    if git -c user.email='test@example.com' -c user.name='test' \
      -c commit.gpgsign=false commit -q -m 'warm fail'; then
      exit 23
    fi

    git rev-parse -q --verify HEAD^{/warm fail} >/dev/null 2>&1 && exit 24
    exit 0
  )
  status=$?

  assertEquals "render failure aborts cold and warm paths ($status)" 0 "$status"

  rm -rf "$dir"
}

##
# A stale installed wrapper (no -c) self-heals on the next native pre-commit
# via bootstrap → write_hooks → re-exec, then refreshes README TOC.
#
test_git_readme_toc_stale_wrapper_self_heals_on_commit() {
  local dir status committed

  mkdir -p data/tmp
  dir="$(mktemp -d "$PWD/data/tmp/git-toc-stale-wrap.XXXXXX")" || fail 'mktemp failed'

  cp -a asc "$dir/"
  [[ -f .asc_extensions_ignore ]] && cp .asc_extensions_ignore "$dir/"

  (
    cd "$dir" || exit 1
    git init -q
    cat >README.md <<'EOF'
# Title

## Table of contents

<nav>

- [Old](#old)

</nav>

## Hello
EOF
    git add -- README.md
    export PROJECT_DOCROOT="$dir"
    export ASC_GIT_HOOKS_WIRED=pre-commit
    # shellcheck disable=SC1091
    . asc/bootstrap.sh

    mkdir -p .git/hooks data/asc/cache/hook
    cat >.git/hooks/pre-commit <<EOF
#!/usr/bin/env bash
##
# Implements 'pre-commit' git hook.
#
# This file is automatically generated during "instance init", and it will be
# entirely overwritten every time it is executed.
#
cd $(printf '%q' "$dir") || exit 1
. asc/bootstrap.sh
git_hook_context=''
git_hook_args_nb="\$#"
git_hook_args=("\$@")
hook -s 'git' -a "pre-commit" -v 'STACK_VERSION HOST_TYPE INSTANCE_TYPE'
EOF
    chmod +x .git/hooks/pre-commit

    # A previously wired post-commit may remain after configuration changes.
    # Its migration must not re-exec forever when only pre-commit is wired.
    sed 's/pre-commit/post-commit/g' .git/hooks/pre-commit > .git/hooks/post-commit
    chmod +x .git/hooks/post-commit

    # Empty no -c cache: the failure mode that skips listeners forever.
    cat >data/asc/cache/hook/s-git.a-pre-commit.v-stale.sh <<'EOF'
#!/usr/bin/env bash
##
# Generated cache file for hook s-git.a-pre-commit.v-stale
#
EOF

    grep -Fq " -c 'git-hook.sh'" .git/hooks/pre-commit && exit 50

    # Wrapper re-execs in a child process; export so bootstrap can rewrite.
    ASC_GIT_HOOKS_WIRED=pre-commit \
      timeout 15 git -c user.email='test@example.com' -c user.name='test' \
      -c commit.gpgsign=false commit -q -m 'self-heal toc' || exit 51

    grep -Fq "hook -s 'git' -a \"pre-commit\" -c 'git-hook.sh'" .git/hooks/pre-commit \
      || exit 52
    test ! -e data/asc/cache/hook/s-git.a-pre-commit.v-stale.sh || exit 53
  )
  status=$?

  assertEquals "stale wrapper self-heals and commits ($status)" 0 "$status"

  committed="$(git -C "$dir" show HEAD:README.md)"

  assertTrue 'self-healed native hook refreshed README' \
    "printf '%s\n' \"$committed\" | grep -q '^- \[Hello\](#hello)$'"

  rm -rf "$dir"
}

##
# Re-running the writer upgrades an old wrapper and clears a stale no -c cache.
#
test_git_write_hooks_upgrades_old_wrapper_and_clears_stale_cache() {
  local dir status committed

  mkdir -p data/tmp
  dir="$(mktemp -d "$PWD/data/tmp/git-hook-upgrade.XXXXXX")" || fail 'mktemp failed'

  cp -a asc "$dir/"
  [[ -f .asc_extensions_ignore ]] && cp .asc_extensions_ignore "$dir/"

  (
    cd "$dir" || exit 1
    git init -q
    cat >README.md <<'EOF'
# Title

<nav>

- [Old](#old)

</nav>

## Hello
EOF
    git add -- README.md
    export PROJECT_DOCROOT="$dir"
    # shellcheck disable=SC1091
    . asc/bootstrap.sh

    mkdir -p .git/hooks data/asc/cache/hook
    # Old generator shape: no -c, so lookup targeted *.hook.sh.
    cat >.git/hooks/pre-commit <<EOF
#!/usr/bin/env bash
cd $(printf '%q' "$dir") || exit 1
. asc/bootstrap.sh
git_hook_context=''
git_hook_args_nb="\$#"
git_hook_args=("\$@")
hook -s 'git' -a "pre-commit" -v 'STACK_VERSION HOST_TYPE INSTANCE_TYPE'
EOF
    chmod +x .git/hooks/pre-commit

    # Warm cache still sources the retired native *.hook.sh path.
    cat >data/asc/cache/hook/s-git.a-pre-commit.v-stale.sh <<'EOF'
#!/usr/bin/env bash
. asc/git/pre-commit.hook.sh
EOF
    test -f data/asc/cache/hook/s-git.a-pre-commit.v-stale.sh || exit 30
    grep -Fq " -c 'git-hook.sh'" .git/hooks/pre-commit && exit 31

    # shellcheck disable=SC1091
    . asc/git/write_hooks.sh
    f_git_write_hooks 'pre-commit' >/dev/null || exit 32

    grep -Fq "hook -s 'git' -a \"pre-commit\" -c 'git-hook.sh'" .git/hooks/pre-commit \
      || exit 33
    test ! -e data/asc/cache/hook/s-git.a-pre-commit.v-stale.sh || exit 34

    hook_dry_run_matches=''
    hook -s git -a pre-commit -c git-hook.sh -t >/dev/null

    printf '%s\n' "$hook_dry_run_matches" | grep -Fq 'asc/git/pre-commit.git-hook.sh' \
      || exit 35
    printf '%s\n' "$hook_dry_run_matches" | grep -Fq 'pre-commit.hook.sh' && exit 36

    git -c user.email='test@example.com' -c user.name='test' \
      -c commit.gpgsign=false commit -q -m 'upgraded wrapper toc' || exit 37
  )
  status=$?

  assertEquals "upgrade regenerates wrapper and clears stale cache ($status)" 0 "$status"

  committed="$(git -C "$dir" show HEAD:README.md)"

  assertTrue 'upgraded native hook refreshed README' \
    "printf '%s\n' \"$committed\" | grep -q '^- \[Hello\](#hello)$'"

  rm -rf "$dir"
}

##
# Non-pre-commit events also dispatch -c git-hook.sh → $name.git-hook.sh.
#
test_git_write_hooks_post_merge_uses_git_hook_suffix() {
  local dir status

  mkdir -p data/tmp
  dir="$(mktemp -d "$PWD/data/tmp/git-post-merge.XXXXXX")" || fail 'mktemp failed'

  cp -a asc "$dir/"
  [[ -f .asc_extensions_ignore ]] && cp .asc_extensions_ignore "$dir/"

  (
    cd "$dir" || exit 1
    git init -q
    export PROJECT_DOCROOT="$dir"
    # shellcheck disable=SC1091
    . asc/bootstrap.sh

    cat >asc/git/post-merge.git-hook.sh <<'EOF'
#!/usr/bin/env bash
##
# Implements hook -s 'git' -a 'post-merge' -c 'git-hook.sh'.
#
printf 'post-merge-ok\n' >"$PROJECT_DOCROOT/data/tmp/post-merge.marker"
EOF

    # shellcheck disable=SC1091
    . asc/git/write_hooks.sh
    f_git_write_hooks 'post-merge' >/dev/null || exit 40

    grep -Fq "hook -s 'git' -a \"post-merge\" -c 'git-hook.sh'" .git/hooks/post-merge \
      || exit 41

    hook_dry_run_matches=''
    hook -s git -a post-merge -c git-hook.sh -t >/dev/null

    printf '%s\n' "$hook_dry_run_matches" | grep -Fq 'asc/git/post-merge.git-hook.sh' \
      || exit 42

    mkdir -p data/tmp

    bash .git/hooks/post-merge || exit 43
    grep -qx 'post-merge-ok' data/tmp/post-merge.marker || exit 44
  )
  status=$?

  assertEquals "post-merge wrapper discovers git-hook listener ($status)" 0 "$status"

  rm -rf "$dir"
}

. asc/vendor/shunit2/shunit2
