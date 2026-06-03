#!/bin/bash
set -euo pipefail

CONFIG_FILE="$HOME/.plane-pagah"

# ── Load per-user config ──────────────────────────────────────────────────────
if [ ! -f "$CONFIG_FILE" ]; then
    echo "Erro: configuração não encontrada em $CONFIG_FILE" >&2
    echo "Execute o script de instalação: bash install.sh" >&2
    exit 1
fi
# shellcheck source=/dev/null
source "$CONFIG_FILE"

if [ -z "${PLANE_API_KEY:-}" ] || [ -z "${PLANE_USER_ID:-}" ]; then
    echo "Erro: $CONFIG_FILE está incompleto. Execute bash install.sh novamente." >&2
    exit 1
fi

# ── Shared workspace config ───────────────────────────────────────────────────
PLANE_BASE_URL="https://plane.pagah.com"
WORKSPACE_SLUG="pagah"
PROJECT_ID="9a406cc4-faa8-4ed6-888e-e5c7109ac89f"
LIBERADO_STATE_ID="8f9f2823-5c19-417a-b0c4-c48d47651369"
EM_DEV_STATE_ID="78052490-4e3d-44ae-9a65-299015bac964"

# ── Ensure on master ─────────────────────────────────────────────────────────
current_branch=$(git branch --show-current)
if [ -z "$current_branch" ]; then
    echo "Erro: HEAD está em modo detached. Volte para master manualmente." >&2
    exit 1
fi
if [ "$current_branch" != "master" ]; then
    if ! git diff --quiet || ! git diff --cached --quiet; then
        echo "Erro: você está em '$current_branch' com mudanças não commitadas." >&2
        echo "Commite ou descarte as mudanças antes de iniciar uma tarefa." >&2
        exit 1
    fi
    echo "Você está em '$current_branch'. Mudando para master..."
    git checkout master
fi

# ── Fetch tasks from Plane API ───────────────────────────────────────────────
if [ "${PLANE_MOCK_STDIN:-0}" = "1" ]; then
    api_response=$(cat)
else
    api_response=$(curl -s -H "x-api-key: $PLANE_API_KEY" \
        "$PLANE_BASE_URL/api/v1/workspaces/$WORKSPACE_SLUG/projects/$PROJECT_ID/issues/?per_page=500")
fi

# ── Filter: assigned to me + Liberado para Desenvolvimento ───────────────────
tasks=$(echo "$api_response" | python3 -c "
import json, sys, re
try:
    data = json.load(sys.stdin)
except json.JSONDecodeError:
    print('Erro: resposta inesperada da API Plane (não é JSON).', file=sys.stderr)
    sys.exit(1)
items = data.get('results', [])
MY_ID = '$PLANE_USER_ID'
STATE = '$LIBERADO_STATE_ID'
filtered = [i for i in items if MY_ID in i.get('assignees', []) and i.get('state') == STATE]
for idx, t in enumerate(filtered):
    name = t.get('name', '')
    seq  = t.get('sequence_id', 0)
    tid  = t.get('id', '')
    slug = re.sub(r'[^a-z0-9]+', '-', name.lower()).strip('-')[:50].strip('-')
    print(f'{idx+1}|PAGAH-{seq}|{tid}|{slug}|{name}')
")

if [ -z "$tasks" ]; then
    echo "Nenhuma tarefa em 'Liberado para Desenvolvimento' atribuída a você."
    exit 0
fi

# ── Present list and pick a task ─────────────────────────────────────────────
task_count=$(echo "$tasks" | wc -l | tr -d ' ')

if [ "$task_count" -eq 1 ]; then
    selected="$tasks"
    IFS='|' read -r _ card_id _ _ task_name <<< "$selected"
    echo "Tarefa selecionada: [$card_id] $task_name"
else
    echo "Tarefas disponíveis:"
    while IFS='|' read -r num card_id _ _ name; do
        echo "  $num. [$card_id] $name"
    done <<< "$tasks"
    echo ""

    if [ -n "${PLANE_MOCK_CHOICE:-}" ]; then
        choice="$PLANE_MOCK_CHOICE"
    else
        read -rp "Escolha uma tarefa (1-$task_count): " choice
    fi

    if ! [[ "$choice" =~ ^[0-9]+$ ]] || [ "$choice" -lt 1 ] || [ "$choice" -gt "$task_count" ]; then
        echo "Escolha inválida: '$choice'." >&2
        exit 1
    fi

    selected=$(echo "$tasks" | sed -n "${choice}p")
fi

IFS='|' read -r _ card_id issue_uuid slug name <<< "$selected"
branch_name="feature/${card_id}-${slug}"

# ── Guard: branch must not already exist ─────────────────────────────────────
if git show-ref --verify --quiet "refs/heads/$branch_name" 2>/dev/null; then
    echo "Erro: branch '$branch_name' já existe localmente." >&2
    exit 1
fi
if git remote get-url origin >/dev/null 2>&1; then
    if git ls-remote --exit-code --heads origin "$branch_name" >/dev/null 2>&1; then
        echo "Erro: branch '$branch_name' já existe no remote." >&2
        exit 1
    fi
fi

# ── Pull and create branch ───────────────────────────────────────────────────
echo "Atualizando master..."
git pull origin master

git checkout -b "$branch_name"

# ── Update Plane task state to Em desenvolvimento ────────────────────────────
if [ "${PLANE_MOCK_STDIN:-0}" != "1" ]; then
    http_status=$(curl -s -o /dev/null -w "%{http_code}" -X PATCH \
        -H "x-api-key: $PLANE_API_KEY" \
        -H "Content-Type: application/json" \
        -d "{\"state\": \"$EM_DEV_STATE_ID\"}" \
        "$PLANE_BASE_URL/api/v1/workspaces/$WORKSPACE_SLUG/projects/$PROJECT_ID/issues/$issue_uuid/")
    if [ "$http_status" -lt 200 ] || [ "$http_status" -ge 300 ]; then
        echo "Aviso: falha ao atualizar estado no Plane (HTTP $http_status). Atualize manualmente." >&2
    fi
fi

# ── Done ─────────────────────────────────────────────────────────────────────
echo ""
echo "Branch criada: $branch_name"
echo ""
echo "$card_id: $name"
echo "$PLANE_BASE_URL/$WORKSPACE_SLUG/projects/$PROJECT_ID/issues/$issue_uuid/"
