# 0016 · Visión técnica: nota de técnica, trayectoria, simetría y curvas

Fecha: 2026-12-11 · Estado: aceptada · Fase 3 del ADR 0014

## Contexto

Tras el ADR 0013, la visión ya contaba repeticiones, fases, tempo, velocidad, RIR estimado y fallos. El informe de cada serie, sin embargo, era una lista de texto, y nada resumía la calidad de la serie ni enseñaba cómo fue el movimiento.

El usuario pidió una visión "más técnica", con más datos e imágenes.

## Opciones

1. **Seguimiento de la barra o la mancuerna** (detección de objetos). Es el "bar path" real, pero necesita un segundo modelo, cuesta fps y no hay datos para entrenarlo. Queda fuera de alcance (ADR 0004).
2. **Trayectoria de un punto del cuerpo** (muñeca, codo, cadera…). Los datos ya están en la pose, sin coste extra.
3. **Nota de técnica "caja negra"** (un modelo entrenado). Imposible con un solo usuario, y va contra el principio de recomendaciones explicables.
4. **Nota de técnica por partes con pesos explícitos.** Explicable, ajustable y comprobable con tests.

## Decisión

Opciones 2 y 4:

- **Por repetición** (en `RepMetrics`):
  - curva del ángulo (24 muestras);
  - trayectoria del punto del ángulo principal que más se mueve, en largos de tronco;
  - asimetría izquierda–derecha cuando se ven los dos lados.
- **Nota de técnica 0–100** (`lib/vision/technique.dart`), con 5 partes y pesos fijos: recorrido 30, técnica 30, control 20, estabilidad 10 y simetría 10. Lo que no se mide no cuenta.
- **Nota de la serie:** la media de las repeticiones (85 %) más la constancia del recorrido (15 %).
- **Repetibilidad de la trayectoria:** la distancia de cada repetición a la trayectoria media de la serie.
- **Informe técnico** (`SetReportCard`), con:
  - un anillo con la nota y la corrección principal;
  - el desglose por partes, cada una con su porqué;
  - velocidad y nota de cada repetición;
  - las curvas del ángulo superpuestas y la trayectoria;
  - todos los datos en un desplegable.
- **En vivo:** la estela del punto que se mueve, la nota de la última repetición y la simetría. La voz dice la nota al guardar ("Técnica 86 de 100").

## Consecuencias

- No hay dependencias nuevas ni coste de fps relevante: solo aritmética sobre puntos que ya se calculaban.
- Como antes, los datos técnicos no se guardan en la base (ADR 0009): son provisionales hasta validar la visión con los videos anotados.
- Pesos y cortes son suposiciones del motor (`docs/science/vision-coach.md`). La nota resume lo que ve la cámara; no "mide" la calidad del estímulo.
- La simetría casi nunca se puede medir de perfil (el lado lejano está tapado). Es útil sobre todo en los ejercicios de frente.
- Queda pendiente la fase 4: el rediseño.
