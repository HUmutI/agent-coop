#!/usr/bin/env bash
# unlock.sh — release an advisory lock created by lock.sh.
#
# Usage: unlock.sh <file>
#
# Only removes the lock if it was created by the current user, so you can't
# accidentally clobber someone else's lock.
set -u

if [ "$#" -ne 1 ]; then
  echo "usage: unlock.sh <file>" >&2
  exit 2
fi

target="$1"
lockfile="${target}.lock"

if [ ! -e "$lockfile" ]; then
  echo "no lock to release: $lockfile"
  exit 0
fi

owner="$(cut -d' ' -f1 "$lockfile" 2>/dev/null)"
if [ "$owner" != "${USER:-unknown}" ]; then
  echo "REFUSING: $lockfile is held by '$owner', not you (${USER:-unknown})." >&2
  echo "Never remove a lock you did not create — surface this to the user." >&2
  exit 1
fi

rm -f "$lockfile"
echo "released: $lockfile"
