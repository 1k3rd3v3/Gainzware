# 0012 — Cristal luminoso: color por métrica, Inter, refracción real y movimiento expresivo

- **Estado:** aceptada. Ajusta la ADR 0011.
- **Fecha:** 2026-12-11

## Contexto

El diseño "Cristal" (ADR 0011) quedó elegante, pero el usuario lo sintió algo sombrío: un acento casi único sobre grafito cálido. Pidió un diseño más profesional y actual, que dé ganas de usar sin caer en un minimalismo apagado. Antes de decidir se investigó y se le entrevistó con preguntas de opción múltiple.

**Investigación:**
- [Materiales del HIG de Apple](https://developer.apple.com/design/human-interface-guidelines/materials): el Liquid Glass no va en la capa de contenido, solo en los controles que flotan; la identidad de marca va en el contenido de debajo.
- [Gentler Streak](https://developer.apple.com/news/?id=3m0ht22s), Apple Design Award 2024: diseño colorido y cercano.
- Guías de modo oscuro ([LogRocket](https://blog.logrocket.com/ux-design/dark-mode-ui-design-best-practices-and-examples/), [Toptal](https://www.toptal.com/designers/ui/dark-mode-ui-design-tips)): grises en vez de negro puro; profundidad con capas más claras, porque las sombras apenas se ven; pocos acentos.
- Paquetes de vidrio líquido para Flutter ([liquid_glass_renderer](https://pub.dev/packages/liquid_glass_renderer) y otros).

**Respuestas del usuario:**
- base oscura luminosa;
- un acento más un color por métrica;
- refracción real con shader;
- tipografía Inter;
- referencias: Whoop y Strava (atléticas, centradas en datos);
- densidad equilibrada;
- animación expresiva;
- composición nueva en Sesión, Plan, Progreso y Ejercicios.

## Opciones para la refracción

| Opción | A favor | En contra |
|---|---|---|
| `liquid_glass_renderer` 1.0.0-dev.3 | Efecto completo, ya hecho | Versión de desarrollo; depende de `flutter_gpu` (experimental) y de compilar shaders con hooks. Si se rompe, impide compilar la app |
| **Shader propio con `ImageFilter.shader`** | API estable de Flutter sobre Impeller; sin dependencias; lo controlamos; respaldo automático a desenfoque | Hay que escribirlo y calibrarlo |
| Solo desenfoque | Lo más barato | No es la refracción que pidió el usuario |

## Decisión

- **Paleta "oscuro luminoso":** grafito neutro (`#0E0F12`). Las superficies se separan por luz, más claras cuanto más arriba, y la luz de fondo mezcla el acento con un violeta.
- **Un color por métrica.** Cambia la regla "gris + un acento" de la ADR 0007:

  | Métrica | Color |
  |---|---|
  | Entrenamiento (series, bloque, objetivo de carga) y marca | naranja `#FF8A3D` |
  | Peso | verde `#3DDC84` |
  | Calorías | amarillo `#FFD23F` |
  | Recuperación, sueño y descanso | violeta `#8B8CFF` |
  | Fuerza (e1RM, récords) y proteína | cian `#38C9F0` |
  | Avisos | rojo `#F43F5E`, más oscuro que el naranja para distinguirlos también por luminosidad |

  Las pistas de anillos y barras van teñidas de su color, como en Apple Fitness.
- **Tipografía:** Inter 4.1 para el texto e Inter Display para títulos y cifras (OFL, en `assets/fonts/`). Se descargó del repositorio oficial `rsms/inter`. Plus Jakarta se elimina.
- **Refracción:** shader propio, `shaders/liquid_glass.frag`. Funciona en tres pasos:
  1. desenfoca un poco (σ 9) y satura ×1,6;
  2. curva la luz hacia dentro en un bisel de 22 px, con un desplazamiento máximo de 14 px;
  3. separa un poco los colores en el canto.

  El motor entrega al shader la pantalla entera, así que cada `Glass` mide su posición después de cada fotograma y se la pasa. Si el teléfono no admite el shader (sin Impeller), queda solo el desenfoque.
- **Movimiento expresivo:**
  - muelle con más rebote;
  - cifras que cuentan al aparecer (`CountUp`) y contadores que suben o bajan como un cuentakilómetros;
  - confeti al guardar una serie, multicolor si es un récord (`celebrate`).

  Todo se desactiva con "reducir movimiento".
- **Composición:**
  - **Sesión:** escenario con la figura, objetivo del motor en grande, contadores grandes y descanso en violeta.
  - **Plan:** bloque protagonista y adherencia con series en una sola superficie; cada ejercicio de la rutina con su miniatura.
  - **Progreso:** peso en verde y nutrición en un doble anillo.
  - **Ejercicios y ficha:** focos de luz, ficha con cuatro datos en una sola tira y pasos numerados.
- **Coherencia del bloque:** en todas partes se muestra "semana N de 5 + descarga". Antes, un sitio decía "de 6" y otro "de 5".
- **Dependencia:** `cupertino_ui` sigue igual (ADR 0011). No hay paquetes nuevos.

## Consecuencias

- **Rendimiento:** un shader por vidrio visible (barra, botón +, título compacto, controles de sesión) más la medición de su posición en cada fotograma. Hay que medirlo en el Motorola. Si baja de 20 fps durante la visión, la cámara no lleva vidrio encima. Si aun así falla, se apaga la refracción en `Glass.preload` y queda el desenfoque.
- **Legibilidad:** con menos desenfoque, el vidrio se oscurece al 34 % para que las etiquetas se lean sobre contenido claro, como recomienda Apple.
- **Peso:** el APK crece unos 2 MB por las fuentes.
- **Pendiente:** la refracción y la celebración se probaron en el emulador, no en hardware real.
