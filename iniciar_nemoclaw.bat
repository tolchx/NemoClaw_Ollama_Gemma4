@echo off
title Iniciador de NemoClaw
setlocal

if not "%~1"=="" (
  set "MODEL=%~1"
  goto :run
)

:menu
cls
echo ===================================================
echo            NEMOCLAW - SELECCION DE MODELO
echo ===================================================
echo.
echo Modelos disponibles:
echo   1^) gemma4:e2b   (Edge - mas liviano)
echo   2^) gemma4:e4b   (Edge - mas capaz)
echo   3^) gemma4:26b   (Workstation - MoE)
echo   4^) gemma4:31b   (Workstation - Dense)
echo   5^) Salir
echo.
set "CHOICE="
set /p CHOICE="Selecciona una opcion (1-5): "

if "%CHOICE%"=="1" set "MODEL=gemma4:e2b" & goto :run
if "%CHOICE%"=="2" set "MODEL=gemma4:e4b" & goto :run
if "%CHOICE%"=="3" set "MODEL=gemma4:26b" & goto :run
if "%CHOICE%"=="4" set "MODEL=gemma4:31b" & goto :run
if "%CHOICE%"=="5" goto :eof

echo.
echo [error] Entrada invalida: "%CHOICE%"
echo.
pause
goto :menu

:run
echo.
echo [info] Iniciando NemoClaw con modelo: %MODEL%
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0iniciar_nemoclaw.ps1" -Model "%MODEL%"

set "EXITCODE=%errorlevel%"
echo.
if not "%EXITCODE%"=="0" (
  echo [error] Fallo al iniciar NemoClaw. Codigo: %EXITCODE%
  echo.
  pause
) else (
  echo [ok] NemoClaw iniciado (o lanzado en background).
)
echo.
set "POST="
set /p POST="Volver al menu principal? (S/N): "
if /I "%POST%"=="S" goto :menu
if /I "%POST%"=="SI" goto :menu
exit /b %EXITCODE%

exit /b 0
