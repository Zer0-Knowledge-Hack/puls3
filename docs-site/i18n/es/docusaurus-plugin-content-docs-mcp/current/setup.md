# Configuración de puls3 MCP (Cursor y Claude Desktop)

> **Experimental (`0.x`).** El servidor MCP está en la versión 0.1.0 y no está publicado en npm. Sus herramientas, argumentos y errores pueden cambiar entre versiones `0.x`.

> [!IMPORTANT]
> **Este servidor no puede firmar, financiar ni enviar una transacción.**
> Sus herramientas leen el catálogo de puls3 y, con una sesión de wallet, inician y leen una contratación, ejecutan un borrador del Studio y preparan sobres sin firmar. Nada de lo que devuelve se envía a Stellar. Para firmar y financiar una contratación iniciada por MCP, aprobar o rechazar una contratación, o desplegar un agente, abre la contratación en la app ([puls3.org](https://puls3.org/) para el servidor público de testnet; `hire_start` devuelve su `hireUrl`), donde firma tu wallet. La firma sin interfaz de una contratación iniciada por MCP a partir de su `hireId` todavía no está disponible en `@puls3_org/cli` (hoy ofrece `hire get`, `hire prepare-complete` y `hire prepare-reject`; `@puls3_org/sdk` expone `hire()` con el mismo `requestId` o los métodos de más bajo nivel `prepareCreateJob`, `prepareFund` y `submitEscrowCall`).

`puls3-mcp` es un servidor [MCP](https://modelcontextprotocol.io/) por stdio sobre el SDK de TypeScript [`@puls3_org/sdk`](../../puls3_sdk_ts/). Tu cliente MCP lo inicia como un proceso local. No es un endpoint alojado. El paquete y sus pruebas están en [`puls3_mcp_ts/`](../../puls3_mcp_ts/).

## 1. Compila el servidor desde un clon {#1-build-the-server-from-a-clone}

**Hoy el servidor se inicia desde un clon con `node`, no con `npx`.** `@puls3_org/mcp` es la versión 0.1.0 y es privado, así que `npx @puls3_org/mcp` no funciona.

Necesitas Node.js 20 o posterior y git:

```bash
git clone https://github.com/Zer0-Knowledge-Hack/puls3.git
cd puls3/puls3_mcp_ts
npm ci
npm run build
```

El cliente necesita dos rutas absolutas:

| Valor                  | Cómo encontrarlo                                     | Ejemplo                                                    |
| ---------------------- | ---------------------------------------------------- | ---------------------------------------------------------- |
| El binario de `node`   | `which node` (macOS, Linux) o `where node` (Windows) | `/usr/local/bin/node`                                      |
| El script del servidor | `<tu clon>/puls3_mcp_ts/dist/bin/puls3-mcp.js`       | `/Users/you/code/puls3/puls3_mcp_ts/dist/bin/puls3-mcp.js` |

Usa la ruta absoluta de `node`: puede que una aplicación de escritorio no vea el `PATH` de tu terminal. En Windows, escribe las rutas en el JSON con barras normales o con barras invertidas dobles (`C:/code/puls3/...` o `C:\\code\\puls3\\...`).

El servidor lee la URL de la API de `PULS3_API_URL`. El servidor público de testnet es `https://puls3-testnet.api.serverpod.space/`; uno local es `http://localhost:8080/`. Para el catálogo el servidor no necesita clave, token ni wallet, así que esta configuración no guarda ningún secreto. Las herramientas de contratación y del Studio necesitan una sesión de wallet, que se agrega en el [paso 5](#5-the-wallet-session).

`PULS3_APP_URL` (opcional) es la app web de ese servidor, para el `hireUrl` que devuelve `hire_start`: `<PULS3_APP_URL>/#/hires/<hireId>`. Su valor por defecto es `https://puls3.org` cuando `PULS3_API_URL` es el servidor público de testnet. Para cualquier otro servidor, defínela (por ejemplo `http://localhost:5000`) o `hire_start` no devolverá `hireUrl`.

## 2. Cursor {#2-cursor}

Agrega el servidor a `.cursor/mcp.json` en un proyecto, o a `~/.cursor/mcp.json` para todos los proyectos:

```json
{
  "mcpServers": {
    "puls3": {
      "command": "/usr/local/bin/node",
      "args": ["/Users/you/code/puls3/puls3_mcp_ts/dist/bin/puls3-mcp.js"],
      "env": {
        "PULS3_API_URL": "https://puls3-testnet.api.serverpod.space/"
      }
    }
  }
}
```

Reinicia Cursor, o desactiva y vuelve a activar el servidor en la sección MCP de los ajustes de Cursor. El servidor aparece como `puls3` con siete herramientas.

## 3. Claude Desktop {#3-claude-desktop}

Abre **Settings → Developer → Edit Config**. Ese archivo es `claude_desktop_config.json`, en `~/Library/Application Support/Claude/` en macOS y en `%APPDATA%\Claude\` en Windows. Agrega el mismo bloque:

```json
{
  "mcpServers": {
    "puls3": {
      "command": "/usr/local/bin/node",
      "args": ["/Users/you/code/puls3/puls3_mcp_ts/dist/bin/puls3-mcp.js"],
      "env": {
        "PULS3_API_URL": "https://puls3-testnet.api.serverpod.space/"
      }
    }
  }
}
```

Si el archivo ya tiene `mcpServers`, agrega dentro solo la entrada `"puls3": { ... }`. Cierra y vuelve a abrir Claude Desktop. Las herramientas aparecen bajo `puls3` en el menú de herramientas.

## 4. Pruébalo {#4-try-it}

Pide al cliente algo como _"Lista los agentes de puls3 y sus precios"_. Llama a `catalog_list` y recibe el catálogo como JSON. El 2026-12-02 el catálogo de testnet tenía 24 agentes. La primera llamada después de un período sin actividad puede responder `Unreachable` mientras el servidor de testnet se despierta; vuelve a llamarla.

## 5. La sesión de wallet {#5-the-wallet-session}

Las herramientas del catálogo funcionan en cuanto el servidor arranca. Las otras cinco actúan en nombre de tu wallet, así que necesitan una **sesión de CLI**: una sesión aparte que la app emite para tu wallet. Puede iniciar y leer tus contrataciones, ejecutar tus borradores y preparar sobres. No puede mover fondos, porque aquí nada firma.

1. En la app en [puls3.org](https://puls3.org/), conecta tu wallet, abre el panel de la wallet y elige **Copy session for CLI**. La app muestra el token una sola vez.
2. Dáselo al servidor **una vez**, como `PULS3_REFRESH_TOKEN`, e indícale la dirección pública de tu wallet:

   ```json
   "env": {
     "PULS3_API_URL": "https://puls3-testnet.api.serverpod.space/",
     "PULS3_WALLET": "G...your wallet's public address",
     "PULS3_REFRESH_TOKEN": "paste the token here"
   }
   ```

3. Reinicia el cliente y llama a una herramienta de contratación. El servidor guarda la sesión en un archivo que solo tú puedes leer (`~/.config/puls3/node-session.json`, o `%APPDATA%\puls3\node-session.json` en Windows; `PULS3_NODE_SESSION_FILE` cambia su ubicación).
4. **Quita `PULS3_REFRESH_TOKEN` de la configuración** y reinicia una vez más. El token rota en cada renovación, así que el que pegaste ya está gastado, y desde ahora el servidor lee el archivo guardado.

Cosas que conviene saber:

- **El token es un secreto mientras está en la configuración.** Cualquiera que lo lea antes del paso 4 puede actuar como tu sesión de CLI. No hagas commit de ese archivo ni pegues el token en un chat con el agente.
- **`PULS3_WALLET` no es un secreto.** Es tu dirección pública, y `hire_get` la necesita. También puedes pasar `wallet` en la llamada.
- **La sesión termina 72 horas después de que la app la creó.** A partir de ahí las herramientas responden `error: SessionExpired`: copia una sesión nueva y repite los pasos.
- **Es independiente de la sesión de la app.** Terminar una no termina la otra. Para terminar antes una sesión de CLI, revócala en el panel de la wallet ([Revocar una sesión de CLI](#revoke-a-cli-session)); si no, termina a las 72 horas.
- **El CLI `puls3` usa el mismo archivo.** Ambos son programas de Node sobre el mismo SDK, que bloquea el archivo entre ellos. Si ya inicializaste el CLI, el servidor encuentra la sesión sin token en su configuración: define solo `PULS3_WALLET`.
- **No se lee una sesión del servidor anterior en Dart.** Se guardaba en `session.json`; el servidor en TypeScript lee `node-session.json`. Copia una sesión nueva una vez.
- **Más sobre las sesiones de CLI,** incluido cómo una prueba automatizada obtiene una sin la app: [Sesiones de CLI fuera de la app](../sdk/sessions.md).

## Herramientas {#tools}

La [referencia de herramientas](reference.md), generada desde el código y en inglés, tiene cada argumento con su tipo y una llamada de ejemplo.

| Herramienta             | Argumentos                                                              | Qué hace                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| ----------------------- | ----------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `catalog_list`          | ninguno                                                                 | Devuelve todos los agentes del catálogo: id, id de registro, nombre, habilidades, precio, wallet, modelo y valoración.                                                                                                                                                                                                                                                                                                                                                                                              |
| `catalog_get`           | `id`                                                                    | Devuelve un agente por su id de catálogo, por ejemplo `agt-007`, o `NotFound`.                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| `hire_start`            | `agentId`, `input`, `requestId`, `wallet` (opcional con `PULS3_WALLET`) | Inicia para tu wallet una contratación de un agente (su id de registro) y devuelve `hireUrl` (`<app>/#/hires/<hireId>`, se omite si no se conoce la URL de la app, ver [paso 1](#1-build-the-server-from-a-clone)), la contratación guardada (con su `status` exacto, `null` hasta que `create_job` se confirme en la cadena) y el `create_job` sin firmar. No lo firma, financia ni envía. `requestId` es una clave de idempotencia: la misma devuelve la misma contratación, y se usa exactamente como se indica. |
| `hire_get`              | `hireId`, `wallet` (opcional con `PULS3_WALLET`)                        | Devuelve una contratación de tu wallet: estado, agente, precio, entrada, resultado y plazos.                                                                                                                                                                                                                                                                                                                                                                                                                        |
| `hire_prepare_complete` | `hireId`                                                                | Prepara el `complete` (aprobar) sin firmar del escrow de una contratación para que lo firme tu wallet. No lo envía.                                                                                                                                                                                                                                                                                                                                                                                                 |
| `hire_prepare_reject`   | `hireId`, `reason`                                                      | Prepara el `reject` sin firmar del escrow de una contratación para que lo firme tu wallet. No lo envía.                                                                                                                                                                                                                                                                                                                                                                                                             |
| `studio_test_run`       | `draftId`, `input`                                                      | Ejecuta uno de tus borradores del Studio con una entrada y devuelve su salida. Consume una de tus pruebas diarias. Ambos argumentos son obligatorios.                                                                                                                                                                                                                                                                                                                                                               |

Las dos herramientas de preparación devuelven el sobre con `"submitted": false`. Para aprobar o rechazar, abre la contratación en la app, donde firma tu wallet. Puedes comprobar en [stellar.expert](https://stellar.expert/explorer/testnet) que llamarlas no envió ninguna transacción.

## Completa una contratación iniciada por MCP {#complete-an-mcp-started-hire}

`puls3-mcp` no maneja claves en ningún caso, así que `hire_start` crea y guarda la contratación sin firmar ni enviar una transacción. Hoy completas ese mismo `hireId` en la app web (Opción A); la firma sin interfaz por CLI/SDK (Opción B) es un paso pendiente:

- **En la app web (Opción A: wallet Freighter):** abre el `hireUrl` que devolvió `hire_start` (en la testnet pública, `https://puls3.org/#/hires/<hireId>`), o busca la contratación en **Mis contrataciones -> Requieren tu acción**. Conecta la misma wallet y haz clic en **Firmar y financiar**. Si `create_job` todavía no llegó a la cadena (`status: null`), la app primero prepara, firma y envía `create_job`, y luego prepara, firma y envía `fund`. Si `create_job` ya está confirmado (`status: 'open'`), pasa directamente a `fund`.
- **Desde la terminal (Opción B: pendiente en `@puls3_org/cli`):** `@puls3_org/cli` **todavía no** tiene un comando para firmar y financiar por `hireId` una contratación iniciada por MCP; hoy solo ofrece `hire get`, `hire prepare-complete` y `hire prepare-reject`. La firma sin interfaz de un `hireId` existente por CLI/SDK es un paso pendiente. Hasta entonces, `@puls3_org/sdk` solo expone `hire()` (con el mismo `requestId`) o los métodos de más bajo nivel `prepareCreateJob`, `prepareFund` y `submitEscrowCall`.

## Revocar una sesión de CLI {#revoke-a-cli-session}

La app crea las sesiones de CLI desde el panel de la wallet (**Copy session for CLI**). Ese mismo panel lista, bajo esa acción, las sesiones activas de la wallet: cada una muestra cuándo se creó, cuándo se usó por última vez y cuándo termina, con un botón **Revoke**. Revocar una nunca cierra la sesión de la app. Una sesión revocada puede seguir respondiendo hasta 10 minutos, porque los tokens de acceso se verifican sin consultar la base de datos hasta que expiran.

## Cuando algo falla {#when-something-fails}

Cada fallo es un error de herramienta en una línea, `error: <code>: <message>`:

| Código                                               | Significado                                                                                                                                                       | Qué hacer                                                                                                                               |
| ---------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| `Unreachable`                                        | El servidor no respondió en 20 segundos, o falló la conexión.                                                                                                     | Un servidor de testnet inactivo puede tardar eso en despertar. Llama a la herramienta una vez más.                                      |
| `AgentCatalogUnavailable`                            | El servidor está activo pero no puede leer el catálogo.                                                                                                           | Inténtalo más tarde. La herramienta nunca lo muestra como una lista vacía.                                                              |
| `NotFound`                                           | `catalog_get` con un id que el catálogo no tiene.                                                                                                                 | Revisa el id con `catalog_list`.                                                                                                        |
| `AgentNotFound`                                      | `hire_start` con un id de registro desconocido u oculto.                                                                                                          | Revisa el id con `catalog_list` o `catalog_get`: `hire_start` recibe el id de registro del agente (`registryId`), no su id de catálogo. |
| `SessionUnavailable`                                 | Una herramienta de contratación o del Studio, y el servidor no tiene sesión.                                                                                      | Sigue el [paso 5](#5-the-wallet-session).                                                                                               |
| `SessionExpired`                                     | El servidor rechazó la sesión: pasaron 72 horas o fue revocada.                                                                                                   | Copia una sesión nueva en la app y repite el paso 5.                                                                                    |
| `SessionFile`                                        | No se pudo leer o escribir el archivo de sesión.                                                                                                                  | Revisa la ruta del mensaje y sus permisos, o define `PULS3_NODE_SESSION_FILE`.                                                          |
| `Usage`                                              | Falta un argumento o no es válido, por ejemplo `hire_get` sin wallet.                                                                                             | Corrige el argumento que indica el mensaje.                                                                                             |
| `InvalidHireTransition` y otros códigos del servidor | El servidor rechazó la llamada, por ejemplo `hire_prepare_complete` sobre una contratación que no está en `submitted` (una `completed` o `expired` responde así). | Lee la contratación con `hire_get` y revisa su estado. El mensaje puede estar vacío; lo que importa es el código.                       |
| `Internal`                                           | Algo inesperado falló dentro del servidor.                                                                                                                        | El detalle está en el log MCP de `puls3` en el cliente (el stderr del servidor). Repórtalo con esa línea.                               |

Si el cliente no muestra ninguna herramienta, el proceso no arrancó. Ejecuta el mismo comando en una terminal:

```bash
PULS3_API_URL=https://puls3-testnet.api.serverpod.space/ /usr/local/bin/node /Users/you/code/puls3/puls3_mcp_ts/dist/bin/puls3-mcp.js
```

Si `PULS3_API_URL` falta o no es válida, o `PULS3_APP_URL` está definida y no es válida, imprime `error: Usage: ...` en stderr y sale con 64. En caso contrario arranca y luego espera en silencio en stdin (detenlo con Ctrl+C), porque stdout solo transporta el protocolo. Una ruta incorrecta a `node` o al script, o un clon sin compilar (`npm run build`), falla aquí con el error propio de Node.
