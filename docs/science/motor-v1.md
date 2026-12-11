# Motor de decisiones v1: fundamento científico

Cada regla del motor (`lib/engine/`) se explica aquí:
- qué hace;
- de dónde salen sus números;
- qué tan fuerte es la evidencia;
- dónde falla.

Las citas completas están en `lib/engine/evidence.dart`. Las marcadas `verified: false` aún no se han comprobado contra la publicación original.

> El motor da recomendaciones educativas para una persona sana. No sustituye a un profesional de la salud.

---

## e1RM

**Qué hace:** estima tu 1RM (el peso máximo para una repetición) sin que tengas que probarlo.

| Decisión | Valor | Por qué | Evidencia |
|---|---|---|---|
| Fórmula | Epley: `carga × (1 + reps/30)` | Simple y muy usada; con pocas repeticiones da resultados casi idénticos a Brzycki | Práctica habitual |
| Reps al fallo | `reps + RIR` | Una serie de 8 con RIR 2 equivale a 10 al fallo | Zourdos 2016 |
| Límite | ≤10 reps al fallo | Por encima, la precisión de las fórmulas cae rápido | Reynolds 2006 |
| Sin RIR | Se asume RIR 0 y se marca "cota inferior" | Es más seguro subestimar que sobreestimar | Regla del motor |
| Combinación | Mejor serie de cada sesión, promedio con vida media de 14 días, ventana de 42 días | Una sola sesión es ruidosa; las viejas ya no reflejan tu fuerza | Regla del motor |
| Aislamiento | No se calcula | El 1RM de un curl o de una elevación lateral no tiene utilidad práctica | Regla del motor |

**Limitaciones:**
- El RIR que reportas puede estar mal calibrado; los principiantes suelen subestimar cuánto les queda.
- Más adelante, la calibración personal de RIR (comparar reps predichas contra reales) corregirá esto.

## Progresión

**Qué hace:** doble progresión autorregulada por RIR. Primero subes repeticiones dentro del rango; cuando todas las series llegan al tope con el esfuerzo objetivo, sube el peso.

| Regla | Condición | Acción |
|---|---|---|
| `calibrate` | Sin historial | Elegir un peso que permita el rango con el RIR objetivo |
| `add_reps` | Dentro del rango | Mismo peso, +1 rep sobre la serie más baja |
| `increase_load` | Todas las series en el tope, RIR ≥ objetivo − 1 | Siguiente peso disponible; reps predichas con Epley invertida |
| `extend_jump_too_big` | El siguiente peso daría menos reps que el mínimo | Seguir sumando reps con el peso actual |
| `extend_no_heavier_load` | No hay peso mayor disponible | Sumar reps (hasta 30) |
| `hold_effort_too_high` | Tope de reps, pero casi al fallo | Repetir hasta lograrlo con el RIR objetivo |
| `hold_after_bad_session` | 1 sesión bajo el rango | Repetir: un mal día no cambia el plan |
| `decrease_load` | 2 sesiones seguidas bajo el rango con el mismo peso | Bajar al peso anterior |

Fundamento:
- **Doble progresión:** práctica clásica de entrenamiento.
- **RIR como medida de esfuerzo:** Helms 2016, Zourdos 2016.
- **Extender el rango en vez de saltar:** la hipertrofia ocurre en un rango amplio de repeticiones (aprox. 6–30) si las series terminan cerca del fallo (Schoenfeld 2021; Refalo 2023).

**Por qué importa la predicción del salto:** con mancuernas de casa los pesos son discretos. Pasar de 10 a 12.5 kg es +25 %. Sin la predicción, el motor te mandaría a un peso con el que harías 3 repeticiones.

## Volumen

**Qué hace:** cuenta las series duras por músculo y semana.

| Decisión | Valor | Evidencia |
|---|---|---|
| Serie dura | RIR ≤ 4 (sin RIR se cuenta como dura) | Refalo 2023 |
| Músculo secundario | 0.5 series | Pelland 2024 (preprint, sin verificar) |
| Rango objetivo | 10–20 series/semana | Schoenfeld 2017; Baz-Valle 2022 (sin verificar) |

**Limitaciones:**
- El rango es un promedio poblacional. Más adelante, el motor debería ajustarlo según tu respuesta individual: si el e1RM se estanca con volumen alto, quizás necesitas recuperarte más y no hacer más series.

## Peso

**Qué hace:** separa tu peso real del ruido diario y mide el ritmo de cambio.

| Decisión | Valor | Por qué | Evidencia |
|---|---|---|---|
| Tendencia | Media móvil exponencial, α = 0.1 | El peso diario varía ±1 kg por agua y comida | Práctica habitual (Hacker's Diet) |
| Ritmo | Pendiente por mínimos cuadrados, 14 días, ≥8 pesajes | Un pesaje raro pesa poco en la pendiente | Estadística estándar |
| Ritmo objetivo | +0.25 a +0.5 % del peso por semana | Más rápido, una parte creciente es grasa | Iraki 2019 |

## Nutrición

**Qué hace:** estima tu gasto diario y fija calorías y proteína.

| Decisión | Valor | Evidencia |
|---|---|---|
| Gasto inicial | Mifflin-St Jeor × 1.55 | Mifflin 1990 (el factor de actividad es una suposición) |
| **TDEE adaptativo** | `kcal promedio − (kg/día × 7700)`, 21 días, ≥80 % de días registrados | Hall 2008 (7700 kcal/kg es una aproximación) |
| Superávit | `peso × ritmo objetivo × 7700 / 7` | Iraki 2019 |
| Proteína | 1.6–2.2 g/kg | Morton 2018 |

**Por qué el TDEE adaptativo es el "algoritmo que aprende":** las fórmulas se equivocan ±10–20 % de una persona a otra. El TDEE adaptativo usa tu comida real y tu báscula real, así que el error de la fórmula se corrige solo con cada semana de datos. Incluso el 7700 kcal/kg, que es impreciso, se compensa: si el número estuviera mal, la báscula lo delataría y el siguiente ciclo ajusta.

**Limitaciones:**
- Si no registras los días en que comes más (fiestas, comida fuera), el promedio queda sesgado hacia abajo. Por eso se exige un 80 % de días registrados.

---

## Récords

Código: `lib/engine/records.dart`.

- **Récord = serie no dominada:** ninguna serie anterior tuvo a la vez igual o más peso **y** igual o más repeticiones. Vale para aislamiento, donde no se calcula e1RM, y para peso corporal, donde solo cuentan las repeticiones. Es una definición del motor, sin fuente externa.
- **Frontera de récords:** el conjunto de tus series no dominadas, por ejemplo 8 kg × 12, 9 kg × 10 y 10 kg × 7. Resume tu fuerza en todo el rango de repeticiones sin fórmulas.
- **Historial de e1RM:** la mejor estimación de cada sesión con Epley, solo series de ≤10 repeticiones al fallo (mismas reglas que arriba).

## Calibración del RIR

Código: `lib/engine/rir_calibration.dart`.

- **Por qué:** los novatos estiman peor cuántas repeticiones les quedan, y la precisión mejora cerca del fallo y con la práctica (Zourdos 2016; Helms 2016). Un RIR mal estimado desvía el e1RM y la progresión.
- **Cómo:** una serie al fallo (RIR 0, ≤10 reps) da tu e1RM real de esos días. Con Epley al revés se predicen las repeticiones al fallo de tus otras series del mismo ejercicio, a ≤7 días (`rirCalibrationPairDays`), y se comparan con lo que anotaste (reps + RIR).
- **Sesgo** = media de esa diferencia. Solo se informa con ≥5 pares (`rirCalibrationMinPairs`) en las últimas 6 semanas (`rirCalibrationWindowDays`), y por debajo de ±0,5 se considera preciso.
- **Limitaciones:**
  - la fatiga entre series hace que la serie al fallo rinda un poco menos, lo que puede inflar un poco el sesgo;
  - Epley pierde precisión fuera de 1–15 repeticiones, así que esos pares se descartan.

  Todos los umbrales son una **suposición del motor**.
- **Uso:** por ahora es informativo (Progreso). Aplicarlo de forma automática al e1RM queda para cuando haya datos reales que lo validen.
- **Seguridad:** las series al fallo se sugieren solo en la última serie de un **aislamiento**, donde el riesgo técnico es bajo.

## Ajuste calórico por tu ritmo real

Código: `calorieAdjustment` en `lib/engine/nutrition.dart`.

- Solo actúa si el ritmo de los últimos 14 días está **fuera** de 0,25–0,5 %/sem.
- **Ajuste** = (ritmo objetivo − ritmo real) × peso × 7700 kcal/kg ÷ 7 días (Hall 2008).
- Se redondea a 50 kcal (`calorieStepKcal`) y se limita a ±300 kcal (`maxCalorieAdjustmentKcal`). Los cambios pequeños y revisados cada 2 semanas evitan pasarse de largo: **suposición del motor**.
- La app lo muestra como sugerencia con su porqué y no cambia tu objetivo por su cuenta. Si registras tu comida, el TDEE adaptativo ya corrige el objetivo con tus datos.

## Pendiente para v2

- **Descargas:** hechas en `planificacion.md` (bloques por nivel + descarga anticipada por caída del e1RM). Pendiente: usar el sueño medido (Galaxy Fit 3 → Health Connect) y la adherencia.
- **Días de descanso adaptativos** (más allá de los días que eliges en el plan).
- **Récords por repeticiones** en ejercicios de aislamiento.
