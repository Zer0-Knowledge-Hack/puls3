# Publicar el SDK de Dart en pub.dev

Se publican dos paquetes, **en este orden**:

1. **`puls3_client`.** El cliente de la API que Serverpod genera a partir de `puls3_server`.
2. **`puls3_sdk`.** El SDK que instalan quienes desarrollan. Depende de `puls3_client` por versión, porque pub.dev no acepta una dependencia por ruta.

Dentro de este repositorio ambos son miembros del workspace. `puls3_sdk` depende de `puls3_client: ^0.1.0`, y el workspace igual lo resuelve a `../puls3_client`, así que el desarrollo local y CI nunca lo descargan.

## Versiones {#versions}

Ambos paquetes usan [versionado semántico](https://semver.org) y cada uno tiene un `CHANGELOG.md` con una sección por versión.

- **`puls3_client`** recibe una versión nueva cada vez que `serverpod generate` cambia `puls3_client/lib`, es decir, cada vez que cambió un endpoint o un modelo en el servidor:
  - mientras está en `0.x`, un cambio que elimina o renombra algo es un incremento **minor** (`0.1.0` → `0.2.0`);
  - una adición es un incremento **patch**.
- **Fija la versión exacta de Serverpod** del servidor a partir del cual se generó (`serverpod_client: 4.1.2`, no `^4.1.2`). Los propios paquetes cliente de Serverpod la fijan igual, porque el protocolo generado tiene que coincidir con el servidor. `dart pub publish --dry-run` reporta estas versiones fijadas como advertencias, y CI las acepta.
- **`puls3_sdk`** recibe una versión nueva cuando cambia su propia API o su comportamiento, y cuando necesita un `puls3_client` nuevo. Después de un incremento minor del cliente (`0.2.0`), actualiza su restricción (`puls3_client: ^0.2.0`). En `0.x`, un caret solo permite versiones patch.
- **Cada versión publicada recibe un tag de git** en el commit desde el que se publicó: `puls3_client-v0.1.0`, `puls3_sdk-v0.1.0`. El formato `<package>-v<X.Y.Z>` es el que usa todo SDK publicado; el paquete de npm usa el prefijo `sdk-ts` ([releasing-npm.md](releasing-npm.md)).

Un cliente publicado debe coincidir con el servidor desplegado. Publica un `puls3_client` nuevo después de desplegar el cambio del servidor, no antes.

## Quién publica {#who-publishes}

Publicar requiere una cuenta de pub.dev con permiso de subida para ambos paquetes. **Quienes mantienen el proyecto deciden una de estas opciones:**

- **Un publisher verificado** (recomendado). Los paquetes muestran entonces al publisher en lugar de una persona. Requiere un dominio controlado por el equipo, verificado en Google Search Console (por ejemplo `puls3.org`), y agregar como miembros a quienes mantienen el proyecto.
- **Las cuentas propias de quienes mantienen el proyecto** como uploaders. Es más simple al principio, y los paquetes se pueden mover luego a un publisher verificado.

Nadie publica desde CI, y ninguna credencial de pub.dev va en este repositorio.

## Pasos {#steps}

Desde un checkout limpio del commit a publicar, con el workspace resuelto (`dart pub get` en la raíz):

```bash
# 1. Check both packages. CI runs the same checks on every PR.
(cd puls3_client && dart pub publish --dry-run)   # only the Serverpod pin warnings
(cd puls3_sdk && dart pub publish --dry-run)      # "Package has 0 warnings."

# 2. Publish the client first, then the SDK.
(cd puls3_client && dart pub publish)
(cd puls3_sdk && dart pub publish)

# 3. Tag the commit with the published versions.
git tag puls3_client-v0.1.0
git tag puls3_sdk-v0.1.0
git push origin puls3_client-v0.1.0 puls3_sdk-v0.1.0
```

`dart pub publish` pide a quien publica que inicie sesión en pub.dev y confirme. Una versión nunca se puede publicar dos veces, y una versión publicada solo se puede retirar, no borrar. Por eso, revisa primero los dry runs, las entradas de `CHANGELOG.md` y los campos `version`.

## Después de la primera versión {#after-the-first-release}

- **Instrucciones de instalación.** El README del SDK y [`quickstart.md`](quickstart.md) pasan de una dependencia por ruta a `dart pub add puls3_sdk`.
- **Una comprobación desde fuera del repo.** En un proyecto de Dart nuevo fuera del repo, ejecuta `dart pub add puls3_sdk` y luego el ejemplo del catálogo contra el servidor público de testnet.
