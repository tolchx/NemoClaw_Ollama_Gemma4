# Project: OpenClaw Hardened Isolation

## Vision
To provide a rock-solid, secure, and isolated environment for running OpenClaw agents on Windows, ensuring that local model inference (Ollama) and remote access (Cloudflare) coexist without compromising host security.

## Core Goals
1. **Maintain Isolation:** Strictly enforce the `openclaw_local` user boundary.
2. **Security Hardening:** Ensure TOTP (2FA) is always active and ACLs are correctly applied to `C:\ProgramData\OpenClaw`.
3. **Optimized Performance:** Prevent CPU fallbacks by ensuring CUDA library availability.
4. **Automated Maintenance:** Extend the `/openclaw-maintenance` workflow to handle edge cases and self-repair.

## Tech Stack
- **Engine:** Ollama (qwen3.5:27b)
- **Isolation:** Windows Local User + PowerShell Orchestration
- **Security:** RFC 6238 TOTP, Cloudflare Zero Trust
- **Workflow System:** Get Shit Done (GSD)

## Success Criteria
- [ ] Automated isolation verification passes on startup.
- [ ] `/openclaw-maintenance` repairs 100% of tunnel and ACL issues.
- [ ] Zero leakage of environment variables between host and isolated user.
