#!/usr/bin/env bash
# lock.sh — acquire an atomic advisory lock on a file before editing it.
#
# Usage: lock.sh <file>
#
# Creates <file>.lock atomically. Exits 0 if the lock was acquired, non-zero if
# the file is already locked by someone else. Locking is COOPERATIVE: it only
# works if every agent runs this before editing and respects a failure.
set -u

if [ "$#" -ne 1 ]; then
  echo "usage: lock.sh <file>" >&2
  exit 2
fi

target="$1"
lockfile="${target}.lock"

# `set -C` (noclobber) makes the redirect fail if the lock file already exists,
# and this check-and-create is atomic — safe against two agents racing.
if ( set -C; echo "${USER:-unknown} $(date -Is) pid=$$" > "$lockfile" ) 2>/dev/null; then
  echo "locked: $lockfile"
  exit 0
else
  echo "ALREADY LOCKED: $lockfile" >&2
  echo "held by: $(cat "$lockfile" 2>/dev/null)" >&2
  echo "do NOT edit $target — coordinate or wait." >&2
  exit 1
fi
