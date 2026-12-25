# Sesiones de CLI fuera de la app

Las llamadas de contratación y del Studio actúan en nombre de una wallet, así que necesitan la sesión de esa wallet. Explorar el catálogo no necesita nada. Esta página explica cómo un programa fuera de la app obtiene una sesión, tanto para una persona en una terminal como para una prueba automatizada.

Una **sesión de CLI** es un token de renovación aparte para la misma wallet. No es la sesión propia de la app: revocar una deja la otra funcionando, y una sesión de CLI nunca puede emitir otra. Se puede renovar durante **72 horas** desde el momento en que la app la crea, sin importar cuánto se use.

## 1. Desde la app {#1-from-the-app}

Este es el camino normal y el que usa la [referencia del CLI](../cli/reference.md#wallet-session).

1. Abre [puls3.org](https://puls3.org/) en **Testnet**, conecta tu wallet y abre el panel de la wallet.
2. Elige **Copy session for CLI**. La app primero inicia sesión si hace falta y muestra el token de renovación **una sola vez**.
3. Ponlo en el entorno, nunca en un argumento ni en un archivo del que hagas commit:

   ```bash
   export PULS3_REFRESH_TOKEN='<the token>'
   ```

La primera llamada crea el archivo de sesión. Solo tú puedes leerlo (modo 0600) y los tokens rotados quedan allí, así que las llamadas siguientes no necesitan la variable. Copiar un token nuevo reemplaza el guardado en la siguiente llamada.

| Ajuste                      | Valor por defecto                                                                                                                                       |
| --------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Archivo de sesión           | `$PULS3_SESSION_FILE`, si no `$XDG_CONFIG_HOME/puls3/session.json`, si no `$HOME/.config/puls3/session.json`; en Windows `%APPDATA%\puls3\session.json` |
| Variable de renovación      | `PULS3_REFRESH_TOKEN`                                                                                                                                   |
| Vigencia de la renovación   | 72 horas desde la creación, absolutas                                                                                                                   |
| Sesiones activas por wallet | 5; crear una sexta revoca la más antigua                                                                                                                |

El CLI `puls3` no tiene comando de inicio de sesión propio: lee `PULS3_REFRESH_TOKEN` y el archivo de sesión igual que los fragmentos de abajo. La app (o el script de la sección 3) es quien crea la sesión.

El CLI y el servidor MCP comparten el archivo y lo bloquean mientras renuevan, así que dos programas nunca presentan el mismo token de renovación.

El SDK de TypeScript ([`puls3_sdk_ts/`](../../puls3_sdk_ts/README.md), #302) mantiene su propio archivo, `node-session.json` en la misma carpeta (`PULS3_NODE_SESSION_FILE` cambia su ubicación), porque Node no puede tomar el bloqueo que usan los programas en Dart. **Copia una sesión aparte para un programa de Node.** Si lo inicializas a él y al CLI con el mismo token, ambos lo rotan y el servidor revoca la sesión en el segundo uso. Para terminar antes una sesión, revócala desde el panel de la wallet (**Revoke**, bajo **Copy session for CLI**). Una sesión revocada puede seguir respondiendo hasta 10 minutos, porque los tokens de acceso se verifican sin consultar la base de datos hasta que expiran. Copiar una sesión nueva no revoca la anterior.

## 2. Usa la sesión {#2-use-the-session}

`CliSession.open` lee la semilla y el archivo. `Puls3Sdk.connect` recibe la sesión como `session:`; sin sesión solo funciona el catálogo y las llamadas de contratación y del Studio lanzan `SessionRequired` antes de enviar nada.

```dart
import 'dart:io';

import 'package:puls3_sdk/puls3_sdk.dart';

Future<void> main() async {
  final apiUrl = Uri.parse(Platform.environment['PULS3_API_URL']!);
  final session = await CliSession.open(
    apiUrl,
    environment: Platform.environment,
  );
  if (session == null) {
    stderr.writeln('No CLI session. Set PULS3_REFRESH_TOKEN first.');
    exit(64);
  }
  final sdk = Puls3Sdk.connect(apiUrl, session: session);
  try {
    final hire = await sdk.getHire(
      12,
      Platform.environment['PULS3_CONSUMER']!,
    );
    stdout.writeln(hire.hire.status);
  } finally {
    session.close();
    sdk.close();
  }
}
```

Usa la URL que imprime tu servidor. Un `dart bin/main.dart` local suele escuchar en `http://localhost:8080/`; el sandbox y el lanzador E2E pueden usar otro puerto, así que define `PULS3_API_URL` en lugar de editar el código. Ver el [entorno local](../testing/local-environment.md).

> `puls3_sdk` y `puls3_client` exportan un tipo llamado `CliSession`: el archivo de sesión de arriba y el modelo `CliSession` generado por el servidor. Un programa que importe ambos paquetes debe usar un prefijo u ocultar uno; un programa que solo use el SDK necesita únicamente `package:puls3_sdk/puls3_sdk.dart`.

## 3. Desde un script (pruebas automatizadas) {#3-from-a-script-automated-tests}

Úsalo cuando no haya una app disponible: CI, un sandbox nuevo o un fixture de pruebas. Reproduce a mano el lado de la app en SEP-10.

### Qué necesita el servidor {#what-the-server-needs}

El servidor debe tener configurada la autenticación por wallet:

- la contraseña de Serverpod `walletAuthSigningKey` (una clave `S…` que solo firma),
- `PULS3_AUTH_HOME_DOMAIN` y `PULS3_AUTH_WEB_AUTH_DOMAIN`,
- una cadena de la que pueda leer los pesos de los firmantes (`PULS3_STELLAR_RPC_URL` y la passphrase de red correspondiente).

`scripts/setup-local-secrets.sh` **no** activa la autenticación por wallet: la clave de firma está comentada en `config/passwords.example.yaml`. Ver [secretos](../infra/secrets.md) y el [README del servidor](../../puls3_server/README.md) para los valores locales.

La cuenta con la que inicias sesión debe existir y tener fondos en esa red, porque el servidor lee los pesos y umbrales de sus firmantes. Una cuenta nueva sirve: su clave maestra tiene peso 1 y umbral 1. Fináncíala con [Friendbot](https://friendbot.stellar.org) en testnet, o con el Friendbot del sandbox en `http://localhost:8000/friendbot`.

### Qué necesita el proyecto {#what-the-project-needs}

Un proyecto externo en Dart necesita `puls3_client` de pub.dev, un paquete de Stellar en Dart puro y `crypto` para calcular el hash de la passphrase de red:

```yaml
dependencies:
  puls3_client: ^0.1.0
  stellar_dart: ^2.3.0
  crypto: ^3.0.6
```

`stellar_flutter_sdk` **no funciona aquí**: arrastra Flutter, así que un programa en Dart puro no puede resolver sus imports. `stellar_dart` es el paquete que las propias pruebas del servidor usan para este flujo.

### Emite una sesión {#mint-a-session}

Guarda esto como `bin/mint_cli_session.dart`. Lee del entorno la URL del servidor y una clave `S…` desechable, inicia sesión, crea una sesión de CLI e imprime su token de renovación una vez.

```dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:puls3_client/puls3_client.dart';
import 'package:stellar_dart/stellar_dart.dart' as stellar;

Future<void> main() async {
  final apiUrl = Uri.parse(Platform.environment['PULS3_API_URL']!);
  final walletKey = stellar.StellarPrivateKey.fromBase32(
    Platform.environment['PULS3_TEST_WALLET_SECRET']!,
  );
  final wallet = walletKey.toPublicKey().toAddress().address;

  final client = Client(apiUrl.toString());
  try {
    final challenge = await client.walletAuth.createChallenge(wallet);
    final signed = _sign(
      challenge.payload,
      walletKey,
      challenge.networkPassphrase,
    );
    final signedIn = await client.walletAuth.verifyChallenge(
      challenge.challengeId,
      wallet,
      signed,
    );

    // Only a live wallet session may create a CLI session.
    client.authKeyProvider = _TokenAuth(signedIn.token);
    final grant = await client.cliSession.create();
    stdout.writeln(grant.refreshToken);
  } finally {
    client.close();
  }
}

String _sign(String xdr, stellar.StellarPrivateKey key, String network) {
  final decoded =
      stellar.Envelope.fromXdr(base64Decode(xdr))
          as stellar.TransactionV1Envelope;
  final hash = Uint8List.fromList(
    stellar.TransactionSignaturePayload(
      networkId: sha256.convert(utf8.encode(network)).bytes,
      taggedTransaction: decoded.tx,
    ).txHash(),
  );
  // Append: the challenge already carries the server's signature.
  final signatures = [...decoded.signatures, key.sign(hash)];
  return base64Encode(
    stellar.TransactionV1Envelope(
      tx: decoded.tx,
      signatures: signatures,
    ).toVariantXDR(),
  );
}

final class _TokenAuth implements ClientAuthKeyProvider {
  _TokenAuth(this._token);

  final String _token;

  @override
  Future<String?> get authHeaderValue async =>
      wrapAsBearerAuthHeaderValue(_token);
}
```

Ejecútalo y crea el archivo de sesión:

```bash
export PULS3_API_URL=http://localhost:8080/
export PULS3_TEST_WALLET_SECRET='<a throwaway S… key, never committed>'
export PULS3_REFRESH_TOKEN="$(dart run bin/mint_cli_session.dart)"
unset PULS3_TEST_WALLET_SECRET
```

Después usa la sesión como en la [sección 2](#2-use-the-session). `CliSession.open` guarda la semilla en el archivo de sesión, así que `PULS3_REFRESH_TOKEN` solo hace falta en la primera llamada.

Los detalles en los que es fácil equivocarse:

- **Conserva la firma del servidor.** El contenido del reto ya viene firmado por el servidor. Agrega la firma de la wallet a `decoded.signatures`; no reemplaces la lista.
- **Firma el hash con la etiqueta de red.** Usa `challenge.networkPassphrase`, no una passphrase de testnet escrita en el código. Una red equivocada llega a `verifyChallenge` como `InvalidWalletSignature`.
- **Autentícate antes de crear la sesión.** `cliSession.create` solo acepta una sesión de wallet activa de la app. Sin `client.authKeyProvider` con `signedIn.token`, la llamada no está autenticada (`ServerpodClientUnauthorized`); con un token que no es una sesión de wallet de la app falla como `CliSessionNotAllowed`.
- **El reto es de un solo uso.** Expira a los 15 minutos y un segundo `verifyChallenge` para el mismo id falla. Emite uno nuevo; no reintentes el mismo contenido.
- **El token de renovación impreso es un secreto al portador.** Otorga la sesión de esa wallet durante 72 horas. No hagas commit de él, no lo registres en logs ni lo pegues en un issue. En CI, enmascáralo como secreto.

## Solución de problemas {#troubleshooting}

| Síntoma                                          | Causa                                                                                                                                                                                       |
| ------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `AuthenticationUnavailable` en `createChallenge` | Al servidor le falta `walletAuthSigningKey`, `PULS3_AUTH_HOME_DOMAIN` o `PULS3_AUTH_WEB_AUTH_DOMAIN`.                                                                                       |
| `InvalidWalletSignature`                         | La wallet firmó otra transacción, la passphrase de red es incorrecta o se descartó la firma del servidor. `details.reason` indica qué comprobación falló (`tampered`, `walletMismatch`, …). |
| `CliSessionNotAllowed`                           | Se llamó a `cliSession.create` con un token que no es una sesión de wallet de la app (una sesión de CLI o una revocada). Sin ningún token la llamada es `ServerpodClientUnauthorized`.      |
| `SessionRequired` desde el SDK                   | No existe ni `PULS3_REFRESH_TOKEN` ni un archivo de sesión guardado.                                                                                                                        |
| Los comandos fallan después de 72 horas          | La sesión de CLI terminó. Copia una nueva desde la app (o emite otra).                                                                                                                      |
| Dos programas renuevan a la vez                  | Usa un archivo de sesión por wallet; `CliSession` lo bloquea, pero las copias de los tokens escritas en el código se saltan ese bloqueo.                                                    |

La sesión nunca permite que el SDK firme o envíe una transacción. Las llamadas `prepare*` devuelven sobres sin firmar, y la sesión de CLI es solo una credencial de autenticación.
