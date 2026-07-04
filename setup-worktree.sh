#!/usr/bin/env bash
# setup-worktree.sh — create a per-user Git worktree + branch so each agent
# works in its own isolated checkout of the same repo.
#
# Usage: setup-worktree.sh <name> [base-branch]
#
# Example: setup-worktree.sh alice main
#   -> creates branch "alice" from "main"
#   -> checks it out in ../<repo>-alice
set -eu

if [ "$#" -lt 1 ]; then
  echo "usage: setup-worktree.sh <name> [base-branch]" >&2
  exit 2
fi

name="$1"
base="${2:-HEAD}"

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "error: not inside a Git repository." >&2
  exit 1
fi

repo="$(basename "$(git rev-parse --show-toplevel)")"
dest="../${repo}-${name}"

if git show-ref --verify --quiet "refs/heads/${name}"; then
  # branch exists — attach worktree to it
  git worktree add "$dest" "$name"
else
  # create new branch from base
  git worktree add -b "$name" "$dest" "$base"
fi

echo "worktree ready: $dest (branch: $name)"
echo "cd $dest and run your agent there."
