# El protocolo de comunicación de puls3

Cómo un cliente llama al servidor de puls3 por HTTP, para un cliente que no es el generado en Dart (`puls3_client`). El SDK de TypeScript ([`puls3_sdk_ts/`](../../puls3_sdk_ts/), #302) sigue esta página. Describe Serverpod 4.1.2, la versión que ejecuta el servidor desde #420; la fuente de verdad es `serverpod_client` (`serverpod_client_shared.dart`, `serverpod_client_io.dart`), `serverpod` (`server.dart`, `_toErrorResponse`, `endpoint_parameter_helper.dart`) y `serverpod_auth_core_server` (`jwt/`).

Comprobado contra el servidor de producción el 2026-11-24, en 4.0.4: `agent.list` y `agent.get` sin sesión, un error tipado de `walletAuth.createChallenge` y un 401 de `hire.listMyHires` sin sesión. Vuelto a comprobar contra el código de 4.1.2 el 2026-12-01: los archivos del cliente, el sobre de excepciones tipadas y el código de tokens de renovación no cambiaron. El único cambio para un cliente es un argumento del tipo equivocado, que ahora es un 400 en lugar de un 500 (abajo). Vuelto a comprobar contra producción el 2026-12-01 (`1.0.0+48b97ec`, Serverpod 4.1.2) con llamadas anónimas: cada 400 de texto plano y el 404 de la tabla de abajo.

## Una llamada {#a-call}

Cada método de un endpoint es una petición HTTP:

```
POST <apiUrl><endpoint>/<method>
Content-Type: application/json; charset=utf-8
Authorization: Bearer <access token>        (omitted for an anonymous call)

{"hireId": 21, "consumer": "G…"}
```

- `<apiUrl>` termina en `/`, por ejemplo `https://puls3-hub-on-stellar.api.serverpod.space/`. `<endpoint>` y `<method>` son los nombres que aparecen en `puls3_client/lib/src/protocol/client.dart`: `agent/list`, `hire/getHire`, `studio/testRun`, `jwtRefresh/refreshAccessToken`.
- El cuerpo es un objeto JSON con los argumentos del método, por nombre. Los argumentos opcionales que quien llama omite se envían como `null` (así lo hace el cliente de Dart). Un método sin argumentos recibe `{}`.
- Una llamada es anónima cuando el cliente generado la marca como `authenticated: false`: `walletAuth.*` y `jwtRefresh.refreshAccessToken`. El catálogo (`agent.list`, `agent.get`) acepta ambas formas.

## Valores {#values}

| Tipo de Dart                                  | JSON                                                                                                                                            |
| --------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| `int`, `double`, `bool`, `String`             | número, número, booleano, cadena. Los importes son stroops de USDC (7 decimales) como enteros, todos muy por debajo de 2^53                     |
| `DateTime`                                    | cadena ISO 8601 en UTC, por ejemplo `"2026-11-24T12:15:00.000Z"`                                                                                |
| `List<T>`                                     | arreglo                                                                                                                                         |
| `Map<String, T>`                              | objeto                                                                                                                                          |
| Un modelo (`AgentSummary`, `HireDetail`, ...) | objeto con los campos de su `.spy.yaml`, por nombre. Un campo anulable puede ser `null` o no estar. Los campos solo del servidor nunca aparecen |

Los modelos están en `puls3_server/lib/src/**/*.spy.yaml`. Un campo con valor por defecto (`rating: double, default=4.0`) puede faltar en un servidor más antiguo; léelo como el valor por defecto.

## La respuesta {#the-answer}

| Estado | Cuerpo                                                                                                          | Significado                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| ------ | --------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 200    | el JSON del valor devuelto; `null` para un resultado nulo (`agent.get` de un id desconocido); vacío para `void` | éxito                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| 400    | `{"className": "<name>", "data": {...}}`                                                                        | una excepción tipada, ver abajo                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| 400    | texto plano                                                                                                     | el servidor no pudo leer la llamada. El texto dice por qué: `Missing required query parameter: <name>`, `Invalid value for parameter: <name>` (un valor del tipo equivocado; Serverpod 4.0.4 respondía 500 aquí), `Invalid JSON in body`, `Method not found in endpoint` (un método desconocido de un endpoint conocido), `No method name specified`, y para una cabecera `Authorization` que no puede leer, `Invalid 'authorization' header: <reason>` (por ejemplo `Invalid Bearer prefix`) o `Request has invalid "authorization" header` |
| 401    | vacío                                                                                                           | no hay una sesión válida para un método que la requiere                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| 403    | vacío                                                                                                           | la sesión no tiene un alcance que el método requiere                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| 404    | texto                                                                                                           | no existe el endpoint: `Endpoint not found`. Un método desconocido de un endpoint conocido es un 400, arriba                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| 413    | texto                                                                                                           | el cuerpo supera el tamaño máximo de petición del servidor: `Request size exceeds the maximum allowed size of <n> bytes.`                                                                                                                                                                                                                                                                                                                                                                                                                    |
| 500    | vacío                                                                                                           | un error inesperado del servidor                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |

### Excepciones tipadas {#typed-exceptions}

Una excepción tipada es `{"className": ..., "data": ...}`. `className` es el nombre de la excepción, con el prefijo de su módulo en los módulos de autenticación (`serverpod_auth_core.RefreshTokenExpiredException`). `data` contiene sus campos.

- **`Puls3ApiException`** es el error de la API. `data` es `{"code": "...", "message": "..." | null, "details": {"k": "v"} | null}`. `code` es el contrato: `HireNotFound`, `HireNotOwned`, `WalletMismatch`, `InvalidHireTransition`, `IdempotencyKeyReused`, `DraftNotFound`, `TestQuotaExceeded`, `InvalidStellarAddress`, ... ([api.md](../architecture/api.md)). `details` es un mapa de cadenas, por ejemplo `{"status": "open", "purpose": "complete"}` en `InvalidHireTransition`.
- **Otras excepciones** conservan su propia clase: `AgentCatalogUnavailable` (`message`), `AgentUnavailable` y `AgentCannotDeliver` (`agentId`), `HireRequestInvalid` y `HireLedgerUnavailable` (`message`), `HireConfigurationMissing` (`setting`), y las excepciones de tokens de renovación de `serverpod_auth_core`. El SDK de TypeScript las reporta usando como código el nombre de la clase, sin su módulo.

## Sesiones {#sessions}

Una sesión es un par de tokens de la estrategia JWT de `serverpod_auth_core`.

- **Inicio de sesión** (SEP-10, dos llamadas anónimas): `walletAuth/createChallenge` `{"wallet"}` devuelve un `WalletChallenge` (`challengeId`, `payload`: el XDR de la transacción de reto, `networkPassphrase`, `expiresAt`). La wallet firma `payload` y lo envía a `walletAuth/verifyChallenge` `{"challengeId", "wallet", "signedChallengeXdr"}`. La respuesta es un `AuthSuccess`.
- **Una sesión de CLI** (#259) se salta el inicio de sesión: el panel de la wallet en la app crea una (`cliSession/create`) y muestra su token de renovación una vez. Un programa empieza renovándola.
- **`AuthSuccess`** trae `token` (el token de acceso, enviado como `Authorization: Bearer <token>`), `tokenExpiresAt`, `refreshToken`, `authStrategy`, `authUserId` y `scopeNames`.
- **Renovación:** `jwtRefresh/refreshAccessToken` `{"refreshToken"}`, anónima, devuelve un `AuthSuccess` nuevo y **rota** el token de renovación: el anterior deja de funcionar, y presentarlo otra vez revoca la sesión (`RefreshTokenInvalidSecretException`). Por lo tanto, un cliente debe renovar de a uno por vez y guardar el nuevo token de renovación antes de usarlo. Una renovación rechazada (`RefreshTokenExpiredException`, `RefreshTokenNotFoundException`, `RefreshTokenMalformedException`, `RefreshTokenInvalidSecretException`) termina la sesión.
- **Ante un 401** con sesión, el cliente de Dart renueva una vez y reintenta la llamada. El SDK de TypeScript hace lo mismo.

## Qué mantiene sincronizado un segundo cliente {#what-a-second-client-keeps-in-step}

- **Nombres:** los nombres de endpoints, métodos y argumentos, y los campos de los modelos. Renombrar algo en un `.spy.yaml` o en un endpoint es un cambio incompatible para todos los clientes.
- **Códigos de error:** los códigos de `Puls3ApiException` son compartidos. El SDK de TypeScript los transmite sin cambios, igual que el SDK de Dart.
- **Cómo:** las pruebas del SDK de TypeScript fijan este formato con dobles de prueba (`puls3_sdk_ts/test/`), y las pruebas de contrato del servidor (`puls3_server/test/integration/sdk_contract_test.dart`) fijan lo que el servidor almacena. Un cambio del servidor que altere esta página actualiza la página y el SDK de TypeScript en el mismo pull request.
