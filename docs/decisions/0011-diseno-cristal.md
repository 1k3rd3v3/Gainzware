# 0011 — Diseño "Cristal": vidrio líquido, luz viva y composición variada

- **Estado:** aceptada, ajustada por la ADR 0012 (paleta, tipografía y vidrio). Sustituye a la parte visual de la ADR 0007 (la figura animada se mantiene).
- **Fecha:** 2026-12-11

## Contexto

Con la ADR 0007 la app quedó oscura y ordenada, pero repetitiva: Hoy eran cuatro tarjetas cuadradas idénticas, la semana eran siete cajas iguales y todo tenía el mismo gris frío con un verde ácido. El usuario pidió un rediseño total: "Liquid Glass", moderno, acogedor, con animaciones fluidas al estilo Apple y un minimalismo que no abuse del detalle.

Una aclaración importante: en el Liquid Glass de Apple, el vidrio **no** cubre el contenido. Es la capa de controles (barras, botones, hojas) que flota encima, y el contenido queda nítido debajo. Poner vidrio en cada tarjeta sería menos "Apple", se leería peor y costaría rendimiento: cada vidrio desenfoca lo de detrás en cada fotograma, y la visión necesita ≥20 fps en el Motorola.

## Opciones

| Opción | A favor | En contra |
|---|---|---|
| Vidrio en todas las tarjetas | Muy llamativo en una captura | Contra la guía de Apple; texto sobre fondo que cambia; muchos desenfoques a la vez = menos fps |
| **Dos capas: contenido cálido y opaco + vidrio líquido solo en controles** | Lo que hace Apple; legible; 3–4 desenfoques como máximo | Hay que dar al vidrio algo que refractar (de ahí la luz viva) |
| Retoques de color sobre el diseño anterior | Poco trabajo | No resuelve la repetición, que era el problema |

## Decisión

- **Paleta cálida:** grafito cálido (`#0D0B0A`) en vez de negro frío, textos blanco cálido y grises tostados. **Acento ámbar** (`#FFB25E`) en vez de verde lima, solo para datos y progreso. Los avisos pasan a rojo rosado más oscuro (`#FF5C72`), para distinguirlos del ámbar también por luminosidad.
- **Vidrio líquido** (`Glass`): desenfoque más saturación ×1,6 (los colores de detrás se ven vivos, no grises), un canto de luz con degradado (brillante arriba a la izquierda, tenue abajo a la derecha) y un reflejo especular arriba. Solo en la barra, el botón +, el título compacto, los controles de la sesión y las hojas. Nunca en tarjetas ni sobre la cámara.
- **Gota líquida en la barra:** la pestaña elegida lleva una gota de luz que se desliza con un muelle y se estira a mitad del viaje.
- **Luz viva** (`LightField`): dos focos difusos (ámbar y blanco cálido) detrás de todo. Cambian de composición al cambiar de pestaña y suben con paralaje al desplazarte. **No se animan en reposo**, por batería y fps.
- **Movimiento con muelle:** las tarjetas entran escalonadas con un pequeño rebote, al pulsar se hunden y vuelven, las pestañas aparecen con escala, y al abrir pantallas se usa la transición de iOS (desliza con paralaje). Todo respeta "reducir movimiento".
- **Título compacto:** al bajar, el título grande se va y aparece una cápsula de vidrio con el nombre de la pestaña. Arriba, el contenido se funde bajo la barra de estado.
- **Hoy, sin repetición:**
  - la sesión es la protagonista, con la figura animada del primer ejercicio bajo un foco;
  - el peso va a lo ancho, porque es la entrada principal del motor;
  - bloque, calorías y series van en una sola superficie de tres columnas.
- **La semana** es un riel limpio, sin cajas; hoy va en una cápsula de luz.
- **Dependencia:** `cupertino_ui` 1.1.8 pasa a ser directa, para la transición de iOS. Ya venía con `material_ui`, misma versión, así que no se descarga nada nuevo.
- **Tipografía:** se mantiene Plus Jakarta Sans, con una jerarquía más al estilo iOS (títulos de 36 px, peso 700, interletrado negativo). San Francisco no tiene licencia para Android.

## Consecuencias

- El ícono de la app pasa a ámbar (`res/values/colors.xml`).
- **Rendimiento sin medir en hardware real.** Si el vidrio baja los fps en el Motorola, se cambia en un solo sitio (`lib/app/ui/glass.dart`) por un fondo translúcido sin desenfoque.
- Las demás pantallas (Plan, Progreso, Ejercicios, Ajustes, Sesión) heredan la paleta, las superficies, el vidrio y el movimiento desde los componentes compartidos. Su composición no se rehízo: si alguna sigue viéndose repetitiva, se rediseña igual que Hoy.
