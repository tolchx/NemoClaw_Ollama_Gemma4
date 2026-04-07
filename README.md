# NemoClaw + OpenShell + Ollama (Gemma 4) — Instalación limpia (Windows + WSL2)

Este repositorio contiene scripts y configuración para levantar un bot de Telegram (NemoClaw) que responde usando **Gemma 4** ejecutado localmente via **Ollama** y orquestado por **OpenShell**. El flujo de instalación está diseñado para que un colega pueda clonar el repo y hacer un setup desde cero sin repetir los mismos problemas técnicos.

## Alcance
- Sistema operativo objetivo: Windows 10/11 con WSL2 (Ubuntu).
- Modelo objetivo: Gemma 4 (ejemplos: `gemma4:e2b`, `gemma4:e4b`, `gemma4:26b`, `gemma4:31b`) ejecutado por Ollama.
- Interfaz principal: Telegram (`@Tolclaw_Bot`).
- Modos de ejecución:
  - `LOCAL_OLLAMA` (simple): responde via Ollama local (sin herramientas/egress).
  - `SANDBOX_OPENCLAW` (agente): corre el agente OpenClaw dentro del sandbox de OpenShell (con aprobaciones de egress en el TUI).

## Versiones validadas
Las versiones usadas durante la instalación/validación fueron:

| Componente | Versión |
|---|---|
| Windows | 10.0.26200.8037 |
| OpenShell | 0.0.22 |
| NemoClaw | v0.0.6 |
| Node.js (WSL) | v22.22.2 |
| Python (WSL) | 3.12.3 |
| Docker Engine (WSL) | 29.3.1 |

Para verificar en tu máquina:

```powershell
wsl -d Ubuntu -u tolch-claw -- bash -lc "openshell --version && nemoclaw --version && node -v && python3 -V && docker --version"
```

## Arquitectura (alto nivel)
```mermaid
graph TD
  W[Windows] -->|iniciar_nemoclaw.bat| PS[iniciar_nemoclaw.ps1]
  PS -->|WSL| WSL[Ubuntu (WSL2)]
  WSL -->|Docker| Ollama[ollama-wsl :11434]
  WSL -->|OpenShell gateway| GW[Gateway nemoclaw :8080 (mTLS)]
  Telegram[Telegram @Tolclaw_Bot] --> Bridge[telegram-bridge.js]
  Bridge -->|Ollama OpenAI-compatible| Ollama
  Bridge -->|Opcional| Sandbox[OpenShell Sandbox (openclaw)]
```

## Requisitos previos
- Windows 10/11 con WSL2.
- Git.
- PowerShell (Windows).
- WSL Ubuntu con: `python3`, `curl`, `docker` (Docker Engine dentro de WSL).
- Una cuenta de Telegram y un Bot creado con BotFather (para obtener `TELEGRAM_BOT_TOKEN`).

Notas importantes:
- `sudo` en Windows no aplica. Si ves el mensaje “Sudo is disabled on this machine”, estás ejecutando un comando Linux en la consola equivocada.
- Los secrets (token de Telegram, API keys) no se deben commitear.

## Instalación desde cero (paso a paso)

### 0) Clonar el repositorio
```powershell
git clone <URL_DE_TU_REPO_GITHUB>
cd Install_OpenClaw_User
```

### Publicar en GitHub (push del repo mínimo)
Este repo está pensado para subirse a GitHub como “backup mínimo” (sin `node_modules/`, sin wheels, sin logs, sin secrets).

Notas:
- En PowerShell no uses backticks alrededor de URLs (el caracter `` ` `` es escape en PowerShell).
- Si es la primera vez que pusheás este repo, necesitás crear al menos 1 commit.

Preparar el stage (allowlist) automáticamente:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\prepare_github_push.ps1 -Apply
```

Luego:
```powershell
git commit -m "Initial minimal backup"
git branch -M main
git push -u public main
```

Si ya hiciste un commit y el push fue bloqueado (por ejemplo por Push Protection / secrets), rearmá el stage con el script y reescribí el último commit:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\prepare_github_push.ps1 -Apply
git commit --amend --no-edit
git push -u public main --force-with-lease
```

### 1) Instalar WSL2 y Ubuntu
En PowerShell como Administrador:
```powershell
wsl --install -d Ubuntu
```
Reiniciá Windows si te lo pide.

### 2) Crear/usar un usuario Linux dentro de Ubuntu
Este repo asume un usuario WSL (por defecto `tolch-claw`). Si usás otro, seteá variables de entorno en Windows antes de correr el launcher:
```powershell
setx WSL_DISTRO Ubuntu
setx WSL_USER tu-usuario-linux
```
Cerrá y reabrí la consola para que tome `setx`.

### 3) Instalar OpenShell + NemoClaw en WSL
Ejecutá:
```powershell
powershell -ExecutionPolicy Bypass -File .\nemoclaw_setup.ps1
```

### 4) Instalar Docker Engine dentro de WSL
Este proyecto usa Docker dentro de Ubuntu para correr Ollama como contenedor (el launcher espera poder ejecutar `service docker start`).

Si no tenés Docker Engine dentro de Ubuntu, instalalo siguiendo la guía oficial. Verificación mínima:
```powershell
wsl -d Ubuntu -u root -- bash -lc "docker ps >/dev/null && echo DOCKER_OK"
```

### 5) Descargar Gemma 4 en Ollama
El launcher levanta un contenedor `ollama-wsl` y monta los modelos en `C:\Users\<TU_USUARIO>\.ollama`.

Para descargar el modelo (ejemplo `gemma4:e4b`):
```powershell
wsl -d Ubuntu -u root -- bash -lc "docker exec ollama-wsl ollama pull gemma4:e4b"
```

### 6) Configurar el token de Telegram (sin exponerlo)
Esto escribe `TELEGRAM_BOT_TOKEN` en `~/.nemoclaw_env` dentro de WSL y valida `getMe`.

En Windows:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\configurar_telegram.ps1
```

Alternativa en WSL (si preferís terminal Linux):
```bash
bash ./scripts/configurar_telegram.sh
```

### 7) Iniciar todo (modo recomendado: local)
```powershell
.\iniciar_nemoclaw.bat
```
Elegí el modelo (2 = `gemma4:e4b`). Se abre una ventana “NemoClaw Bridge” que debe quedar abierta mientras uses Telegram.

### 7b) Activar modo agente OpenClaw (sandbox) (opcional)
Este modo usa OpenClaw dentro de un sandbox de OpenShell. Es el modo “con herramientas”.

En Windows (CMD/PowerShell):
```powershell
setx NEMOCLAW_USE_SANDBOX 1
```

Notas:
- `setx` aplica a procesos nuevos. Cerrá y reabrí la consola antes de relanzar.
- Si necesitás un sandbox distinto:
```powershell
setx SANDBOX_NAME tolch-claw
```

Luego relanzá:
```powershell
.\iniciar_nemoclaw.bat
```

### 8) Validación final
1) Chequear que el bridge está vivo y ver logs:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\check_telegram_bridge.ps1
```

2) En Telegram: mandá “Hola” a `@Tolclaw_Bot` y verificá respuesta.

3) Verificación de modo (recomendado):
- En Telegram: mandá `/status`.
- Resultado esperado para agente:
  - `mode: SANDBOX_OPENCLAW`
  - `openclaw: OpenClaw <version> (...)`

4) Verificar skills instalados (recomendado):
- En Telegram: mandá `/skills` (o `/skill`).
- Esperado: lista de skills instalados dentro del sandbox (`/sandbox/.openclaw/skills`) y, si aplica, `missing_bins`.

5) Validación end-to-end (opcional) del sandbox y OpenClaw:
```bash
bash ./scripts/test_openclaw_ollama.sh gemma4:e4b
```

## Prueba reproducible end-to-end (OpenClaw agente)
Esta sección sirve para demostrar, de forma determinista, que:
- Telegram → Bridge → OpenClaw (sandbox) está activo.
- El agente realmente ejecuta `openclaw agent` dentro del sandbox.

### A) Confirmación desde Telegram (1 comando)
En el chat con el bot:
- `/status`

Esperado:
- `mode: SANDBOX_OPENCLAW`
- `openclaw: OpenClaw <version> (...)`

### B) Confirmación desde WSL (CLI directo al sandbox)
Esto prueba “OpenClaw dentro del sandbox” sin depender del texto que genere el modelo.

En Windows PowerShell:
```powershell
wsl -d Ubuntu -u tolch-claw -- bash -lc "openshell sandbox ssh-config tolch-claw > /tmp/ossh && chmod 600 /tmp/ossh && ssh -T -F /tmp/ossh openshell-tolch-claw 'export OLLAMA_API_KEY=ollama-local; openclaw --version; openclaw agent --agent main --local -m \"Reply exactly: FORGE_PONG\" --session-id validate-forge'"
```

Esperado:
- Se imprime una versión `OpenClaw ...`
- Se imprime exactamente `FORGE_PONG` (o lo contiene en la respuesta)

### C) (Opcional) Ver aprobaciones/egress en vivo
Abrí el TUI de OpenShell y dejalo abierto mientras interactuás:
```bash
openshell term
```
Si el agente intenta acceder a red/herramientas con permisos, vas a ver prompts/actividad en el TUI.

### D) (Opcional) Prueba de servidor web en sandbox + URL local en Windows
Esto no usa Telegram: valida el pipeline sandbox → forward → Windows.

En WSL:
```bash
bash ./scripts/test_openclaw_webserver.sh gemma4:e2b
```

En Windows:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\test_webserver_windows.ps1 -BaseUrl http://localhost:3005
```

## Puertos y servicios
| Servicio | Puerto | Dónde corre | Propósito |
|---|---:|---|---|
| Ollama | 11434 | Docker (WSL) | Inferencia local (Gemma 4) |
| OpenShell Gateway (nemoclaw) | 8080 | WSL | Orquestación (mTLS) |
| Bridge (Telegram) | N/A | WSL (Node) | Polling `getUpdates` + respuestas |
| Webserver de prueba (opcional) | 3005 | Sandbox + forward | Validación HTTP desde Windows |

## Backup en GitHub (repo mínimo)
Objetivo: subir a GitHub solo archivos esenciales (código, scripts, configs y docs), excluyendo:
- Secrets (`.env*`, `~/.nemoclaw_env`, tokens, API keys)
- Dependencias/artefactos (`node_modules/`, `.venv/`, builds)
- Temporales/logs
- Contenido grande/vendor no necesario para NemoClaw

### Qué se considera “esencial”
Se permite commitear únicamente:
- Root: `README.md`, `.gitignore`, `CHANGELOG.md`, `PROJECT.md`, `REQUIREMENTS.md`, `ROADMAP.md`, `STATE.md`, `OPENCLAW_SETUP_GUIDE.md`
- Launchers: `iniciar_nemoclaw.ps1`, `iniciar_nemoclaw.bat`, `nemoclaw_setup.ps1`
- Config: `sandbox_policy_ollama.yaml`, `sandbox_payload/`
- Scripts y docs: `scripts/`, `docs/`
- UI opcional: `dashboard/`
- Hooks: `.githooks/`

### .gitignore
El archivo [.gitignore](./.gitignore) está configurado para evitar que entren secrets, builds, logs y directorios grandes al stage.

### Validación automática antes de commit/push
Se incluyen hooks locales que bloquean commits/push con archivos fuera de la lista esencial o con señales de secretos.

Instalación (en tu clone local):
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install_githooks.ps1
```

Qué valida:
- Solo rutas permitidas (allowlist) para el backup mínimo.
- Bloqueo de patrones peligrosos (ej: `.env`, `*.secret`, `node_modules`, `*.exe`).
- Detección básica de secretos en el diff staged (tokens/API keys).

Validación manual (opcional):
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\git-validate.ps1 -Mode pre-commit
```

### Export “backup_repo/” (opcional)
Si querés generar una copia minimal para subir a otro repo GitHub (sin tocar tu repo actual):
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\export_minimal_backup.ps1
```
Esto crea `backup_repo/` con solo los archivos esenciales.

## Problemas técnicos resueltos (causa raíz + solución)

### 1) “Telegram no responde” (token vacío / mal guardado)
- Síntoma: el bot no respondía, no existía proceso del bridge o se caía al iniciar.
- Causa raíz: `TELEGRAM_BOT_TOKEN` no estaba configurado o no se transmitía correctamente a WSL.
- Solución implementada:
  - Script interactivo que guarda el token en `~/.nemoclaw_env` y valida `getMe`: [configurar_telegram.ps1](./scripts/configurar_telegram.ps1)
  - Alternativa Linux: [configurar_telegram.sh](./scripts/configurar_telegram.sh)
- Verificación:
  - El script imprime `OK @<usuario_del_bot>` al final.

### 2) “powershell: command not found” al configurar Telegram
- Síntoma: se intentó ejecutar PowerShell dentro de WSL y falló.
- Causa raíz: PowerShell no viene instalado en Ubuntu por defecto; el script `.ps1` es para Windows.
- Solución implementada: se agregó alternativa bash y la doc separa claramente “Windows” vs “WSL”.

### 3) La ventana del bridge se cerraba sola
- Síntoma: se abría una ventana negra y se cerraba (sin logs).
- Causa raíz: el proceso del bridge terminaba y Windows cerraba la ventana al finalizar el comando.
- Solución implementada:
  - Ventana dedicada que queda abierta y muestra errores: [start_bridge_window.bat](./scripts/start_bridge_window.bat)
  - Orquestación desde: [iniciar_nemoclaw.ps1](./iniciar_nemoclaw.ps1)

### 4) `pkill` mataba al propio comando (bridge nunca quedaba vivo)
- Síntoma: `NO_BRIDGE_PROCESS` constante aunque el launcher “iniciaba”.
- Causa raíz: `pkill -f '/telegram-bridge.js'` matcheaba la propia línea del comando y se auto-interrumpía.
- Solución implementada: patrón seguro `[t]elegram-bridge\.js` (no matchea el comando que contiene el pattern).

### 5) El launcher quedaba colgado en “Requesting compute…” del sandbox
- Síntoma: el script no llegaba a “NEMOCLAW LANZADO”.
- Causa raíz: crear un sandbox puede requerir recursos remotos/compute; en una instalación limpia esto puede bloquear el flujo.
- Solución implementada: modo local por defecto (`NEMOCLAW_USE_SANDBOX=0`). El modo sandbox queda como opt-in:
```powershell
setx NEMOCLAW_USE_SANDBOX 1
```
Verificación:
- Telegram `/status` devuelve `mode: SANDBOX_OPENCLAW` y la versión de OpenClaw.

### 6) `iniciar_nemoclaw.bat` “parpadea” y se cierra al elegir modelo
- Síntoma: la ventana se abre/cierra en milisegundos luego de elegir el modelo.
- Causa raíz: el launcher fallaba al construir comandos WSL/Docker:
  - Interpolación inválida en PowerShell al usar `-v $var:/ruta` (el `:` rompe el parseo).
  - `wslpath` recibía rutas Windows con `\` y fallaba según el contexto.
- Solución implementada:
  - Se construye el volume como string completo (`$ollamaVolume = "${ollamaModelsWsl}:/root/.ollama"`).
  - Normalización de paths antes de llamar a `wslpath` (`C:\...` → `C:/...`).
  - El `.bat` ahora hace `pause` en error para que el mensaje no desaparezca.
  - El launcher cierra bridges anteriores antes de iniciar uno nuevo (evita procesos viejos/duplicados).

### 7) “Dashboard web” del gateway no abría en navegador
- Síntoma: intentar abrir `https://127.0.0.1:8080` no funciona como un panel web común.
- Causa raíz: el Gateway usa mTLS (certificado de cliente). Navegador/curl sin certificados fallan el handshake.
- Solución implementada: se documenta como comportamiento esperado y se proveen scripts de validación por CLI (no por navegador).

### 8) Errores de sintaxis del bridge (`async async ...`)
- Síntoma: el bridge se caía con `SyntaxError: Unexpected token 'async'`.
- Causa raíz: parche aplicado múltiples veces no era idempotente y duplicaba keywords.
- Solución implementada: parche idempotente y ejecutado desde el script de arranque: [patch_telegram_bridge.py](./scripts/patch_telegram_bridge.py)
Verificación:
- Telegram `/status` responde (y el bridge no se cae).

## Troubleshooting rápido

### Ver el estado del bridge
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\check_telegram_bridge.ps1
```

### Entrar al sandbox (sin problemas de comillas)
En Windows PowerShell:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\enter_sandbox.ps1
```
Esto abre una shell dentro del sandbox (directo por SSH usando `openshell sandbox ssh-config`).

### Instalar paquetes Python offline (cuando el proxy bloquea pip)
Si `pip install ...` falla con `ProxyError ... 403 Forbidden`, el workaround estable es instalar con wheels offline:

1) En Windows (descarga wheels en `./wheels/` y los copia al sandbox en `/sandbox/wheels`):
```powershell
scripts\offline_pip_wheels.bat httpx beautifulsoup4 soupsieve anyio idna certifi h11 httpcore typing_extensions
```

2) Dentro del sandbox:
```bash
python3 -m pip install --no-index --find-links /sandbox/wheels httpx beautifulsoup4 soupsieve anyio idna certifi h11 httpcore typing_extensions
```

Notas:
- El script valida que los wheels sean `py3-none-any` (pure python). Wheels binarios (ej: `win_amd64`, `manylinux`) y SDists se bloquean.
- Para paquetes binarios (ej: `lxml`), necesitás wheels Linux compatibles o un mirror interno.

### Instalar un skill `.zip` dentro del sandbox (offline)
Si tenés un skill empaquetado en `.zip` (por ejemplo `skills/agent-browser-clawdbot-0.1.0.zip`), podés instalarlo en el sandbox con:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install_skill_zip.ps1 -ZipPath .\skills\agent-browser-clawdbot-0.1.0.zip
```

Validación:
- En Telegram: `/skills` debe listar el slug instalado.
- Alternativa en el sandbox: `openclaw skills info <slug> --json`.

Nota:
- Si el zip no trae `metadata.openclaw`, el instalador lo inyecta automáticamente para que OpenClaw lo reconozca.

### Instalar todos los skills `.zip` de la carpeta `skills/` (y sus binarios)
Workflow esperado: vos copiás los `.zip` a `.\skills\` y corrés un solo comando para:
- instalar cada skill dentro del sandbox
- detectar binarios faltantes (`openclaw skills check --json`)
- instalar binarios soportados automáticamente (por ejemplo `agent-browser` via `npm -g` user-space)
 
Nota:
- La subcarpeta `skills\instaled\` se ignora (útil para archivar zips ya procesados).

En Windows:
```powershell
scripts\install_skills_folder.bat
```

Para agregar nuevos instaladores de binarios, editar:
- [skill_bin_installers.json](./scripts/skill_bin_installers.json)

Nota:
- Si el script detecta bins faltantes que no estén en `skill_bin_installers.json`, agrega stubs automáticamente con `kind: manual` para que los completes.

### Instalar el binario `agent-browser` dentro del sandbox (user-space)
El skill `agent-browser` requiere que exista el comando `agent-browser` dentro del sandbox. Como el sandbox no tiene `sudo`, la instalación se hace con `npm -g` en un prefijo user-space (`/sandbox/.npm-global`).

En Windows PowerShell:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install_agent_browser.ps1
```

Validación dentro del sandbox:
```bash
command -v agent-browser
openclaw skills info agent-browser --json
```

### Verificar si está usando OpenClaw (sandbox) o solo Ollama local
- En Telegram: `/status`
- Si devuelve `mode: SANDBOX_OPENCLAW`, está usando OpenClaw dentro del sandbox.
- Si devuelve `mode: LOCAL_OLLAMA`, está en modo simple (sin herramientas).

### Verificar skills instalados desde Telegram
- En Telegram: `/skills` (o `/skill`)
- Devuelve:
  - `count`: cantidad de skills instalados en `/sandbox/.openclaw/skills/`
  - `skills_check` / `eligible` / `missing_bins` (cuando aplica)

### `pip install` / `npm i` falla con 403 o con “ProxyError”
Síntomas típicos:
- `ProxyError ... Tunnel connection failed: 403 Forbidden` (pip)
- `npm ERR! 403 Forbidden - GET https://registry.npmjs.org/...` (npm)
- Warning de Node: `EnvHttpProxyAgent ...` (proxy detectado por variables de entorno)

Causa raíz:
- El sandbox trae `HTTP_PROXY/HTTPS_PROXY/ALL_PROXY` configurado (proxy corporativo). El proxy bloquea algunos destinos (PyPI/npm) con 403.

Soluciones:
- Para la sesión actual dentro del sandbox:
```bash
unset HTTP_PROXY HTTPS_PROXY ALL_PROXY http_proxy https_proxy all_proxy
export NO_PROXY="127.0.0.1,localhost,::1,pypi.org,files.pythonhosted.org,registry.npmjs.org"
export no_proxy="$NO_PROXY"
```
- Para habilitar PyPI/npm de forma controlada, recrear el sandbox con una policy que permita:
  - `pypi.org:443`
  - `files.pythonhosted.org:443`
  - `registry.npmjs.org:443`

### `npm` / `pip` falla con `EAI_AGAIN` o “Temporary failure in name resolution”
Síntomas típicos:
- `npm ERR! ... getaddrinfo EAI_AGAIN registry.npmjs.org`
- `pip ... Temporary failure in name resolution`

Causas comunes:
- DNS intermitente en WSL/sandbox.
- Estás en un sandbox viejo sin la policy actualizada (PyPI/npm no permitidos) y la denegación se manifiesta como fallo de resolución.

Solución:
- Asegurá que estás en modo sandbox y recreá el sandbox para aplicar la policy:
  - En PowerShell (Windows): `setx NEMOCLAW_USE_SANDBOX 1` y luego `.\iniciar_nemoclaw.bat`
- Reiniciá WSL si está inestable: `wsl --shutdown` y relanzá.

### `npm i` intenta escribir en `C:\Users\<usuario>\node_modules` y falla (ENOENT/EPERM)
Si ves paths como `C:\\Users\\Tolch\\node_modules\\...`, estás ejecutando `npm` en Windows o fuera del sandbox.

Solución:
- Ejecutá `npm` dentro del sandbox (o dentro del repo), no en `C:\Users\...`.
- En el sandbox, verificá que estás en `/sandbox` o en tu carpeta de proyecto:
```bash
pwd
ls -la
```

### Nota: pegar comandos sin el prefijo “- ”
Cuando copies comandos de una lista, pegá solo el comando (sin el `-` del bullet). En bash, un `-` al principio se interpreta como comando y falla con `bash: -: command not found`.

### Abrir el TUI de OpenShell para ver aprobaciones/egress
En WSL:
```bash
openshell term
```

### Ver si Ollama está levantado
```powershell
wsl -d Ubuntu -u root -- bash -lc "docker ps --format '{{.Names}}' | grep -qx ollama-wsl && echo OLLAMA_CONTAINER_OK"
```

### Ver si el modelo está descargado
```powershell
wsl -d Ubuntu -u root -- bash -lc "docker exec ollama-wsl ollama list | grep -F gemma4:e4b"
```

## Skills técnicos (puntos críticos de configuración)

### Requisitos previos del sistema
- WSL2 operativo (Ubuntu).
- Docker Engine dentro de WSL (servicio `docker`).
- `python3`, `curl`, `node` disponibles en WSL.

### Variables de entorno clave
- `WSL_DISTRO`: distro WSL (default `Ubuntu`).
- `WSL_USER`: usuario Linux dentro de WSL (default `tolch-claw`).
- `SANDBOX_NAME`: nombre del sandbox (default `tolch-claw`).
- `NEMOCLAW_MODEL`: modelo Gemma 4 a usar.
- `NEMOCLAW_USE_SANDBOX`: `0` (default) usa Ollama local; `1` usa sandbox (requiere compute).

### Instalación/configuración de Ollama
- Contenedor `ollama-wsl` publicado en `:11434`.
- Persistencia de modelos montada desde `C:\Users\<TU_USUARIO>\.ollama`.

### Descarga/configuración del modelo Gemma 4
- `ollama pull gemma4:e4b` (o variante).
- Validación `ollama list` dentro del contenedor.

### Dependencias del proyecto
- OpenShell + NemoClaw instalados en WSL (ver `nemoclaw_setup.ps1`).
- Bridge de Telegram (Node) en `~/.nemoclaw/source/scripts/telegram-bridge.js`.

### Puertos/servicios
- 11434 (Ollama), 8080 (Gateway).
- 3005 (webserver de prueba opcional).

### Troubleshooting de errores comunes
- Token inválido: volver a correr `scripts/configurar_telegram.ps1` (valida `getMe`).
- Ventana se cierra: mirar “NemoClaw Bridge” (queda abierta con `pause` en error).
- Sandbox colgado: usar `NEMOCLAW_USE_SANDBOX=0` para instalación base.

### Validación final del funcionamiento
- `check_telegram_bridge.ps1` muestra proceso + logs y que existe token configurado (la validación `getMe` se hace al correr `scripts/configurar_telegram.ps1`).
- Telegram `/status` confirma el modo (`LOCAL_OLLAMA` o `SANDBOX_OPENCLAW`).
- Telegram responde a un mensaje simple.

## Capturas sugeridas (para documentación interna)
Agregá estas capturas en `docs/screenshots/` y referencialas en PRs:
- `docs/screenshots/nemoclaw_bridge_window.png` (ventana “NemoClaw Bridge” corriendo).
- `docs/screenshots/check_telegram_bridge.png` (output de validación).
- `docs/screenshots/telegram_chat.png` (chat con respuesta del bot).

## Legacy: OpenClaw Isolated Setup (Qwen 3.5 + TOTP Hardened)
Este repositorio también contiene un setup anterior enfocado en un usuario Windows aislado (`openclaw_local`) + TOTP. Queda mantenido como referencia.

<details>
<summary>Ver documentación legacy</summary>

El flujo legacy está centrado en `Launch_OpenClaw.bat` / `Unified_Service_Launcher.ps1` / `launch_openclaw_helper.ps1` y un modelo Qwen.

</details>
