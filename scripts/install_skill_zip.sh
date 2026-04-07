set -euo pipefail

ZIP_PATH="${1:-}"
SANDBOX_NAME="${SANDBOX_NAME:-tolch-claw}"

if [ -z "$ZIP_PATH" ]; then
  echo "Usage: $0 <path-to-skill.zip>" >&2
  exit 2
fi

if [ ! -f "$ZIP_PATH" ]; then
  echo "ERROR: zip no existe: $ZIP_PATH" >&2
  exit 2
fi

SLUG="$(python3 - <<PY
import json, zipfile
from pathlib import Path
p=Path(r'''$ZIP_PATH''')
with zipfile.ZipFile(p) as z:
  meta=json.loads(z.read('_meta.json').decode('utf-8'))
print(meta.get('slug','').strip())
PY
)"

if [ -z "$SLUG" ]; then
  echo "ERROR: no se pudo detectar slug desde _meta.json" >&2
  exit 2
fi

openshell sandbox ssh-config "$SANDBOX_NAME" > /tmp/ossh_config_skill
chmod 600 /tmp/ossh_config_skill

TMP_DIR="$(mktemp -d)"
python3 - <<PY
import json, re, zipfile
from pathlib import Path

zip_path=Path(r'''$ZIP_PATH''')
out_dir=Path(r'''$TMP_DIR''')
with zipfile.ZipFile(zip_path) as z:
  z.extractall(out_dir)

skill_md=out_dir / "SKILL.md"
meta_path=out_dir / "_meta.json"

if not skill_md.exists():
  raise SystemExit("missing SKILL.md in zip")
if not meta_path.exists():
  raise SystemExit("missing _meta.json in zip")

meta=json.loads(meta_path.read_text(encoding="utf-8"))
slug=meta.get("slug","").strip()

s=skill_md.read_text(encoding="utf-8", errors="replace")
m_home=re.search(r"^homepage:\\s*(.+)\\s*$", s, flags=re.MULTILINE)
homepage=(m_home.group(1).strip() if m_home else "").strip()

m=re.search(r"^metadata:\\s*(\\{.*\\})\\s*$", s, flags=re.MULTILINE)
if m:
  data=json.loads(m.group(1))
  if "openclaw" not in data:
    claw=data.get("clawdbot") if isinstance(data, dict) else None
    emoji=(claw.get("emoji") if isinstance(claw, dict) else None) or "�"
    bins=[]
    if isinstance(claw, dict):
      req=claw.get("requires") or {}
      if isinstance(req, dict):
        if isinstance(req.get("bins"), list):
          bins.extend([str(x) for x in req.get("bins") if str(x).strip()])
        if isinstance(req.get("commands"), list):
          bins.extend([str(x) for x in req.get("commands") if str(x).strip()])
    bins_sorted=sorted(set(bins))
    home=homepage or (claw.get("homepage") if isinstance(claw, dict) else "") or ""
    data2={"openclaw":{"emoji":emoji,"requires":{"bins":bins_sorted},"homepage":home}, **data}
    s=re.sub(r"^metadata:.*$", "metadata: " + json.dumps(data2, ensure_ascii=False), s, flags=re.MULTILINE)
    skill_md.write_text(s, encoding="utf-8")

print(slug)
PY

ssh -T -F /tmp/ossh_config_skill "openshell-${SANDBOX_NAME}" "mkdir -p /sandbox/.openclaw/skills/$SLUG"
scp -r -F /tmp/ossh_config_skill "$TMP_DIR/"* "openshell-${SANDBOX_NAME}:/sandbox/.openclaw/skills/$SLUG/"

ssh -T -F /tmp/ossh_config_skill "openshell-${SANDBOX_NAME}" "openclaw skills info \"$SLUG\" --json 2>/dev/null | head -c 1200 || true"

echo "OK: skill instalado: $SLUG"
