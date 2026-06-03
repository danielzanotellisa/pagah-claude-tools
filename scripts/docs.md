# Noridoc: scripts

Path: @/scripts

### Overview

- Contains the primary runtime script that powers the `/start-task` Claude Code command.
- Fetches assigned Plane issues, lets the user pick one, creates a feature branch, and transitions the Plane state to "Em desenvolvimento".
- Also contains the test harness for the script.

### How it fits into the larger codebase

- `install.sh` (at `@/install.sh`) copies `start-task.sh` into `~/.claude/scripts/` and wires it to `~/.claude/commands/start-task.md`, making it available as a slash command inside Claude Code.
- `start-task.sh` reads per-user credentials from `~/.plane-pagah`, which is written by `install.sh` at install time.
- The script is always run from within a target Git repository (the one the developer is working in), not from this repo. The working directory at runtime is the developer's project.
- `test-start-task.sh` is a self-contained bash test harness; it creates temporary Git repos and config files, runs `start-task.sh` under `PLANE_MOCK_STDIN=1`, and checks outcomes without touching external APIs.

### Core Implementation

- **Branch auto-checkout:** At startup, the script checks the current Git branch. If it is not `master`, it runs `git checkout master` and continues — it never errors on branch mismatch.
- **API integration:** Issues are fetched from the Plane REST API filtered to the authenticated user and the "Liberado para Desenvolvimento" state. A Python3 inline script handles JSON parsing and formats a pipe-delimited task list.
- **Branch naming:** The selected issue produces a branch name of the form `feature/PAGAH-{seq}-{slug}`, where the slug is a lowercased, hyphenated truncation of the issue title.
- **State transition:** After creating the branch, the script PATCHes the Plane issue to the "Em desenvolvimento" state. A non-2xx HTTP response produces a warning but does not abort.
- **Test isolation:** `test-start-task.sh` uses `PLANE_MOCK_STDIN=1` (reads API response from stdin) and `PLANE_MOCK_CHOICE` (bypasses interactive `read`) to control all external inputs.

### Things to Know

- The script uses `set -euo pipefail`, so any unhandled command failure will abort execution. The Plane PATCH call is intentionally exempted from this — HTTP errors are caught and demoted to warnings.
- Duplicate-branch guards check both local refs and remote refs before creating a new branch. The script exits with an error if either exists.
- `git pull origin master` runs before branch creation, so the new branch always starts from the latest master. This means the script requires an `origin` remote with a reachable `master`.
- The auto-checkout to master (replacing the previous hard-error guard) is the main behavioral difference from earlier versions. The test suite validates both the non-master and already-on-master cases.
- All user-facing text is in Portuguese, matching the team's language convention.

Created and maintained by Nori.
