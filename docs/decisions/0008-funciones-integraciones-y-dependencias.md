# 0008 — Funciones de seguimiento, integraciones y dependencias nuevas

- **Estado:** aceptada
- **Fecha:** 2026-12-11

## Contexto

Tras el rediseño (ADR 0007), se revisó la app y se acordó una lista de mejoras: corregir series, respaldo, descanso, récords, calibración del RIR, ajuste calórico, gimnasio, resumen semanal, comida rápida, medidas y fotos, Health Connect, avisos y visión dentro de la sesión. Varias necesitan permisos o dependencias nuevas. Este ADR las justifica.

Se descartaron a propósito, porque chocan con principios del proyecto:
- **puntuación diaria opaca**: contradice "toda recomendación es explicable";
- **chat con IA**: sacaría datos de salud del teléfono;
- **rachas**: presionan a entrenar con dolor; la adherencia semanal mide lo mismo.

## Decisiones

### Sin dependencias (código propio)

- **Pantalla encendida durante la sesión:** canal nativo de 15 líneas (`FLAG_KEEP_SCREEN_ON`) en lugar de `wakelock_plus`. No pide permisos y solo afecta a la ventana de la app.
- **Vibración:** `HapticFeedback`, que viene con Flutter.
- **Peticiones a Open Food Facts:** el `HttpClient` de Dart en lugar del paquete `http`.
- **Limpiar fotos (quitar EXIF):** volver a codificarlas a PNG con `dart:ui`, en lugar de un paquete de imágenes.

### Dependencias nuevas

Todas con versión exacta y al menos ~2 semanas publicadas, revisadas en pub.dev el 2026-12-11.

| Paquete | Versión | Para qué | Alternativa descartada |
|---|---|---|---|
| `google_mlkit_barcode_scanning` | 1.0.3 | Leer códigos de barras con la cámara | `mobile_scanner`: otra cámara; ML Kit ya se usa para la pose |
| `local_auth` | 3.0.2 (la 3.0.3 salió el día anterior) | Huella o PIN antes de medidas y fotos | Contraseña propia: más débil y otra cosa que recordar |
| `image_picker` | 1.2.4 | Tomar o elegir fotos de progreso | `camera`: habría que construir la interfaz de foto |
| `health` | 14.0.0 | Leer sueño, pulso en reposo y peso de Health Connect | Bluetooth directo: prohibido por CLAUDE.md |
| `flutter_local_notifications` | 23.0.4 | Aviso "hoy toca entrenar" | Push con servidor: no hay backend en el MVP |
| `timezone` + `flutter_timezone` | 0.11.2 + 5.1.1 | Programar los avisos en la zona horaria del teléfono | UTC fijo: fallaría con el cambio de horario |

### Cambios en Android

- `MainActivity` extiende `FlutterFragmentActivity` (lo piden `local_auth` y `health`).
- `minSdk` = 26 (Android 8) y `compileSdk` = 37 (Health Connect). El Motorola usa Android 15.
- Desugaring de Java activado (lo pide `flutter_local_notifications`).
- **Permisos nuevos:**
  - `INTERNET`: solo para Open Food Facts;
  - `USE_BIOMETRIC`;
  - `health.READ_SLEEP`, `READ_RESTING_HEART_RATE` y `READ_WEIGHT`: **solo lectura**;
  - `RECEIVE_BOOT_COMPLETED`: reprogramar los avisos tras reiniciar.
- Sin alarmas exactas: los avisos admiten unos minutos de retraso.

### Datos

- **Esquema 4:** equipo del gimnasio y lugar actual en el perfil.
- **Esquema 5:** tablas `body_measurements` y `progress_photos`.
- **Las fotos no entran en la exportación** (pesarían megas). Las medidas sí. Si el teléfono se borra, las fotos se pierden: es un compromiso aceptado y conocido.
- **Exportaciones antiguas:** se completan con valores por defecto (en casa, sin gimnasio).

### Privacidad

- **Open Food Facts:** solo se envía el número del código de barras. El User-Agent es genérico y no lleva datos de contacto.
- **Health Connect:** solo lectura. Al desconectar se revocan los permisos (CLAUDE.md).
- **Fotos:** sin metadatos, dentro de la base cifrada y detrás de huella o PIN. Si el teléfono no tiene bloqueo de pantalla, la pantalla no se abre: se pide configurarlo.

### Visión en la sesión

- La cámara se abre **dentro de la sesión** y rellena las repeticiones; el laboratorio queda para validar.
- **Avisos por vibración** (sin voz, para no añadir un paquete de texto a voz): un toque por repetición y uno fuerte si hay un fallo o una bajada de menos de 1 s.
- **RIR estimado por pérdida de velocidad:** se muestra siempre como estimación con margen ±1 y marcada "sin validar". El estudio de referencia mide la velocidad lineal de la barra; aquí se mide la velocidad angular de una articulación. Nunca sustituye al RIR que anotas.

## Consecuencias

- Más superficie de permisos: cada uno está explicado en el manifiesto.
- **Sin verificar en hardware real:**
  - el lector de códigos de barras;
  - Health Connect (no hay Galaxy Fit en el emulador);
  - el bloqueo biométrico;
  - los avisos programados.

  El Motorola no admite instalación desde el ordenador; se probará en el emulador en lo posible.
- **Pendiente:** calibrar el RIR estimado con tus RIR anotados (guardar pares) cuando haya grabaciones reales; y las máquinas del gimnasio.
