# Divisiones de entrenamiento

Cada división es un archivo `assets/splits/<id>.yaml`. Igual que los ejercicios, **son datos, no código**: el generador (`lib/library/planner.dart`) las adapta a tu equipo y a tu nivel. El fundamento de las reglas está en `docs/science/planificacion.md`.

El lector (`lib/library/split.dart`) es estricto:
- una clave mal escrita, un ejercicio inexistente o un ejercicio repetido en el mismo día producen un error con el archivo y el campo exactos;
- `flutter test test/library` valida todas las divisiones.

## Formato

```yaml
id: full_body_3                     # igual al nombre del archivo
name: Cuerpo completo · 3 días
summary: Todo el cuerpo en cada sesión, alternando A y B.
sessions_per_week: {min: 3, max: 4} # días por semana para los que sirve
session_minutes: 60–75
best_for: Novatos e intermedios.
pros: [...]
cons: [...]
days:                               # rutinas, en el orden en que rotan
  - name: Cuerpo completo A
    slots:
      - {exercise: db_flat_press, sets: 3}   # series para nivel intermedio
evidence_note: Qué dice la evidencia y sus límites.
sources:
  - {citation: "...", verified: false}
```

- Las `sets` son para nivel intermedio. El generador las multiplica por el factor del nivel y las limita a 2–5.
- Se puede usar cualquier ejercicio de la biblioteca, aunque no tengas el equipo: el generador busca un sustituto y lo explica en la pantalla Plan ("en lugar de…").

## Catálogo actual

| División | Días | Para quién |
|---|---|---|
| Cuerpo completo · 2 días | 2 | Poco tiempo o crear el hábito |
| Cuerpo completo · 3 días | 3–4 | Novatos e intermedios |
| Empuje / Tirón / Pierna · 3 días | 3 | Sesiones enfocadas con 3 días |
| Torso / Pierna · 4 días | 4 | Intermedios |
| Torso / Pierna + PPL · 5 días | 5 | Intermedios con mucho volumen |
| Empuje / Tirón / Pierna · 6 días | 6 | Avanzados |

Todas usan ejercicios a una pierna en el tren inferior, porque con mancuernas de casa la carga de pierna se queda corta.
