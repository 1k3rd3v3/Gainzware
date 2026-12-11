# 0006 — Planificación de rutinas y diseño monocromo (traídos de TechLift)

- **Estado:** aceptada
- **Fecha:** 2026-12-10

## Contexto

El usuario tenía dos proyectos anteriores de la misma app en su GitHub (`1k3rd3v3/gym-tracker`, una PWA, y `1k3rd3v3/gym-tracker-app`, "TechLift" en Flutter). TechLift tenía dos cosas que a Gainzware le faltaban:
- **planificación estratégica**: divisiones, generador de rutinas, mesociclos con descarga y disposición diaria;
- **un diseño monocromo**, más sobrio que el verde genérico de Material.

TechLift tenía, en cambio, bases más débiles:
- base de datos sin cifrar;
- constantes sin fundamento escrito;
- pocos tests;
- RPE "medido" por la cámara, que contradice CLAUDE.md;
- sincronización por GitHub, fuera del MVP.

## Opciones

1. **Seguir con TechLift** y abandonar Gainzware. Se gana todo lo hecho, pero se pierden el cifrado, el registro append-only y el motor explicable con tests.
2. **Copiar el código de TechLift tal cual.** Rápido, pero hereda los números mágicos y un estilo de código difícil de explicar para el usuario.
3. **Reescribir las ideas en Gainzware** con sus reglas: datos en YAML, motor puro con explicación y fuentes, constantes documentadas y tests.

## Decisión

Opción 3. Una sola app: Gainzware.

**Planificación**
- Las divisiones son **datos** (`assets/splits/*.yaml`), validadas por un lector estricto y contra la biblioteca de ejercicios.
- El generador adapta cada hueco a tu equipo. Lo hace en dos pasadas para evitar el efecto dominó, y si no hay un sustituto digno suma las series a otro ejercicio del mismo patrón.
- Mesociclo por nivel (5–7 semanas con descarga final), más una **descarga anticipada por señales**: caída del e1RM en 2 o más multiarticulares. En TechLift la descarga dependía solo del calendario.
- La disposición diaria ajusta el **RIR, no la carga**: con mancuernas de 1 kg en 1 kg, un −3 % no se puede cargar.
- La rotación de rutinas sigue a las sesiones reales, no al calendario.
- Las rutinas **no se guardan**: se regeneran de forma determinista a partir de la división, el equipo y el nivel. Si cambias de equipo, el plan se adapta sin dejar datos huérfanos. Rutinas editables a mano: pendiente.

**Datos (esquema 3)**
- Tabla `training_plan`: división, nivel, días e inicio del bloque. Se guarda el instante exacto de creación, para no contar como faltas los días anteriores.
- Tabla `checkins`: disposición diaria, una fila por día.
- Ambas entran en la exportación cifrada. Restaurar conserva lo local, y las exportaciones viejas siguen siendo válidas.

**Diseño**
- Tokens de color con nombre (`Gz` en `lib/app/theme.dart`): fondo `#0B0B0C`, superficies opacas y líneas finas.
- **El color comunica, no decora**: el blanco marca la acción principal; el rojo, solo avisos.
- Tipografía Plus Jakarta Sans (licencia OFL, incluida en `assets/fonts/OFL.txt`).
- **Minimalista en lo visual, no en los datos.** Esto es compatible con CLAUDE.md ("ni un minimalismo que oculte datos"): la información sigue completa, ordenada por jerarquía.

## Consecuencias

- Nueva pestaña **Plan** y tarjeta **Hoy** en Entrenar, con disposición del día, rutina cargable, prescripción del plan y calentamiento.
- Las prescripciones del plan sustituyen a las de la ficha del ejercicio cuando el ejercicio pertenece a la rutina de hoy.
- Lo que quedó fuera de TechLift a propósito:
  - el filtro de Kalman para la carga (difícil de explicar; el e1RM ponderado actual basta por ahora);
  - logros y rachas;
  - sRPE;
  - la sincronización por GitHub;
  - el RPE por cámara.

  Cada uno se reevaluaría con su propio ADR.
- Los repos de TechLift y de la PWA son **públicos** y contienen un dato personal (altura por defecto). Conviene hacerlos privados o archivarlos.
