set -euo pipefail

PACKAGE="${1:-}"
BIN="${2:-}"
SANDBOX_NAME="${SANDBOX_NAME:-tolch-claw}"

if [ -z "$PACKAGE" ] || [ -z "$BIN" ]; then
  echo "Usage: $0 <npm-package> <bin-name>" >&2
  exit 2
fi

openshell sandbox ssh-config "$SANDBOX_NAME" > /tmp/ossh_config_npm_global
chmod 600 /tmp/ossh_config_npm_global

ssh -T -F /tmp/ossh_config_npm_global "openshell-${SANDBOX_NAME}" "set -euo pipefail
mkdir -p /sandbox/.npm-global
npm config set prefix /sandbox/.npm-global

if ! grep -q '/sandbox/.npm-global/bin' /sandbox/.bashrc 2>/dev/null; then
  printf '\nexport PATH=\"/sandbox/.npm-global/bin:$PATH\"\n' >> /sandbox/.bashrc
fi

export PATH=\"/sandbox/.npm-global/bin:$PATH\"

NODE_NO_WARNINGS=1 npm install -g \"$PACKAGE\"
command -v \"$BIN\"
\"$BIN\" --version 2>/dev/null || true
"

echo "OK: npm global instalado en el sandbox ($SANDBOX_NAME): $PACKAGE ($BIN)"
