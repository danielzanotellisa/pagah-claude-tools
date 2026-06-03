---
description: Fetch your Plane tasks in 'Liberado para Desenvolvimento', pick one, and create a branch from master.
allowed-tools: Bash
---

Run the start-task script from anywhere in the repo:

```bash
bash ~/.claude/scripts/start-task.sh
```

The script will:
1. Abort if you are not on `master`.
2. Fetch tasks from Plane assigned to you in "Liberado para Desenvolvimento".
3. If multiple tasks exist, show a numbered list and wait for your choice.
4. Pull master, create a branch named `feature/PAGAH-{N}-{slug}`, and move the task to "Em desenvolvimento" in Plane.
