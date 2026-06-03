# pagah-claude-tools

Internal Claude Code tools for the Pagah development team.

## What's included

| Tool | Trigger | What it does |
|---|---|---|
| `start-task` | `/start-task` in Claude Code | Fetches your Plane tasks in "Liberado para Desenvolvimento", lets you pick one, pulls master, creates a branch, and moves the task to "Em desenvolvimento" |

---

## Requirements

- [Claude Code](https://claude.ai/code) installed
- `curl`, `python3`, and `git` available in your terminal
- Access to [plane.pagah.com](https://plane.pagah.com)

---

## Installation

### 1. Get your Plane API Key

1. Go to [plane.pagah.com](https://plane.pagah.com)
2. Click your **profile picture** in the bottom-left corner
3. Go to **Profile → API tokens**
4. Click **Add API token**, give it a name (e.g. `claude-tools`), and copy the key

> Keep this key private. Do not share it or commit it anywhere.

### 2. Run the installer

```bash
git clone https://github.com/danielzanotellisa/pagah-claude-tools.git
cd pagah-claude-tools
bash install.sh
```

The installer will:
- Ask for your API Key
- Validate it against Plane and automatically resolve your user ID
- Save your config to `~/.plane-pagah` (readable only by you)
- Install the slash command and script into your global Claude Code directory

### 3. Done

Open Claude Code in any repository and type `/start-task`.

---

## How it works

```
/start-task
  └── reads ~/.plane-pagah          (your API key + user ID)
  └── fetches tasks from Plane      (assigned to you, state = Liberado para Desenvolvimento)
  └── shows numbered list           (if more than one task)
  └── checks you're on master       (aborts if not)
  └── git pull origin master
  └── git checkout -b feature/PAGAH-{N}-{slug}
  └── updates task state in Plane   (→ Em desenvolvimento)
  └── prints branch name + Plane link
```

---

## Updating

Pull the latest version and re-run the installer:

```bash
cd pagah-claude-tools
git pull
bash install.sh
```

Your config (`~/.plane-pagah`) is preserved — the installer only overwrites it if you enter a new API Key.

> To force a fresh config, delete `~/.plane-pagah` before running the installer.

---

## Uninstalling

```bash
bash install.sh --uninstall
```

This removes the installed script, command, and your `~/.plane-pagah` config.

---

## Troubleshooting

**"Erro: configuração não encontrada"**
Run `bash install.sh` again.

**"API Key inválida"**
Generate a new token at plane.pagah.com → Profile → API tokens.

**"Nenhuma tarefa em 'Liberado para Desenvolvimento'"**
You have no tasks assigned to you in that state. Ask your team lead to assign or move a task.

**"Erro: branch já existe"**
A branch for that card already exists locally or on the remote. Check `git branch` or delete the existing branch before continuing.

**"Mude para master antes de iniciar uma tarefa"**
Run `git checkout master` first.
