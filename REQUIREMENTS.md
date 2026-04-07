# Requirements

## V1: Core Stability & Security (Current)
- **R1.1:** Isolated user `openclaw_local` startup via `runas`.
- **R1.2:** Mandatory TOTP verification before gateway access.
- **R1.3:** Unified launcher for TTS, Dashboard, and Gateway.
- **R1.4:** ACL protection for sensitive ProgramData scripts.

## V2: Maintenance & Resilience (Next)
- **R2.1:** Automated CUDA/lib check to prevent CPU fallback.
- **R2.2:** Self-repairing Cloudflare tunnel configuration.
- **R2.3:** Centralized log rotation in `logs_y_reportes`.

## Out of Scope (For Now)
- Multi-user support.
- Direct Docker integration (Windows native isolation is preferred).
