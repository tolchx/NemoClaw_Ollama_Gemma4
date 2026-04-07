@echo off
setlocal

if "%~1"=="" (
  echo Usage:
  echo   scripts\offline_pip_wheels.bat PACKAGE1 [PACKAGE2 ...]
  echo.
  echo Example:
  echo   scripts\offline_pip_wheels.bat httpx beautifulsoup4 soupsieve anyio idna certifi h11 httpcore typing_extensions
  exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0offline_pip_wheels.ps1" -Packages %*

set "EXITCODE=%errorlevel%"
if not "%EXITCODE%"=="0" (
  echo.
  echo [error] Fallo offline_pip_wheels (codigo %EXITCODE%)
  pause
  exit /b %EXITCODE%
)

echo.
echo [ok] Wheels copiados al sandbox. Para instalar dentro del sandbox:
echo   python3 -m pip install --no-index --find-links /sandbox/wheels %*
echo.
pause
