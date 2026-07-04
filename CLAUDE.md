# Multi-Agent Workspace Rules (agent-coop)

Claude Code reads this file at session start. It coordinates multiple agents sharing this workspace so edits are not lost. Canonical protocol: agent-coop.

---

Multiple people, each running their own AI coding agent, work in one shared
workspace at the same time. These agents do not share memory — a rules file in
the workspace is the single source of truth every agent reads at session start.
The goal is to prevent **lost updates**: Agent A saves an edit, Agent B
overwrites it from a stale copy, and A's work silently disappears.

---

## Golden rule (always)

**Re-read a file immediately before editing it.** If any time has passed
between your last read and your write, read again first. Never write over
content you have not just seen. Most lost updates come from editing a stale
copy.

---

## If the workspace is a Git repository

### 1. Prefer structural separation over shared files
Make sure two agents rarely need the same file:
- LaTeX: `\input{sections/intro.tex}`, `\input{sections/methods.tex}`, etc.
- Code: separate modules/files per feature or owner.
- Docs: one file per chapter/section.

When each agent owns a distinct file, collisions become impossible.

### 2. Work in your own worktree or branch
Never commit directly to a shared branch others are also using.

```bash
git worktree add ../<repo>-<name> <name>-branch
```

### 3. Sync frequently
- `git pull --rebase` **before** starting an edit.
- Make **small, frequent commits** when done.
- Push often so others rebase onto your work early.

### 4. Same-file editing is only safe in disjoint regions
Two agents may edit the same file at once **only** if their edits are in clearly
separate line ranges (e.g. one owns section 2, another owns section 4). Git
merges non-overlapping hunks automatically.

If edits might overlap the same lines:
- Do not proceed blindly — coordinate first (take turns, or use the lock
  protocol below).
- If Git reports a conflict, never resolve it by discarding the other person's
  hunk. Preserve both changes or ask the user.

---

## If the workspace is NOT a Git repository

No automatic protection exists, so use an explicit **advisory lock** before
touching any file.

### Lock protocol
Before editing `<file>`:

1. Check for `<file>.lock`. If it exists, the file is claimed — do not touch it.
   Tell the user it is locked and stop.
2. If it does not exist, acquire the lock atomically:

   ```bash
   ( set -C; echo "$USER $(date -Is)" > "<file>.lock" ) 2>/dev/null \
     && echo "locked" || echo "someone else got it first — do not edit"
   ```

   `set -C` (noclobber) makes lock creation atomic: if two agents race, only one
   succeeds. Respect the result.
3. Re-read the file, make your edit.
4. Release the lock:

   ```bash
   rm -f "<file>.lock"
   ```

### Lock rules
- Hold a lock for the **shortest time possible** — lock, edit, unlock. Never
  hold one across a long pause or while waiting on the user.
- Never delete a lock file you did not create.
- If you find a stale lock (owner clearly gone, very old timestamp), do not
  silently remove it — surface it to the user and let them decide.

---

## When in doubt

If you are unsure whether another agent is on the same file, or a conflict looks
risky:
- **Stop and tell the user** rather than guessing.
- Preserve other people's work by default. A blocked edit is recoverable; a lost
  update is not.
