#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

commit_message="${1:-}"
if [[ -z "$commit_message" ]]; then
  printf '%s\n' 'Usage: DEPLOY_REPO_URL=<GitHub repository URL> ./deploy.sh "Commit message"' >&2
  exit 1
fi

repo_url="${DEPLOY_REPO_URL:-}"
if [[ ! -e .git ]]; then
  : "${repo_url:?Set DEPLOY_REPO_URL to the Book Reading Challenge Hub GitHub repository.}"
  git init -b main
fi

if [[ "$(git symbolic-ref --quiet --short HEAD || true)" != main ]]; then
  printf '%s\n' 'Switch to main before running deploy.sh.' >&2
  exit 1
fi

if origin_url="$(git remote get-url origin 2>/dev/null)"; then
  if [[ -n "$repo_url" && "$repo_url" != "$origin_url" ]]; then
    printf '%s\n' 'DEPLOY_REPO_URL does not match the existing origin.' >&2
    exit 1
  fi
else
  : "${repo_url:?Set DEPLOY_REPO_URL to the Book Reading Challenge Hub GitHub repository.}"
  git remote add origin "$repo_url"
  origin_url="$repo_url"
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
