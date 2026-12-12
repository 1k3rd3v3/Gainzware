# Estadísticas del progreso (ADR 0015)

Código: `lib/engine/analytics.dart`. Pantalla: Progreso, en `lib/features/progress/`.

## Tendencia y previsión

Una recta de mínimos cuadrados sobre los datos de las últimas 8 semanas (`trendWindowDays` = 56). Se aplica a dos series:
- el mejor e1RM de cada sesión de un multiarticular (Epley con repeticiones + RIR, ≤10 repeticiones al fallo, igual que `motor-v1.md`);
- la tendencia del peso corporal (la media móvil exponencial de `bodyweight.dart`).

| Constante | Valor | Por qué |
|---|---|---|
| `trendWindowDays` | 56 | Más atrás, la progresión deja de ser lineal (sobre todo en principiantes). **Suposición del motor** |
| `forecastDays` | 28 | Un bloque, más o menos. Extrapolar una recta más lejos es poco fiable. **Suposición del motor** |
| `minTrendPoints` / `minTrendSpanDays` | 4 / 14 | Con menos datos, la pendiente es casi ruido. **Suposición del motor** |

- **Intervalo de predicción al 95 %:** `t · s · √(1 + 1/n + (x − x̄)² / Sxx)`, donde `s` es el error típico de los residuos y `t` es la t de Student con n − 2 grados de libertad (`tCritical95`, tabla estándar).
  - Se ensancha con datos ruidosos, con pocos datos y cuanto más lejos predices.
  - Es la fórmula clásica de la regresión lineal y supone residuos independientes y normales. Con datos de entrenamiento esa suposición se cumple solo a medias, así que el intervalo es orientativo.
- **R²:** qué parte de la variación explica la recta. Se muestra como "constancia de la tendencia".
- **Límite:** la ganancia de fuerza se desacelera con el tiempo y una recta no lo capta. Por eso el horizonte es corto y la UI dice "guía, no promesa".

## Forma y fatiga (modelo de Banister)

El modelo de impulso-respuesta (Banister y col. 1975, *sin verificar*) supone que cada sesión produce dos efectos:
- uno positivo y lento, el fitness;
- uno negativo y rápido, la fatiga.

Funciona como una cuenta con dos ritmos: lo que ahorras (fitness) tarda en acumularse y en perderse, y lo que gastas (fatiga) se recupera rápido.

- **Carga diaria:** las series duras (RIR ≤4), cada una ponderada por su esfuerzo (`setLoad`): RIR 0 = 1.0 … RIR 4 = 0.6, y RIR desconocido = 2. La ponderación es una **suposición del motor**, coherente con que la cercanía al fallo importa (Refalo 2023).
- **Fitness:** media exponencial con constante de 42 días (`fitnessTauDays`).
- **Fatiga:** media exponencial con constante de 7 días (`fatigueTauDays`). Son las constantes clásicas del modelo en resistencia; **para fuerza e hipertrofia no hay constantes validadas**.
- **Arranque:** las dos medias empiezan el primer día con datos con tu carga media de las primeras 4 semanas (`seedDays`), no en cero. Si empezaran en cero, el fitness, que es lento, tardaría meses en "alcanzar" a la fatiga, y cualquiera que empieza parecería sobrecargado. Es un sesgo de arranque conocido del modelo; la prueba "3 sesiones por semana constantes → productivo" lo vigila.
- **Cómo llegas hoy:** la forma se calcula con los valores de ayer, como en el modelo original. La sesión de hoy aún no cuenta.
- **Forma relativa:** (fitness − fatiga) / fitness. Con 3 sesiones semanales constantes oscila entre ~−20 % (el día después de entrenar) y ~+10 %, y esa banda es "productivo". Estos cortes son una **suposición del motor**:

  | Forma | Estado |
  |---|---|
  | > +15 % | Fresco |
  | −25…+15 % | Productivo |
  | −45…−25 % | Cargado |
  | < −45 % | Muy cargado |

- **Uso:** describir la tendencia de tu carga, no decidir por sí solo. La descarga la sigue decidiendo `deloadSignal` con tu rendimiento real (`planificacion.md`).

## Fatiga por músculo (mapa corporal)

- Cada serie dura suma su `setLoad` al músculo principal y la mitad a los secundarios.
- Esa carga decae a la mitad cada 24 h (`muscleHalfLifeHours`): a las 72 h queda ~12 %. Encaja con que la recuperación del rendimiento y la síntesis de proteína tras una sesión dura suelen rondar 48–72 h. La vida media exacta es una **suposición del motor**.
- Se normaliza con `muscleFullLoadSets` = 6 series (100 % = "muy cargado"). **Suposición del motor.**
- El mapa es una figura esquemática para leer de un vistazo. No es anatomía exacta.

## Historial de volumen y récords

- **Mapa de calor:** series duras por músculo de las últimas 8 semanas, con el mismo conteo que `volume.dart`.
  - El color sigue la prioridad: naranja = Crecer, violeta = Mantener, gris = Mínimo.
  - El relleno es proporcional a tu objetivo de la semana (ADR 0014). Borde blanco = objetivo cumplido.
- **Récords en 30 días:** series que superan tu mejor marca (más peso, o más repeticiones con ese peso; `records.dart`). La primera serie de cada ejercicio no cuenta.
