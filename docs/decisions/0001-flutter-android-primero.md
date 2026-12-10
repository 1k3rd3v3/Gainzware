# 0001 — Flutter, Android primero

- **Estado:** aceptada
- **Fecha:** 2026-12-10

## Contexto

Gainzware necesita:
- visión artificial en tiempo real con la cámara (~20-30 fps);
- acceso a Health Connect;
- tareas en segundo plano (sincronización y recordatorios);
- almacenamiento local cifrado;
- animaciones fluidas.

El único teléfono del usuario es un Motorola Edge 60 Fusion (Android). También quiere ver sus datos en la computadora (secundario) y deja abierta una versión comercial futura, que necesitaría iOS.

## Opciones

| Opción | A favor | En contra |
|---|---|---|
| Angular + Ionic/Capacitor | Tecnología web conocida | La app corre dentro de un WebView: rinde mal en visión en tiempo real; segundo plano y salud dependen de plugins |
| Kotlin nativo (Compose) | Mejor acceso a Android, MediaPipe y Health Connect | Solo Android; la vista en computadora e iOS serían otro código |
| React Native (Expo) | JS/TS, gran ecosistema | La visión en tiempo real exige *frame processors* nativos; más piezas móviles |
| **Flutter** | Un código para Android, iOS, web y desktop; motor gráfico propio (animaciones fluidas); ML Kit Pose y `health` disponibles; Dart es sencillo | Plugins de ML de la comunidad; los casos extremos pueden requerir código nativo |

## Decisión

Flutter, compilando solo para Android por ahora. Las plataformas web y desktop se agregan cuando se construya la vista en computadora.

## Consecuencias

- La visión empieza con `google_mlkit_pose_detection`. Si no cumple los criterios de precisión de CLAUDE.md, se implementa MediaPipe Pose Landmarker en Kotlin y se expone a Flutter mediante un *platform channel*. El resto de la app no cambia.
- El motor de decisiones se escribe en Dart puro, sin depender de Flutter, para poder probarlo aislado y reutilizarlo.
- Angular puede reconsiderarse solo para un panel web, si Flutter Web no basta.
