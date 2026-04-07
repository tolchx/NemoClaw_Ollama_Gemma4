#!/usr/bin/env bash
set -euo pipefail

mode="${1:-}"

is_allowed() {
  local p="$1"
  case "$p" in
    .gitignore|README.md|CHANGELOG.md|PROJECT.md|REQUIREMENTS.md|ROADMAP.md|STATE.md|OPENCLAW_SETUP_GUIDE.md) return 0 ;;
    iniciar_nemoclaw.ps1|iniciar_nemoclaw.bat|nemoclaw_setup.ps1|Unified_Service_Launcher.ps1) return 0 ;;
    sandbox_policy_ollama.yaml) return 0 ;;
    docs/*|scripts/*|dashboard/*|sandbox_payload/*|.githooks/*) return 0 ;;
    *) return 1 ;;
  esac
}

is_forbidden() {
  local p="$1"
  case "$p" in
    .env|.env.*) return 0 ;;
    */.env|*/.env.*) return 0 ;;
    *.secret|totp.secret) return 0 ;;
    */.nemoclaw_env|*/.nemoclaw_env.*) return 0 ;;
    */.nemoclaw_logs/*|*/.nemoclaw_logs) return 0 ;;
    node_modules/*|*/node_modules/*) return 0 ;;
    __pycache__/*|*/__pycache__/*) return 0 ;;
    .venv/*|*/.venv/*|venv/*|*/venv/*) return 0 ;;
    *.log) return 0 ;;
    *.exe|*.msi|*.zip|*.7z|*.tar|*.gz|*.tgz|*.rar) return 0 ;;
    archivos_temporales/*|archivo/*|everything-claude-code/*|.planning/*|.agents/*) return 0 ;;
    *) return 1 ;;
  esac
}

check_files() {
  local list="$1"
  local bad=()
  while IFS= read -r p; do
    [ -z "$p" ] && continue
    if is_forbidden "$p"; then
      bad+=("$p")
      continue
    fi
    if ! is_allowed "$p"; then
      bad+=("$p")
    fi
  done <<<"$list"

  if [ "${#bad[@]}" -ne 0 ]; then
    echo "ERROR: Estos archivos no son parte del backup mínimo (bloqueado):" >&2
    for p in "${bad[@]}"; do
      echo "  - $p" >&2
    done
    echo "" >&2
    echo "Solución:" >&2
    echo "  - moverlos a rutas permitidas (scripts/, docs/, sandbox_payload/, dashboard/)" >&2
    echo "  - o eliminarlos del stage (git restore --staged <archivo>)" >&2
    echo "  - o ajustar la allowlist en scripts/git-validate.sh (si corresponde)" >&2
    exit 2
  fi
}

check_secrets_in_diff() {
  local diff
  diff="$(git diff --cached -U0 || true)"
  if echo "$diff" | grep -Eiq 'TELEGRAM_BOT_TOKEN=|NVIDIA_API_KEY=|OPENAI_API_KEY=|NEMOCLAW_ENV|nvapi-|bot[0-9]+:[A-Za-z0-9_-]{30,}'; then
    echo "ERROR: Se detectaron posibles secretos en el diff staged. Aborta commit/push." >&2
    echo "Sugerencia: mover secrets a ~/.nemoclaw_env (WSL) o .env (ignorado) y reintentar." >&2
    exit 3
  fi
}

case "$mode" in
  pre-commit)
    staged="$(git diff --cached --name-only --diff-filter=ACMR || true)"
    check_files "$staged"
    check_secrets_in_diff
    ;;
  pre-push)
    files=""
    while read -r local_ref local_sha remote_ref remote_sha; do
      [ -z "${local_sha:-}" ] && continue
      if [ "${remote_sha:-}" = "0000000000000000000000000000000000000000" ]; then
        range="$local_sha"
      else
        range="$remote_sha..$local_sha"
      fi
      changed="$(git diff --name-only "$range" || true)"
      if [ -n "$changed" ]; then
        files="${files}"$'\n'"$changed"
      fi
    done
    check_files "$files"
    ;;
  *)
    echo "Usage: $0 pre-commit|pre-push" >&2
    exit 1
    ;;
esac
