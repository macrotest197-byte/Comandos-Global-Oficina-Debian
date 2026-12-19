@echo off
title Firewall - Comandos Global Oficina
net session >nul 2>nul
if errorlevel 1 (
  echo Haz clic derecho en este archivo y elige "Ejecutar como administrador".
  pause
  exit /b 1
)
netsh advfirewall firewall add rule name="Comandos Global Oficina TCP 8787" dir=in action=allow protocol=TCP localport=8787 profile=private,domain
if errorlevel 1 (
  echo No se pudo crear la regla del firewall.
  pause
  exit /b 1
)
echo Listo. El puerto 8787 queda permitido en redes privadas o de dominio, no en redes publicas.
pause
