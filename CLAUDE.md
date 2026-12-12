# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Estado del proyecto

Gainzware: app Android **personal** (un solo usuario) para entrenamiento de hipertrofia, con un motor de decisiones y visión artificial on-device. Flutter 3.50 / Dart 3.14, solo plataforma Android, org `dev.gainzware`.

| Módulo | Dónde | Estado |
|---|---|---|
| Motor | `lib/engine/`, fundamento en `docs/science/motor-v1.md` y `planificacion.md` | e1RM, progresión, volumen, peso, TDEE adaptativo, calorías y ajuste por ritmo real, récords, calibración del RIR, descanso. Planificación (ADR 0006): nivel, bloques con descarga, disposición diaria (con sueño medido), calentamiento, rotación. Prioridades por músculo (Crecer/Mantener/Mínimo), volumen óptimo personal por cuestionario (`personalGrowRange`, ADR 0018), volumen que sube en el bloque según el feedback de 3 toques y rendimiento medido (ADR 0014, `priorities.dart`). Estadísticas (ADR 0015, `analytics.dart`, `docs/science/estadisticas.md`): tendencia con previsión e intervalo, forma y fatiga de Banister, fatiga por músculo, historial de volumen |
| Datos | `lib/data/` (ADR 0002, 0003, 0008, 0014) | Base cifrada (esquema 7: + personalización del plan, feedback por músculo y perfil de recuperación), series append-only con corrección y borrado, plan, exportación cifrada (sin fotos) con recordatorio semanal |
| Biblioteca | `assets/exercises/*.yaml`, `lib/library/`, `docs/biblioteca-ejercicios.md` | 54 ejercicios (8 de gimnasio), 45 con visión (35 con punto de estabilidad), todos con figura animada biomecánica (`figure:`; músculos activos por fase, arco del ROM y paso a paso generado, ADR 0019). Umbrales provisionales y citas sin verificar |
| Visión | `lib/vision/` (puro), `lib/camera/` (ML Kit) (ADR 0004, 0005, 0008) | Contador en vivo dentro de la sesión con voz (ADR 0009) y umbrales que se adaptan a tu recorrido, ángulos en 3D fuera de la vista ideal, fases del movimiento, fin de serie y cámara frontal (ADR 0013); fallos, tempo, recorrido, estabilidad, atascos, RIR estimado por velocidad (sin validar), entrenador que corrige según la serie (`set_coach.dart`, `docs/science/vision-coach.md`), guía de encuadre y grabaciones. Datos técnicos (ADR 0016): curva del ángulo, trayectoria y estela en vivo, simetría, nota de técnica 0–100 desglosada (`technique.dart`) e informe técnico con gráficas. Precisión real: `test/fixtures/vision/` (aún vacío) |
| Divisiones | `assets/splits/*.yaml`, `lib/library/split.dart`, `planner.dart` y `plan_preferences.dart`, `docs/planificacion.md` | 6 divisiones (2–6 días). El generador (`buildPlan`) las adapta a tu equipo, nivel, prioridades, minutos por sesión, molestias, favoritos y vetados |
| Pantallas | `lib/app/` (arranque, tema `Gz`, `Services`, widgets base en `lib/app/ui/`), `lib/features/` | Hoy (con resumen semanal y primer arranque), Sesión (con feedback por músculo al terminar), Plan (con Personalizar), Progreso en 4 áreas: Resumen, Fuerza, Volumen y Cuerpo, con gráficas propias (`LineChart`, `BodyMap`) (ADR 0015), Ejercicios, Ajustes y Laboratorio de visión. Diseño "Telemetría" (ADR 0018): carbón con rejilla, acento verde neón o naranja (`lib/app/accent.dart`), Rajdhani y JetBrains Mono, mapa anatómico, matriz de constancia, botón central Entrenar, HUD de cámara con VBT estimada y figura animada |
| Integraciones | `lib/health/`, `lib/app/reminders.dart` (ADR 0008) | Health Connect (sueño, pulso y peso; solo lectura), Open Food Facts por código de barras, aviso de los días de entrenamiento. Sin verificar en hardware real |

Notas técnicas:
- **Material:** en Flutter 3.50 se importa desde `package:material_ui/material_ui.dart`; `package:flutter/material.dart` está deprecado.
- **Estado de la UI:** `Services.of(context)` da acceso a repositorios y biblioteca. Tras guardar datos, llama a `services.changed()` para que las pantallas recarguen. No hay librería de manejo de estado (ADR 0005).
- **Webcam en el emulador:** macOS debe dar permiso de cámara al proceso que lanza el emulador. Arráncalo desde Android Studio (Device Manager), no desde la terminal de Claude: así el permiso queda en Android Studio y no en Claude. No tomes ni guardes capturas de la cámara: muestran al usuario.

## Cómo trabajar con el usuario (obligatorio)

El usuario es novato en programación. Le interesa más aprender a decidir, gestionar el proyecto y usar Claude Code que escribir código a mano, pero quiere entender su código y poder explicarlo.

- Antes de ejecutar una instrucción, revisa si contradice este archivo, si es una mala práctica o si hay una tecnología mejor. Si es así, detente, explica el problema y recomienda una alternativa concreta. No obedezcas por obedecer.
- Explica el porqué de cada decisión en 2-3 frases. Al introducir un concepto nuevo (migración, máquina de estados, etc.), da una analogía corta.
- Al cerrar cada bloque de trabajo, deja **una** tarea pequeña al usuario (leer y explicar una función, ajustar un parámetro, escribir un test simple). No bloquees el avance esperándola.
- Registra toda decisión de arquitectura o tecnología como ADR en `docs/decisions/NNNN-titulo.md` (contexto, opciones, decisión, consecuencias).
- Responde en español. Código e identificadores en inglés; comentarios y documentación en español.

## Producto: prioridades en orden

1. **Motor de decisiones.** Progresión de carga y volumen, días de descanso, semanas de descarga y calorías, a partir de entrenamiento, peso corporal, nutrición y salud (sueño, frecuencia cardiaca).
2. **Visión artificial precisa.** Durante la serie, on-device: conteo de repeticiones, ROM, ángulos, tempo y fallos de técnica. Alimenta al motor.
3. **Biblioteca de ejercicios basada en ciencia:** biomecánica, vista de cámara, técnica y fallos.
4. **Interfaz:** diseño "Telemetría" (ADR 0018, sobre 0017): cyber-fitness limpio y técnico; denso en datos, con poco scroll y explicativo para principiantes.
   - **Fondo carbón** (`#0D0F12`), tarjetas de gris metálico (`#1E2229`) con borde de 1 px y esquinas firmes (`Gz.radius` 6, `Gz.cardRadius` 8). Rejilla tenue de fondo (`LightField`). Marcas de esquina (`GzCard(marked: true)`) solo en las piezas protagonistas.
   - **Acento elegible en Ajustes** (`AccentChoice`: verde neón por defecto o naranja intenso). Es el color de marca y de entrenamiento (`Gz.accent` = `Gz.training`). Como se lee en cada `build`, nunca va en expresiones `const`.
   - **Un color por métrica** (tokens `Gz`): acento = entrenamiento, azul = peso, amarillo = calorías, violeta = recuperación y descanso, cian = fuerza y proteína. Blanco para la acción principal, rojo solo para avisos.
   - **Tipografía:** Rajdhani en títulos (`Gz.display`, sin espaciado negativo), Inter en textos y JetBrains Mono en cifras, unidades y etiquetas (`Gz.number`, `Gz.kickerStyle`, `Gz.monoStyle`). Iconos de línea: `CupertinoIcons`.
   - **Hoy es un panel:** cabecera de telemetría, mapa anatómico (`BodyMap`, trazados MIT en `anatomy_data.dart`), matriz de constancia y botón central "Entrenar" (`TrainButton`).
   - **Nombres de músculo con mayúscula inicial** (norma del español: "Deltoide lateral").
   - **No se muestra lo que no se mide** (p. ej. "recuperación del SNC"): las estimaciones se llaman así ("est.").
   - **Vidrio líquido (`Glass`, con refracción por shader) solo en la capa de controles.** Nunca en tarjetas ni sobre la cámara. La cámara usa el HUD (`HudFrame`).

Contexto que condiciona el alcance:
- Equipo actual: banco y un par de mancuernas ajustables. Maneral de 2 kg; discos 4×2 kg, 8×1 kg y 4×0.5 kg.
  - Con el par: 2–11 kg por mancuerna, en pasos de 1 kg.
  - Con todos los discos en una sola: 2–20 kg.
  - `LoadLadder.fromAdjustableDumbbells` calcula esto.
  - El tren inferior se queda corto de carga, así que conviene priorizar ejercicios a una pierna.
  - Gimnasio comercial en unos meses. La biblioteca y la visión empiezan por ejercicios de mancuerna y banco. La detección de máquinas y agarres en máquina queda para después.
- Dispositivos: Motorola Edge 60 Fusion (Android), Galaxy Fit 3 y báscula Xiaomi. No hay iPhone.
- **El Motorola está administrado por un tercero**: las Opciones de desarrollador están bloqueadas, así que no hay adb ni `flutter run` en él. No intentes saltarte esa restricción. El desarrollo se hace con tests y con el emulador de Android (la webcam de la Mac sirve como cámara virtual). Las métricas de rendimiento (fps) solo valen si se miden en hardware real.
- Como un administrador podría borrar el teléfono a distancia, el criterio de "0 pérdidas de datos" exige además una **exportación o respaldo cifrado** fuera del dispositivo.
- El usuario es muy delgado y le cuesta subir de peso. Por eso el **superávit calórico y la tendencia de peso son entradas de primera clase del motor**, no un extra.
- Los datos personales del usuario (edad, peso, medidas, fotos) **no** van en este archivo ni en el repo. Viven en la base de datos cifrada de la app.

## Stack (cada punto debe tener su ADR)

- **Flutter (Dart), Android primero.** Se eligió frente a Angular/Ionic porque un WebView rinde mal en visión en tiempo real y en segundo plano. Se eligió frente a Kotlin nativo porque el mismo código sirve después para la vista en computadora (web/desktop) y para iOS.
- **Base local:** Drift sobre SQLite3 Multiple Ciphers (no SQLCipher: `sqlcipher_flutter_libs` llegó a fin de vida), activado con `hooks.user_defines` en `pubspec.yaml` (ADR 0002). Es la fuente de verdad; no hay backend en el MVP.
  - La llave vive en el Keystore.
  - `configureConnection` aplica la llave y luego verifica que el motor sea sqlite3mc: sin esa verificación, SQLite normal ignoraría la llave en silencio.
  - Las bases en memoria no se pueden cifrar, así que los tests usan archivos temporales.
  - `android:allowBackup="false"`, porque un respaldo restaurado no traería la llave.
- **Dependencias:** se fijan versiones exactas con al menos ~2 semanas publicadas, revisadas en pub.dev (no confíes en lo que recuerdes: varios paquetes cambiaron o se discontinuaron).
- **Pose:** ML Kit Pose Detection on-device (33 puntos). Si no alcanza los criterios de precisión, evaluar MediaPipe Pose Landmarker (modelos full/heavy) mediante un canal nativo. Hay que validarlo con un prototipo antes de construir encima.
- **Salud:** Health Connect, con el paquete `health`.
  - Google Fit está deprecado: no integrarlo.
  - Galaxy Fit 3 → Samsung Health → Health Connect.
  - Báscula Xiaomi → su app oficial → Health Connect (verificar que el modelo lo soporte).
  - Nunca conectar por Bluetooth directo a dispositivos.
- **Nutrición dentro de la app:** Open Food Facts (gratis, por código de barras) más alimentos personalizados.
- **Tokens y secretos:** `flutter_secure_storage` (Android Keystore).

## Arquitectura objetivo

```
lib/engine/    Dart puro: sin Flutter ni I/O; determinista y testeable al 100 %
lib/vision/    cámara → pose → filtro de suavizado → ángulos → máquina de estados de reps → métricas
lib/library/   carga y valida la biblioteca de ejercicios
lib/data/      Drift, repositorios, registro de eventos
lib/health/    Health Connect y nutrición
lib/features/  pantallas
assets/exercises/  biblioteca como datos (un archivo por ejercicio)
docs/decisions/    ADRs
docs/science/      fundamento y fuentes de cada regla, fórmula y constante
```

Principios que cruzan varios módulos:

- **Los ejercicios son datos, no código.** Cada ejercicio declara músculos, patrón de movimiento, vista de cámara requerida (lateral o frontal), articulaciones y ángulos que definen el ROM, umbrales de fallos de técnica, cues y fuentes. El pipeline de visión es genérico y se configura con esos datos: agregar un ejercicio no debe requerir código nuevo.
- **Toda recomendación del motor es explicable.** Devuelve la decisión, la regla aplicada, los datos usados y la fuente, y la UI lo muestra.
  - Sin números mágicos: cada constante tiene su fundamento en `docs/science/`.
  - Nunca inventes citas. Si no estás seguro de una fuente, márcala "sin verificar".
- **"Algoritmos que aprenden", no ML entrenado.** Un solo usuario no genera datos suficientes para entrenar modelos. Se usan algoritmos adaptativos:
  - tendencia de peso con media móvil exponencial;
  - TDEE adaptativo (ingesta vs. cambio de peso);
  - calibración personal del RIR (reps predichas vs. reales);
  - tasa de progresión por ejercicio.
- **e1RM con límites.** Solo series de ≤10 repeticiones. Reps hasta el fallo = reps + RIR. Se combinan varias series recientes ponderadas por fecha. En ejercicios de aislamiento no se calcula 1RM; se usan récords por repeticiones.
- **El RPE es subjetivo.** La visión nunca "mide" RPE. El RIR estimado por visión (pérdida de velocidad) se muestra como estimación con margen de error y se calibra con el RIR que reporta el usuario.
- **Offline-first sin pérdida de datos.**
  - Cada serie se guarda como evento append-only (UUID y timestamp) en cuanto se completa.
  - Editar = crear un evento nuevo con `supersedes`; borrar = un evento con `isDeletion`. La columna `supersedes` es única, así que dos ediciones de la misma versión producen un error explícito.
  - Se escribe en disco antes de actualizar la UI (`synchronous = FULL`).
  - Las fechas se guardan en UTC y los repositorios las devuelven en hora local.
  - Los datos se validan con los constructores del motor antes de escribir, y además con `CHECK` y llaves foráneas en SQL.
- **Privacidad.**
  - Nunca persistir video: solo landmarks y métricas.
  - Quitar EXIF de las fotos de progreso.
  - Fotos y medidas tras bloqueo biométrico.
  - Los datos de salud no salen del teléfono en el MVP.
  - Al desconectar una integración, revocar el token con el proveedor y borrarlo.

## Fuera de alcance del MVP

No construir sin una decisión explícita (ADR): backend o multiusuario, sincronización entre dispositivos, comunidad y leaderboards, suscripciones, Spotify, calendario, iOS, certificate pinning (aún no hay servidor), detección de máquinas.

Sí hay que diseñar para no bloquearlos (por ejemplo, IDs UUID y dueño en cada registro), pero sin implementarlos.

## Criterios de éxito medibles

**Visión**, medida contra videos propios anotados a mano (`test/fixtures/vision/`):
- conteo de repeticiones ≥95 % correcto;
- error de ángulo y ROM ≤10° frente a la anotación manual;
- fallos de técnica detectados con precisión ≥90 %;
- ≥20 fps de procesamiento en el Edge 60 Fusion.

**Datos:** 0 series perdidas en las pruebas de modo avión, cierre forzado de la app y apagado a mitad de serie.

**Estabilidad:** ≥99 % de sesiones sin cierre inesperado.

**Motor:** toda regla y fórmula con tests unitarios, y el 100 % de las recomendaciones con explicación.

**Resultado real:** adherencia ≥85 % a las sesiones planificadas, con tendencia de peso y de e1RM al alza.

## Comandos

```bash
flutter pub get                                   # instalar dependencias tras cambiar pubspec.yaml
flutter analyze                                   # lint; debe quedar sin issues antes de dar algo por terminado
flutter test                                      # todos los tests
flutter test test/engine/e1rm_test.dart           # un archivo de tests
flutter test --plain-name "nombre del test"       # un test por nombre
dart run build_runner build                       # regenerar código de Drift tras cambiar tablas (lib/data/*.g.dart se versiona)
flutter test integration_test -d emulator-5554    # tests que corren dentro de Android (Keystore y cifrado reales)
~/Library/Android/sdk/emulator/emulator -avd Medium_Phone_API_37.0 &   # arrancar el emulador (cámara trasera = webcam de la Mac)
flutter run                                       # ejecutar en el emulador
flutter build apk --release --split-per-abi      # APK firmado (necesita android/key.properties; ver docs/instalar-en-android.md, ADR 0010)
flutter doctor                                    # diagnosticar el entorno
```

La advertencia de Xcode en `flutter doctor` se ignora (no hay objetivo iOS). La telemetría de Flutter y Dart está desactivada en esta máquina.
