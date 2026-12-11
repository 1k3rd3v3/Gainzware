# Planificación: fundamento de cada regla y constante

Código: `lib/engine/planning.dart` (motor) y `lib/library/planner.dart` (generador).
Las citas marcadas *sin verificar* no se han comprobado contra la publicación original.

Principio general: **con el volumen igualado, ni la frecuencia ni la periodización cambian mucho la hipertrofia** (Schoenfeld 2019, *sin verificar*; Moesgaard 2022, *sin verificar*). Lo que manda es:
- el volumen semanal (Schoenfeld 2017);
- el esfuerzo cerca del fallo (Refalo 2023);
- la progresión;
- **la constancia**.

Por eso el plan se elige a partir de los días que puedes cumplir, y la planificación sirve sobre todo para gestionar la fatiga, no para "periodizar" con fines mágicos.

## Nivel

| Constante | Novato | Intermedio | Avanzado | Fundamento |
|---|---|---|---|---|
| `setFactor` | 0.75 | 1.0 | 1.25 | Los novatos progresan con menos volumen. Más volumen da más hipertrofia con rendimientos decrecientes (Schoenfeld 2017); un avanzado necesita más estímulo. Factores redondos: **suposición del motor**. |
| `rirCompound` | 3 | 2 | 1 | Más margen mientras se aprende la técnica. La hipertrofia es similar entre 0 y ~3 RIR (Refalo 2023); el riesgo técnico no lo es. |
| `rirIsolation` | 2 | 1 | 0 | El aislamiento tiene menos riesgo técnico, así que puede ir más cerca del fallo. |
| `blockWeeks` | 7 | 6 | 5 | Consenso Delphi: descargar cada **4–6 semanas** (Bell 2023, *sin verificar*). Las semanas cuentan la descarga, así que 5–6 caen dentro de ese rango. Al novato se le dan 6 semanas duras + 1 de descarga porque acumula menos fatiga absoluta: **suposición del motor**. |

`minSetsPerExercise = 2` y `maxSetsPerExercise = 5`. Por encima de ~8–10 series por músculo y sesión, cada serie aporta menos (Pelland 2024, preprint, *sin verificar*). Con 5 series por ejercicio y varios ejercicios por músculo, el límite por sesión se respeta. Con menos de 2, el ejercicio casi no aporta.

## Bloque (mesociclo)

- **Semana 1: `firstWeekRirShift = +1`.** Ajustar pesos con margen después de la descarga o al empezar. Es práctica habitual; el número es una **suposición del motor**.
- **Última semana dura: `lastHardWeekRirShift = −1`.** Acumular estímulo justo antes de descargar. **Suposición del motor.**
- **Descarga: `deloadSetFactor = 0.5`, `deloadRirShift = +2`, mismo peso.** Bell 2023 (*sin verificar*) describe la descarga como bajar el volumen y/o el esfuerzo durante ~1 semana. Mantener el peso conserva la práctica con cargas reales.
- **Las semanas se cuentan por lunes.** Se redondea, no se trunca: con el cambio de horario una semana local puede medir 6.96 días (hay test).

### Descarga anticipada

- `e1rmDropPct = 5` % en `deloadLookbackDays = 21`. El error de estimar el e1RM con RIR ronda ±1 repetición, es decir ±3 %. Pedir una caída mayor evita falsas alarmas.
- `fallingExercisesForDeload = 2`. Si cae un solo ejercicio, puede ser un mal día o la técnica. Si caen varios a la vez, apunta a fatiga sistémica.
- El e1RM usa la media ponderada por fecha de `currentE1rm` (motor v1). Es una señal **conservadora**: tarda en reaccionar, a cambio de pocas falsas alarmas.

Todo esto es una **suposición del motor** que se revisará con tus datos.

## Disposición del día

- Puntuación = (sueño − 3) + (energía − 3) + (agujetas − 3), cada uno de 1 a 5.
- **Día bajo (≤ −2): +1 RIR con el mismo peso.** Con tus mancuernas (pasos de 1 kg sobre 5–11 kg, es decir 10–20 %), bajar un 3–5 % la carga **no es posible**. Por eso se ajusta el esfuerzo, no el peso. La autorregulación por RIR está en Helms 2016.
- **Día alto (≥ +2):** se sugiere una repetición más dentro del mismo RIR; no se cambia la prescripción.
- **Articulaciones ≤ 2:** aviso; elegir variantes sin dolor.
- Cuando llegue Health Connect, el sueño medido podrá sustituir al que anotas tú.

## Calentamiento

Escalones de aproximación (práctica habitual de entrenadores):
- con ≤ 6 reps de trabajo: 45 % × 8, 65 % × 4, 80 % × 2, 90 % × 1;
- en otro caso: 50 % × 8, 75 % × 3.

Se redondean **hacia abajo** a tus pesos reales y se omiten los repetidos. Solo se aplican a los multiarticulares con carga.

## Rotación de rutinas

- La rutina que toca = sesiones hechas desde el inicio del bloque, módulo el número de rutinas.
- Sigue a tus **sesiones reales**, no al calendario: si faltas un día, no te saltas ninguna rutina.
- Mientras entrenas, "hoy" sigue siendo la misma rutina aunque ya hayas guardado series.

## Generador de rutinas

1. Primero se colocan los ejercicios de la plantilla que puedes hacer con tu equipo.
2. Después, cada ejercicio que no puedes hacer se cambia por el sustituto con más puntos:
   - mismo patrón: +4;
   - cada músculo principal compartido: +2;
   - mismo tipo (multiarticular o aislamiento): +1;
   - ya usado en otro día: −1.5.

   Un sustituto **debe** compartir un músculo principal y además el patrón o el tipo.
3. Si no hay sustituto digno, sus series se suman al ejercicio del mismo patrón de ese día (máximo 5).
4. Se hace en dos pasadas para evitar el "efecto dominó" (hay test).

Los puntos son una **suposición del motor**: ordenan los candidatos, no miden nada fisiológico.

## Descanso

Código: `lib/engine/rest.dart`.

- **Multiarticulares: `restCompound` = 2:30 min.** Con descansos de 3 min frente a 1 min, Schoenfeld 2016 (*sin verificar*) encontró más fuerza e hipertrofia. El mecanismo propuesto: con poco descanso caen las repeticiones de las series siguientes y, con ellas, el volumen efectivo. Se elige 2:30 dentro del rango habitual de 2–3 min: **suposición del motor**.
- **Aislamiento: `restIsolation` = 1:30 min.** Implica menos masa muscular y menos fatiga sistémica. **Suposición del motor.**
- Es un **objetivo, no una orden**: al llegar, el teléfono vibra; puedes empezar antes o después.

## Gimnasio

Código: constantes `gym*` en `lib/engine/progression.dart`.

- **Mancuernas fijas de 2 a 50 kg, de 2 en 2.** Es lo típico de un gimnasio comercial, pero no se conoce el tuyo: **suposición del motor**. Se cambiará cuando registres el gimnasio real.
- **Barra olímpica de 20 kg con discos desde 1,25 kg:** saltos de 2,5 kg hasta 200 kg.
- **Sin máquinas por ahora** (CLAUDE.md: su detección queda para después). Las divisiones siguen usando sus ejercicios; con más equipo, el generador sustituye menos.
