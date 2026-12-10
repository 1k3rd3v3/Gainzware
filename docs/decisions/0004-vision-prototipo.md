# 0004 — Prototipo de visión: ML Kit Pose + núcleo propio en Dart puro

- **Estado:** aceptada como prototipo (se revalida al medir precisión)
- **Fecha:** 2026-12-10

## Contexto

La visión debe contar repeticiones y medir ROM, tempo y fallos de técnica en el teléfono, sin enviar imágenes a ningún servidor. El Motorola está administrado y no admite depuración, así que se desarrolla con tests y con el emulador usando la webcam de la Mac. Los fps del emulador **no** representan el teléfono.

## Decisión

Tres capas, para poder cambiar el modelo sin tocar el resto:

1. **Adaptador** (`lib/camera/pose_camera.dart`): cámara en NV21 → ML Kit Pose (`stream`, modelo `base`) → `PoseFrame`.
   - Es el único archivo que conoce ML Kit.
   - Descarta fotogramas mientras el modelo trabaja: prefiere analizar menos fotogramas a acumular retraso.
2. **Núcleo** (`lib/vision/`, Dart puro, protegido por `purity_test`):
   - **Ángulos** a partir de 6 puntos por lado. Un punto con `likelihood` menor a 0.5 no se mide.
   - **Filtro 1€** (Casiez et al., CHI 2012) por ángulo: suaviza en reposo sin retrasar el movimiento.
   - **Contador por progreso** (0 = inicio, 1 = giro), con histéresis: se entra en una repetición a 0.5 y se sale a 0.35. Así una media repetición cuenta, pero se marca como recorrido parcial.
   - **Lado fijo** en vista lateral. En vista frontal se promedian ambos lados.
   - **Métricas por repetición:** ROM, tempo (con la salida del reposo en el *último* instante en reposo), velocidad de la fase concéntrica, fallos y confianza.
   - **Pérdida de velocidad** por serie: base futura para estimar el RIR (requiere calibración).
3. **Datos** (`vision:` en cada ficha de `assets/exercises/`): ángulo, inicio, giro, dirección concéntrica y fallos.

## Límites conocidos (no prometer lo que no se mide)

- **No hay puntos en la columna:** la espalda redondeada no se detecta.
- **En vista frontal el balanceo adelante-atrás casi no se ve:** se quitó ese fallo de las elevaciones laterales.
- **En 2D, los ángulos dependen de que la cámara esté perpendicular al movimiento.** La guía de colocación de la cámara está pendiente.
- **Los fallos de reposo se atribuyen a la repetición siguiente.**
- **Todos los umbrales son provisionales**: los del contador, los del filtro y los de cada ejercicio.

## Pruebas en vivo (emulador + webcam de la Mac, 2026-12-10)

1. **Encuadre cercano y de frente:** contó repeticiones, pero el seguimiento fue del 35 %. Reveló que ML Kit estima con probabilidad alta puntos **fuera del encuadre** (la cadera), lo que producía fallos falsos. Corregido: `PoseFrame.insideImage` anula los puntos fuera de la imagen.
2. **Curl de perfil con la cadera visible:** el usuario reporta que el conteo coincidió con el suyo. Es **una sola serie (n = 1)**: confirma que el sistema funciona de punta a punta, **no** que cumpla el criterio de >90 %.

## Validación pendiente (criterios de CLAUDE.md)

1. Grabar series propias **solo como landmarks**, nunca video, junto con el conteo real.
2. Anotar ángulos de referencia y medir el error. Sin esto no se cumple el criterio de ≤10°.
3. Medir fps en hardware real. Si ML Kit no alcanza la precisión, probar MediaPipe Pose Landmarker; solo cambia el adaptador.

## Consecuencias

- 19 tests con señales sintéticas (ruido, oclusiones, cambio de lado, tempo, fallos) protegen el núcleo sin necesitar cámara.
- La app abre por ahora el laboratorio de visión, una herramienta de prueba y no la interfaz final.
- El manifiesto quita los permisos de micrófono y almacenamiento que el plugin de cámara agrega por su cuenta.
