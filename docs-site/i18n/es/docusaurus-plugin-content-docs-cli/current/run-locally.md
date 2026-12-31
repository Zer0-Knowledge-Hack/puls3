# Ejecutar un agente localmente

`puls3 run` ejecuta un agente a partir de su manifiesto en tu máquina, con tu propia credencial del proveedor del modelo. No necesita el servidor de puls3, nunca abre una wallet y nunca envía una transacción. Úsalo para probar un manifiesto antes de desplegarlo desde el Studio.

Ejecuta el agente igual que lo hace el runtime del servidor: las mismas reglas de manifiesto que el deploy, la misma petición (prompt del sistema, tu entrada, el id del modelo y `max_tokens`) y los mismos límites de entrada y salida.

## 1. Instala el CLI {#1-install-the-cli}

Una sola vez: `npm install -g @puls3_org/cli`, como en la [referencia del CLI](reference.md#run-it). Los ejemplos de abajo usan los manifiestos de ejemplo de [`puls3_cli_ts/example/`](../../puls3_cli_ts/example/), así que ejecútalos desde `puls3_cli_ts/` en un clon, o apunta `--manifest` a tu propio archivo.

## 2. Escribe o exporta un manifiesto {#2-write-or-export-a-manifest}

Un manifiesto es el documento JSON que exporta el Studio: un borrador sin `version`, o un manifiesto desplegado con `schema` y `version`. El ejemplo [`puls3_cli_ts/example/soroban_pre_audit.json`](../../puls3_cli_ts/example/soroban_pre_audit.json) es un agente de preauditoría de Soroban sobre Llama 3.3 70B (Workers AI):

```json
{
  "name": "Soroban Pre-Audit",
  "description": "Reviews a Soroban smart contract before a formal audit and lists the security issues it finds, ordered by severity.",
  "skills": [
    {"id": "soroban-security-review", "name": "Soroban security review", "description": "…", "tags": ["soroban", "security", "rust"]},
    {"id": "auth-check", "name": "Authorization check", "description": "…", "tags": ["soroban", "auth"]},
    {"id": "storage-ttl-review", "name": "Storage and TTL review", "description": "…", "tags": ["soroban", "storage"]}
  ],
  "model": {"provider": "workers-ai", "id": "@cf/meta/llama-3.3-70b-instruct-fp8-fast"},
  "system_prompt": "You are a smart contract security reviewer for Stellar Soroban contracts …",
  "input": {"type": "text", "max_chars": 8000},
  "output": {"type": "markdown", "max_chars": 6000},
  "price": {"asset": "USDC", "amount": 5000000}
}
```

`price.amount` está en stroops (7 decimales): `5000000` son 0.50 USDC. Una ejecución local no lo cobra. Debe ser de al menos `1000000` (0.10 USDC).

El manifiesto debe cumplir las reglas de deploy (`AgentManifestDraft.validate` en `puls3_domain`) con la política de modelos del Studio:

| `model.provider` | `model.id` aceptados                                                                       |
| ---------------- | ------------------------------------------------------------------------------------------ |
| `workers-ai`     | `@cf/meta/llama-3.3-70b-instruct-fp8-fast`, `@cf/mistralai/mistral-small-3.1-24b-instruct` |
| `anthropic`      | cualquier id de modelo Claude, por ejemplo `claude-sonnet-5-5`                             |

## 3. Define tu credencial {#3-set-your-credential}

`puls3 run` lee tu credencial del entorno y la envía solo al proveedor, en una cabecera. Nunca la imprime.

| `model.provider` | Variables de entorno                            | Dónde obtenerlas                                                                    |
| ---------------- | ----------------------------------------------- | ----------------------------------------------------------------------------------- |
| `workers-ai`     | `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_API_TOKEN` | Panel de Cloudflare: tu id de cuenta y un token de API con el permiso _Workers AI_. |
| `anthropic`      | `ANTHROPIC_API_KEY`                             | La consola de Claude.                                                               |

Estas son tus propias credenciales, no las del servidor de puls3 (el servidor lee `PULS3_WORKERS_AI_ACCOUNT_ID` y una contraseña de Serverpod; `puls3 run` no).

```bash
export CLOUDFLARE_ACCOUNT_ID=<your account id>
export CLOUDFLARE_API_TOKEN=<your Workers AI token>
```

## 4. Ejecútalo {#4-run-it}

```bash
puls3 run --manifest example/soroban_pre_audit.json \
  --input "pub fn withdraw(env: Env, to: Address, amount: i128) { token::Client::new(&env, &asset).transfer(&env.current_contract_address(), &to, &amount); }"
```

La entrada viene de exactamente una de estas opciones:

| Opción                         | Entrada                                                                          |
| ------------------------------ | -------------------------------------------------------------------------------- |
| `--input <text>`               | El texto mismo.                                                                  |
| `--input-file <path>`          | El contenido de un archivo, por ejemplo `--input-file src/lib.rs`.               |
| `--input -` o `--input-file -` | Entrada estándar: `cat src/lib.rs \| puls3 run --manifest agent.json --input -`. |

El manifiesto también puede ser el único argumento posicional: `puls3 run agent.json --input-file src/lib.rs`.

La salida del agente va a stdout, tal como la escribió el modelo (Markdown en este ejemplo). Con `--json` (antes o después de `run`) imprime un objeto JSON:

```json
{"output":"## Summary\n…","model":"workers-ai/@cf/meta/llama-3.3-70b-instruct-fp8-fast","inputChars":152,"outputChars":2311,"elapsedMs":8412}
```

`inputChars` y `outputChars` cuentan caracteres (puntos de código Unicode), igual que los límites del manifiesto.

## Límites {#limits}

| Límite                                       | Qué ocurre                                                                                                 |
| -------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| Entrada mayor que `input.max_chars`          | `InputTooLong`, salida 65, antes de llamar al modelo.                                                      |
| Salida mayor que `output.max_chars`, o vacía | `OutputTooLong` o `EmptyOutput`, salida 1. No se imprime nada en stdout.                                   |
| `max_tokens`                                 | Workers AI: `output.max_chars`, como máximo 4096. Anthropic: `output.max_chars` + 4000, como máximo 16000. |
| Tiempo                                       | 120 segundos, después se aborta la llamada: `Unreachable`, salida 69.                                      |

## Errores y códigos de salida {#errors-and-exit-codes}

Cada fallo escribe una línea `error: <code>: <message>` en stderr y nada en stdout. Los mensajes nunca contienen tu credencial, tu prompt ni el mensaje propio del proveedor.

| Salida | Código en stderr                                             | Cuándo                                                                                                                                                                                 |
| ------ | ------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 0      | ninguno                                                      | El agente respondió.                                                                                                                                                                   |
| 1      | `ProviderError`                                              | El proveedor respondió un error, por ejemplo `workers-ai answered HTTP 401 (cloudflare_10000)` por un token incorrecto.                                                                |
| 1      | `Refused`, `OutputTruncated`, `OutputTooLong`, `EmptyOutput` | El modelo se negó, se detuvo en su límite de tokens o superó el límite de salida.                                                                                                      |
| 64     | `Usage`                                                      | Sin manifiesto, o no exactamente una de `--input` y `--input-file`.                                                                                                                    |
| 65     | `InvalidManifest`                                            | El manifiesto no es JSON o incumple una regla de deploy (se lista cada regla incumplida).                                                                                              |
| 65     | `InputTooLong`                                               | La entrada supera `input.max_chars`.                                                                                                                                                   |
| 66     | `ManifestUnreadable`, `InputUnreadable`                      | No se puede leer el archivo del manifiesto o de entrada.                                                                                                                               |
| 69     | `Unreachable`                                                | El proveedor no respondió en 120 segundos, o falló la conexión.                                                                                                                        |
| 78     | `MissingCredential`                                          | La credencial del proveedor del manifiesto no está definida: `error: MissingCredential: workers-ai runs with your own credential: set CLOUDFLARE_ACCOUNT_ID and CLOUDFLARE_API_TOKEN`. |
