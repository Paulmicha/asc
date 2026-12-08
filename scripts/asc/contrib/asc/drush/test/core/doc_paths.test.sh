#!/usr/bin/env bash

##
# Drush contrib example and @see paths must resolve under this tree.
#
# Guards against the historical `asc/extensions/drush/...` location after the
# package moved to `scripts/asc/contrib/asc/drush/`.
#
# @requires asc/vendor/shunit2
#
# This file may be dynamically executed.
# @see scripts/asc/contrib/asc/drush/test/core.hook.sh
#
# @example
#   scripts/asc/contrib/asc/drush/test/core/doc_paths.test.sh
#

. asc/bootstrap.sh

##
# Collect scripts/asc/contrib/asc/drush path tokens from @see and examples.
#
_drush_doc_path_candidates() {
  local root='scripts/asc/contrib/asc/drush'
  local file
  local line
  local token

  while IFS= read -r -d '' file; do
    while IFS= read -r line || [[ -n "$line" ]]; do
      case "$line" in
        *'@see '*)
          token="${line#*@see }"
          token="${token%%[[:space:]]*}"
          ;;
        *'scripts/asc/contrib/asc/drush/'*)
          token="${line#*scripts/asc/contrib/asc/drush/}"
          token="scripts/asc/contrib/asc/drush/${token%%[[:space:]\'\`\"]*}"
          ;;
        *)
          continue
          ;;
      esac

      case "$token" in
        scripts/asc/contrib/asc/drush/*)
          printf '%s\n' "$token"
          ;;
      esac
    done < "$file"
  done < <(find "$root" -type f -name '*.sh' ! -path '*/test/*' -print0)

  # Cross-extension @see targets updated with the same move.
  for file in \
    asc/extensions/db/db.inc.sh \
    asc/extensions/db/global.compose.vars.sh
  do
    while IFS= read -r line || [[ -n "$line" ]]; do
      case "$line" in
        *'@see scripts/asc/contrib/asc/drush/'*)
          token="${line#*@see }"
          token="${token%%[[:space:]]*}"
          printf '%s\n' "$token"
          ;;
      esac
    done < "$file"
  done
}

##
# No leftover extensions/drush location remains in touched sources.
#
test_drush_contrib_has_no_stale_extensions_path() {
  local hits=''
  local file

  hits="$(grep -R -n 'asc/extensions/drush' scripts/asc/contrib/asc/drush \
    --exclude-dir=test 2>/dev/null || true)"

  for file in \
    asc/extensions/db/db.inc.sh \
    asc/extensions/db/global.compose.vars.sh
  do
    if grep -n 'asc/extensions/drush' "$file" >/dev/null 2>&1; then
      hits+="$(grep -n 'asc/extensions/drush' "$file")"$'\n'
    fi
  done

  assertEquals "stale asc/extensions/drush references remain:\n$hits" '' "$hits"
}

##
# Documented scripts/asc/contrib/asc/drush paths from @see and examples exist.
#
test_drush_contrib_documented_paths_exist() {
  local path
  local missing=''

  while IFS= read -r path; do
    [[ -z "$path" ]] && continue
    if [[ ! -e "$path" ]]; then
      missing+="$path"$'\n'
    fi
  done < <(_drush_doc_path_candidates | sort -u)

  assertEquals "documented drush contrib paths missing:\n$missing" '' "$missing"
}

# Load and run shUnit2.
. asc/vendor/shunit2/shunit2
