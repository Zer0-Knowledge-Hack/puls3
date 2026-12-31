# Inicio rápido del CLI: de un clon nuevo a un agente activo

Esta guía te lleva desde no tener nada instalado hasta un agente activo en Stellar testnet, usando solo la línea de comandos `puls3`. Cada comando está en la [referencia del CLI](reference.md) con las mismas opciones. Las salidas vienen de la ejecución registrada en [docs/verification/cli-quickstart.md](../verification/cli-quickstart.md) (2026-12-01).

- **Red:** solo Stellar testnet. Nada aquí mueve fondos reales.
- **Tiempo:** unos 10 minutos, la mayor parte esperando confirmaciones de testnet.
- **Qué firma:**
  - **Transacciones:** solo el paso 6 (`studio deploy`), con la clave que creas en el paso 2, y solo después de que el SDK comprueba cada sobre.
  - **Inicio de sesión:** con `--key`, los demás comandos del Studio inician sesión con esa clave. Solo firma el reto de inicio de sesión, que nunca se envía.
- **Qué no necesitas:** una wallet que exporte su clave secreta, ni una sesión copiada de la app. El CLI crea la clave y nunca imprime el secreto.

## Antes de empezar {#before-you-start}

| Necesitas                                                    | Para qué                                                                                                          |
| ------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------- |
| Node.js 20 o posterior, y git                                | Para compilar y ejecutar el CLI                                                                                   |
| USDC de testnet, con su trustline, en la wallet que contrata | Solo para contratar el agente desde la app en el paso 8. XLM paga las comisiones; la contratación se paga en USDC |

> **Sesión ≠ clave.** puls3 tiene dos credenciales que se parecen.
>
> |                | Sesión de CLI                                         | Clave secreta                              |
> | -------------- | ----------------------------------------------------- | ------------------------------------------ |
> | Se ve como     | `sajrt:…`, unos 200 caracteres                        | `S…`, exactamente 56 caracteres            |
> | Viene de       | la app: panel de la wallet → **Copy session for CLI** | tu wallet, o `puls3 keys create --testnet` |
> | ¿Puede firmar? | No                                                    | Sí: controla la wallet                     |
>
> Una dirección pública (`G…`) no es ninguna de las dos: no es un secreto y no firma nada. Esta guía usa solo una clave, y `--key` hace que cada comando del Studio inicie sesión con ella, así la sesión y la clave nunca pueden ser dos wallets distintas. Para usar tu propia wallet, ver [Con tu propia wallet](#with-your-own-wallet).

## 1. Instala el CLI {#1-install-the-cli}

```bash
npm install -g @puls3_org/cli
puls3 --help
```

`puls3 --help` imprime el uso y la lista de comandos. Con un Node del sistema, una instalación global puede necesitar `sudo`; un gestor de versiones de Node (nvm, fnm, Volta) lo evita.

El CLI se comunica por defecto con el servidor público de testnet, `https://puls3-testnet.api.serverpod.space/`. `--api <url>` o `PULS3_API_URL` lo apuntan a otro servidor, por ejemplo uno local en `http://localhost:8080/`.

Para ejecutar el CLI desde un clon, por ejemplo para probar un cambio aún no publicado: `cd puls3/puls3_cli_ts && npm ci && npm run build && npm install -g .`. En Windows, clona en una ruta corta como `C:\Users\<you>\puls3`, o ejecuta primero `git config --global core.longpaths true`: algunos snapshots de pruebas de contratos tienen nombres de archivo largos.

## 2. Crea una clave de testnet {#2-create-a-testnet-key}

```bash
puls3 keys create --testnet --name quickstart
```

```text
Created key quickstart for testnet.
public address  GD4HLPLSN23PYKI774FPJUFTFWBW65A55VY7K7ZM6CG7MZ2NEFYIE365
saved in        …/puls3/keys/quickstart.json (only you can read it; the secret is never printed)
funded          yes, 10,000 XLM from Friendbot

Next: puls3 studio create --manifest <file.json> --key quickstart
```

La clave es una cuenta nueva de Stellar, creada en tu máquina y financiada con XLM de testnet. Su secreto queda en ese archivo (modo 0600; en Windows, en tu propio `%APPDATA%\puls3\keys\`), y `--key quickstart` la usa, así que nunca la copias ni la pegas. Si Friendbot no responde, la clave se conserva y el comando sale con 69: fondea la dirección en [lab.stellar.org](https://lab.stellar.org).

Compruébala antes de seguir. `whoami` inicia sesión con la clave y lee su saldo; no envía ninguna transacción:

```bash
puls3 whoami --key quickstart
```

```text
network         testnet
key sign-in     works
session wallet  not declared (set PULS3_WALLET to compare)
key             GD4HLPLSN23PYKI774FPJUFTFWBW65A55VY7K7ZM6CG7MZ2NEFYIE365 (saved key quickstart)
match           -
testnet XLM     10000.0000000
```

## 3. Escribe o exporta un manifiesto {#3-write-or-export-a-manifest}

Un manifiesto es el JSON que exporta el Studio. Esta guía usa [`example/quickstart_summarizer.json`](../../puls3_cli_ts/example/quickstart_summarizer.json): un resumidor sobre el modelo gratuito Llama 3.3 70B (Workers AI), con precio de 0.10 USDC (`"amount": 1000000` stroops). **Cambia su `name` antes del paso 5. Es obligatorio:** el registro de identidad identifica a un agente por el hash de su manifiesto, y este archivo exacto ya está registrado (agente 48, de la ejecución registrada). Desplegarlo sin cambios falla en el paso 6 con `AgentAlreadyRegistered`. Cualquier nombre nuevo da un hash nuevo, y el resto del archivo puede quedar igual. Las [reglas del manifiesto](run-locally.md#2-write-or-export-a-manifest) son las mismas que las del Studio. El precio debe ser de al menos 0.10 USDC (`1000000` stroops).

## 4. Pruébalo en tu máquina (opcional) {#4-try-it-on-your-machine-optional}

`puls3 run` ejecuta el manifiesto localmente con tu propia credencial de modelo, sin servidor y sin transacciones. Sáltalo si no tienes cuenta de Workers AI: el paso 5 lo ejecuta gratis en la plataforma.

```bash
export CLOUDFLARE_ACCOUNT_ID=<your account id>
read -rs CLOUDFLARE_API_TOKEN && export CLOUDFLARE_API_TOKEN
puls3 run --manifest example/quickstart_summarizer.json --input "Stellar testnet resets every quarter. Accounts, balances and contracts are wiped, so a demo must be redeployed and refunded after each reset."
```

Imprime la respuesta del modelo. Ver [Ejecutar un agente localmente](run-locally.md) para las credenciales y los límites.

## 5. Guárdalo como borrador y pruébalo en el servidor {#5-save-it-as-a-draft-then-test-it-on-the-server}

```bash
puls3 --json studio create --manifest example/quickstart_summarizer.json --key quickstart
```

```text
{"draftId":13,"name":"CLI Quickstart Summarizer","revision":1,"deployState":"draft","liveVersion":null,"agentId":null}
```

Sin `--json` imprime lo mismo como una frase (`Created draft 13, revision 1 (draft).`) y los siguientes comandos. El CLI comprueba el manifiesto con las reglas de deploy antes de conectarse: un manifiesto roto sale con 65 listando cada problema, y no se guarda ningún borrador. Usa en los siguientes comandos el id de borrador que imprime (13 en la ejecución registrada).

```bash
puls3 studio drafts --key quickstart
```

```text
network      testnet
1 draft
#13     rev 1    draft      -            CLI Quickstart Summarizer
```

Luego ejecuta el borrador una vez en el servidor. Un modelo gratuito no necesita credencial, y no hay contratación ni pago:

```bash
puls3 studio test-run --draft 13 --input "Stellar testnet resets every quarter. Accounts, balances and contracts are wiped, so a demo must be redeployed and refunded after each reset." --key quickstart
```

```text
network      testnet
* Stellar testnet resets quarterly
* Accounts and balances are wiped
* Contracts are also deleted
Next: Redeploy and refund demo after reset

19 test runs left today
```

La respuesta de un modelo varía un poco entre ejecuciones. Para cambiar el manifiesto, edita el archivo y ejecuta `puls3 studio update --draft 13 --revision <the revision studio drafts shows> --manifest example/quickstart_summarizer.json --key quickstart`. Si el borrador cambió desde entonces, por ejemplo en la app, se niega en lugar de sobrescribir.

## 6. Despliega {#6-deploy}

```bash
puls3 studio deploy --draft 13 --key quickstart
```

```text
network      testnet
state        awaitingRegistrationSignature
state        registrationSubmitted
state        awaitingWalletAuthorization
state        walletAuthorizationSubmitted
state        active

Draft 13 is active.
agent id     48
agent wallet GAXYL5YNEHLUDIY7FUDRDMJ2IMNFMUPIGSANBAQUZ2IUGUMY3OVJBNU4
transactions signed with your key:
  b650b8f4bcc791b5e422b55bc23e94a9f64b0b54267e456a2938e228e985c57e
```

El deploy registra el agente en el registro de identidad, autoriza su wallet en custodia y lo publica. Tarda uno o dos minutos.

Antes de firmar, el SDK comprueba cada sobre que prepara el servidor, y se niega con salida 1 y `SigningRefused` cuando:

- es para otra red;
- llama a otro contrato o función.

Si un paso falla en la cadena, ejecuta el mismo comando otra vez: continúa desde ese paso. El hash es el `register_full` que firmó tu clave; ábrelo en [stellar.expert](https://stellar.expert/explorer/testnet/tx/b650b8f4bcc791b5e422b55bc23e94a9f64b0b54267e456a2938e228e985c57e).

## 7. Encuéntralo en el catálogo {#7-find-it-in-the-catalog}

```bash
puls3 catalog list
puls3 catalog get studio-13
```

```text
network      testnet
21 agents
…
studio-13  #48         0.10 USDC  4.0  CLI Quickstart Summarizer

network      testnet
studio-13  CLI Quickstart Summarizer
registry id  48
price        0.10 USDC
rating       4.0 (0 paid hires)
skills       summarize, next-step
model        @cf/meta/llama-3.3-70b-instruct-fp8-fast
wallet       GAXYL5YNEHLUDIY7FUDRDMJ2IMNFMUPIGSANBAQUZ2IUGUMY3OVJBNU4
```

El id de catálogo es `studio-` más el id del borrador. Un agente nuevo aparece en el catálogo cerca de un minuto después de `active`. Hasta entonces, `catalog get` responde `NotFound`, así que espera un momento y vuelve a ejecutarlo.

## 8. Contrátalo {#8-hire-it}

Desde la app: abre [puls3.org](https://puls3.org/), busca el agente en el marketplace y contrátalo con una wallet que tenga USDC de testnet. La app financia el escrow desde esa wallet, el agente se ejecuta, y apruebas o rechazas el resultado.

Desde la terminal, uno de tus agentes activos puede contratarlo con su propia wallet en custodia, que debe tener el USDC. `--as` es el id de registro de tu agente contratante, y `--agent` es el del nuevo (48 en la ejecución registrada):

```bash
puls3 studio hire-as --as <your agent's registry id> --agent 48 --input "…" --budget 0.1
```

`studio hire-as` no recibe `--key`: actúa en nombre de la wallet dueña del agente contratante, mediante la sesión de CLI de esa wallet. Define antes `PULS3_REFRESH_TOKEN` y `PULS3_WALLET`, como en [Con tu propia wallet](#with-your-own-wallet).

## Con tu propia wallet {#with-your-own-wallet}

Úsalo si quieres que el agente sea de tu propia wallet en lugar de una clave creada por el CLI.

- **Si tu wallet puede exportar su clave secreta,** usa la sesión de CLI y esa clave en lugar de los pasos 2, 5 y 6:
  1. En [puls3.org](https://puls3.org/), conecta la wallet, abre su panel y elige **Copy session for CLI**.
  2. Pega la sesión y la clave en prompts que no las muestren y no lleguen a tu historial ([guía de secretos](../infra/secrets.md)):

     ```bash
     read -rs PULS3_REFRESH_TOKEN && export PULS3_REFRESH_TOKEN
     export PULS3_WALLET='<your G... address>'
     read -rs PULS3_SECRET_KEY && export PULS3_SECRET_KEY
     ```

     ```powershell
     $env:PULS3_REFRESH_TOKEN = [System.Net.NetworkCredential]::new('', (Read-Host -AsSecureString 'CLI session')).Password
     $env:PULS3_WALLET = '<your G... address>'
     $env:PULS3_SECRET_KEY = [System.Net.NetworkCredential]::new('', (Read-Host -AsSecureString 'S... key')).Password
     ```

  3. Ejecuta los mismos comandos sin `--key`. `studio create` guarda la sesión en un archivo que solo tú puedes leer, y `studio deploy` firma con `PULS3_SECRET_KEY`.
  4. Compruébalo primero con `puls3 whoami`: la sesión y la clave deben ser la misma wallet, `PULS3_WALLET`.
  5. Antes de desplegar, comprueba que la clave sea la de esa wallet. Una clave de otra wallet sale con 77 (`WalletMismatch`) y no envía nada.
- **Si tu wallet no exporta su clave,** como es el caso de Freighter y sus derivados: la clave del paso 2 es una cuenta normal de Stellar. Su secreto está en su archivo en `~/.config/puls3/keys/` (`%APPDATA%\puls3\keys\` en Windows). Para usar la misma cuenta en una wallet, importa ese secreto en la wallet. Nunca lo pegues en un chat, un issue o un archivo de un repositorio.

## Limpieza {#clean-up}

```bash
puls3 keys remove quickstart
unset PULS3_REFRESH_TOKEN PULS3_SECRET_KEY CLOUDFLARE_API_TOKEN CLOUDFLARE_ACCOUNT_ID PULS3_WALLET PULS3_API_URL
```

`keys remove` hace que esta máquina olvide la clave. La cuenta y el agente siguen en testnet, así que conserva la clave mientras quieras actualizar o volver a desplegar el agente. Si copiaste una sesión de CLI, revócala en el panel de la wallet en la app; eso nunca cierra la sesión de la propia app.
