# Compatibilidad

Qué versión del SDK y del CLI funciona con el servidor público de testnet y su escrow, y qué hace una versión anterior. Solo Stellar testnet: puls3 todavía no está en mainnet.

## Versiones actuales {#current-versions}

| Parte                  | Versión | De dónde sale                                                                                               |
| ---------------------- | ------- | ----------------------------------------------------------------------------------------------------------- |
| `@puls3_org/sdk`       | 0.3.2   | [`puls3_sdk_ts/package.json`](../../puls3_sdk_ts/package.json)                                              |
| `@puls3_org/cli`       | 0.2.1   | [`puls3_cli_ts/package.json`](../../puls3_cli_ts/package.json)                                              |
| `@puls3_org/mcp`       | 0.1.0   | [`puls3_mcp_ts/package.json`](../../puls3_mcp_ts/package.json). No está publicado en npm                    |
| Contrato de escrow     | 0.3.0   | `escrow` en [`contracts/deployments/testnet.json`](../../contracts/deployments/testnet.json)                |
| Protocolo del servidor | 4.1.2   | `serverpod` en [`puls3_server/pubspec.yaml`](../../puls3_server/pubspec.yaml). Ver [protocolo](protocol.md) |

## Qué funciona junto {#what-works-together}

El SDK fija el escrow y el dominio de inicio de sesión del servidor, y se niega a firmar para cualquier otro. El CLI firma a través del SDK, así que lo que cuenta es la versión del SDK que tiene instalada. El servidor MCP nunca firma.

| SDK                | CLI                                          | Escrow para el que firma | Servidor público de testnet                                                   |
| ------------------ | -------------------------------------------- | ------------------------ | ----------------------------------------------------------------------------- |
| 0.3.2              | 0.2.1, o 0.2.0 instalado con el SDK 0.3.2    | 0.3.0                    | Lecturas, inicio de sesión con clave, despliegues y contrataciones            |
| 0.3.1 y anteriores | 0.1.0, o 0.2.0 instalado con un SDK anterior | 0.1.0                    | Nada que firme. Las lecturas del catálogo necesitan la URL del servidor nuevo |

- El escrow 0.3.0 es `CCFZ6NLPBVZ3NVJLN2S5UFCU6Z5WUR6DUAUGGKEFUL6VUNQ5QGA553ZO`.
- El escrow 0.1.0 es `CBRD7A7MXINM7LREKCL3RMKRQ5UMLGKNHAEYY4JT7MVBBB7R5QV4TPE2`. No acepta contrataciones nuevas.

## Mira qué tienes instalado {#see-what-you-have}

Ejecútalo donde está instalado el paquete, o con `-g` si el CLI es global. También muestra el SDK que usa el CLI:

```bash
npm ls @puls3_org/cli @puls3_org/sdk
```

## Qué hace un CLI desactualizado {#what-an-outdated-cli-does}

No hay comprobación de versión: el servidor no rechaza un cliente antiguo y el CLI no avisa que existe una versión más nueva. Estos son los resultados de las versiones publicadas el 2026-12-28:

| Comando                                                               | CLI 0.1.0 y 0.2.0                                                 | CLI 0.2.1  |
| --------------------------------------------------------------------- | ----------------------------------------------------------------- | ---------- |
| `puls3 catalog list`                                                  | sale con 69, `error: Unreachable: … The server answered HTTP 404` | sale con 0 |
| `puls3 --api https://puls3-testnet.api.serverpod.space/ catalog list` | sale con 0                                                        | sale con 0 |

El servidor predeterminado de 0.1.0 y 0.2.0 cambió de dirección, por eso informan que no responde. `--api` o `PULS3_API_URL` arregla las lecturas. No arregla la firma: con el SDK 0.3.1 o anterior, el inicio de sesión con clave y `studio deploy` rechazan el servidor nuevo.

Si un CLI anterior falla con el código 69, o se niega a iniciar sesión con una clave, actualízalo:

```bash
npm install -g @puls3_org/cli@latest
```

Qué cambió en cada versión: [cambios del SDK](changelog.md), [cambios del CLI](../cli/changelog.md) y [cambios del MCP](../mcp/changelog.md).
