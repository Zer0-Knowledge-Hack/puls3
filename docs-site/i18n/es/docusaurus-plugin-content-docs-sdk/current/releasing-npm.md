# Publicar el SDK de TypeScript en npm

`@puls3_org/sdk` (`puls3_sdk_ts/`) se publica en npm **con procedencia** (#302), algo que solo puede producir una ejecución de CI: el registro anota qué repositorio, commit y workflow compiló cada versión. Por eso, a diferencia de los paquetes de Dart ([`releasing.md`](releasing.md)), las versiones posteriores a la primera las publica `.github/workflows/publish-sdk-ts.yml` cuando se sube un tag `sdk-ts-vX.Y.Z`. No se guarda ningún token de npm: el "trusted publishing" de npm confía en la identidad OIDC de GitHub del workflow.

## Versiones {#versions}

Versionado semántico, con una sección de `CHANGELOG.md` por versión. Mientras la versión sea `0.x`, un cambio que elimina o renombra algo es un incremento **minor**, y una adición es un incremento **patch**. Cada versión publicada tiene el tag `sdk-ts-vX.Y.Z`, y el workflow rechaza un tag que no coincida con `package.json`. `sdk-ts` es el prefijo de tag de este paquete, porque el nombre con scope `@puls3_org/sdk` no puede ser un tag limpio.

## Configuración inicial {#one-time-setup}

1. **La organización de npm.** Inicia sesión en npmjs.com como `hello@puls3.org`, activa la autenticación de dos factores con una app autenticadora, guarda los códigos de recuperación donde quienes mantienen el proyecto puedan acceder a ellos y crea la organización `puls3_org` (el scope `@puls3_org`; `@puls3` pertenece a otra organización de npm). Agrega al menos dos personas responsables como owners.
2. **El environment de GitHub.** En Settings > Environments, crea `npm` con revisores obligatorios, para que un tag subido espere la aprobación de una persona responsable.
3. **Protección de tags.** El ruleset de tags de versión cubre `sdk-ts-v*`: solo los administradores del repositorio pueden crearlo, moverlo o borrarlo, porque cualquiera que pueda subir un tag así puede iniciar una publicación.

## Primera publicación {#first-publish}

npm solo permite agregar un publicador de confianza a un paquete que ya existe, así que la primera versión se publica desde la máquina de una persona responsable, desde un checkout limpio del commit a publicar:

```bash
npm login                                  # hello@puls3.org, with 2FA
cd puls3_sdk_ts
npm ci && npm run check && npm test && npm run build
npm publish --access public
git tag sdk-ts-v0.1.0 && git push origin sdk-ts-v0.1.0
```

Si el segundo factor es una llave de seguridad o una passkey, `npm publish` te pide confirmar en el navegador, así que ejecútalo en una terminal interactiva: una shell no interactiva imprime la URL y sale sin esperar.

El tag ejecuta `publish-sdk-ts.yml`, que encuentra la versión ya presente en npm y termina con un aviso. Esta primera versión no tiene procedencia; la 0.1.0 se publicó así desde `b55d64c`.

## Antes de la segunda versión {#before-the-second-release}

En la página de ajustes del paquete en npmjs.com:

- **Publicador de confianza:** GitHub Actions, organización `Zer0-Knowledge-Hack`, repositorio `puls3`, workflow `publish-sdk-ts.yml`, environment `npm`. Los campos distinguen mayúsculas y npm solo los comprueba en la siguiente publicación. **Agrégalo justo antes de esa versión:** un publicador de confianza nuevo que no publicó en 2 días expira, y una ejecución que omite una versión ya presente en npm no cuenta.
- **Acceso de publicación:** una vez que una versión haya salido del workflow, "Require two-factor authentication and disallow tokens".

## Todas las versiones siguientes {#every-release-after-that}

1. En un pull request, incrementa `version` en `puls3_sdk_ts/package.json` y agrega su sección en `CHANGELOG.md`. Actualiza [compatibilidad](compatibility.md): las pruebas del sitio fallan mientras sus versiones no coincidan.
2. Después de integrarlo, crea el tag en el commit del merge y súbelo:

   ```bash
   git tag sdk-ts-v0.1.1 <merge commit>
   git push origin sdk-ts-v0.1.1
   ```

3. Aprueba la ejecución en el environment `npm`. El workflow comprueba, prueba, compila y publica.
4. Revisa la versión en npmjs.com (muestra la procedencia) e instálala en un proyecto fuera del repositorio: `npm install @puls3_org/sdk`.

Una versión publicada no se puede borrar ni volver a publicar. Para retirarla, márcala como obsoleta (`npm deprecate @puls3_org/sdk@0.1.1 "<why>"`) y publica una corrección.
