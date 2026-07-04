# agent-coop

**A tiny, agent-agnostic protocol for running multiple AI coding agents on one shared workspace without losing each other's work.**

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)

---

## The problem

More and more teams share a single dev server. Several people SSH in from
different accounts, each runs their own coding agent (Claude Code, Cursor,
Copilot's agent, Aider, etc.), and they all operate on the **same workspace on
disk**.

When two agents edit the same file around the same time, you get a **lost
update**:

1. Agent A reads `main.py` and starts editing.
2. Agent B reads the same `main.py` and starts editing.
3. Agent A writes its version.
4. Agent B writes its version — over A's — from a now-stale copy.
5. A's change is silently gone.

This is a classic concurrency problem. `agent-coop` solves it with a small set
of cooperative rules plus a couple of helper scripts — no daemon, no server, no
lock service to run.

## What this is (and isn't)

**It is:**
- A drop-in coordination protocol your agents read and follow.
- Atomic **advisory locking** for workspaces without Git.
- A **Git worktree** workflow + file-splitting guidance for workspaces with Git.
- Agent-agnostic: adapters for whatever rules-file your agent reads.

**It is not:**
- An enforced lock server or daemon — locking here is *cooperative*. It works
  because every agent is told to respect it.
- A merge engine — where Git applies, we lean on Git's own hunk merging rather
  than reinventing it.
- An IDE/editor plugin.

## The two paths

### If your workspace uses Git

1. **Split large files so people own distinct ones.** A single giant file is
   the root cause. Break it up:
   - LaTeX: `\input{sections/methods.tex}` per section.
   - Code: one module per feature/owner.
2. **Each person works in their own worktree/branch**, then merges.
3. Git auto-merges **non-overlapping** edits, so two people editing different
   sections of the same file is safe. Overlapping the same lines → coordinate
   (take turns or lock).

```bash
./scripts/setup-worktree.sh alice   # creates ../<repo>-alice on branch alice
```

### If your workspace does NOT use Git

Use explicit advisory locks. Acquire before editing, release after.

```bash
./scripts/lock.sh   src/x.py   # atomically claims x.py, or refuses if taken
# ... agent edits x.py ...
./scripts/unlock.sh src/x.py   # releases it
```

`lock.sh` uses `set -C` (noclobber), so lock creation is atomic — if two agents
race, exactly one wins.

## The golden rule (both paths)

> **Re-read a file immediately before writing to it.**

Most lost updates come from writing an edit based on a copy read minutes ago.
Read again right before you write. This one habit prevents the majority of
collisions on its own.

## Install

1. Copy the coordination rules into your workspace root so your agent picks them
   up. Use the adapter matching your agent (see [`adapters/`](./adapters)):

   ```bash
   # Claude Code
   cp adapters/CLAUDE.md /path/to/workspace/CLAUDE.md
   # Cursor
   cp adapters/.cursorrules /path/to/workspace/.cursorrules
   # Any other agent: adapters/AGENTS.md is the generic version
   cp adapters/AGENTS.md /path/to/workspace/AGENTS.md
   ```

2. (Non-Git workspaces) copy the scripts somewhere on your `PATH`:

   ```bash
   cp scripts/lock.sh scripts/unlock.sh /usr/local/bin/
   ```

That's it. Every agent that reads the rules file will now coordinate.

## Repository layout

```
agent-coop/
├── README.md
├── LICENSE                  # MIT
├── PROTOCOL.md              # the full protocol spec (canonical text)
├── adapters/
│   ├── AGENTS.md            # generic, any agent
│   ├── CLAUDE.md            # Claude Code
│   └── .cursorrules         # Cursor
└── scripts/
    ├── lock.sh              # atomic advisory lock
    ├── unlock.sh            # release a lock
    └── setup-worktree.sh    # per-user Git worktree
```

## Contributing

Adapters for more agents are very welcome — add a file under `adapters/` that
mirrors [`PROTOCOL.md`](./PROTOCOL.md) in whatever format your agent expects.

## License

MIT — see [LICENSE](./LICENSE).
