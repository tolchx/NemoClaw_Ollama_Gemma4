set -euo pipefail

MODEL="${1:-${NEMOCLAW_MODEL:-gemma4:e4b}}"
SANDBOX_NAME="${SANDBOX_NAME:-tolch-claw}"
LOG_DIR="${LOG_DIR:-$HOME/.nemoclaw_logs}"
LOG_FILE="${LOG_FILE:-$LOG_DIR/telegram-bridge.log}"
BRIDGE_MODE="${NEMOCLAW_BRIDGE_MODE:-background}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

unset HTTP_PROXY HTTPS_PROXY ALL_PROXY http_proxy https_proxy all_proxy
export NO_PROXY="127.0.0.1,localhost,::1,inference.local,host.openshell.internal,host.docker.internal,172.17.0.1,172.24.0.1"
export no_proxy="$NO_PROXY"

ENV_FILE="${ENV_FILE:-$HOME/.nemoclaw_env}"
if [ ! -f "$ENV_FILE" ]; then
  echo "ERROR: No existe $ENV_FILE" >&2
  exit 2
fi

TELEGRAM_BOT_TOKEN="$(python3 -c "import re; from pathlib import Path; s=Path('$ENV_FILE').read_text(encoding='utf-8', errors='ignore'); m=re.search(r'^TELEGRAM_BOT_TOKEN=(.+)$', s, re.M); print((m.group(1).strip() if m else ''))")"
ALLOWED_CHAT_IDS="$(python3 -c "import re; from pathlib import Path; s=Path('$ENV_FILE').read_text(encoding='utf-8', errors='ignore'); m=re.search(r'^ALLOWED_CHAT_IDS=(.+)$', s, re.M); print((m.group(1).strip() if m else ''))")"
NVIDIA_API_KEY="$(python3 -c "import re; from pathlib import Path; s=Path('$ENV_FILE').read_text(encoding='utf-8', errors='ignore'); m=re.search(r'^NVIDIA_API_KEY=(.+)$', s, re.M); print((m.group(1).strip() if m else ''))")"

if [ -z "$TELEGRAM_BOT_TOKEN" ]; then
  echo "ERROR: TELEGRAM_BOT_TOKEN vacio en $ENV_FILE" >&2
  exit 2
fi
if ! printf "%s" "$TELEGRAM_BOT_TOKEN" | grep -Eq '^[0-9]+:[A-Za-z0-9_-]{30,}$'; then
  echo "ERROR: TELEGRAM_BOT_TOKEN con formato invalido en $ENV_FILE" >&2
  exit 2
fi

mkdir -p "$LOG_DIR"

pkill -f '[t]elegram-bridge\.js' >/dev/null 2>/dev/null || true

export SANDBOX_NAME="$SANDBOX_NAME"
export NEMOCLAW_MODEL="$MODEL"
export OLLAMA_API_KEY="${OLLAMA_API_KEY:-ollama-local}"
export TELEGRAM_BOT_TOKEN="$TELEGRAM_BOT_TOKEN"
export NEMOCLAW_USE_SANDBOX="${NEMOCLAW_USE_SANDBOX:-0}"
if [ -n "$ALLOWED_CHAT_IDS" ]; then
  export ALLOWED_CHAT_IDS="$ALLOWED_CHAT_IDS"
fi
if [ -n "$NVIDIA_API_KEY" ]; then
  export NVIDIA_API_KEY="$NVIDIA_API_KEY"
fi

NODE_BIN="${NODE_BIN:-}"
if [ -z "$NODE_BIN" ]; then
  NODE_BIN="$(command -v node 2>/dev/null || true)"
fi
if [ -z "$NODE_BIN" ] && [ -x "$HOME/.nvm/versions/node/v22.22.2/bin/node" ]; then
  NODE_BIN="$HOME/.nvm/versions/node/v22.22.2/bin/node"
fi
if [ -z "$NODE_BIN" ]; then
  echo "ERROR: node no encontrado (instala Node.js en WSL o asegúrate de tener nvm instalado)" >&2
  exit 2
fi

python3 "$SCRIPT_DIR/patch_telegram_bridge.py" >/dev/null

if [ "${NEMOCLAW_USE_SANDBOX:-0}" = "1" ] && command -v openshell >/dev/null 2>&1; then
  for i in 1 2 3 4 5 6 7 8 9 10; do
    openshell sandbox ssh-config "$SANDBOX_NAME" >/dev/null 2>&1 && break
    sleep 2
  done
fi

if [ "$BRIDGE_MODE" = "foreground" ]; then
  exec "$NODE_BIN" "$HOME/.nemoclaw/source/scripts/telegram-bridge.js" >>"$LOG_FILE" 2>&1
else
  nohup "$NODE_BIN" "$HOME/.nemoclaw/source/scripts/telegram-bridge.js" >>"$LOG_FILE" 2>&1 &
  echo "STARTED_PID=$!"

  sleep 1
  pgrep -af 'node .*telegram-bridge\.js' >/dev/null 2>&1 || true
  tail -n 80 "$LOG_FILE" 2>/dev/null || true
fi
