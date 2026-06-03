# Noridoc: pagah-claude-tools

Path: @/

### Overview

- A small CLI toolset that integrates Plane (pagah's project tracker) with Claude Code via a `/start-task` slash command.
- Handles the full flow of starting a task: fetching assigned issues, picking one interactively, checking out master, pulling latest, creating a feature branch, and updating the Plane issue state.
- Installed once per developer machine via `install.sh`; thereafter invoked from within any target repository through Claude Code.

### How it fits into the larger codebase

- `install.sh` is the entry point for setup. It validates credentials against the Plane API, writes `~/.plane-pagah`, and deploys `scripts/start-task.sh` and `commands/start-task.md` into `~/.claude/`.
- `commands/start-task.md` is a Claude Code slash-command definition that tells Claude how to invoke `~/.claude/scripts/start-task.sh`.
- `scripts/start-task.sh` (documented in detail at `@/scripts/docs.md`) is the runtime core — it runs inside the developer's target repository, not inside this repo.
- The only external dependency at runtime is the Plane API at `https://plane.pagah.com`.

```
Developer machine
├── ~/.plane-pagah          ← credentials (written by install.sh)
├── ~/.claude/commands/start-task.md   ← slash command registration
└── ~/.claude/scripts/start-task.sh   ← runtime script (copied from @/scripts/)

Developer's project repo  ← cwd when /start-task is invoked
```

### Core Implementation

- **install.sh:** Prompts for API key, validates it via `/api/v1/users/me/`, writes `~/.plane-pagah` with `PLANE_API_KEY` and `PLANE_USER_ID`, then copies the script and command definition into `~/.claude/`. Supports `--uninstall` to remove all installed files.
- **commands/start-task.md:** Instructs Claude Code to run the installed script as a slash command.
- **scripts/:** See `@/scripts/docs.md` for runtime and test details.

### Things to Know

- The tool is scoped to a single hardcoded Plane workspace (`pagah`) and project (`9a406cc4-…`). It is not a general-purpose Plane integration.
- `~/.plane-pagah` is written with `chmod 600` to restrict it to the owning user.
- Re-running `install.sh` overwrites any existing config file, which is the intended upgrade path.
- Prerequisites (`curl`, `python3`, `git`) are checked at install time; `python3` is also required at runtime for JSON parsing.

Created and maintained by Nori.
