# 0018 · Rediseño "Telemetría": mapa anatómico, verde neón, volumen óptimo y HUD

Fecha: 2026-12-11 · Estado: aceptada · Sustituye la parte visual del ADR 0017

## Contexto

El usuario pidió un rediseño "cyber-fitness" técnico, con varias piezas:
- fondo carbón, tarjetas metálicas, esquinas de 6–8 px y acento verde neón (naranja como alternativa);
- títulos en Rajdhani y datos en mono;
- un panel tipo sistema operativo, con cabecera de telemetría, mapa muscular anatómico realista, constancia en matriz y un botón central grande para entrenar;
- animaciones 3D anatómicas de alta fidelidad;
- un HUD de visión con velocidad (VBT);
- un volumen óptimo personal con cuestionario previo;
- nombres de músculo con mayúscula inicial.

Además pidió iOS.

## Opciones y decisiones

| Pieza | Opciones | Decisión |
|---|---|---|
| Mapa anatómico | (a) Trazados open source; (b) dibujarlo en código; (c) ilustrador | (a) **react-native-body-highlighter** (MIT, © 2022 ELABBASSI Hicham): trazados anatómicos de frente y espalda convertidos a `lib/app/ui/anatomy_data.dart`. Encima, fibras dibujadas en la dirección de cada músculo. La licencia aparece en la pantalla de licencias |
| Leer los trazados SVG | (a) Paquete `path_parsing`; (b) intérprete propio | (b) `lib/app/ui/svg_path.dart`: unas 150 líneas con todos los comandos SVG, arcos nativos de Flutter y pruebas con los 89 trazados. Sin dependencia nueva |
| Animaciones 3D | (a) Comprar un pack; (b) Mixamo gratis; (c) encargarlas | **Ninguna por ahora.** El pack barato (~10 USD, FBX) es de peso corporal y no cubre los 54 ejercicios con mancuerna. Mixamo exige cuenta de Adobe y tiene pocos clips de gimnasio. Cualquiera necesita convertir a glTF y un motor 3D nativo (Thermion, en beta). Se mantiene la figura 2D; su mejora biomecánica es el siguiente paso |
| iOS | — | Fuera del MVP (CLAUDE.md): no hay iPhone para probar. El código Flutter sirve el día que haga falta |
| "Recuperación del SNC" | — | No se mide, así que no se muestra. La cabecera enseña "FORMA EST" (forma y fatiga de Banister, ADR 0015), con su nombre real |
| Volumen óptimo | (a) Rango fijo por nivel; (b) cuestionario | (b) `personalGrowRange`: sueño, estrés, recuperación y edad mueven el techo (y la mitad, el inicio) del rango de Crecer. Límites entre 8 y 26 series. El feedback semanal (ADR 0014) corrige lo que no acierte. Al crear un plan, el alta lleva directamente a responderlo |
| Velocidad (VBT) | (a) Velocidad angular (ya existía); (b) m/s estimados | (b) `estimatedVelocityMps`: la trayectoria en largos de tronco × 0,288 × estatura (proporción de segmentos de Drillis y Contini, *sin verificar*). Se presenta como "est.": sirve para comparar tus series, no como un encoder |

## Sistema visual

- **Colores:**
  - fondo `#0D0F12`, superficies `#121417`, tarjetas `#1E2229` con borde de 1 px;
  - radios 6 y 8;
  - acentos: verde neón `#39FF14` (por defecto) y naranja intenso `#FF5500`. Un acento guardado que ya no existe (p. ej. cobalto) vuelve al verde;
  - el peso deja el verde a la marca y pasa a azul `#4D7CFF`. Las otras métricas no cambian.
- **Tipografía:**
  - Rajdhani SemiBold y Bold (OFL, ~790 KB) en títulos, sin espaciado negativo porque ya es condensada;
  - JetBrains Mono en cifras y etiquetas;
  - Inter en textos.
- **Hoy, como panel:**
  - cabecera de telemetría con volumen de la semana, forma estimada, racha (semanas seguidas cumpliendo el plan, `weekStreak`) y calorías;
  - mapa anatómico de carga y volumen;
  - matriz de constancia de 16 semanas (`ConsistencyMatrix`), también en Progreso;
  - el "+" de registro rápido pasa a la cabecera.
- **Botón central "Entrenar"** (`TrainButton`, 76 px): dentro de un hueco de la barra, abre la sesión con un toque y vibra.
- **HUD de la cámara:**
  - escuadras, retícula y escala (`HudFrame`);
  - lecturas en mono con borde fino;
  - destello rojo del marco cuando hay que corregir la postura;
  - ficha "VBT … m/s · est.".
- **Mayúsculas:** los nombres de músculo del motor pasan a mayúscula inicial según la norma del español ("Deltoide lateral", no "Deltoide Lateral").

## Consecuencias

- El APK crece ~0,8 MB por la fuente y ~60 KB por los trazados.
- El esquema sube a 7: `training_plan.recovery_profile`. No se reutiliza el 6, aunque no estaba publicado, porque bases de prueba ya lo tenían sin esa columna y fallaban al leer el plan.
- La fluidez a 60/120 Hz solo se puede medir en el teléfono real: el emulador no vale (CLAUDE.md).
- Pendiente: la figura 2D biomecánica (proporciones anatómicas, músculos activos y fases rotuladas) y, si algún día se compra un pack 3D, un ADR para el visor.
