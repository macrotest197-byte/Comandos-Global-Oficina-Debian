# Comandos Global Oficina: arquitectura actual y guía de réplica en Debian

## Propósito de este documento

Este documento describe el proyecto tal como está en esta carpeta y define una guía para que otra IA pueda analizarlo y preparar una versión que funcione en Debian. Es documentación de transferencia; por sí sola no instala, publica ni migra el sistema. La fuente de verdad para verificar los detalles sigue siendo el código de este proyecto.

La implementación actual es principalmente Windows: servidor local Node.js, panel web, catálogo JSON y clientes AutoHotkey v2. Debian requiere conservar el modelo y reemplazar las piezas de Windows. No se debe intentar ejecutar directamente los scripts de AutoHotkey, PowerShell, BAT o el puente C# de Windows como si fueran portables.

> Seguridad: el catálogo contiene datos reales de cuentas y titulares. No copiar esos valores a ejemplos, prompts públicos, commits de prueba ni logs. Esta guía usa solo ejemplos ficticios.

## Resumen de extremo a extremo

```text
Encargado / PC Cuentas
  ├─ panel web (web/)
  ├─ servidor Node (servidor/server.mjs)
  ├─ configuración de puestos (config/devices.json)
  ├─ catálogo de comandos (config/commands.json)
  └─ maestros AHK (macros/*.ahk)
             │ LAN privada, HTTP + token por cliente
             ▼
Equipo de operación (GOLDEN-1 ... GOLDEN-4)
  ├─ cliente OfficeSync.ahk
  ├─ client.ini (URL del servidor, ID y token individual)
  ├─ bundles AHK descargados y cacheados localmente
  └─ hotstrings/hotkeys que escriben en el navegador enfocado
```

El panel guarda cambios en los archivos del servidor. El servidor combina los maestros, las rutas del puesto y los comandos publicados para construir cada bundle bajo demanda. OfficeSync consulta periódicamente un manifiesto, descarga solo revisiones nuevas, guarda cada versión local y la inicia. Si la red o el servidor fallan temporalmente, mantiene el último bundle que ya estaba en ejecución y reintenta.

Esto no es una cola de mensajes ni una automatización DOM del sitio: las macros son atajos locales que simulan escritura/teclas en la ventana enfocada. Para que la escritura llegue al chat correcto, el operador debe tener enfocado el navegador, chat y campo adecuados.

## Componentes y responsabilidades

### Panel web — `web/`

`index.html`, `app.js` y `style.css` forman la interfaz de administración local. El navegador sirve la página desde el mismo Node server. El panel permite:

- autenticar al administrador con el token local;
- editar rutas generales F1–F5 por equipo;
- crear, previsualizar, guardar como borrador, publicar, editar y retirar comandos;
- filtrar el catálogo por kiosco y clase (Atención o CBU/CVU), con grupos bancarios ordenados;
- pedir una recarga forzada de los paquetes conectados;
- detectar duplicados de disparador y comandos repetidos antes de guardar.

Los comandos publicados son los que se generan para los clientes. Los borradores permanecen en el catálogo administrativo, pero no forman parte de los bundles. Editar un comando publicado guarda el cambio como borrador hasta publicarlo.

### Servidor — `servidor/server.mjs`

Es un servidor HTTP de Node.js, sin framework web obligatorio. Sirve los archivos estáticos de `web/`, lee/escribe JSON y entrega los bundles AHK. Usa módulos estándar de Node (`http`, `fs/promises`, `path`, `os`, `crypto`). El puerto predeterminado es `8787`; `HOST` predeterminado es `127.0.0.1`. Para que los equipos de la LAN lleguen al servidor, el BAT de PC Cuentas lo inicia con `HOST=0.0.0.0`.

Al arrancar, crea o lee `credentials.json` en `%LOCALAPPDATA%/ComandosGlobalOficina/` (o la ruta indicada por `OFFICE_CREDENTIALS_DIR`). Contiene un token de administración y tokens separados para cada ID de equipo. Los tokens se envían en el encabezado `Authorization: Bearer ...`. La comparación usa tiempo constante. El endpoint que devuelve el token de administración solo admite conexiones loopback; las operaciones de clientes requieren el token del puesto correspondiente.

Configuración del proceso:

- `HOST`: interfaz de escucha; PC Cuentas usa `0.0.0.0` para la LAN privada.
- `PORT`: puerto HTTP; predeterminado `8787`.
- `OFFICE_CREDENTIALS_DIR`: directorio alternativo de credenciales.
- `OFFICE_ADMIN_TOKEN`: reemplazo opcional del token administrativo guardado.

Archivos persistentes relevantes: `config/devices.json`, `config/commands.json` y el directorio local de credenciales. Las credenciales no deben guardarse dentro del ZIP compartido del proyecto.

### Configuración de equipos — `config/devices.json`

Define IDs permitidos, nombre visible, bundles asignados, funciones y rutas F1–F5. Actualmente hay cuatro IDs fijos:

| ID | Bundles configurados | Uso previsto |
|---|---|---|
| `GOLDEN-1` | `golden`, `appgolden` | Golden PC1 |
| `GOLDEN-2` | `golden`, `appgolden` | Golden PC2 |
| `GOLDEN-3` | `betx`, `vip` | BetX en Brave y VIP en los demás navegadores |
| `GOLDEN-4` | `golden`, `appgolden` | Golden PC4; incluye el puente local de pestaña para Vivaldi |

El servidor valida que la lista conserve estos IDs y que cada puesto solo pida bundles conocidos. La configuración incluye paths de Windows de cada PC para F1–F5. No se deben reutilizar en Debian: Linux necesitará rutas propias por usuario/equipo y una operación distinta para abrir archivos/directorios.

Hay campos históricos (`groups`, `features`, `contexts`) que no son todos la fuente efectiva de asignación de bundles. Para la entrega de AHK, la lista efectiva es `macroBundles`; para rutas, `hotkeys`, salvo la tabla contextual específica de BetX que `routeTable()` aplica si está presente. Antes de reestructurar el JSON hay que rastrear cada referencia en código.

### Catálogo — `config/commands.json`

Es la fuente de verdad de comandos guiados. El archivo contiene información bancaria privada; documentar su forma, nunca volcar su contenido a esta guía.

Forma conceptual de una entrada de Atención:

```json
{
  "id": "ejemplo-atencion-001",
  "target": "golden",
  "category": "attention",
  "trigger": "saludo",
  "responses": ["Respuesta de ejemplo", "Otra respuesta ficticia"],
  "published": true
}
```

Forma conceptual de una entrada CBU/CVU:

```json
{
  "id": "ejemplo-cbu-001",
  "target": "betx",
  "category": "cbu",
  "trigger": "PP Ejemplo",
  "provider": "PP",
  "alias": "Ejemplo",
  "cbu": "0000000000000000000000",
  "holder": "Titular Ficticio",
  "published": true
}
```

Valores de `target`: `golden`, `appgolden`, `vip`, `betx`. Valores de `category`: `attention`, `cbu`. Familias CBU admitidas por el formulario: `AP`, `BRU`, `BPP`, `DA`, `LEMON`, `MP`, `PP`, `UALA`. El disparador de CBU se construye como `familia + alias`. El CBU/CVU debe tener 22 dígitos; el nombre completo del titular se incorpora automáticamente como segundo mensaje.

Se normaliza el texto para identificar duplicados. La validación rechaza duplicados en el mismo kiosco, comprueba que el disparador no choque con uno integrado en el maestro y limita contenido/tamaño. La edición no modifica una entrada publicada en el instante: crea un `draft`; publicar aplica ese borrador. El borrado retira la entrada del catálogo.

En la versión inspeccionada hay 622 filas en el catálogo: Golden 194, App Golden 249, BetX 89, VIP 90; las categorías se cuentan en el JSON, no representan cuatro máquinas físicas. Golden WhatsApp y App Golden mantienen copias de los CBUs porque son destinos distintos y pueden tener reglas distintas.

### Maestros AHK — `macros/`

Los cuatro archivos son plantillas ejecutables con marcadores que el servidor reemplaza:

- `golden.ahk`: Golden WhatsApp; comportamiento de envío con `SendTextWithDelay` y Enter, más lógica de navegador/atajos.
- `appgolden.ahk`: App Golden; usa `SendText` directo y Enter, sin el ritmo humano de Golden WhatsApp.
- `betx.ahk`: BetX; usa `SendText` directo y Enter.
- `vip.ahk`: VIP; usa `SendTextWithDelay` y Enter.

Los marcadores principales son `;@@OFFICE_DEVICE_ID@@`, `;@@OFFICE_ROUTE_MAP@@`, `;@@OFFICE_GENERATED_COMMANDS@@` y, en Golden, `;@@OFFICE_GENERATED_FUZZY@@`. El servidor sustituye identidad, rutas F1–F5 y bloques de comandos publicados. También adapta las declaraciones F1–F5 al helper de ruta configurada y neutraliza una línea aislada que parezca un horario pegado por error.

Atención: el macro generado elige una respuesta al azar si hay varias y envía el texto seguido de Enter. CBU/CVU envía el número, Enter, espera brevemente cuando la familia usa demora y luego envía `A nombre de <titular>`, Enter. App Golden y BetX hacen envío directo; Golden y VIP aplican la función con demora. Los detalles exactos viven en `generateCommandBlock()`.

Los hotstrings integrados que ya estaban en los maestros conviven con los generados desde el catálogo. La regla de publicación debe seguir generando solamente entradas con `published === true` y `target === bundle`.

### Cliente Windows — `client/OfficeSync.ahk`

Lee `client.ini` junto al script. Requiere `BaseUrl`, `ClientToken` e `Id`. Crea caché bajo `%LOCALAPPDATA%/Comandos Global Oficina/<ID>/`.

Al iniciar:

1. Lee y valida la configuración local.
2. Busca archivos AHK cacheados, usa `sync-state.ini` para escoger la revisión conocida y los arranca, incluso si el servidor no está disponible.
3. Hace una consulta de sincronización casi inmediata y luego cada 30 segundos.
4. Pide `/api/manifest/<ID>` y envía un heartbeat.
5. Compara las revisiones SHA-256 de cada bundle con las que ya ejecuta.
6. Para una revisión nueva, descarga `/api/bundle/<ID>/<bundle>?rev=<hash>`, guarda el `.ahk` con su revisión en el nombre, cierra el proceso anterior, inicia el nuevo y actualiza el estado.
7. Si falla la red, conserva lo que ya está corriendo y vuelve a intentar en el siguiente ciclo.

Esto resuelve ejecución local durante una caída temporal, pero no guarda cambios del servidor para entregarlos mientras está desconectado hasta reconectar. No es sincronización bidireccional: PC Cuentas manda; los clientes reciben. La ruta BaseUrl queda fija en cada `client.ini`; si cambia la IPv4 de PC Cuentas, los clientes apuntan al servidor viejo hasta corregir su configuración.

### Preparación e instalación Windows

- `Iniciar-Servidor-PC-Cuentas.bat`: define `HOST=0.0.0.0`, `PORT=8787`, muestra direcciones IPv4 y ejecuta Node.
- `Configurar-Firewall-PC-Cuentas.bat`: abre la regla local de firewall para el puerto del servidor.
- `Preparar-Instaladores-Clientes.bat` y `scripts/Preparar-Instaladores-Clientes.ps1`: leen los tokens existentes, preguntan la IPv4 de PC Cuentas y producen cuatro carpetas con `client.ini`, cliente e instalador por equipo.
- `client/Install-Client.ps1`: copia OfficeSync, genera su `client.ini`, detecta AutoHotkey v2, lo arranca y agrega un acceso directo al inicio de sesión de Windows.

La IPv4 que se escribe al generar paquetes debe ser la dirección LAN alcanzable de PC Cuentas, sin `http://` ni puerto (por ejemplo, `10.0.0.25`). El paquete arma `http://IP:8787`. `127.0.0.1` solo apunta al mismo equipo y no sirve desde otra PC. El servidor debe permanecer ejecutándose en PC Cuentas y el firewall/red privada debe permitir conexión.

Cada cliente tiene un token exclusivo. No intercambiar `client.ini` entre máquinas ni distribuir `credentials.json`. No exponer el puerto a Internet: el diseño asume una LAN privada y HTTP local.

### Rutas F1–F5

El panel guarda por equipo una ruta para cada tecla. El servidor inyecta esas rutas en `OfficePaths` y las macros llaman `OfficeOpenConfigured("F1")` etc. Los paths varían por usuario de Windows, nombre de carpeta y PC; por eso se configuran por ID de máquina. En Debian se requiere una acción equivalente que abra el archivo/directorio mediante la sesión de escritorio y sus paths Linux; conservar los mismos nombres F1–F5 es posible, conservar la implementación Windows no.

### Selección de navegador y pestaña

La mayoría de las macros determinan el proceso de navegador activo y limitan los atajos por navegador/kiosco. En PC3, BetX se reserva a Brave y VIP al resto. En PC4, se añadió una extensión MV3 de Vivaldi que clasifica la pestaña enfocada y comunica solo una etiqueta local al host nativo:

- `https://goldden.online/operador...` → `goldenapp`;
- `https://web.whatsapp.com/...` → `whatsapp`;
- `https://bo.casinoenvivo.club/...` y `https://www.agentesbet.net/...` → `vipbackoffice`;
- cualquier otra página → `other` (cierre seguro: sin macro por contexto).

`client/VivaldiUrlBridge/extension/` contiene la extensión. El instalador compila `NativeHost.cs`, lo registra en el Registro de Windows para Vivaldi/Chrome y copia el estado activo a un archivo local. Golden lee ese estado y solo habilita el comportamiento correspondiente; Ctrl+D/Ctrl+4 en PC4 Vivaldi se limita a las páginas de backoffice VIP. La extensión debe cargarse como desempaquetada y permanecer habilitada.

El mecanismo incluye navegador/proceso, extensión, host nativo, registro de Windows y archivo local de estado. En Debian hay que sustituir host/registro y comprobar diferencias de Native Messaging y disponibilidad de las APIs del navegador. La extensión web puede ser reutilizable con cambios mínimos, pero el binario nativo y su instalación no.

## Protocolo HTTP actual

Todos los endpoints de sincronización usan token de cliente en `Authorization: Bearer <token>`; endpoints administrativos usan el token admin.

| Método y ruta | Autorización | Función |
|---|---|---|
| `GET /health` | Ninguna | Estado básico del servidor |
| `GET /api/local-admin-token` | Solo loopback | Entrega token admin para la sesión local del panel |
| `GET /api/admin/devices` | Admin | Lee equipos y marca temporal de heartbeat |
| `PUT /api/admin/devices` | Admin | Guarda rutas/configuración validada |
| `GET /api/admin/commands` | Admin | Lee catálogo, incluidos borradores |
| `POST /api/admin/commands/preview` | Admin | Valida comando y devuelve vista previa generada |
| `POST /api/admin/commands` | Admin | Crea comando borrador o guarda edición como borrador |
| `POST /api/admin/commands/:id/publish` | Admin | Publica/activa el comando o su borrador |
| `DELETE /api/admin/commands/:id` | Admin | Retira el comando del catálogo |
| `POST /api/admin/reload-all` | Admin | Cambia generación global para invalidar revisiones y devuelve equipos vistos en últimos 90 s |
| `GET /api/manifest/:id` | Token de ese equipo | Lista `bundle|sha256` de bundles asignados |
| `GET /api/bundle/:id/:bundle?rev=<sha256>` | Token de ese equipo | Devuelve AHK generado; 409 si cambió entre manifiesto y descarga |
| `POST /api/heartbeat/:id` | Token de ese equipo | Registra equipo online; respuesta 204 |

El servidor genera el bundle al pedirlo. El hash cubre el AHK renderizado, rutas, catálogo aplicado y generación de recarga forzada. No hay WebSocket/push: el cliente consulta a intervalos.

## Flujo funcional de una edición hasta la PC

1. El encargado abre el panel que está servido por PC Cuentas y se autentica con `adminToken`.
2. Crea o edita comando, previsualiza y guarda; el servidor valida y persiste el catálogo JSON. Guardar no implica publicar.
3. Publica; el servidor marca `published: true` o aplica el draft.
4. En el siguiente ciclo de OfficeSync (normalmente dentro de 30 segundos), el cliente pide su manifiesto.
5. El servidor selecciona `device.macroBundles`, renderiza cada maestro con solo comandos publicados para ese `target`, inyecta rutas/ID y calcula SHA-256.
6. Si el hash cambió, el cliente descarga y valida la revisión por query, escribe un archivo local versionado y reemplaza el proceso AHK anterior.
7. Cuando el operador escribe el trigger en el campo enfocado, el hotstring correspondiente envía respuesta o datos de cuenta según la plantilla de ese kiosco.

Si el comando aparece en el panel pero no en una máquina, revisar en orden: target publicado correcto; target incluido en `macroBundles` del ID; servidor correcto en ejecución; IP/puerto guardados en `client.ini`; token correcto; conectividad/firewall; OfficeSync corriendo; errores de compilación AHK y navegador/contexto habilitado. Un comando publicado solo en PC Cuentas no se ejecuta allí automáticamente: debe formar parte de un bundle asignado y el cliente debe sincronizar.

## Qué es portable y qué se reemplaza para Debian

### Se puede conservar como concepto y, probablemente, como backend

- catálogo de comandos como datos estructurados;
- separación entre kiosco, categoría, disparador y contenido;
- borrador/publicación/retirada, validación y detección de duplicados;
- panel web;
- IDs estables de máquinas, perfiles y rutas configurables;
- servidor HTTP, autenticación por token, manifiesto con hashes, heartbeat, versionado, caché local y polling;
- modelo “un maestro lógico por bundle, generación por equipo”;
- reglas que distinguen envío con demora y envío directo;
- pruebas de render y validación de configuración sin exponer datos privados.

### Requiere una implementación Debian, no traducción textual

| Windows actual | Reemplazo que debe diseñarse para Debian |
|---|---|
| AHK v2, hotstrings `::...::`, `#HotIf`, `SendText`, `SendTextWithDelay` | Motor de atajos compatible con la sesión Linux y compositor elegido; quizá extensión del navegador con content script para texto, o daemon de entrada si se requieren hotkeys globales |
| WinHTTP COM en OfficeSync | Cliente HTTP nativo del runtime elegido (por ejemplo Node/Python/Rust), con timeout, bearer token y reintento |
| `%LOCALAPPDATA%` | Directorio de datos por usuario Linux (XDG), permisos restrictivos y caché versionada |
| `IniRead`/`client.ini` | Configuración TOML/JSON/env con validación y permisos; puede conservarse INI con parser multiplataforma |
| PowerShell y `.bat` | Instalador shell idempotente, detección de dependencias, configuración y logs claros |
| Inicio de Windows/shortcut | Unidad `systemd --user` o autostart del entorno de escritorio según política de sesión |
| `ProcessClose`/PID AHK | Supervisión del proceso hijo, señales y apagado controlado; preferible un supervisor único que reinicie solo cuando cambie el hash |
| `WinGetProcessName("A")` | Detección de ventana activa del entorno elegido o contexto comunicado desde la extensión |
| rutas Windows F1–F5 y abrir carpetas | rutas Linux por equipo + apertura mediante aplicación predeterminada de escritorio |
| Registry + host C# para Native Messaging | manifiesto de host nativo instalado en la ubicación que espera el navegador Linux y binario/script compatible con Debian |
| asumir navegador enfocado | decisión explícita entre atajos globales de X11, Wayland, extensión/content script y/o automatización del navegador |

No elegir el automatizador antes de saber si los escritorios Debian usarán X11 o Wayland y si las macros deben funcionar cuando otra ventana está enfocada. Wayland suele restringir la captura/inyección global por diseño; si se necesita operar en una pestaña de fondo mientras el usuario trabaja en otra, una extensión/automatización del navegador es un enfoque distinto y debe diseñarse aparte. Debe probarse en el escritorio real de operación.

## Diseño sugerido para la réplica

Separar el producto en capas para no acoplar el catálogo al lenguaje de macros:

1. **Dominio neutral**: esquema versionado para kioscos, comandos, respuestas, bancos, CBU/CVU, titular, políticas de envío, teclas, sitios habilitados y destinos de bundle.
2. **API y panel**: reutilizar el flujo admin y la autenticación; documentar esquema y versionarlo. Mantener migraciones JSON y backups antes de escritura.
3. **Renderizador por plataforma**: no generar AHK para Debian. Generar un formato neutral (por ejemplo JSON de comandos) que un runtime Linux consuma, o una salida específica para el automatizador elegido. Evitar duplicar reglas de negocio en UI y cliente.
4. **Agente Linux**: servicio por usuario, cachea bundle/config, consulta manifiesto cada 30 s (configurable), conserva último estado funcional sin red, escribe log rotativo, reporta heartbeat y reemplaza proceso de forma atómica.
5. **Adaptador de entrada**: interfaz interna con acciones como `typeText(text, policy)`, `pressEnter()`, `openPath(path)` y `activeContext()`. Implementar y probar por entorno, no usar SendText como abstracción universal.
6. **Contexto de navegador**: preferir que la extensión reporte hostname/pestaña clasificados y el agente solo acepte lista permitida; si el entorno no ofrece contexto confiable, fallar cerrado y no habilitar comandos por defecto.
7. **Instalación y servicio**: paquete/script reproducible, unidad systemd de usuario o mecanismo acordado, actualización/rollback, desinstalación y diagnósticos.

El modelo de datos podría añadir `schemaVersion`, `runtimeTarget`/`platform`, `sendPolicy` (`paced` / `direct`), `enterAfter`, `allowedContexts` y versión mínima del agente. No cambiar las reglas existentes hasta fijar compatibilidad. En Debian, CBU debe conservar la secuencia de dos mensajes y el prefijo “A nombre de”; Atención mantiene la selección aleatoria si existen variantes. Debe quedar claro si Enter está incluido en los datos o en el runtime; una sola capa debe ser responsable para evitar Enter doble.

## Plan de trabajo recomendado para la IA receptora

1. Leer este documento, `README.md`, `NOTAS.md` y el código; tratar este documento como mapa, no como autoridad superior al repositorio.
2. Hacer inventario de comportamientos y separar reglas de negocio de dependencias Windows. No imprimir ni copiar el contenido real de `commands.json` a logs o documentos.
3. Confirmar el objetivo de Debian: servidor en Debian, clientes en Debian, o ambos. El caso completo implica portar ambos lados; portar solo el servidor no hace que macros AHK funcionen en Linux.
4. Confirmar entorno de escritorio y navegadores en clientes: Debian versión, X11/Wayland, navegador, una o varias sesiones, y si se requiere escritura en ventana enfocada o en pestaña no enfocada.
5. Proponer dos alternativas de automatización con límites claros (p. ej. extensión de navegador versus hotkeys globales), y elegir solo con esos requisitos.
6. Diseñar esquema neutral versionado y compatibilidad de APIs. El servidor podría continuar sirviendo clientes Windows durante la transición.
7. Implementar primero un prototipo sin datos reales: health, enrolamiento/token de cliente, manifest/hash, un bundle ficticio, caché offline y logs.
8. Añadir la automatización y contexto de navegador; validar en una VM Debian y luego en un equipo piloto autorizado.
9. Migrar los datos reales localmente, verificar cantidades/tipos y proteger backups. Nunca enviar los valores bancarios a servicios externos o documentación.
10. Añadir operación: servicio, logs, autoarranque, actualización, rollback, rotación/revocación de tokens y guía de soporte.

### Criterios de aceptación mínimos para Debian

- panel abre localmente y permite guardar, previsualizar, publicar y retirar;
- comando Atención con una y varias respuestas genera el comportamiento esperado;
- CBU/CVU produce dos mensajes en el orden esperado, con 22 dígitos intactos y nombre completo;
- destinos/categorías no se mezclan entre bundles;
- equipo conserva la última versión válida y continúa macros durante una caída de red;
- al recuperar conexión recibe una revisión nueva una sola vez; recarga forzada funciona;
- token de un equipo no descarga bundle de otro equipo;
- rutas por usuario/equipo funcionan sin paths Windows;
- kioscos por dominio y subrutas se habilitan solo en los contextos autorizados;
- logs no contienen token ni valores de CBU;
- instalación, arranque automático, actualización y rollback están documentados;
- Windows sigue sincronizando mientras dura la transición, si el servidor pasa a ser compartido.

## Incidencias operativas conocidas del diseño actual

- No hay push: polling cada 30 s puede parecer demora; la recarga forzada invalida hashes para que el siguiente polling descargue de nuevo.
- La URL del servidor se incluye en cada `client.ini`; una IP nueva exige actualizar paquetes/configuración. Recomendar reserva DHCP o nombre DNS estable para PC Cuentas.
- `127.0.0.1` no sirve como URL en paquetes remotos; se necesita IP LAN de PC Cuentas.
- El estado de Vivaldi en PC4 depende de la extensión abierta/habilitada y del puente nativo. Si deja de informar, el estado se vence y deshabilita el contexto en lugar de adivinar.
- La sincronización no valida sintaxis AHK antes de distribuir; un maestro con error puede producir un `.ahk` que falla al arrancar. La réplica debería agregar validación/compilación antes de publicar.
- HTTP en LAN no cifra el tráfico. Los tokens son credenciales; para redes no confiables se necesita HTTPS/autenticación adicional o un túnel privado.
- Algunas notas del README pueden reflejar una etapa anterior. Confirmar la asignación efectiva directamente en `config/devices.json` y el comportamiento de `renderBundle()`.

## Mapa rápido de archivos

| Ruta | Función |
|---|---|
| `servidor/server.mjs` | HTTP, auth, catálogo, validación, render de bundles y manifiestos |
| `web/index.html`, `web/app.js`, `web/style.css` | panel administrador |
| `config/devices.json` | IDs, bundles y rutas de F1–F5 |
| `config/commands.json` | comandos y datos confidenciales de cuentas |
| `macros/golden.ahk` | maestro Golden WhatsApp |
| `macros/appgolden.ahk` | maestro App Golden |
| `macros/betx.ahk` | maestro BetX |
| `macros/vip.ahk` | maestro VIP |
| `client/OfficeSync.ahk` | agente Windows, polling, caché, descarga y arranque AHK |
| `client/Install-Client.ps1` | instalación y autoarranque Windows |
| `client/VivaldiUrlBridge/` | extensión y host nativo de Windows para contexto PC4 |
| `scripts/Preparar-Instaladores-Clientes.ps1` | paquete individual con token y BaseUrl por PC |
| `Iniciar-Servidor-PC-Cuentas.bat` | arranque LAN del servidor Windows |
| `LEEME-CONEXION.txt` | instrucciones de conexión Windows |

## Instrucción inicial para la IA que reciba el proyecto

“Primero audita el repositorio y compara su comportamiento real con `ARQUITECTURA-Y-PORT-DEBIAN-PARA-IA.md`. Necesitamos una réplica para Debian, pero no des por sentado si Debian hospedará el servidor, los clientes o ambos: delimita ese alcance y los requisitos de escritorio antes de elegir la automatización. Mantén el backend/catálogo compatible con clientes Windows durante la transición cuando sea viable. Separa el esquema y las reglas de comando de la salida AHK. No modifiques ni publiques producción sin una solicitud explícita. No imprimas, subas ni uses como ejemplos los CBUs, titulares, tokens o credenciales reales. Antes de editar, entrega un diseño concreto con archivos afectados, compatibilidad, instalación, seguridad y plan de prueba; después implementa una etapa pequeña con datos ficticios y verifica los criterios de aceptación.”

