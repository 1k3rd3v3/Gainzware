# 0010 — Versión release, firma e instalación en el teléfono

- **Estado:** aceptada
- **Fecha:** 2026-12-11

## Contexto

Hasta ahora la app solo corría en el emulador, en modo depuración. Para usarla de verdad hace falta un APK release firmado. El teléfono previsto (Motorola Edge 60 Fusion) está administrado por un tercero, con las Opciones de desarrollador bloqueadas: no hay adb.

## Opciones

| Tema | Opciones | Elegida |
|---|---|---|
| Firma | Llave de depuración / **llave propia (PKCS12, RSA 4096)** | Propia. La de depuración es de esta Mac: si se pierde o cambia, no se puede actualizar sin desinstalar, y desinstalar borra los datos |
| Sin `key.properties` | Firmar con la de depuración en silencio / **fallar** | Fallar, salvo que se pida a propósito (`GAINZWARE_DEBUG_SIGNING=1`, solo para comprobar en la Mac) |
| Formato | APK universal (~127 MB) / **APK por procesador** (~55 MB arm64) / AAB | Por procesador: el AAB solo sirve para Google Play |
| `applicationId` | Cambiarlo a `com.…` / **mantener `dev.gainzware.gainzware`** | Mantener: ya es único y cambiarlo crea otra app distinta (sus datos no pasan a la nueva) |
| Ícono | Paquete `flutter_launcher_icons` / **ícono adaptable en XML** | XML: sin dependencia, nítido en cualquier densidad, con versión monocroma para Android 13+ |
| Reglas de R8 | Escribir reglas propias / **las de cada paquete** | Las de cada paquete: `flutter_local_notifications` ≥ 19 y ML Kit ya traen las suyas. Se verificó que la versión release compila |

## Decisión

- **Firma:** `android/key.properties` (no versionado) apunta a `~/.gainzware-keys/gainzware-release.jks`, que vive fuera del repositorio. El usuario crea la llave con su contraseña: la contraseña no pasa por Claude.
- **Nombre visible:** "Gainzware". Arranque en negro (`#0A0A0B`), sin destello blanco.
- **Permisos:** se quita `READ_EXTERNAL_STORAGE`, que Android añadía de forma implícita. No se piden ni ubicación ni almacenamiento: las fotos usan el selector del sistema y la exportación el diálogo de compartir. Quedan los que traen las librerías:
  - `ACCESS_NETWORK_STATE`, que viene con ML Kit;
  - `WAKE_LOCK` y `FOREGROUND_SERVICE`, que vienen con WorkManager;
  - `USE_FINGERPRINT`, que viene con biometric.

  Todos son permisos "normales": no muestran ningún diálogo.
- **SDK:** `minSdk` 26, `compileSdk` 37 y `targetSdk` 36 (el valor por defecto de Flutter 3.50).
- **Instalación en el Motorola:** sin adb. Se copia el APK y se instala con el instalador del sistema, **solo si la política del administrador lo permite**. Si el ajuste "Instalar apps desconocidas" está bloqueado, no se intenta saltar: se pide permiso al administrador o se usa otro teléfono.

## Consecuencias

- **Perder la llave o su contraseña obliga a desinstalar**, y eso borra los datos. La llave y la contraseña se guardan en dos sitios fuera de la Mac.
- **Cada actualización sube el número de versión** (`version:` en `pubspec.yaml`, la parte de después del `+`) y va precedida de un respaldo exportado.
- **En el Motorola no hay logcat:** los cierres inesperados se reproducen en el emulador.
- **Las métricas de rendimiento (fps de la visión)** por fin se pueden medir en hardware real.
