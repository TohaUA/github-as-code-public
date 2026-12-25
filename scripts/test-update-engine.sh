#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir -p .github bin
cat > go.mod <<'EOF'
module fixture
go 1.27.4
require (
  github.com/TohaUA/github-yaml v0.8.0 // indirect
)
EOF
printf 'ci:\n  engine_updates: updatecli\n' > github-yaml.yaml
printf 'ignore:\n  - dependency-name: github.com/TohaUA/github-yaml\n' > .github/dependabot.yml
cat > bin/task <<'EOF'
#!/bin/bash
set -euo pipefail
[[ $# == 3 && $1 == upgrade && $2 == -- ]]
[[ $3 == v0.9.0 ]]
sed -i 's/v0.8.0/v0.9.0/' go.mod
mkdir -p dependabot
printf 'new\n' > dependabot/new.yaml
EOF
chmod +x bin/task
printf '/bin/\n' > .gitignore
git init -q
git add .
git -c user.name=fixture -c user.email=fixture@example.invalid commit -qm fixture
export PATH="$tmp/bin:$PATH"
script="$root/scripts/update-engine.sh"
[[ -z $(DRY_RUN=false bash "$script" v0.8.0) ]]
if DRY_RUN=false bash "$script" v0.7.0; then exit 1; fi
if DRY_RUN=false bash "$script" v0.9.0-rc.1; then exit 1; fi
printf "dirty\n" > dirty.txt
if DRY_RUN=false bash "$script" v0.9.0; then exit 1; fi
rm dirty.txt
DRY_RUN=true bash "$script" v0.9.0 | grep -F 'preview only'
[[ -z $(git status --porcelain) ]]
DRY_RUN=false bash "$script" v0.9.0 | grep -F 'dependabot/new.yaml'
grep -F 'v0.9.0' go.mod
printf 'Updatecli engine target tests passed\n'
