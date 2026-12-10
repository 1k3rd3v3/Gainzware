# 0003 — Exportación cifrada con código de recuperación

- **Estado:** aceptada
- **Fecha:** 2026-12-10

## Contexto

La base de datos vive cifrada en un teléfono que administra un tercero y que podría borrarse a distancia (ADR 0002). Además, su llave depende del Keystore: si el Keystore se pierde, la base es ilegible. Para cumplir "0 pérdidas de datos" hace falta una copia **fuera del teléfono** que:
1. no dependa del Keystore;
2. sea ilegible para quien la encuentre (Drive, correo, una computadora prestada);
3. detecte si fue alterada o dañada;
4. se pueda restaurar más de una vez sin duplicar datos.

## Opciones

| Tema | Opciones | Elegida |
|---|---|---|
| **Qué se exporta** | Copia física del archivo `.db`, o exportación lógica de las tablas | **Lógica.** El archivo físico está cifrado con la llave del Keystore, que es justo lo que se puede perder. La lógica además se puede leer en la futura vista de computadora |
| **De dónde sale la llave** | Contraseña elegida por el usuario, o código aleatorio generado por la app | **Código aleatorio de 120 bits** |
| **Cifrado** | AES-256-GCM o ChaCha20-Poly1305 | **AES-256-GCM** (paquete `cryptography` 2.9.0): cifra y detecta manipulación |

**Por qué un código y no una contraseña:** quien robe el archivo puede probar contraseñas sin límite en su computadora. Una contraseña humana se rompe en horas o días. Un código aleatorio de 120 bits requeriría ~10³⁶ intentos: imposible. Esto también hace innecesaria una función lenta de derivación de llaves (Argon2): con entropía alta basta HKDF.

## Decisión

- **Código de recuperación:** 15 bytes aleatorios en Base32 de Crockford, por ejemplo `7K2M-QX9P-…` (6 grupos de 4).
  - Ignora mayúsculas y guiones, y acepta O→0 e I/L→1 para tolerar errores al copiarlo.
  - Se guarda en el Keystore para exportar sin teclearlo.
  - El usuario debe **anotarlo fuera del teléfono** (papel o gestor de contraseñas) al crearlo.
- **Formato del archivo:** `GZWB` (4 bytes) | versión (1) | sal (16) | nonce (12) | texto cifrado | tag GCM (16).
  - Llave = HKDF-SHA256(código, sal, `gainzware-export-v1`).
  - La cabecera va como dato autenticado (AAD): no se puede alterar sin que se detecte.
- **Contenido:** JSON de todas las tablas más `schemaVersion`, comprimido con gzip **antes** de cifrar. Lo cifrado no se puede comprimir.
- **Restaurar es fusionar.** Todo tiene UUID, así que lo ya presente se salta y repetir una restauración no duplica nada.
  - Si una corrección del archivo choca con una corrección local de la misma serie, gana la local y el conflicto se **reporta**; nunca se descarta en silencio.
  - Todo ocurre en una transacción: o entra completo o no entra nada.

## Consecuencias

- **Perder el código de recuperación y el teléfono a la vez = perder los datos.** Es el precio de que nadie más pueda leerlos. La UI debe obligar a anotar el código y comprobarlo.
- Una exportación de una versión más nueva de la app se rechaza hasta que haya migraciones.
- Pendiente (UI): dónde guardar el archivo (compartir a Drive o a la computadora), recordatorio de exportación periódica y la regla 3-2-1 de respaldos.
