set -euo pipefail

SANDBOX_NAME="${SANDBOX_NAME:-tolch-claw}"

openshell sandbox ssh-config "$SANDBOX_NAME" > /tmp/ossh_config_agent_browser
chmod 600 /tmp/ossh_config_agent_browser

ssh -T -F /tmp/ossh_config_agent_browser "openshell-${SANDBOX_NAME}" "set -euo pipefail
mkdir -p /sandbox/.npm-global
npm config set prefix /sandbox/.npm-global

if ! grep -q '/sandbox/.npm-global/bin' /sandbox/.bashrc 2>/dev/null; then
  printf '\nexport PATH=\"/sandbox/.npm-global/bin:$PATH\"\n' >> /sandbox/.bashrc
fi

export PATH=\"/sandbox/.npm-global/bin:$PATH\"

echo '== Installing agent-browser (npm global, user-space) =='
npm install -g agent-browser

echo
echo '== Verify =='
command -v agent-browser
agent-browser --version 2>/dev/null || true

echo
echo '== OpenClaw skill status (agent-browser) =='
openclaw skills info agent-browser --json 2>/dev/null | head -c 1200 || true
"

echo "OK: agent-browser instalado en el sandbox ($SANDBOX_NAME)"
