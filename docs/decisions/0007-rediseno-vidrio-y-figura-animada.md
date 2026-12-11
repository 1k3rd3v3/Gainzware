# 0007 — Rediseño: rejilla bento, vidrio en capas flotantes, un acento y figura animada

- **Estado:** aceptada (reemplaza la parte de diseño de la 0006)
- **Fecha:** 2026-12-10

## Contexto

El usuario vio la interfaz monocroma de la 0006 y la encontró **simple, genérica y asimétrica**: listas de tarjetas a ancho completo, sin animaciones y sin forma de ver la técnica de un ejercicio. Pidió "Liquid Glass" y buenas prácticas (SOLID). Antes de construir se aprobó una maqueta navegable (Hoy, Sesión y Plan).

Había tres conflictos:
- **CLAUDE.md decía "ni glassmorphism".**
- **El vidrio necesita algo detrás.** Sobre un fondo negro liso no se ve nada.
- **El desenfoque (`BackdropFilter`) cuesta GPU**, y la visión necesita ≥20 fps en el Motorola.

## Opciones

1. **Vidrio en todo**, tarjetas incluidas: vistoso, pero más lento y con peor contraste para leer datos.
2. **Vidrio solo en las capas que flotan sobre contenido**: barra de navegación, botón +, controles de la sesión y hojas inferiores.
3. **Sin vidrio**: rediseño opaco.

Para el color: monocromo puro, monocromo con un acento, o un color por métrica.

Para la técnica: vídeos o 3D con licencia, ilustraciones fijas, o una figura generada desde los datos del ejercicio.

## Decisión

- **Vidrio en capas flotantes (opción 2)**, con un brillo ambiental del color de acento arriba de cada pantalla para que el vidrio tenga algo que refractar. Las tarjetas son opacas.
  - El vidrio vive en un solo widget (`Glass`, `lib/app/ui/glass.dart`). Si en el teléfono real baja de 60 fps, se cambia ahí por un fondo translúcido sin desenfoque.
  - En la pantalla de cámara no hay desenfoque: la GPU es de la visión.
- **Monocromo más un acento** (`Gz.accent`, lima `#C6F432`) **solo para datos y progreso**: anillos, tendencias, series hechas, el día de hoy. El blanco sigue siendo la acción principal y el rojo, los avisos.
- **Rejilla bento simétrica:** módulos de 1×1 y 2×1 sobre una retícula de 2 columnas. Número grande, unidad y etiqueta pequeñas.
- **Navegación:** Hoy, Plan, Progreso y Ejercicios en una barra de vidrio flotante, más un botón + de registro rápido. Datos y ajustes pasan a un botón del encabezado.
- **Figura animada generada desde el YAML** (`figure:` en cada ejercicio):
  - un maniquí 3D sencillo (articulaciones y segmentos) en vista de tres cuartos, animado entre la posición de inicio y la de giro con un tempo;
  - sin licencias, pesa casi nada, y la misma figura servirá para comparar tu técnica con la cámara.
- **SOLID, aplicado donde aporta:**
  - **S (una responsabilidad):** cada pantalla separa un **controlador** (`ChangeNotifier`: carga y guarda datos) de **widgets** pequeños (solo dibujan).
  - **D (depender de abstracciones):** los controladores reciben lo que usan por el constructor, así se pueden probar sin pantalla.
  - No se crean interfaces "por si acaso": en Flutter eso suele empeorar el código.
- **Transiciones y micro-animaciones** con las herramientas de Flutter (`AnimatedSwitcher`, `TweenAnimationBuilder`, rutas con desvanecimiento). Se respeta "reducir movimiento" del sistema.

## Consecuencias

- CLAUDE.md cambia "ni glassmorphism" por "vidrio solo en capas flotantes" y añade el acento.
- **Riesgo de rendimiento:** se medirá en hardware real cuando sea posible. Hasta entonces, el desenfoque está limitado a 2–3 capas pequeñas por pantalla.
- **La figura es una guía, no una medición:** las poses del YAML son aproximadas y no sustituyen a la técnica descrita en texto.
- Cada ejercicio nuevo debe declarar su `figure:`; el lector la valida y un test comprueba que coincide con los ángulos de `vision:`.
