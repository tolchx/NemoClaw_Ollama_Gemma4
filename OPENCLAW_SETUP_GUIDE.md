# 🦞 OpenClaw: Guía Maestra de Configuración y Seguridad (2026)

Esta guía documenta la infraestructura personalizada instalada en el entorno de **Tolchx**.

## 🏗️ Arquitectura de Red
- **Dominio:** `https://[TU_DOMINIO_AQUI]`
- **Túnel:** Cloudflare Tunnel (sin puertos abiertos en el router).
- **Proxy Inverso:** Apunta de `443 (HTTPS)` a `http://127.0.0.1:18789`.
- **Aislamiento:** Ejecuta bajo el usuario de Windows `openclaw_local`.

## 🛡️ Capas de Seguridad
1. **Cloudflare Access (Zero Trust):**
   - **Web:** Requiere PIN de email para `[TU_EMAIL_AQUI]`.
   - **Apps/Gafas:** Bypass configurado por rango de IP (IP de casa del usuario).
2. **OpenClaw Auth:**
   - **Modo:** `token` (permite compatibilidad con apps móviles y VR).
   - **Token Estático:** `[TU_TOKEN_GATEWAY_AQUI]`.
3. **Control UI:**
   - `dangerouslyDisableDeviceAuth: true` (Evita que el dashboard pida "confirmar dispositivo" físicamente, vital para uso remoto).

## 🛠️ Parches y Automatización
El archivo `C:\ProgramData\OpenClaw\launch_openclaw_helper.ps1` se ejecuta en cada arranque y realiza:
- **Limpieza de Errores:** Borra llaves inválidas como `gateway.tools.sandbox` o `rateLimit` que OpenClaw rechaza.
- **Desactivación de Sandbox:** Fuerza `agents.defaults.sandbox.mode = "off"` para evitar que intente usar Docker si no está instalado.
- **Inyección CORS:** Asegura que los dominios de Cloudflare y el puerto local sean aceptados por el Gateway.
- **Soporte de Ejecución de Código (coding-agent):** A partir de v2026.3.2, la antigua herramienta `bash` se elimina. El script ahora limpia claves residuales de `bash` y registra la herramienta `exec` nativa con permisos `security = "full"` para que el `coding-agent` pueda ejecutar comandos con emulación de terminal (`pty:true`) dinámicamente sin bloqueos.
- **Selección de Modelo:** Permite elegir entre Qwen 3.5, 2.5, Llama, etc., y persiste el cambio en el JSON.

## 🚀 Resolución de Problemas (Auto-Fix)
- **Error "Invalid Config":** Borrar llaves manuales en `openclaw.json`. El script lanzador ya lo hace automáticamente.
- **Error "Unauthorized":** Verificar que el token esté en la URL (`?token=[TU_TOKEN_GATEWAY_AQUI]`) o configurado en la app cliente.
- **Docker Error:** Asegurar que `sandbox.mode` sea `"off"` en el JSON de configuración.

## 👓 Configuración para VisionClaw (Gafas)
- **URL:** `[TU_DOMINIO_AQUI]`
- **Puerto:** `443`
- **SSL:** `On`
- **Token:** `[TU_TOKEN_GATEWAY_AQUI]`
