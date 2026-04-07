# Servidor web Node.js en OpenClaw (prueba end-to-end)

## Objetivo
- Crear un servidor HTTP en Node.js dentro del sandbox de OpenClaw.
- Exponer el puerto hacia Windows.
- Verificar conectividad desde Windows (navegador / script).
- Incluir logs y health check.

## Scripts
- Linux/WSL (crea servidor + forward + prueba local): [test_openclaw_webserver.sh](file:///c:/Users/Tolch/Documents/AI_Code/Install_OpenClaw_User/scripts/test_openclaw_webserver.sh)
- Windows (verifica conectividad): [test_webserver_windows.ps1](file:///c:/Users/Tolch/Documents/AI_Code/Install_OpenClaw_User/scripts/test_webserver_windows.ps1)

## Ejecución
1) En Windows, correr el setup/launcher normalmente (para asegurar gateway/sandbox):
- `iniciar_nemoclaw.bat`

2) En WSL (Ubuntu), correr la prueba del servidor:
- `bash ./scripts/test_openclaw_webserver.sh gemma4:e2b`

Al final imprime las URLs:
- `http://localhost:3005/`
- `http://localhost:3005/health`

3) Desde Windows, validar por script:
- `powershell -ExecutionPolicy Bypass -File .\\scripts\\test_webserver_windows.ps1 -BaseUrl http://localhost:3005`

## URL pública (opcional)
Si necesitás un link accesible desde fuera de tu PC, instalá y ejecutá Cloudflare Tunnel:
- En WSL: `cloudflared tunnel --url http://127.0.0.1:3005`

Esto imprime una URL `https://...trycloudflare.com` que podés abrir desde cualquier navegador.
