@echo off
setlocal

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install_skills_folder.ps1"

set "EXITCODE=%errorlevel%"
if not "%EXITCODE%"=="0" (
  echo.
  echo [error] Fallo install_skills_folder (codigo %EXITCODE%)
  pause
  exit /b %EXITCODE%
)

echo.
echo [ok] Skills instalados/verificados.
pause
