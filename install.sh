#!/bin/bash
set -euo pipefail

PLANE_BASE_URL="https://plane.pagah.com"
CONFIG_FILE="$HOME/.plane-pagah"
CLAUDE_COMMANDS_DIR="$HOME/.claude/commands"
CLAUDE_SCRIPTS_DIR="$HOME/.claude/scripts"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── Uninstall ─────────────────────────────────────────────────────────────────
if [[ "${1:-}" == "--uninstall" ]]; then
    rm -f "$CLAUDE_SCRIPTS_DIR/start-task.sh"
    rm -f "$CLAUDE_COMMANDS_DIR/start-task.md"
    rm -f "$CONFIG_FILE"
    echo "pagah-claude-tools desinstalado."
    exit 0
fi

echo "================================================"
echo " pagah-claude-tools — instalador"
echo "================================================"
echo ""

# ── Pré-requisitos ────────────────────────────────────────────────────────────
for cmd in curl python3 git; do
    if ! command -v "$cmd" &>/dev/null; then
        echo "Erro: '$cmd' não encontrado. Instale antes de continuar." >&2
        exit 1
    fi
done

# ── API Key ───────────────────────────────────────────────────────────────────
echo "Para gerar sua API Key do Plane:"
echo "  1. Acesse https://plane.pagah.com"
echo "  2. Clique na sua foto de perfil (canto inferior esquerdo)"
echo "  3. Vá em 'Profile' → 'API tokens'"
echo "  4. Clique em 'Add API token', dê um nome (ex: 'claude-tools') e copie a chave"
echo ""
read -rp "Cole sua Plane API Key aqui: " api_key

if [ -z "$api_key" ]; then
    echo "Erro: API Key não pode ser vazia." >&2
    exit 1
fi

# ── Validar API Key e buscar user ID ─────────────────────────────────────────
echo ""
echo "Validando API Key..."

me_response=$(curl -s -H "x-api-key: $api_key" "$PLANE_BASE_URL/api/v1/users/me/")

user_id=$(echo "$me_response" | python3 -c "
import json, sys
try:
    d = json.load(sys.stdin)
    uid = d.get('id', '')
    if not uid:
        raise ValueError('id não encontrado na resposta')
    print(uid)
except Exception as e:
    print(f'Erro: {e}', file=sys.stderr)
    sys.exit(1)
") || {
    echo "Erro: API Key inválida ou sem acesso ao Plane." >&2
    echo "Resposta recebida: $me_response" >&2
    exit 1
}

display_name=$(echo "$me_response" | python3 -c "
import json, sys
d = json.load(sys.stdin)
print(d.get('display_name', d.get('email', 'desconhecido')))
")

echo "Autenticado como: $display_name (ID: $user_id)"

# ── Salvar config ─────────────────────────────────────────────────────────────
cat > "$CONFIG_FILE" <<EOF
# Configuração do pagah-claude-tools
# Gerado por install.sh em $(date -u +"%Y-%m-%dT%H:%M:%SZ")
PLANE_API_KEY="$api_key"
PLANE_USER_ID="$user_id"
EOF
chmod 600 "$CONFIG_FILE"
echo "Config salva em $CONFIG_FILE (somente você tem acesso)"

# ── Instalar arquivos ─────────────────────────────────────────────────────────
mkdir -p "$CLAUDE_COMMANDS_DIR" "$CLAUDE_SCRIPTS_DIR"

cp "$SCRIPT_DIR/scripts/start-task.sh" "$CLAUDE_SCRIPTS_DIR/start-task.sh"
chmod +x "$CLAUDE_SCRIPTS_DIR/start-task.sh"

cp "$SCRIPT_DIR/commands/start-task.md" "$CLAUDE_COMMANDS_DIR/start-task.md"

echo ""
echo "================================================"
echo " Instalação concluída!"
echo "================================================"
echo ""
echo "Arquivos instalados:"
echo "  $CLAUDE_SCRIPTS_DIR/start-task.sh"
echo "  $CLAUDE_COMMANDS_DIR/start-task.md"
echo ""
echo "Como usar:"
echo "  1. Abra Claude Code em qualquer repositório"
echo "  2. Digite /start-task"
echo "  3. Escolha uma tarefa do Plane e a branch será criada automaticamente"
echo ""
echo "Para desinstalar: bash install.sh --uninstall"
