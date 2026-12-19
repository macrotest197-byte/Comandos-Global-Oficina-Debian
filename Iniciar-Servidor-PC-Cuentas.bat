@echo off
setlocal
title Comandos Global Oficina - Servidor PC Cuentas
cd /d "%~dp0"
where node >nul 2>nul
if errorlevel 1 (
  echo No encuentro Node.js. Instala Node.js 18 o superior y vuelve a ejecutar este archivo.
  pause
  exit /b 1
)
set "HOST=0.0.0.0"
set "PORT=8787"
echo ================================================
echo Servidor de Comandos Global Oficina
echo ================================================
echo Direcciones IPv4 disponibles:
powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } | ForEach-Object { Write-Host ('  http://' + $_.IPAddress + ':8787') }"
echo.
echo En esta PC: http://127.0.0.1:8787
echo Deja esta ventana abierta mientras las PCs se sincronizan.
echo Para detener el servidor, presiona Ctrl+C.
echo.
node .\servidor\server.mjs
echo.
echo El servidor se cerro. Si el puerto ya estaba ocupado, cierra la ventana del servidor anterior y vuelve a abrir este BAT.
pause
