# Entrenador de la serie: qué se mide y por qué

Fundamento de `lib/vision/set_coach.dart` y de las métricas nuevas de `lib/vision/rep_analyzer.dart` (ADR 0009).

**Todo lo de este documento es provisional.** Ningún umbral se ha calibrado todavía con videos propios anotados a mano (`test/fixtures/vision/` sigue vacío). Donde dice **SUPOSICIÓN DEL MOTOR** es una regla práctica razonable, no un resultado de un estudio.

## Qué se mide en cada repetición

| Métrica | Cómo | Para qué |
|---|---|---|
| Recorrido | Ángulo de inicio − ángulo de giro, frente al recorrido de la ficha (`rest_deg` → `turn_deg`) | Detectar repeticiones parciales y el recorrido que se acorta con la fatiga |
| Bajada | Tiempo de la fase excéntrica | Detectar bajadas sin control (< 1 s) |
| Velocidad | Grados por segundo en la fase de esfuerzo; pérdida frente a la mejor de las 2 primeras | Estimar cuánto falta para el fallo |
| Atasco | Pausa a mitad de la subida | Señal de que quedan pocas repeticiones |
| Estabilidad | Desvío horizontal de un punto (por ejercicio), en % del tronco | Detectar balanceo, codos que se mueven o trayectorias que se desvían |

## Constantes

| Constante | Valor | Fundamento |
|---|---|---|
| `partialRom` | 80 % del recorrido objetivo | SUPOSICIÓN DEL MOTOR. Margen para la imprecisión de la pose (±10° según el criterio de éxito) sobre recorridos de 70–110°. |
| `shorteningRom` | 85 % del recorrido de las 2 primeras, desde la 4.ª repetición | SUPOSICIÓN DEL MOTOR. Con la fatiga, el recorrido tiende a acortarse; se compara contigo mismo en la serie, no con la ficha. |
| `minEccentric` | 1 s | Ya documentado en `lib/vision/feedback.dart`: práctica habitual de entrenadores. |
| `stallBand` / `stallMin` | 4 % del recorrido durante ≥ 0,3 s, entre el 15 % y el 85 % del recorrido | SUPOSICIÓN DEL MOTOR. Una repetición cercana al fallo se frena a mitad (punto de atasco); en los extremos una pausa es normal y se excluye. |
| `minStabilityCoverage` | 60 % de los fotogramas | Con menos, el desvío depende de qué fotogramas se perdieron. |
| `max_drift_pct` (por ficha) | 10–35 % del tronco | SUPOSICIÓN DEL MOTOR, por ejercicio. Más estricto donde el punto debería estar quieto (codo en curls: 10–15 %) y más laxo donde la trayectoria natural se curva (press de banca: 30–35 %). |
| `patternShare` | ≥ 1/3 de las repeticiones y al menos 2 | SUPOSICIÓN DEL MOTOR. Un error aislado puede ser ruido de la pose; repetido es un patrón que merece la corrección de la siguiente serie. |
| `faultRepeatGap` / `cueRepeatGap` | 2 y 3 repeticiones | SUPOSICIÓN DEL MOTOR. Repetir la misma frase en cada repetición satura y se deja de escuchar. |

## Velocidad y RIR

- La pérdida de velocidad dentro de una serie se relaciona con las repeticiones que quedan (Sánchez-Medina y González-Badillo, 2011, **sin verificar**). Se reutiliza `velocityRirEstimate` del motor (`docs/science/motor-v1.md`).
- **Límite importante:** el estudio mide la velocidad lineal de la barra; aquí se mide la velocidad angular de una articulación con una cámara a ~30 fps. Por eso el RIR estimado se muestra con margen ±1, se marca "sin validar" y **nunca sustituye al RIR que anotas**.
- Pérdidas de velocidad altas dentro de la serie se asocian a más fatiga sin más hipertrofia en algunos estudios (Pareja-Blanco et al., 2017, Scand J Med Sci Sports 27(7):724-735, **sin verificar**). La app no corta la serie por velocidad: solo avisa una vez cuando el RIR estimado llega a tu objetivo.

## Qué se dice y cuándo ("según la serie")

1. **Al empezar**, cuando ya estás encuadrado:
   - serie 1: la primera clave de técnica de la ficha;
   - series siguientes: la corrección que dejó la serie anterior, si hubo un patrón;
   - última serie de un aislamiento: permiso para llegar al fallo (alimenta la calibración del RIR).
2. **En cada repetición:** siempre el número. Como mucho una corrección, por prioridad:
   1. fallo de técnica de la ficha (seguridad primero);
   2. repetición parcial;
   3. recorrido que se acorta frente a las primeras;
   4. estabilidad;
   5. bajada demasiado rápida;
   6. atasco (una vez por serie);
   7. "te quedan unas N" por pérdida de velocidad (una vez por serie).

   En pantalla se muestra el problema aunque no se diga, y un fallo vibra fuerte.
3. **Al guardar la serie:** el resumen y **una sola** corrección para la siguiente. Se elige con el mismo orden (técnica, recorrido, estabilidad, tempo). Si no hay ningún patrón y la velocidad apenas bajó, sugiere hacer más repeticiones; si no hay nada que corregir, lo dice.

Una sola corrección cada vez: dar varias a la vez dificulta aplicarlas. Es práctica habitual de entrenadores, no un resultado medido aquí.

## Lo que no se puede medir

- **Espalda redondeada:** el modelo de pose no tiene puntos en la columna.
- **Valgo de rodilla con la cámara de perfil:** necesita la vista frontal, y el ángulo cambia con la profundidad.
- **Balanceo en las elevaciones laterales:** de frente casi no se ve (ya documentado en la ficha).
- **Zancada lateral, aperturas, encogimientos y pantorrillas:** su movimiento no cambia un ángulo medible desde una sola cámara.
