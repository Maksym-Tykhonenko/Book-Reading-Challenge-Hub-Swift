#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/Maksym-Tykhonenko/Book-Reading-Challenge-Hub-Swift.git"

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

commit_message="${1:-}"
if [[ -z "$commit_message" ]]; then
  printf '%s\n' 'Usage: ./deploy.sh "Commit message"' >&2
  exit 1
fi

if [[ ! -e .git ]]; then
  git init -b main
fi

if [[ "$(git symbolic-ref --quiet --short HEAD || true)" != main ]]; then
  printf '%s\n' 'Switch to main before running deploy.sh.' >&2
  exit 1
fi

if origin_url="$(git remote get-url origin 2>/dev/null)"; then
  if [[ "$REPO_URL" != "$origin_url" ]]; then
    printf '%s\n' 'REPO_URL does not match the existing origin.' >&2
    exit 1
  fi
else
  git remote add origin "$REPO_URL"
  origin_url="$REPO_URL"
fi

if [[ "$(git remote get-url --push --all origin)" != "$origin_url" ]]; then
  printf '%s\n' 'The push destination for origin differs from its fetch URL.' >&2
  exit 1
fi

git fetch --prune origin
if git show-ref --verify --quiet refs/remotes/origin/main &&
   ! git merge-base --is-ancestor refs/remotes/origin/main HEAD; then
  printf '%s\n' 'Remote main contains changes not present locally. Integrate them before pushing.' >&2
  exit 1
fi

git add -A -- . \
  ':(exclude,glob)**/.DS_Store' \
  ':(exclude,glob)**/xcuserdata/**' \
  ':(exclude,glob)**/*.p8' \
  ':(exclude,glob)**/*.p12' \
  ':(exclude,glob)**/*.mobileprovision' \
  ':(exclude,glob)build/**'

if ! git diff --cached --quiet; then
  git commit -m "$commit_message"
fi

git push --set-upstream origin main:main
printf '%s\n' 'Pushed main to origin.'
