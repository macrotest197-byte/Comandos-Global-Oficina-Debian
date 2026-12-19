# Comandos Global Oficina

Servidor local y paquetes AutoHotkey v2 centralizados para Golden, VIP y BetX.

## Qué hace este MVP

- El panel en `http://127.0.0.1:8787` permite corregir rutas F1–F5 por PC.
- El generador crea comandos de Atención o CBU/CVU con plantillas específicas para Golden, VIP y BetX. Los borradores se previsualizan antes de publicar. El catálogo está en `config/commands.json`.
- Los comandos de los cuatro destinos están cargados en `config/commands.json` y agrupados en el panel por Golden, VIP y BetX. Los bloques heredados conservan su AHK original; desde el panel se puede editar su disparador/código o retirarlos. Los nuevos comandos de Atención y CBU/CVU se crean con formularios guiados.
- PC1, PC2 y PC4 reciben el maestro Golden (`macros/golden.ahk`). PC3 recibe VIP en los navegadores salvo Brave y BetX en Brave.
- `client/OfficeSync.ahk` consulta cada 30 segundos si cambió el paquete de su equipo. Si cambia, descarga la versión nueva, cierra la anterior y la inicia. Un comando editado en el maestro se mantiene una vez y se distribuye a todos los clientes asignados.
- En PC4, Vivaldi enruta por pestaña activa: `goldden.online/operador/` activa App Golden y `web.whatsapp.com` activa Golden WhatsApp. En `bo.casinoenvivo.club` y `www.agentesbet.net` (todas sus subrutas), Ctrl+D y Ctrl+4 ejecutan Pegar y Confirmar. El paquete GOLDEN-4 instala el puente local; la extensión se carga desde `vivaldi://extensions`.
- `config/devices.json` guarda la asignación de perfiles y las rutas locales. Las macros fuente originales no se modificaron.
- Golden parte del script de PC4, conserva `UALA Albarracin`, agrega la entrada F9 `AP Cane` faltante en una variante y omite `DA Valentin` por indicación del usuario.

## Levantar el servidor en esta PC

1. Requiere Node.js 18 o superior.
2. Ejecutá `iniciar-servidor.ps1` o `npm start` desde esta carpeta.
3. Abrí `http://127.0.0.1:8787`.
4. El token de administración y el token de clientes quedan en `%LOCALAPPDATA%\ComandosGlobalOficina\credentials.json`. En el panel, elegí **Ingresar token** y pegá `adminToken`.

Por defecto solo escucha en esta PC. Para que los equipos de la oficina puedan conectarse, ejecutá el servidor en PC Cuentas con `HOST=0.0.0.0` y permite el puerto 8787 en el firewall de la red privada de oficina. No publiques ese puerto hacia Internet. El servidor de esta PC personal no será accesible desde la red del trabajo si están en redes distintas.

### Accesos faciles para PC Cuentas

- Abrí `Iniciar-Servidor-PC-Cuentas.bat` para iniciar el servidor escuchando en la red de oficina. Dejá la ventana abierta.
- Ejecutá `Configurar-Firewall-PC-Cuentas.bat` una vez como administrador en PC Cuentas.
- Con el servidor abierto, ejecutá `Preparar-Instaladores-Clientes.bat`. Escribe la IPv4 que muestra el servidor. Se generan paquetes individuales en `%LOCALAPPDATA%\ComandosGlobalOficina\paquetes-clientes`.
- Copia cada carpeta (`GOLDEN-1`, `GOLDEN-2`, `GOLDEN-3`, `GOLDEN-4`) solo a la PC cuyo nombre tiene. PC3 recibe VIP y BetX con la carpeta `GOLDEN-3`. Ejecuta `Instalar-Cliente.bat` allí. AutoHotkey v2 debe estar instalado.
- En PC4, después de ejecutar `GOLDEN-4\Instalar-Cliente.bat`, carga como extensión desempaquetada `%LOCALAPPDATA%\Comandos Global Oficina\VivaldiUrlBridge\extension` desde `vivaldi://extensions` y activa el modo desarrollador.
- El instalador configura el cliente, lo inicia y agrega el inicio automático de Windows. BetX se instala en PC3 (Brave) y VIP también en PC3 (otros navegadores). App Golden se instala en PC1, PC2 y PC4; PC4 también la activa en Vivaldi. Los navegadores dedicados quedan reservados para el kiosco asignado.
- Cada paquete guarda un token de cliente distinto. No combines ni publiques las carpetas de instalación.

## Instalar cada equipo

Copiá la carpeta `client` a la PC destino y ejecutá PowerShell como usuario normal:

```powershell
powershell -ExecutionPolicy Bypass -File .\Install-Client.ps1 -DeviceId GOLDEN-1 -ServerUrl http://IP-DE-PC-CUENTAS:8787 -ClientToken TOKEN_DEL_EQUIPO
```

Usá su ID: `GOLDEN-1`, `GOLDEN-2`, `GOLDEN-3` o `GOLDEN-4`. Instalá AutoHotkey v2 en cada equipo y ejecutá `OfficeSync.ahk`. Para inicio automático, agregá un acceso directo a ese script a Inicio de Windows después de validar el funcionamiento.

## Editar macros una sola vez

Abrí esta carpeta en VS Code. Editá el maestro apropiado en `macros/` y guardá. Los clientes asignados verán una revisión nueva en su próxima consulta (máximo aproximado: 30 segundos).

- `macros/golden.ahk`: compartido por PC1, PC2 y PC4. Para retirar `MP Gregorio`, eliminá una vez su hotstring completo `::MP Gregorio:: ...` de este archivo.
- `macros/vip.ahk`: macros generales VIP, activas en PC3 salvo Brave.
- `macros/betx.ahk`: comandos que se activan en Brave en PC3.

El panel gestiona rutas y todo el catálogo de comandos. Las macros heredadas se pueden editar como bloque AHK desde el botón **Editar**; Atención y CBU/CVU nuevos usan formularios guiados. Las rutas F1–F5 de PC3 se comparten entre VIP y BetX. Verificá que cada recurso exista en la PC de destino antes de instalar el cliente.

## Limitación actual

Este primer corte centraliza los maestros y sincroniza paquetes y rutas. VIP y BetX comparten PC3, con Brave dedicado a BetX y los otros navegadores a VIP. El servidor debe quedar ejecutándose en PC Cuentas para que la oficina sincronice.
