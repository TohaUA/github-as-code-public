#!/usr/bin/env bash
# Updatecli appends the release tag as the only argument.
set -euo pipefail

if [[ $# -ne 1 || ! $1 =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  echo "Expected one stable, canonical vMAJOR.MINOR.PATCH release" >&2
  exit 2
fi
target=$1
current=$(awk '$1 == "github.com/TohaUA/github-yaml" {print $2}' go.mod)
if [[ ! $current =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  echo "Engine pin is not a single stable semver" >&2
  exit 2
fi
[[ $target != "$current" ]] || exit 0
# Ubuntu runner has GNU sort. Stable canonical versions only, no prereleases.
if [[ $(printf '%s\n' "$current" "$target" | sort -V | tail -n1) != "$target" ]]; then
  echo "Refusing downgrade: $current -> $target" >&2
  exit 2
fi

if ! grep -Eq '^[[:space:]]+engine_updates:[[:space:]]+updatecli[[:space:]]*$' github-yaml.yaml ||
   ! grep -Eq 'dependency-name:[[:space:]]+"?github.com/TohaUA/github-yaml"?[[:space:]]*$' .github/dependabot.yml; then
  echo "Activate the engine Updatecli opt-in via a supported engine release first" >&2
  exit 2
fi
if [[ -n $(git status --porcelain --untracked-files=all) ]]; then
  echo "Refusing upgrade on a dirty worktree" >&2
  exit 2
fi
if [[ ${DRY_RUN:-} == true ]]; then
  printf 'github-yaml %s -> %s (preview only)\n' "$current" "$target"
  exit 0
fi
if [[ ${DRY_RUN:-} != false ]]; then
  echo "DRY_RUN must be true or false" >&2
  exit 2
fi

# Upgrade runs only go get, tidy, scaffold migrations and offline validation.
# Do not pass any state or application credentials.
task upgrade -- "$target" >&2
if [[ $(awk '$1 == "github.com/TohaUA/github-yaml" {print $2}' go.mod) != "$target" ]] ||
   ! grep -Eq 'dependency-name:[[:space:]]+"?github.com/TohaUA/github-yaml"?[[:space:]]*$' .github/dependabot.yml; then
  echo "Upgrade did not keep the target version and generated Dependabot exclusion" >&2
  exit 1
fi
# Shell target auto-detects all changed files (including newly generated files).
# Nonempty stdout is Updatecli's changed signal.
git status --porcelain --untracked-files=all
