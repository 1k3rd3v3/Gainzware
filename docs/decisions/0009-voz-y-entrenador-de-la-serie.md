# 0009 — Voz durante la serie y entrenador según el momento de la serie

- **Estado:** aceptada
- **Fecha:** 2026-12-11

## Contexto

Con la visión dentro de la sesión (ADR 0008), la app contaba repeticiones y avisaba por vibración. Faltaban tres cosas:

- **la voz**, para no tener que mirar la pantalla en mitad de una serie;
- **correcciones más útiles**, que dependan del momento de la serie (no es lo mismo la primera repetición que la décima, ni la primera serie que la última);
- **medir más que el ángulo**: velocidad, estabilidad y recorrido, y que cada ejercicio declare qué vigilar.

## Opciones

### Voz

| Opción | A favor | En contra |
|---|---|---|
| Paquete `flutter_tts` | Rápido de integrar | Otra dependencia para 2 funciones (hablar y callar) |
| **Canal nativo con `TextToSpeech` de Android** | Sin dependencias; mismo patrón que la pantalla encendida (ADR 0008); control del audio | ~100 líneas de Kotlin, solo Android |
| Audios grabados | Voz natural | Habría que grabar cada número y cada mensaje; no escala con la biblioteca |

### Dónde vive la lógica

| Opción | En contra |
|---|---|
| En el widget de la cámara | No se puede probar sin cámara |
| **Clase pura en `lib/vision/` (`SetCoach`)** | — (se prueba con repeticiones sintéticas) |

## Decisión

- **Voz:** `TextToSpeech` de Android por el canal `gainzware/voice`.
  - Pide al sistema que **baje la música** mientras habla (`AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK`) en lugar de pausarla.
  - Si el teléfono no tiene voz en español, la app lo dice en pantalla y sigue con la vibración.
  - Se activa o desactiva desde la cámara o desde Ajustes, y se recuerda.
  - En el manifiesto se añade la consulta `TTS_SERVICE` (Android 11+ la exige para ver el motor de voz). No hace falta ningún permiso nuevo.
- **`SetCoach`** (Dart puro) decide qué decir:
  - al empezar, según qué serie es y lo que pasó en la anterior;
  - en cada repetición, el número y como mucho una corrección, por prioridad y sin repetir la misma frase en reps seguidas;
  - al guardar, un resumen con **una** corrección para la siguiente serie.

  El orden y las constantes están en `docs/science/vision-coach.md`.
- **Métricas nuevas por repetición:** atasco (pausa a mitad de la subida) y desvío de un punto de estabilidad.
- **Cada ficha puede declarar `vision.stability`**: qué punto vigilar, cuánto desvío se tolera y la frase corta para decirlo. Sigue el principio "los ejercicios son datos, no código".
- **El análisis no se guarda en la base.** Vive en memoria durante la sesión: son métricas de una visión sin validar y no deben mezclarse con el historial (que es la fuente de verdad del motor). Se reconsidera cuando haya validación con videos.
- **Biblioteca:**
  - visión en 7 ejercicios que no la tenían;
  - estabilidad en 35;
  - 10 ejercicios nuevos (54 en total), entre ellos el primer curl femoral (patrón `kneeFlexion`), que faltaba en casa;
  - patrón `shoulderFlexion`, contacto de figura `chest` (boca abajo) y carga `betweenFeet`.
- **Descartado: fondos en banco.** Llevan el hombro a extensión con rotación interna bajo carga; la flexión cerrada trabaja el tríceps con menos riesgo.

## Consecuencias

- La voz y la bajada de la música solo se pueden comprobar en un teléfono real o en el emulador con la voz en español instalada.
- Todas las correcciones dependen de umbrales provisionales: pueden dar avisos falsos hasta calibrarlos con grabaciones propias.
- El RIR por velocidad sigue sin validar (ADR 0008) y se dice como "te quedan unas N", nunca como una medición.
- Si se cierra la app, el análisis de las series de ese día se pierde. Las series sí quedan guardadas.
