set -euo pipefail

MODEL="${1:-gemma4:e4b}"
SANDBOX_NAME="${SANDBOX_NAME:-tolch-claw}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

openshell sandbox ssh-config "$SANDBOX_NAME" > /tmp/ossh_config_tolch
chmod 600 /tmp/ossh_config_tolch

python3 - <<PY
import json
from pathlib import Path
model = "${MODEL}"
cfg = {
  "agents": {"defaults": {"model": {"primary": f"ollama/{model}"}}},
  "models": {"providers": {"ollama": {"baseUrl": "http://172.24.0.1:11434", "models": [{"id": model, "name": model}], "apiKey": "OLLAMA_API_KEY"}}},
}
Path("/tmp/openclaw.json").write_text(json.dumps(cfg, indent=2), encoding="utf-8")
print("wrote", Path("/tmp/openclaw.json").stat().st_size)
PY

/usr/bin/ssh -T -F /tmp/ossh_config_tolch "openshell-${SANDBOX_NAME}" "mkdir -p /sandbox/.openclaw/agents/main/agent || true"
/usr/bin/scp -F /tmp/ossh_config_tolch /tmp/openclaw.json "openshell-${SANDBOX_NAME}:/sandbox/.openclaw/openclaw.json"
/usr/bin/scp -F /tmp/ossh_config_tolch "$REPO_ROOT/sandbox_payload/models.json" "openshell-${SANDBOX_NAME}:/sandbox/.openclaw/agents/main/agent/models.json"

/usr/bin/ssh -T -F /tmp/ossh_config_tolch "openshell-${SANDBOX_NAME}" "cat > /sandbox/.bashrc <<'EOF'
if [ -n \"\$PS1\" ]; then
  unset HTTP_PROXY HTTPS_PROXY ALL_PROXY http_proxy https_proxy all_proxy
  export NO_PROXY=\"127.0.0.1,localhost,::1,pypi.org,files.pythonhosted.org,registry.npmjs.org\"
  export no_proxy=\"\$NO_PROXY\"
  export NODE_OPTIONS=\"\${NODE_OPTIONS:-} --dns-result-order=ipv4first\"
fi
EOF"
