from __future__ import annotations

import re
from pathlib import Path


def main() -> None:
    target = Path.home() / ".nemoclaw" / "source" / "scripts" / "telegram-bridge.js"
    s = target.read_text(encoding="utf-8")

    if 'hostname: "api.telegram.org",' in s and "family:" not in s:
        s = s.replace('hostname: "api.telegram.org",\n', 'hostname: "api.telegram.org",\n        family: 4,\n')
    else:
        s = re.sub(r"^\s*family:\s*4,\s*\n", "", s, flags=re.MULTILINE)
        s = s.replace('hostname: "api.telegram.org",\n', 'hostname: "api.telegram.org",\n        family: 4,\n')

    s = re.sub(r"^const API_KEY = process\.env\.NVIDIA_API_KEY;\s*\n", "", s, flags=re.MULTILINE)
    s = re.sub(
        r"^if \(!API_KEY\) \{ console\.error\(\"NVIDIA_API_KEY required\"\); process\.exit\(1\); \}\s*\n",
        "",
        s,
        flags=re.MULTILINE,
    )

    tick = "`"
    replacement_cmd = (
        f"    const cmd = {tick}"
        "export OLLAMA_API_KEY=ollama-local && "
        "openclaw agent --agent main --local -m ${shellQuote(message)} "
        '--session-id ${shellQuote("tg-" + safeSessionId)}'
        f"{tick};\n"
    )

    def repl(m: re.Match[str]) -> str:
        return replacement_cmd

    s2, n = re.subn(r"^\s*const cmd = .*\n", repl, s, count=1, flags=re.MULTILINE)
    if n != 1:
        raise SystemExit("failed to patch: const cmd line not found or multiple matches")

    if "async function runLocalOllama" not in s2:
        insert_after = "async function sendTyping(chatId) {\n  await tgApi(\"sendChatAction\", { chat_id: chatId, action: \"typing\" }).catch(() => {});\n}\n\n"
        local_fn = (
            "async function runLocalOllama(message) {\n"
            "  const model = process.env.NEMOCLAW_MODEL || \"gemma4:e4b\";\n"
            "  const url = process.env.OLLAMA_OPENAI_URL || \"http://127.0.0.1:11434/v1/chat/completions\";\n"
            "  const body = {\n"
            "    model,\n"
            "    stream: false,\n"
            "    messages: [\n"
            "      { role: \"system\", content: \"You are Tolclaw_Bot. Reply concisely and helpfully.\" },\n"
            "      { role: \"user\", content: String(message) },\n"
            "    ],\n"
            "  };\n"
            "  const res = await fetch(url, {\n"
            "    method: \"POST\",\n"
            "    headers: { \"Content-Type\": \"application/json\" },\n"
            "    body: JSON.stringify(body),\n"
            "  });\n"
            "  const text = await res.text();\n"
            "  let data;\n"
            "  try { data = JSON.parse(text); } catch { data = null; }\n"
            "  const content = data?.choices?.[0]?.message?.content;\n"
            "  if (typeof content === \"string\" && content.trim()) return content.trim();\n"
            "  return (text || \"(no response)\").slice(0, 3500);\n"
            "}\n\n"
        )
        if insert_after in s2:
            s2 = s2.replace(insert_after, insert_after + local_fn)
        else:
            s2 = local_fn + s2

    replacement_run_agent = (
        "async function runAgentInSandbox(message, sessionId) {\n"
        "  if (process.env.NEMOCLAW_USE_SANDBOX !== \"1\") {\n"
        "    return await runLocalOllama(message);\n"
        "  }\n"
        "  const safeSessionId = String(sessionId).replace(/[^a-zA-Z0-9-]/g, \"\");\n"
        "  try {\n"
        "    const sshConfig = execFileSync(OPENSHELL, [\"sandbox\", \"ssh-config\", SANDBOX], { encoding: \"utf-8\" });\n"
        "    const fs = require(\"fs\");\n"
        "    const confDir = fs.mkdtempSync(\"/tmp/nemoclaw-tg-ssh-\");\n"
        "    const confPath = `${confDir}/config`;\n"
        "    fs.writeFileSync(confPath, sshConfig, { mode: 0o600 });\n"
        "    const cmd = `export OLLAMA_API_KEY=ollama-local && openclaw agent --agent main --local -m ${shellQuote(message)} --session-id ${shellQuote(\"tg-\" + safeSessionId)}`;\n"
        "\n"
        "    const out = await new Promise((resolve) => {\n"
        "      const proc = spawn(\"ssh\", [\"-T\", \"-F\", confPath, `openshell-${SANDBOX}`, cmd], {\n"
        "        timeout: 120000,\n"
        "        stdio: [\"ignore\", \"pipe\", \"pipe\"],\n"
        "      });\n"
        "\n"
        "      let stdout = \"\";\n"
        "      let stderr = \"\";\n"
        "      proc.stdout.on(\"data\", (d) => (stdout += d.toString()));\n"
        "      proc.stderr.on(\"data\", (d) => (stderr += d.toString()));\n"
        "\n"
        "      proc.on(\"close\", (code) => {\n"
        "        try { fs.unlinkSync(confPath); fs.rmdirSync(confDir); } catch {}\n"
        "        const combined = `${stdout}\\n${stderr}`;\n"
        "        if (combined.includes(\"openclaw: command not found\") || code === 127) {\n"
        "          resolve(\"\");\n"
        "          return;\n"
        "        }\n"
        "        const lines = stdout.split(\"\\n\");\n"
        "        const responseLines = lines.filter((l) => l.trim() !== \"\");\n"
        "        const response = responseLines.join(\"\\n\").trim();\n"
        "        resolve(response || (code !== 0 ? `Agent exited with code ${code}. ${stderr.trim().slice(0, 500)}` : \"\"));\n"
        "      });\n"
        "\n"
        "      proc.on(\"error\", () => resolve(\"\"));\n"
        "    });\n"
        "\n"
        "    if (out) return out;\n"
        "  } catch {}\n"
        "\n"
        "  return await runLocalOllama(message);\n"
        "}\n\n"
    )
    m = re.search(r"^[ \t]*(?:async[ \t]+)*function runAgentInSandbox\(message, sessionId\) \{", s2, flags=re.MULTILINE)
    start_idx = m.start() if m else -1
    marker_idx = s2.find("// ── Poll loop", start_idx if start_idx != -1 else 0)
    if start_idx == -1 or marker_idx == -1:
        raise SystemExit("failed to patch: runAgentInSandbox block not found")
    s2 = s2[:start_idx] + replacement_run_agent + s2[marker_idx:]

    connect_block = (
        '  const me = await tgApi("getMe", {});\n'
        "  if (!me.ok) {\n"
        '    console.error("Telegram error:", JSON.stringify(me));\n'
        "    process.exit(1);\n"
        "  }\n"
    )
    if connect_block in s2:
        retry_block = (
            "  let me;\n"
            "  for (let attempt = 1; attempt <= 10; attempt++) {\n"
            "    try {\n"
            '      me = await tgApi("getMe", {});\n'
            "      if (me.ok) break;\n"
            "    } catch (e) {\n"
            "      me = { ok: false, error: String(e && e.message ? e.message : e) };\n"
            "    }\n"
            '    console.error("Telegram connect failed:", JSON.stringify(me));\n'
            "    await new Promise((r) => setTimeout(r, Math.min(30000, attempt * 3000)));\n"
            "  }\n"
            "  if (!me || !me.ok) {\n"
            "    process.exit(1);\n"
            "  }\n"
        )
        s2 = s2.replace(connect_block, retry_block)

    s2 = s2.replace(
        'console.log("  │  Model:    nvidia/nemotron-3-super-120b-a12b       │");\n',
        'console.log(`  │  Model:    ${(process.env.NEMOCLAW_MODEL || "gemma4:e4b").padEnd(40).slice(0, 40)}│`);\n',
    )

    m_reset = re.search(r"^(\s*)// Handle /reset\s*$", s2, flags=re.MULTILINE)
    if not m_reset:
        raise SystemExit("failed to patch: /reset marker not found")
    indent = m_reset.group(1)

    if 'msg.text === "/skills"' not in s2 and 'msg.text === "/skill"' not in s2:
        m_status = re.search(r"^(\s*)// Handle /status\s*$", s2, flags=re.MULTILINE)
        insert_at = m_status.start() if m_status else m_reset.start()
        skills_lines = [
            "// Handle /skills",
            'if (msg.text === "/skills" || msg.text === "/skill") {',
            '  const useSandbox = process.env.NEMOCLAW_USE_SANDBOX === "1";',
            '  if (!useSandbox) {',
            '    await sendMessage(chatId, "*Skills*: solo disponibles en modo sandbox. Activá `NEMOCLAW_USE_SANDBOX=1` y reiniciá el bridge.", msg.message_id);',
            "    continue;",
            "  }",
            "",
            '  let text = "";',
            "  try {",
            '    const sshConfig = execFileSync(OPENSHELL, ["sandbox", "ssh-config", SANDBOX], { encoding: "utf-8" });',
            '    const fs = require("fs");',
            '    const confDir = fs.mkdtempSync("/tmp/nemoclaw-tg-ssh-");',
            "    const confPath = `${confDir}/config`;",
            "    fs.writeFileSync(confPath, sshConfig, { mode: 0o600 });",
            "",
            '    const raw = execFileSync("ssh", ["-T", "-F", confPath, `openshell-${SANDBOX}`, "NODE_NO_WARNINGS=1 python3 -c \\"import json,subprocess; from pathlib import Path; base=Path(\\\'/sandbox/.openclaw/skills\\\'); installed=[];\\nif base.exists():\\n  \\n  for d in sorted(base.iterdir()):\\n    if d.is_dir():\\n      meta_path=d/\\\'_meta.json\\\'; slug=d.name; title=\\\'\\\';\\n      if meta_path.exists():\\n        try:\\n          meta=json.loads(meta_path.read_text(encoding=\\\'utf-8\\\', errors=\\\'ignore\\\'));\\n          slug=(meta.get(\\\'slug\\\') or d.name);\\n          title=(meta.get(\\\'name\\\') or meta.get(\\\'title\\\') or \\\'\\\');\\n        except Exception:\\n          pass\\n      installed.append({\\\'slug\\\':slug,\\\'dir\\\':d.name,\\\'title\\\':title})\\ntry:\\n  check=json.loads(subprocess.check_output([\\\'openclaw\\\',\\\'skills\\\',\\\'check\\\',\\\'--json\\\'], text=True))\\n  missing=set()\\n  for s in check.get(\\\'skills\\\',[]):\\n    for b in (s.get(\\\'missing\\\') or {}).get(\\\'bins\\\') or []:\\n      missing.add(str(b))\\n  summary={\\\'skills\\\':len(check.get(\\\'skills\\\',[])),\\\'eligible\\\':sum(1 for s in check.get(\\\'skills\\\',[]) if s.get(\\\'eligible\\\')),\\\'missing_bins\\\':sorted(missing)}\\nexcept Exception as e:\\n  summary={\\\'error\\\':str(e)}\\nprint(json.dumps({\\\'installed\\\':installed,\\\'check\\\':summary}, ensure_ascii=False))\\"" ], {',
            '      encoding: "utf-8",',
            "      timeout: 20000,",
            "      maxBuffer: 2 * 1024 * 1024,",
            "    });",
            "    try { fs.unlinkSync(confPath); fs.rmdirSync(confDir); } catch {}",
            "",
            "    const idx = String(raw).indexOf(\"{\");",
            "    const js = idx >= 0 ? String(raw).slice(idx) : String(raw);",
            "    const data = JSON.parse(js);",
            "    const installed = Array.isArray(data.installed) ? data.installed : [];",
            "    const check = data.check || {};",
            "    const missingBins = Array.isArray(check.missing_bins) ? check.missing_bins : [];",
            "    const rows = installed.map((s) => {",
            "      const name = s.slug || s.dir || \"(unknown)\";",
            "      const title = s.title ? ` — ${s.title}` : \"\";",
            "      return `- ${name}${title}`;",
            "    });",
            "    const head = [`*Skills (openclaw-managed)*`, `sandbox: \\`${SANDBOX}\\``, `count: \\`${installed.length}\\``];",
            "    if (typeof check.skills === \"number\") head.push(`skills_check: \\`${check.skills}\\``);",
            "    if (typeof check.eligible === \"number\") head.push(`eligible: \\`${check.eligible}\\``);",
            "    if (missingBins.length) head.push(`missing_bins: \\`${missingBins.slice(0, 12).join(\",\")}\\``);",
            "    const body = rows.slice(0, 12);",
            "    text = head.concat(body).join(\"\\n\");",
            "  } catch (e) {",
            "    text = `*Skills*: error: ${String(e && e.message ? e.message : e).slice(0, 200)}`;",
            "  }",
            "",
            "  await sendMessage(chatId, String(text).slice(0, 3500), msg.message_id);",
            "  continue;",
            "}",
            "",
        ]
        skills_block = "".join(indent + ln + "\n" for ln in skills_lines)
        s2 = s2[:insert_at] + skills_block + s2[insert_at:]

    if 'msg.text === "/status"' not in s2:
        m_reset2 = re.search(r"^(\s*)// Handle /reset\s*$", s2, flags=re.MULTILINE)
        if not m_reset2:
            raise SystemExit("failed to patch: /reset marker not found (status insert)")
        indent2 = m_reset2.group(1)
        status_lines = [
            "// Handle /status",
            'if (msg.text === "/status") {',
            '  const useSandbox = process.env.NEMOCLAW_USE_SANDBOX === "1";',
            '  const model = process.env.NEMOCLAW_MODEL || "gemma4:e4b";',
            '  const mode = useSandbox ? "SANDBOX_OPENCLAW" : "LOCAL_OLLAMA";',
            "",
            '  let openclawVersion = "n/a";',
            "  if (useSandbox) {",
            "    try {",
            '      const sshConfig = execFileSync(OPENSHELL, ["sandbox", "ssh-config", SANDBOX], { encoding: "utf-8" });',
            '      const fs = require("fs");',
            '      const confDir = fs.mkdtempSync("/tmp/nemoclaw-tg-ssh-");',
            "      const confPath = `${confDir}/config`;",
            "      fs.writeFileSync(confPath, sshConfig, { mode: 0o600 });",
            "      openclawVersion =",
            '        execFileSync("ssh", ["-T", "-F", confPath, `openshell-${SANDBOX}`, "openclaw --version"], {',
            '          encoding: "utf-8",',
            "          timeout: 20000,",
            '        }).trim() || "unknown";',
            "      try { fs.unlinkSync(confPath); fs.rmdirSync(confDir); } catch {}",
            "    } catch (e) {",
            "      openclawVersion = `error: ${String(e && e.message ? e.message : e).slice(0, 120)}`;",
            "    }",
            "  }",
            "",
            "  const safeOpenclawVersion = String(openclawVersion).replace(/`/g, \"'\");",
            "  const out = [",
            '    "*NemoClaw status*",',
            "    `mode: \\`${mode}\\``,",
            "    `model: \\`${model}\\``,",
            "    `sandbox: \\`${SANDBOX}\\``,",
            "    `openclaw: \\`${safeOpenclawVersion}\\``,",
            "  ].join(\"\\n\");",
            "  await sendMessage(chatId, out, msg.message_id);",
            "  continue;",
            "}",
            "",
        ]
        status_block = "".join(indent2 + ln + "\n" for ln in status_lines)
        s2 = s2[: m_reset2.start()] + status_block + s2[m_reset2.start() :]

    if "  │  Mode:" not in s2:
        needle = "console.log(`  │  Model:"
        idx = s2.find(needle)
        if idx != -1:
            line_end = s2.find("\n", idx)
            if line_end != -1:
                insert_at = line_end + 1
                mode_lines = (
                    "    const useSandbox = process.env.NEMOCLAW_USE_SANDBOX === \"1\";\n"
                    "    const mode = useSandbox ? \"sandbox(openclaw)\" : \"local(ollama)\";\n"
                    "    console.log(`  │  Mode:     ${mode.padEnd(40).slice(0, 40)}│`);\n"
                )
                s2 = s2[:insert_at] + mode_lines + s2[insert_at:]

    s2 = re.sub(
        r'const managed = skills\.filter\(\(s\) => String\(s\.filePath \|\| ""\)\.startsWith\("/sandbox/\.openclaw/skills/"\)\);\s*\n',
        'const managed = skills.filter((s) => String(s.source || "") === "openclaw-managed" || String(s.filePath || "").startsWith("/sandbox/.openclaw/skills/"));\n',
        s2,
        flags=re.MULTILINE,
    )

    s2 = s2.replace(
        "const head = [`*Skills (openclaw-managed)*`, `sandbox: \\`${SANDBOX}\\``, `count: \\`${managed.length}\\``];\n",
        "const head = [`*Skills (openclaw-managed)*`, `sandbox: \\`${SANDBOX}\\``, `count: \\`${managed.length}\\``, `total: \\`${skills.length}\\``];\n",
    )

    target.write_text(s2, encoding="utf-8")
    print("patched", target)


if __name__ == "__main__":
    main()
