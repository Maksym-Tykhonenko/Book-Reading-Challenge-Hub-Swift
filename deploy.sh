#!/usr/bin/env bash
set -euo pipefail

PROJECT_PATH="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_URL="https://github.com/Maksym-Tykhonenko/Book-Reading-Challenge-Hub-Swift.git"

cd "$PROJECT_PATH"

if [ ! -e .git ]; then
  git init -b main
fi

if [ "$(git symbolic-ref --quiet --short HEAD)" != "main" ]; then
  printf '%s\n' 'Switch to main before running deploy.sh.' >&2
  exit 1
fi

if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "$REPO_URL"
  git config --unset-all remote.origin.pushurl || true
else
  git remote add origin "$REPO_URL"
fi

git config branch.main.pushRemote origin

git fetch origin

if git show-ref --verify --quiet refs/remotes/origin/main; then
  if ! git merge-base --is-ancestor origin/main HEAD; then
    printf '%s\n' 'Remote main contains changes not present locally. Integrate them before pushing.' >&2
    exit 1
  fi
fi

git add --all

if ! git diff --cached --quiet; then
  git commit -m "${1:-Update Book Reading Challenge Hub}"
fi

git push --set-upstream origin main:main
printf '%s\n' "Published to $REPO_URL"