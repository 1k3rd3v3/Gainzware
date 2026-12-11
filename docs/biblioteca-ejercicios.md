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
| `equipment` | no | `dumbbells`, `flatBench`, `inclineBench`, `step` (vacío = peso corporal) |
| `loading` | sí | `pair` (par de mancuernas), `single` (una con todos los discos) o `bodyweight` |
| `pattern` | sí | Patrón de movimiento (ver `MovementPattern`) |
| `compound`, `unilateral` | sí | Multiarticular (solo estos tienen e1RM) / a una pierna o un brazo |
| `muscles.primary` / `.secondary` | sí / no | Nombres de `Muscle` en el motor; el secundario cuenta 0.5 series |
| `biomechanics.joint_actions` | sí | Qué hace cada articulación |
| `biomechanics.resistance_profile` | sí | Dónde es más difícil el ejercicio en el recorrido |
| `prescription.rep_range`, `.target_rir` | sí | Rango por defecto para la progresión |
| `technique.setup` / `.execution` / `.cues` | sí | Pasos y señales cortas |
| `technique.common_faults` | sí | Cada uno con `id`, `description`, `risk` y `correction` |
| `vision` | no | Configuración para la cámara (ver abajo); sin él, la visión no soporta el ejercicio |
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
  thresholds_provisional: true
```

- **Repetición:** el ángulo sale de `rest_deg`, llega a `turn_deg` y vuelve. Sirve en cualquier dirección.
- **Ángulos medibles:** `elbow`, `shoulderFlexion`, `shoulderAbduction`, `hip`, `knee` y `trunkLean`. El modelo de pose no tiene puntos en la columna, así que **la espalda redondeada no se puede medir**.
- **Fases:**
  - `turn`: en el punto de giro;
  - `rest`: en la posición de inicio y fin;
  - `whole`: en cualquier momento de la repetición.
- **Umbrales provisionales:** todos los umbrales son estimaciones biomecánicas iniciales. Pasan a `thresholds_provisional: false` solo después de calibrarlos con videos propios anotados a mano (criterio de éxito en CLAUDE.md).

## Estado

- 31 ejercicios: mancuernas, banco plano, banco inclinado, escalón y peso corporal.
- 19 con visión. Los que no la tienen es porque su movimiento no cambia un ángulo medible (encogimientos, pantorrillas) o porque todavía no se ha configurado.
- Todas las citas están sin verificar.
- Los ejercicios con banco inclinado no están disponibles con el equipo actual de casa.
- La precisión real se mide con grabaciones propias en `test/fixtures/vision/` (`flutter test test/vision/fixtures_test.dart`).
