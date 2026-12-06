#!/usr/bin/env bash

##
# doc next-steps writer: lanes, human-file refusal, docroot hook_ms rung.
#
# @requires asc/vendor/shunit2
#
# @example
#   asc/core/tests/next_steps.test.sh
#

. asc/bootstrap.sh
# shellcheck disable=SC1091
. asc/doc/next_steps.sh

##
# Text of one generated section, without the following heading.
#
f_doc_next_steps_test_section() {
  local file="$1"
  local heading="$2"

  awk -v heading="$heading" '
    $0 == heading { p = 1; next }
    p && /^## / { exit }
    p { print }
  ' "$file"
}

test_doc_next_steps_lanes_from_fixture() {
  local dir
  local out
  local status
  local sequential
  local after
  local parallel

  dir="$(mktemp -d)"

  out="$dir/NEXT_STEPS.agent.md"

  mkdir -p "$dir/docs/plans/2026/09" "$dir/docs/plans/2026/07"

  cat > "$dir/docs/plans/2026/09/19-live.md" <<'EOF'
| **Status** | live next |
| **Scope** | fixture |

- [ ] do the git shrink
- [ ] After the shrink, update the case table
EOF

  cat > "$dir/docs/plans/2026/09/11-optional.md" <<'EOF'
| **Status** | split — parent |
| **Scope** | fixture |

- [ ] Optional: measure wrap cost
- [ ] Pointer only: [child](./19-live.md)
EOF

  cat > "$dir/docs/plans/2026/07/31-partial.md" <<'EOF'
| **Status** | partial implementation — waves 1–3 done |
| **Scope** | fixture |

- [ ] wave 4 focused pass
EOF

  cat > "$dir/docs/plans/2026/09/20-later.md" <<'EOF'
| **Status** | proposed, later. No code. |
| **Scope** | fixture |

- [ ] do not start this
EOF

  cat > "$dir/docs/plans/2026/09/04-old.md" <<'EOF'
| **Status** | implemented (`abc`) |
| **Scope** | fixture |

- [ ] historical checkbox about orphan headings
EOF

  (
    next_steps_plans_dir="$dir/docs/plans"
    next_steps_agent_path="$out"
    f_doc_next_steps_write
  )
  status=$?

  assertEquals 'fixture write failed.' 0 "$status"
  assertTrue 'human path must not be created by the writer.' "[ ! -f '$dir/NEXT_STEPS.md' ]"

  sequential="$(f_doc_next_steps_test_section "$out" '## Sequential')"
  after="$(f_doc_next_steps_test_section "$out" '## Sequential, after the row above')"
  parallel="$(f_doc_next_steps_test_section "$out" '## Parallel')"

  grep -q 'do the git shrink' <<< "$sequential"
  assertEquals 'sequential keeps the open git task.' 0 "$?"

  grep -q 'orphan headings' <<< "$sequential"
  assertEquals 'historical checkbox stays out of sequential.' 1 "$?"

  grep -q 'update the case table' <<< "$after"
  assertEquals 'after-chain keeps the After line.' 0 "$?"

  grep -q 'measure wrap cost' <<< "$after"
  assertEquals 'optional row is in the after section.' 0 "$?"

  local after_line optional_line

  after_line="$(grep -n 'update the case table' <<< "$after" | head -n 1 | cut -d: -f1)"
  optional_line="$(grep -n 'measure wrap cost' <<< "$after" | head -n 1 | cut -d: -f1)"

  assertTrue 'After sorts ahead of Optional.' "[ -n '$after_line' ] && [ -n '$optional_line' ] && [ '$after_line' -lt '$optional_line' ]"

  grep -q 'wave 4 focused pass' <<< "$parallel"
  assertEquals 'parallel keeps the partial wave.' 0 "$?"

  grep -q '20-later.md' "$out"
  assertEquals 'deferred note is awaiting approval.' 0 "$?"

  grep -q 'do not start this' "$out"
  assertEquals 'deferred task text is not an agent task.' 1 "$?"

  grep -q '04-old.md' "$out"
  assertEquals 'shipped note is do-not-re-run.' 0 "$?"

  grep -q 'orphan headings' "$out"
  assertEquals 'shipped checkbox text is omitted.' 1 "$?"

  rm -rf "$dir"
}

test_doc_next_steps_refuses_human_file() {
  local dir
  local status

  dir="$(mktemp -d)"
  mkdir -p "$dir/docs/plans"
  printf '| **Status** | live |\n\n- [ ] something\n' > "$dir/docs/plans/a.md"

  (
    next_steps_plans_dir="$dir/docs/plans"
    next_steps_agent_path="$dir/NEXT_STEPS.md"
    f_doc_next_steps_write
  ) 2>/dev/null
  status=$?

  assertEquals 'writer must refuse NEXT_STEPS.md.' 1 "$status"
  assertTrue 'refused path must not exist.' "[ ! -e '$dir/NEXT_STEPS.md' ]"

  rm -rf "$dir"
}

test_doc_next_steps_docroot_rung() {
  local before
  local after
  local section
  local next_steps_plans_dir='docs/plans'
  local agent_file="NEXT_STEPS.agent.${INSTANCE_TYPE}.md"
  local human_file="NEXT_STEPS.${INSTANCE_TYPE}.md"
  local human_staged=0

  assertTrue 'INSTANCE_TYPE is set for docroot variants.' "[ -n '${INSTANCE_TYPE:-}' ]"
  assertTrue 'shipped human core specimen is present.' "[ -f NEXT_STEPS.core.md ]"
  assertTrue 'shipped agent core specimen is present.' "[ -f NEXT_STEPS.agent.core.md ]"

  # Core specimen content is independent of the live INSTANCE_TYPE.
  section="$(f_doc_next_steps_test_section NEXT_STEPS.agent.core.md '## Sequential, after the row above')"
  grep -q 'Optional: measure wrap vs action bootstrap cost' <<< "$section"
  assertEquals 'optional after-chain row is still listed.' 0 "$?"

  grep -q 'orphan headings' NEXT_STEPS.agent.core.md
  assertEquals 'pdf historical text is not copied.' 1 "$?"

  # Live write + confirm_rung need the human pair for this INSTANCE_TYPE.
  if [[ ! -f "$human_file" ]]; then
    cp -f NEXT_STEPS.core.md "$human_file" \
      || fail "could not stage $human_file for live INSTANCE_TYPE"
    human_staged=1
  fi

  before="$(md5sum "$human_file")"
  f_doc_next_steps_write
  assertEquals 'docroot write failed.' 0 "$?"

  after="$(md5sum "$human_file")"

  assertEquals "writer must not modify $human_file." "$before" "$after"
  assertTrue "writer refreshed $agent_file." "[ -f '$agent_file' ]"

  next_steps_actor='agent'
  rm -f data/asc/cache/hook/*a-NEXT_STEPS*
  hook_dry_run_matches=''
  most_specific_match=''
  hook_ms 'dry-run' -s 'doc' -a 'NEXT_STEPS' -c 'md' -v 'next_steps_actor STACK_VERSION HOST_TYPE INSTANCE_TYPE' -r

  assertEquals "agent ${INSTANCE_TYPE} variant wins rung 4." "$agent_file" "$most_specific_match"

  rm -f data/asc/cache/hook/*a-NEXT_STEPS*
  hook_dry_run_matches=''
  most_specific_match=''
  hook_ms 'dry-run' -s 'doc' -a 'NEXT_STEPS' -c 'md' -v 'STACK_VERSION HOST_TYPE INSTANCE_TYPE' -r

  assertEquals "human ${INSTANCE_TYPE} file wins without the agent variant." "$human_file" "$most_specific_match"

  if [[ "$human_staged" -eq 1 ]]; then
    rm -f "$human_file"
  fi
}

test_doc_next_steps_defaults_to_plans() {
  local dir status

  dir="$(mktemp -d)"
  mkdir -p "$dir/docs/plans/2026/11"
  printf '| **Status** | live |\n\n- [ ] default plan task\n' > "$dir/docs/plans/2026/11/29-example.md"

  (
    cd "$dir" || exit 1
    unset next_steps_plans_dir
    next_steps_agent_path="$dir/NEXT_STEPS.agent.md"
    f_doc_next_steps_write
  )
  status=$?

  assertEquals 'default plan scan succeeds' 0 "$status"
  assertTrue 'default plan task is included' "grep -q 'default plan task' '$dir/NEXT_STEPS.agent.md'"

  rm -rf "$dir"
}

test_gates_yml_docroot_rung() {
  local parsed=''
  local gates_file="gates.${INSTANCE_TYPE}.yml"
  local gates_staged=0

  assertTrue 'INSTANCE_TYPE is set for gates variants.' "[ -n '${INSTANCE_TYPE:-}' ]"
  assertTrue 'gates.core.yml is the core-instance registry.' "[ -f gates.core.yml ]"
  assertTrue 'SPECIMEN.gates.yml is the copy model.' "[ -s SPECIMEN.gates.yml ]"

  grep -q 'lazy-opt-inc-and-entry-point-extraction' SPECIMEN.gates.yml
  assertEquals 'specimen stays anonymized.' 1 "$?"

  # Shipped core gates content (independent of the live INSTANCE_TYPE).
  f_yaml_parse 'gates.core.yml' 'gate_' 'parsed'
  grep -q 'lazy-opt-inc-and-entry-point-extraction' <<< "$parsed"
  assertEquals 'gates.core.yml parses and names the wrap-measure changelog.' 0 "$?"

  grep -q 'nameref-clarity-candidates' <<< "$parsed"
  assertEquals 'gates.core.yml still lists the nameref discuss row.' 0 "$?"

  grep -q 'gates__go' <<< "$parsed"
  assertEquals 'gates.core.yml exposes a go field.' 0 "$?"

  grep -q 'gates__summary' <<< "$parsed"
  assertEquals 'gates.core.yml exposes a summary field.' 0 "$?"

  grep -q 'subshell-printf-v-candidates' <<< "$parsed"
  assertEquals 'printf -v / eval design row stays listed.' 0 "$?"

  grep -q 'deprecate-subject-asc-extensions' <<< "$parsed"
  assertEquals 'asc_extensions deprecation row is folded out of gates.core.yml.' 1 "$?"

  grep -q 'yml-structure' <<< "$parsed"
  assertEquals 'yml-structure discuss row stays listed.' 0 "$?"

  # Live hook_ms selection follows INSTANCE_TYPE.
  if [[ ! -f "$gates_file" ]]; then
    cp -f gates.core.yml "$gates_file" \
      || fail "could not stage $gates_file for live INSTANCE_TYPE"
    gates_staged=1
  fi

  rm -f data/asc/cache/hook/*a-gates*
  hook_dry_run_matches=''
  most_specific_match=''
  hook_ms 'dry-run' -s 'doc' -a 'gates' -c 'yml' -v 'STACK_VERSION HOST_TYPE INSTANCE_TYPE' -r

  assertEquals "${gates_file} wins rung 4." "$gates_file" "$most_specific_match"

  if [[ "$gates_staged" -eq 1 ]]; then
    rm -f "$gates_file"
  fi
}

. asc/vendor/shunit2/shunit2
