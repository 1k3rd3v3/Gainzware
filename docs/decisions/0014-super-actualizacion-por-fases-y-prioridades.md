# 0014 · Super actualización por fases; fase 1: plan por prioridades

Fecha: 2026-12-11 · Estado: aceptada

## Contexto

El usuario pidió una "super actualización":
- rediseño completo, con un acento que pueda elegir;
- visión más técnica;
- mejores estadísticas y gráficas;
- un modelo que maximice las ganancias con ciencia;
- planificación más estratégica y personalizable, con prioridades musculares y sobrecarga progresiva.

Hacerlo todo en una sola versión no se podría revisar. Si algo fallara, no sabríamos qué cambio lo rompió.

Investigación de apps líderes en 2026:
- Alpha Progression: objetivos de volumen por músculo y periodización.
- RP Hypertrophy: autorregula el volumen con bombeo, agujetas y rendimiento.
- Boostcamp Pro: mapas de volumen por músculo.

Ninguna de las tres combina visión on-device con el motor. Lo común en las mejores es el volumen por músculo que se adapta a la respuesta del usuario.

## Opciones

1. **Todo junto (v2.0).** Un único salto grande, imposible de probar por partes.
2. **Por fases, una versión cada una, en el orden de prioridades del producto (CLAUDE.md).**

## Decisión

Opción 2. Orden acordado con el usuario:

| Fase | Versión | Contenido |
|---|---|---|
| 1 | 1.3.0 | **Motor y plan:** prioridades por músculo, plan generado a partir de ellas, volumen que progresa en el bloque, feedback por músculo, tiempo por sesión, molestias, favoritos y vetados, objetivo de peso visible en el plan |
| 2 | 1.4.0 | **Estadísticas y gráficas:** tendencias con previsión, mapa muscular, modelo de fatiga |
| 3 | 1.5.0 | **Visión técnica:** métricas por repetición, puntuación de técnica, simetría, trayectorias |
| 4 | 1.6.0 | **Rediseño:** técnico, científico y tecnológico, en tonos fríos con composición acogedora, más selector de acento en Ajustes |

El usuario rechazó explícitamente un estilo "acogedor" en los colores. Quiere un aspecto técnico y científico en tonos fríos; lo acogedor queda solo en la composición (espacios, jerarquía, ritmo).

### Fase 1, en detalle

- **Prioridad por músculo en 3 niveles:**
  - **Crecer:** volumen que sube durante el bloque.
  - **Mantener:** dosis de mantenimiento.
  - **Mínimo:** sin trabajo directo; basta el indirecto.

  Especializar es, sobre todo, decidir qué no se prioriza. Por eso se avisa si hay demasiados músculos en Crecer para el tiempo disponible.
- **Generador en tres pasos:**
  1. plantilla, sustitutos y nivel (como antes);
  2. favoritos, vetados y molestias articulares;
  3. equilibrio del volumen hacia la prioridad de cada músculo y recorte al tiempo por sesión.

  Todo es determinista y explicado.
- **Sobrecarga en dos ejes:**
  - carga y repeticiones con doble progresión (sin cambios);
  - series semanales de los músculos en Crecer: +1 por semana por defecto, ajustadas con el feedback y siempre dentro del rango del nivel.

  La descarga sigue igual.
- **Feedback de 3 toques por músculo al terminar la sesión:** bombeo, recuperación desde la sesión anterior y rendimiento. Se guarda en una tabla nueva (esquema 6) y decide +2…−2 series para la semana siguiente.
- **Datos personales** (prioridades, molestias, favoritos): viven en la base cifrada, nunca en el repo.

## Consecuencias

- Esquema 6 de la base:
  - columnas nuevas en `training_plan` (prioridades, minutos, molestias, favoritos, vetados);
  - tabla nueva `muscle_feedback`.

  La migración solo añade; no borra nada.
- Las reglas del feedback y los rangos por nivel de prioridad se basan en la dosis-respuesta del volumen y en estudios de mantenimiento. Las cifras exactas son suposiciones del motor y están marcadas así en `docs/science/planificacion.md`.
- El método RP se cita como práctica de entrenadores, no como evidencia experimental.
- Las fases 2 a 4 quedan pendientes, cada una con su ADR.
