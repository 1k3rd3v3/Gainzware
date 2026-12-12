# 0015 · Estadísticas: previsión, forma y fatiga, mapa muscular

Fecha: 2026-12-11 · Estado: aceptada · Fase 2 del ADR 0014

## Contexto

Progreso era una lista larga de tarjetas: peso, comida, constancia, fuerza, RIR y volumen. Mostraba sobre todo el estado de hoy. No decía hacia dónde vas, ni cuánta fatiga arrastras, ni qué músculos están frescos.

El usuario pidió mejores estadísticas, gráficas, imágenes, un "modelo computacional" y "la mayor cantidad de datos".

## Opciones

1. **Librería de gráficas** (p. ej. `fl_chart`):
   - rápida de montar;
   - añade una dependencia;
   - su estilo cuesta de encajar con el diseño;
   - no trae mapa corporal.
2. **Pintar con `CustomPainter`**:
   - sin dependencias;
   - control total del estilo técnico;
   - más código propio, que hay que probar.
3. **Modelo estadístico avanzado** (bayesiano o mixto):
   - más preciso en teoría;
   - con un solo usuario y pocas semanas de datos no compensa;
   - difícil de explicar.

## Decisión

- **Gráficas propias con `CustomPainter`** (opción 2):
  - `LineChart`: líneas, franjas de incertidumbre y marca de "hoy";
  - `BodyMap`: figura esquemática de frente y de espalda, tocable.
- **Modelos simples y explicables** en `lib/engine/analytics.dart`, Dart puro:
  - **Tendencia con previsión:** regresión lineal de las últimas 8 semanas, con previsión a 4 semanas y su intervalo de predicción al 95 % (t de Student). Se usa para el e1RM de cada multiarticular y para la tendencia del peso.
  - **Forma y fatiga:** modelo de impulso-respuesta de Banister. Fitness = media exponencial de 42 días de las series duras ponderadas por esfuerzo; fatiga = la de 7 días. Forma = fitness − fatiga, en % del fitness, con 4 estados.
  - **Fatiga por músculo:** cada serie dura decae a la mitad cada 24 h. Alimenta el mapa en modo "Carga".
  - **Historial de volumen:** series duras por músculo de 8 semanas, en un mapa de calor coloreado según tu objetivo del ADR 0014.
  - **Récords de los últimos 30 días**, sesiones y series de la semana.
- **Progreso se divide en 4 áreas**: Resumen, Fuerza, Volumen y Cuerpo.

## Consecuencias

- No hay dependencias nuevas.
- Las gráficas se prueban con widgets, incluida una prueba de las 4 áreas con 7 semanas de datos que detecta desbordes de diseño.
- Los modelos tienen límites, y la UI y `docs/science/estadisticas.md` los explican:
  - El modelo de Banister se creó para deportes de resistencia; sus constantes no están validadas para la hipertrofia.
  - La regresión lineal no capta la desaceleración natural del progreso, así que la previsión es solo a 4 semanas y se presenta como "guía, no promesa".
  - El mapa es esquemático, no anatómico.
- Las fases 3 (visión técnica) y 4 (rediseño) siguen pendientes.
