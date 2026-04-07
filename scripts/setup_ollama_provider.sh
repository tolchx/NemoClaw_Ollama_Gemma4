set -euo pipefail

if [ -f "$HOME/.nemoclaw_env" ]; then
  set -a
  . "$HOME/.nemoclaw_env"
  set +a
fi

MODEL="${NEMOCLAW_MODEL:-gemma4:e4b}"

if ! openshell --gateway nemoclaw provider get ollama-openai >/dev/null 2>&1; then
  openshell --gateway nemoclaw provider create \
    --name ollama-openai \
    --type openai \
    --credential OPENAI_API_KEY=empty \
    --config OPENAI_BASE_URL=http://host.openshell.internal:11434/v1
fi

openshell --gateway nemoclaw provider update \
  --name ollama-openai \
  --config OPENAI_BASE_URL=http://host.openshell.internal:11434/v1 >/dev/null 2>&1 || true

openshell --gateway nemoclaw inference set --provider ollama-openai --model "$MODEL" --no-verify
openshell --gateway nemoclaw inference set --provider ollama-openai --model "$MODEL" --system --no-verify
