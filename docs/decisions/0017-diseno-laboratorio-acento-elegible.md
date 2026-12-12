# 0017 · Diseño "Laboratorio": tonos fríos, acento elegible y datos en mono

Fecha: 2026-12-11 · Estado: aceptada · Fase 4 del ADR 0014 · Evoluciona 0011 y 0012

## Contexto

El usuario pidió un rediseño con acento elegible. En la entrevista rechazó el estilo "acogedor" en los colores y pidió algo técnico, científico y tecnológico, en tonos fríos, pero con una composición acogedora.

Elecciones de la entrevista:
- fondo azul noche;
- acento cobalto por defecto, elegible en Ajustes;
- tipografía mono para los datos;
- rejilla de fondo, etiquetas de instrumento, iconos de línea fina, y bordes y esquinas técnicos.

## Opciones

- **Para el acento:**
  1. **Tema fijo por acento**, con varias copias de los tokens: mucha duplicación.
  2. **Un acento global leído en cada `build`** (`Gz.accent` como getter), que repinta toda la app al cambiar: poco código, sin reiniciar la navegación.
- **Para guardar la preferencia:**
  1. **`shared_preferences`:** una dependencia nueva solo para guardar un valor.
  2. **El almacén seguro que ya usa la app** (`SecretStore`): sin dependencia nueva.
- **Para los iconos:**
  1. **Material Symbols de peso variable:** una dependencia nueva y pesada.
  2. **`CupertinoIcons`:** 1322 iconos de línea estilo SF que ya trae `cupertino_ui`.
- **Para la tipografía:**
  1. **Solo Inter con cifras tabulares:** sin descargas.
  2. **JetBrains Mono** (OFL), incluida en la app: aspecto de instrumento y cifras que no bailan.

## Decisión

En cada caso, la opción 2. Además:

- **Tokens nuevos** (`lib/app/theme.dart`):
  - fondo `#090D14`;
  - superficies azuladas con borde fino;
  - `gridMinor` y `gridMajor`;
  - radios 12 y 16 (antes 18 y 26);
  - recuperación en violeta `#A78BFA`, para separarla del cobalto.
- **Acentos:** cobalto, cian eléctrico, menta y naranja.
  - Si el acento choca con una métrica, esa métrica cambia: con cian, la fuerza pasa a azul; con menta, el peso pasa a lima.
- **Rejilla de papel milimetrado** en `LightField`: cada 24 px, más marcada cada 4 celdas, con paralaje. Los orbes de luz son más tenues y fríos.
- **Marcas de esquina** (`GzCard(marked: true)`) solo en las piezas protagonistas: sesión de hoy, bloque, forma y fatiga, e informe técnico.
- **JetBrains Mono v2.304** (4 pesos, ~1,1 MB) en cifras (`Gz.number`), etiquetas (`Gz.kickerStyle`) y unidades (`Gz.monoStyle`). Inter sigue en los textos.
- **Iconos:** se cambiaron los Material por `CupertinoIcons`, salvo la mancuerna (`fitness_center`) y los cubiertos, que no tienen equivalente.
- **Corrección de la fase 1:** el plan por prioridades, sin límite de tiempo, generaba sesiones de ~98 min.
  - El límite por defecto pasa a 60 min (`defaultPlanMinutes`), también en los planes que ya existen al migrar al esquema 6.
  - "Hoy" usa la misma estimación de duración que el plan.

## Consecuencias

- `Gz.accent`, `Gz.training`, `Gz.strength` y `Gz.weight` ya no son constantes: no pueden ir en expresiones `const`, y el analizador lo detecta.
- Cambiar el acento reconstruye todos los elementos (`repaintAll`). Es un coste puntual y no pierde la pantalla en la que estás.
- El APK crece ~1,1 MB por la fuente.
- Las capturas de las pantallas se revisaron con datos reales de 8 semanas y con dos acentos.
- El rendimiento del vidrio y la rejilla en el teléfono real sigue sin medir.
