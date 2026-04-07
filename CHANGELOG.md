# Changelog - OpenClaw Local Setup

## [2026-03-04] - everything-claude-code Agents Integration

### Añadido
- **14 Agentes Especializados**: Importados y configurados desde el framework `everything-claude-code` (ej: TDD Agent, Architect Agent, Planner Agent, etc.).
- **Workspaces Dedicados**: Se creó un sistema que genera automáticamente los espacios de trabajo para los nuevos agentes con sus archivos requeridos (AGENTS.md, SOUL.md, TOOLS.md, IDENTITY.md, USER.md, HEARTBEAT.md, BOOTSTRAP.md) basándose en las guías originales de github.
- **Reglas de Alto Rendimiento**: Instalación global de reglas de desarrollo en `~/.claude/rules/` para el usuario `openclaw_local`.

### Arreglado
- **Configuración de OpenClaw (openclaw.json)**: Se corrigió el esquema de los agentes para eliminar `instructions` inline y asignar un workspace mediante el cual OpenClaw inyecta el contexto (`BOOTSTRAP` -> `AGENTS` -> `USER` -> `SOUL` -> `TOOLS`).

## [2026-03-04] - Unified Launcher & Voice Integration
### Añadido
- **Unified Service Launcher (`Unified_Service_Launcher.ps1`)**: Nuevo orquestador central que permite iniciar OpenClaw, el servidor de voz (Qwen3-TTS) y el Dashboard en una sola operación. 
  - Captura la contraseña del usuario `openclaw_local` una sola vez.
  - Gestiona procesos en segundo plano para servicios auxiliares.
  - Ofrece un menú interactivo para seleccionar qué servicios iniciar.
- **NVIDIA PersonaPlex Dashboard (`personaplex_client.html`)**: Interfaz web optimizada para la interacción por voz en tiempo real con agentes de IA.
- **Qwen3-TTS Dashboard (`qwen3_tts_client.html`)**: Cliente web para interactuar directamente con el servicio de Text-to-Speech de Qwen 3.5.

### Cambiado
- **Launch_OpenClaw.bat**: Rediseñado para actuar como un punto de entrada ligero que invoca al nuevo lanzador unificado de PowerShell.
- **Flujo de Inicio**: Se ha centralizado el inicio de servicios para evitar conflictos de credenciales y facilitar el monitoreo desde una única ventana maestra.

### Eliminado
- **Scripts de Túnel Redundantes**: Se eliminaron `Launch_Tunnel.bat` y `Run_Auth_Tunnel.bat`, ya que la gestión de túneles y acceso remoto ahora es gestionada de manera más robusta a través de la infraestructura unificada y el mantenimiento automatizado.
- **Conflictos de Telegram**: El inicio del bot de Telegram se ha movido al núcleo de OpenClaw para evitar problemas de concurrencia.

---
*Documentado por Antigravity AI.*
