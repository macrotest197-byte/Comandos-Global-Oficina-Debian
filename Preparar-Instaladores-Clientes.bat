@echo off
setlocal
title Preparar instaladores de las PCs
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Preparar-Instaladores-Clientes.ps1"
if errorlevel 1 (
  echo.
  echo No se pudieron preparar los instaladores. Revisa el mensaje anterior.
  pause
  exit /b 1
)
echo.
echo Ya puedes copiar cada carpeta de instalacion a la PC indicada.
pause
