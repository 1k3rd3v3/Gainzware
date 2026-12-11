# 0005 — Primeras pantallas funcionales y validación de la visión con datos reales

- **Estado:** aceptada
- **Fecha:** 2026-12-10

## Contexto

El motor, la base cifrada, la biblioteca y la visión ya existían, pero no había forma de **usarlos para entrenar**. La primera prueba en vivo de la visión tuvo 35 % de seguimiento por mal encuadre. Además, un conteo correcto en una sola serie (n = 1) no demuestra precisión.

## Decisiones

1. **Cuatro secciones** con barra inferior: Entrenar, Cuerpo, Biblioteca y Datos. Son funcionales y densas en datos; el pulido visual viene después.
2. **Sin librería de manejo de estado** (Riverpod, Bloc).
   - Un `AppServices` creado una vez y expuesto con un `InheritedWidget` (`Services.of(context)`).
   - Un `ValueNotifier` (`revision`) avisa a las pantallas que deben recargar.
   - Motivo: el usuario está aprendiendo y la app es de un solo usuario. Se reevalúa si aparecen estados compartidos complejos.
3. **Perfil y equipo en la base cifrada** (tabla `user_profile`, esquema 2), con migración probada desde el esquema 1. La exportación incluye el perfil y acepta exportaciones viejas sin perfil.
4. **No se puede exportar sin confirmar el código de recuperación** (hay que escribir su último grupo). Una exportación sin código anotado es inútil.
5. **Guía de encuadre en vivo** (`lib/vision/framing.dart`):
   - indica los puntos del cuerpo que faltan;
   - detecta si estás de frente en un ejercicio lateral, o al revés, comparando el ancho de hombros con el largo del tronco (umbrales provisionales).
6. **Validación con grabaciones reales:**
   - El laboratorio graba series **solo como puntos del cuerpo** más el conteo real que dice el usuario, en el almacenamiento privado de la app.
   - Se copian a `test/fixtures/vision/`, y `fixtures_test.dart` reanaliza cada una y falla si el conteo no coincide.
   - Así, cualquier cambio futuro a la visión se mide contra tus series reales.

## Consecuencias

- **Las grabaciones contienen proporciones corporales.** No son imágenes, pero son datos personales: el repositorio debe ser **privado** si se sube a GitHub.
- **Para copiar grabaciones del emulador** (app en modo debug):
  ```bash
  adb exec-out run-as dev.gainzware.gainzware ls files/recordings
  adb exec-out run-as dev.gainzware.gainzware cat files/recordings/<archivo>.json > test/fixtures/vision/<archivo>.json
  ```
- **El código de recuperación no está protegido con biometría** todavía. Queda pendiente con el bloqueo de fotos y medidas (`local_auth`).
