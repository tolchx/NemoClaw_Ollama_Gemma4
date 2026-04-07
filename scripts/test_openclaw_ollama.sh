set -euo pipefail

MODEL="${1:-gemma4:e4b}"
SANDBOX_NAME="${SANDBOX_NAME:-tolch-claw}"
OLLAMA_BASE_URL="${OLLAMA_BASE_URL:-http://127.0.0.1:11434}"
OLLAMA_SANDBOX_BASE_URL="${OLLAMA_SANDBOX_BASE_URL:-http://172.24.0.1:11434}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "== validate: docker/ollama =="
docker ps --format '{{.Names}}' | grep -qx 'ollama-wsl'
docker exec ollama-wsl ollama list | head -n 25
docker exec ollama-wsl ollama list | grep -Fq "$MODEL"
echo "ok: model present in ollama list: $MODEL"

echo
echo "== validate: host connectivity =="
curl -sS -m 10 "$OLLAMA_BASE_URL/api/tags" | head -c 300
echo

echo
echo "== validate: host generation =="
curl -sS -m 180 -X POST "$OLLAMA_BASE_URL/api/generate" -H "Content-Type: application/json" --data-binary "{\"model\":\"$MODEL\",\"prompt\":\"Reply exactly: FORGE_PONG\",\"stream\":false}" | head -c 400
echo

echo
echo "== validate: sandbox exists =="
openshell sandbox get "$SANDBOX_NAME" >/dev/null 2>/dev/null || openshell sandbox create --name "$SANDBOX_NAME" --from openclaw --policy "$REPO_ROOT/sandbox_policy_ollama.yaml" --no-tty -- echo READY

echo
echo "== setup: sandbox ssh config =="
openshell sandbox ssh-config "$SANDBOX_NAME" > /tmp/ossh_config_tolch
chmod 600 /tmp/ossh_config_tolch

echo
echo "== setup: openclaw.json (sandbox) =="
python3 - <<PY
import json
from pathlib import Path
cfg = {
  "agents": {"defaults": {"model": {"primary": f"ollama/{Path('$MODEL').as_posix()}"}}},
  "models": {"providers": {"ollama": {"baseUrl": "$OLLAMA_SANDBOX_BASE_URL", "models": [{"id": "$MODEL", "name": "$MODEL"}], "apiKey": "OLLAMA_API_KEY"}}},
}
Path("/tmp/openclaw.json").write_text(json.dumps(cfg, indent=2), encoding="utf-8")
print("wrote", Path("/tmp/openclaw.json").stat().st_size)
PY
scp -F /tmp/ossh_config_tolch /tmp/openclaw.json "openshell-${SANDBOX_NAME}:/sandbox/.openclaw/openclaw.json"

echo
echo "== validate: sandbox ollama tags via proxy path =="
ssh -T -F /tmp/ossh_config_tolch "openshell-${SANDBOX_NAME}" "curl -sS -m 10 $OLLAMA_SANDBOX_BASE_URL/api/tags | head -c 220; echo"

echo
echo "== validate: openclaw local agent response (3 runs) =="
for run in 1 2 3; do
  echo "-- run $run --"
  ssh -T -F /tmp/ossh_config_tolch "openshell-${SANDBOX_NAME}" "export OLLAMA_API_KEY=ollama-local; openclaw agent --agent main --local -m 'Reply exactly: FORGE_PONG' --session-id oc-pong-$run --timeout 300"
done

echo
echo "== validate: openclaw creates folders/files (3 runs) =="
ssh -T -F /tmp/ossh_config_tolch "openshell-${SANDBOX_NAME}" "mkdir -p /sandbox/oc_tmp; ls -ld /sandbox/oc_tmp"
for run in 1 2 3; do
  base="/sandbox/oc_tmp/oc_run_$run"
  msg="Create directory $base. Create file $base/hello.txt with content RUN_$run. Then reply exactly: DONE_RUN_$run"
  echo "-- run $run --"
  ssh -T -F /tmp/ossh_config_tolch "openshell-${SANDBOX_NAME}" "export OLLAMA_API_KEY=ollama-local; openclaw agent --agent main --local -m \"$msg\" --session-id oc-fs-$run --timeout 300"
  ssh -T -F /tmp/ossh_config_tolch "openshell-${SANDBOX_NAME}" "if [ -d $base ] && [ -f $base/hello.txt ]; then echo OK_CREATED; echo PERMS:; ls -ld $base; ls -l $base/hello.txt; echo CONTENT:; cat $base/hello.txt; else echo MISSING_OR_NOT_DIR; ls -la /sandbox/tmp 2>/dev/null || true; ls -la $base 2>/dev/null || true; fi; exit 0"
done

echo
echo "== done =="
