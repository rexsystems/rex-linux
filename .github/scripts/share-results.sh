#!/usr/bin/env bash
# Publishes a folder of CI results (screenshots, logs) to its own branch,
# ci/<name>, replacing what was there. Keeps main free of build output.
#   .github/scripts/share-results.sh NAME FOLDER
set -euo pipefail
name=$1 folder=$(realpath "$2")
tmp=$(mktemp -d)
cp -a "$folder/." "$tmp/"
cd "$tmp"
git init -q -b "ci/$name"
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git add -A
git commit -q -m "CI results: $name (run ${GITHUB_RUN_ID:-local})"
git push -q -f "https://x-access-token:${GITHUB_TOKEN}@github.com/${GITHUB_REPOSITORY}.git" "HEAD:refs/heads/ci/$name"
echo "Shared $name to branch ci/$name"
