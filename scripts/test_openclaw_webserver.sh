set -euo pipefail

MODEL="${1:-gemma4:e2b}"
SANDBOX_NAME="${SANDBOX_NAME:-tolch-claw}"
PORT="${PORT:-3005}"
BASE_DIR="${BASE_DIR:-/tmp/openclaw_webserver}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "== validate: sandbox exists =="
openshell sandbox get "$SANDBOX_NAME" >/dev/null 2>/dev/null || openshell sandbox create --name "$SANDBOX_NAME" --from openclaw --policy "$REPO_ROOT/sandbox_policy_ollama.yaml" --no-tty -- echo READY

echo
echo "== setup: sandbox ssh config =="
openshell sandbox ssh-config "$SANDBOX_NAME" > /tmp/ossh_config_tolch
chmod 600 /tmp/ossh_config_tolch

echo
echo "== create: node server (sandbox) =="

echo
echo "== ensure: server is running (fallback) =="
export WEBSERVER_PORT="$PORT"
export WEBSERVER_LOG_FILE="$BASE_DIR/server.log"
python3 - <<'PY'
from pathlib import Path
import os

port = int(os.environ["WEBSERVER_PORT"])
template = """const http = require('http');
const fs = require('fs');

const PORT = Number(process.env.PORT || __PORT__);
const HOST = '0.0.0.0';
const LOG_FILE = '__LOG_FILE__';

function log(line) {
  fs.appendFileSync(LOG_FILE, line + '\\n');
}

const server = http.createServer((req, res) => {
  const ts = new Date().toISOString();
  log(`${ts} ${req.method} ${req.url}`);

  try {
    if (req.url === '/health') {
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true }));
      return;
    }

    if (req.url === '/') {
      res.writeHead(200, { 'Content-Type': 'text/plain' });
      res.end('ok');
      return;
    }

    res.writeHead(404, { 'Content-Type': 'text/plain' });
    res.end('not found');
  } catch (e) {
    log(`${new Date().toISOString()} ERROR ${String(e)}`);
    res.writeHead(500, { 'Content-Type': 'text/plain' });
    res.end('error');
  }
});

server.on('error', (e) => {
  log(`${new Date().toISOString()} ERROR ${String(e)}`);
});

server.listen(PORT, HOST, () => {
  log(`${new Date().toISOString()} LISTEN ${HOST}:${PORT}`);
});
"""
code = template.replace("__PORT__", str(port))
code = code.replace("__LOG_FILE__", f"{os.environ['WEBSERVER_LOG_FILE']}")
Path("/tmp/openclaw_webserver.js").write_text(code, encoding="utf-8")
print("wrote", Path("/tmp/openclaw_webserver.js").stat().st_size)
PY

/usr/bin/ssh -T -F /tmp/ossh_config_tolch "openshell-${SANDBOX_NAME}" "set -e; mkdir -p \"$BASE_DIR\""
/usr/bin/scp -F /tmp/ossh_config_tolch /tmp/openclaw_webserver.js "openshell-${SANDBOX_NAME}:$BASE_DIR/server.js"
/usr/bin/ssh -T -F /tmp/ossh_config_tolch "openshell-${SANDBOX_NAME}" "pgrep -f \"$BASE_DIR/server.js\" >/dev/null 2>&1 || (PORT=$PORT nohup node \"$BASE_DIR/server.js\" >>\"$BASE_DIR/server.log\" 2>&1 &); sleep 1; pgrep -f \"$BASE_DIR/server.js\" >/dev/null 2>&1 && echo RUNNING"

echo
echo "== forward: localhost:$PORT -> sandbox:$PORT =="
openshell forward stop "$PORT" "$SANDBOX_NAME" >/dev/null 2>/dev/null || true
openshell forward start -d "0.0.0.0:$PORT" "$SANDBOX_NAME" >/dev/null
openshell forward list | grep -F "$PORT" || true

echo
echo "== test: from WSL host =="
curl -sS -m 5 "http://127.0.0.1:$PORT/health" | head -c 200
echo
curl -sS -m 5 "http://127.0.0.1:$PORT/" | head -c 200
echo

echo
echo "== windows url =="
echo "http://localhost:$PORT/"
echo "http://localhost:$PORT/health"

echo
echo "== logs (last 30 lines) =="
/usr/bin/ssh -T -F /tmp/ossh_config_tolch "openshell-${SANDBOX_NAME}" "cat \"$BASE_DIR/server.log\" 2>/dev/null || true" | tail -n 30
