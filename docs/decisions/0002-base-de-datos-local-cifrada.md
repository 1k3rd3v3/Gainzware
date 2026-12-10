# 0002 — Base de datos local cifrada: Drift + SQLite3 Multiple Ciphers

- **Estado:** aceptada
- **Fecha:** 2026-12-10
- **Reemplaza:** la mención a SQLCipher en CLAUDE.md

## Contexto

La app guarda entrenamientos, peso y comida, y más adelante fotos y medidas. Requisitos:
- funcionar sin conexión;
- 0 pérdidas de datos;
- cifrado en reposo;
- seguir rápida aunque el historial crezca.

En el teléfono no hay backend: la base local es la fuente de verdad.

Al investigar las versiones actuales encontramos que `sqlcipher_flutter_libs`, la forma clásica de cifrar con Drift, llegó a fin de vida. Ahora el paquete `sqlite3` 3.x incluye SQLite mediante *build hooks* y permite elegir entre tres motores:
- **SQLite** normal, sin cifrado;
- **SQLite3 Multiple Ciphers** (`sqlite3mc`);
- **SQLCipher**.

Según la documentación del paquete, su build de SQLCipher puede traer un SQLite más viejo y en Android enlaza OpenSSL.

## Decisión

- **Drift 2.35** como capa de base de datos: SQL tipado, migraciones y tests en memoria.
- **SQLite3 Multiple Ciphers** como motor, activado con `hooks.user_defines.sqlite3.source: sqlite3mc` en `pubspec.yaml`. Los binarios se descargan de los releases del paquete y se verifican por sha256.
- **La llave** son 32 bytes aleatorios (`Random.secure`) guardados en el Android Keystore mediante `flutter_secure_storage`. Nunca se escriben en disco ni en logs.
- **Al abrir la base** se comprueba que el motor realmente es sqlite3mc. Con SQLite normal, `PRAGMA key` se ignora **en silencio** y la base quedaría sin cifrar.
- `journal_mode = WAL` y `synchronous = FULL`: una serie confirmada sobrevive a un corte de energía.
- **Series como eventos append-only.**
  - Corregir una serie = insertar un evento nuevo que la reemplaza (`supersedes`).
  - Borrarla = insertar un evento de borrado.
  - Un índice único en `supersedes` impide dos correcciones de la misma versión, así que un conflicto se vuelve un error explícito en vez de una sobrescritura silenciosa.
- **Fechas en UTC**, guardadas como texto ISO-8601.
- **`android:allowBackup="false"`.** El respaldo automático de Android copiaría la base cifrada, pero no la llave del Keystore. Al restaurar, la base sería ilegible.

## Consecuencias

- **Perder la llave es perder los datos.** Si la llave desaparece pero el archivo existe, la app se detiene con `DatabaseKeyLostException` en vez de crear una base nueva encima. Por eso la exportación cifrada (pendiente) es obligatoria antes de usar la app en serio.
- Los tests corren contra el mismo motor cifrado que el teléfono.
- El código generado (`*.g.dart`) se versiona en git; hay que regenerarlo al cambiar las tablas.
