# Biblioteca de ejercicios

Cada ejercicio es un archivo `assets/exercises/<id>.yaml`. **Agregar un ejercicio es escribir datos, no código**: el motor, la visión y la interfaz leen estas fichas.

El lector (`lib/library/exercise.dart`) es estricto:
- una clave mal escrita, un músculo inexistente o un fallo de visión sin su fallo de técnica correspondiente producen un error que indica el archivo y el campo exactos;
- `flutter test test/library` valida toda la biblioteca.

## Campos

| Campo | Obligatorio | Qué es |
|---|---|---|
| `id` | sí | snake_case, igual al nombre del archivo |
| `name`, `aliases` | sí / no | Nombre en español y otros nombres comunes |
| `equipment` | no | `dumbbells`, `flatBench`, `inclineBench`, `step`, `barbell`, `squatRack`, `pullUpBar` (vacío = peso corporal) |
| `loading` | sí | `pair` (par de mancuernas), `single` (una con todos los discos), `bodyweight` o `barbell` (barra del gimnasio) |
| `pattern` | sí | Patrón de movimiento (ver `MovementPattern`) |
| `compound`, `unilateral` | sí | Multiarticular (solo estos tienen e1RM) / a una pierna o un brazo |
| `muscles.primary` / `.secondary` | sí / no | Nombres de `Muscle` en el motor; el secundario cuenta 0.5 series |
| `biomechanics.joint_actions` | sí | Qué hace cada articulación |
| `biomechanics.resistance_profile` | sí | Dónde es más difícil el ejercicio en el recorrido |
| `prescription.rep_range`, `.target_rir` | sí | Rango por defecto para la progresión |
| `technique.setup` / `.execution` / `.cues` | sí | Pasos y señales cortas |
| `technique.common_faults` | sí | Cada uno con `id`, `description`, `risk` y `correction` |
| `vision` | no | Configuración para la cámara (ver abajo); sin él, la visión no soporta el ejercicio |
| `figure` | sí | Figura animada de la guía de técnica (ver abajo) |
| `harder` / `easier` | no | Variantes (deben existir en la biblioteca) |
| `sources` | no | `{citation, verified}`; se empieza con `verified: false` hasta comprobarla |
| `evidence_note` | sí | Qué tan fuerte es la evidencia y qué limitaciones hay |

## Visión

```yaml
vision:
  camera_view: lateral            # lateral | frontal
  rep: {angle: elbow, rest_deg: 160, turn_deg: 55, concentric: toTurn}
  faults:
    - {id: partial_rom, phase: turn, angle: elbow, when: above, deg: 75, message: Sube un poco más.}
  stability: {point: elbow, max_drift_pct: 15, message: "Codo quieto; que no se vaya adelante."}
  thresholds_provisional: true
```

- **Repetición:** el ángulo sale de `rest_deg`, llega a `turn_deg` y vuelve. Sirve en cualquier dirección.
- **Ángulos medibles:** `elbow`, `shoulderFlexion`, `shoulderAbduction`, `hip`, `knee` y `trunkLean`. El modelo de pose no tiene puntos en la columna, así que **la espalda redondeada no se puede medir**.
- **Fases:**
  - `turn`: en el punto de giro;
  - `rest`: en la posición de inicio y fin;
  - `whole`: en cualquier momento de la repetición.
- **Estabilidad (opcional):** un punto que debería moverse poco en horizontal durante la repetición: `shoulder`, `elbow`, `wrist`, `hip`, `knee` o `ankle`. El desvío se mide en % del largo del tronco (hombro–cadera), así no depende de la distancia a la cámara. `message` se dice en voz alta, así que debe ser corto. Ejemplos: el codo en un curl, la muñeca (la barra) en una sentadilla, la cadera en una dominada.
- **Lo que se mide en todos, sin configurarlo:** recorrido de cada repetición frente al objetivo, duración de la bajada, pérdida de velocidad y atascos. Detalle en `docs/science/vision-coach.md`.
- **Umbrales provisionales:** todos los umbrales son estimaciones biomecánicas iniciales. Pasan a `thresholds_provisional: false` solo después de calibrarlos con videos propios anotados a mano (criterio de éxito en CLAUDE.md).

## Figura animada

Cada ejercicio declara cómo se ve, con ángulos de articulación (ADR 0007). La app genera un maniquí 3D en vista de tres cuartos y lo anima entre las dos poses con tempo: la fase concéntrica dura 1 s y la excéntrica 2 s.

```yaml
figure:
  support: bench            # floor | bench | inclineBench | step | pullUpBar (lo que se dibuja)
  contact: [back]           # qué toca el apoyo y queda fijo: pelvis, upperBack, back, feet,
                            # footLeft/Right, hands, handLeft/Right, kneeLeft/Right,
                            # chest (boca abajo sobre el banco)
  load: bothHands           # opcional; por defecto según loading. También: betweenHands, betweenFeet,
                            # rightHand, leftHand, hips, chest, barbell (en las manos), backBar (en la espalda)
  concentric: toTurn        # opcional si hay vision.rep (se toma de ahí)
  bench_under: footLeft     # opcional: banco bajo un punto no fijo (pie de atrás en la búlgara)
  rest:                     # pose de inicio
    trunk: -90              # 0 = erguido, 90 = boca abajo, −90 = boca arriba
    shoulder_flex: 90       # brazo de perfil: 0 colgando, 90 al frente, 180 arriba
    shoulder_abd: 0         # separación lateral: 90 = en cruz
    shoulder_rot: 0         # rotación externa: 90 = antebrazo hacia arriba con el brazo en cruz
    elbow: 160              # ángulo interior: 180 = estirado
    hip_flex: -5            # muslo respecto al tronco: 90 = sentado
    hip_abd: 15
    knee: 90
    ankle: 90               # 90 = neutro, más = de puntillas
    shrug: 0                # encogimiento de hombros, en cm
    right: {elbow: 150}     # opcional: un solo lado (zancadas, remo a una mano)
  turn:                     # pose del punto de giro; solo lo que cambia
    elbow: 85
```

- El lector valida claves y rangos.
- `test/library/figure_test.dart` comprueba que, si hay `vision.rep`, la figura recorre los mismos ángulos (±15°).
- **Es una guía aproximada, no una medición.**

## Estado

- 54 ejercicios: 46 de casa (mancuernas, bancos, escalón y peso corporal) y 8 de gimnasio (barra, rack y barra de dominadas).
- 45 con visión y 35 de ellos con punto de estabilidad. Los que no tienen visión es porque su movimiento no cambia un ángulo medible desde una cámara (encogimientos, pantorrillas, aperturas, zancada lateral) o porque el ángulo es ambiguo (press Arnold).
- Todas las citas están sin verificar.
- Los ejercicios con banco inclinado no están disponibles con el equipo actual de casa.
- La precisión real se mide con grabaciones propias en `test/fixtures/vision/` (`flutter test test/vision/fixtures_test.dart`).
