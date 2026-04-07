set -euo pipefail

ENV_FILE="${ENV_FILE:-$HOME/.nemoclaw_env}"

echo "== Configuracion de Telegram (NemoClaw) =="
echo "Se guardara TELEGRAM_BOT_TOKEN en: $ENV_FILE"
echo

read -r -s -p "Pegá el TELEGRAM_BOT_TOKEN (BotFather) y presioná Enter: " TOKEN
echo

TOKEN="$(printf "%s" "$TOKEN" | tr -d '\r' | xargs)"
if [ -z "${TOKEN}" ]; then
  echo "ERROR: Token vacío. Abortando." >&2
  exit 2
fi
if ! printf "%s" "$TOKEN" | grep -Eq '^[0-9]+:[A-Za-z0-9_-]{30,}$'; then
  echo "ERROR: Formato de TELEGRAM_BOT_TOKEN inválido (debe ser como '123456789:AA...')." >&2
  exit 2
fi

read -r -p "ALLOWED_CHAT_IDS (opcional, coma-separados). Enter para aceptar todos: " ALLOWED_CHAT_IDS
ALLOWED_CHAT_IDS="$(printf "%s" "$ALLOWED_CHAT_IDS" | tr -d '\r' | xargs)"

umask 077
TMP_FILE="/tmp/nemoclaw_env_new.$$"

if [ -f "$ENV_FILE" ]; then
  grep -vE '^(TELEGRAM_BOT_TOKEN|ALLOWED_CHAT_IDS)=' "$ENV_FILE" > "$TMP_FILE" || true
else
  : > "$TMP_FILE"
fi

printf 'TELEGRAM_BOT_TOKEN=%s\n' "$TOKEN" >> "$TMP_FILE"

if [ -n "${ALLOWED_CHAT_IDS}" ]; then
  printf 'ALLOWED_CHAT_IDS=%s\n' "$ALLOWED_CHAT_IDS" >> "$TMP_FILE"
fi

mv "$TMP_FILE" "$ENV_FILE"
chmod 600 "$ENV_FILE" >/dev/null 2>&1 || true

echo
echo "[ok] Token guardado."
echo
echo "== Verificando token contra Telegram (getMe) =="
if curl -sS -m 12 "https://api.telegram.org/bot${TOKEN}/getMe" | head -c 400; then
  echo
else
  echo
  echo "ERROR: No se pudo consultar getMe (token inválido o conectividad)." >&2
  exit 3
fi
echo "Reiniciá NemoClaw con: iniciar_nemoclaw.bat"
