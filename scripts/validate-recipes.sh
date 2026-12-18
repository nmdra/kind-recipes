#!/usr/bin/env bash
# Validate every recipe against the local modules without applying infrastructure.
set -euo pipefail

TOFU="${TOFU:-tofu}"
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

for variable in ${!TF_VAR_@} ${!TF_CLI_ARGS@}; do
  unset "$variable"
done
unset TF_DATA_DIR TF_WORKSPACE
export TF_IN_AUTOMATION=1 TF_INPUT=0

if grep -R -n -E '\?ref=(main|master)' "$ROOT/recipes" --include='main.tofu'; then
  printf 'ERROR: Recipes must use an immutable release ref, not a mutable branch.\n' >&2
  exit 1
fi
if grep -R -n -E 'source[[:space:]]*=[[:space:]]*"git::' "$ROOT/recipes" --include='main.tofu' | grep -v '?ref='; then
  printf 'ERROR: Git module sources in recipes must include an immutable ?ref=.\n' >&2
  exit 1
fi

validated=0
for recipe in "$ROOT"/recipes/*; do
  [ -f "$recipe/main.tofu" ] || continue
  name=$(basename "$recipe")
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/kind-recipe-validate.XXXXXXXX")
  cleanup() { rm -rf -- "$tmp"; }
  trap cleanup EXIT

  cp -R "$recipe/." "$tmp/"
  rm -rf -- "$tmp/.terraform"
  rm -f -- "$tmp"/*.tfstate "$tmp"/*.tfstate.* "$tmp"/*.tfvars "$tmp"/*.tfvars.json
  rm -f -- "$tmp"/override.tofu "$tmp"/override.tofu.json "$tmp"/*_override.tofu "$tmp"/*_override.tofu.json

  cp -R "$ROOT/modules" "$tmp/modules"
  find "$tmp/modules" -type d -name .terraform -prune -exec rm -rf {} +

  # Replace published remote module sources with local modules for branch validation.
  sed -E 's#git::https://github\.com/nmdra/kind-recipes\.git//modules/([A-Za-z0-9._-]+)\?ref=[^"[:space:]]+#./modules/\1#g' \
    "$recipe/main.tofu" > "$tmp/main.tofu.new"
  mv -- "$tmp/main.tofu.new" "$tmp/main.tofu"

  if grep -E -q 'git::|https://github\.com/nmdra/kind-recipes' "$tmp/main.tofu"; then
    printf 'ERROR: Failed to substitute module sources in %s.\n' "$name" >&2
    exit 1
  fi

  printf 'Validating recipe %s...\n' "$name"
  "$TOFU" -chdir="$tmp" init -backend=false -lockfile=readonly -input=false -no-color
  "$TOFU" -chdir="$tmp" validate -no-color
  cleanup
  trap - EXIT
  validated=$((validated + 1))
done

if [ "$validated" -eq 0 ]; then
  printf 'ERROR: No recipes found.\n' >&2
  exit 1
fi

printf 'Validated %d recipes against local modules.\n' "$validated"
