@echo off
setlocal
title NemoClaw Bridge

set "MODEL=%~1"
if "%MODEL%"=="" set "MODEL=gemma4:e4b"

set "DISTRO=%WSL_DISTRO%"
if "%DISTRO%"=="" set "DISTRO=Ubuntu"
set "WSLUSER=%WSL_USER%"
if "%WSLUSER%"=="" set "WSLUSER=tolch-claw"
set "USE_SANDBOX=%NEMOCLAW_USE_SANDBOX%"
if "%USE_SANDBOX%"=="" set "USE_SANDBOX=0"
set "SANDBOX_NAME=%SANDBOX_NAME%"
if "%SANDBOX_NAME%"=="" set "SANDBOX_NAME=tolch-claw"

set "WIN_ROOT=%~dp0.."
set "REPO_WSL="
for /f "usebackq delims=" %%i in (`wsl.exe -d %DISTRO% -- wslpath -a "%WIN_ROOT%"`) do set "REPO_WSL=%%i"
if "%REPO_WSL%"=="" (
  echo [error] No se pudo resolver el path WSL del repo.
  pause
  exit /b 2
)

echo ===================================================
echo              NEMOCLAW BRIDGE (TELEGRAM)
echo ===================================================
echo [info] Modelo: %MODEL%
echo [info] NEMOCLAW_USE_SANDBOX: %USE_SANDBOX%
echo [info] SANDBOX_NAME: %SANDBOX_NAME%
echo.
echo [info] Esta ventana debe quedar abierta mientras uses Telegram.
echo.

wsl.exe -d %DISTRO% -u %WSLUSER% -- bash -lc "NEMOCLAW_BRIDGE_MODE=foreground NEMOCLAW_USE_SANDBOX=%USE_SANDBOX% SANDBOX_NAME=%SANDBOX_NAME% bash '%REPO_WSL%/scripts/start_telegram_bridge.sh' '%MODEL%'"

echo.
echo [error] El bridge se detuvo (o fallo). Revisa el mensaje arriba.
echo.
pause
