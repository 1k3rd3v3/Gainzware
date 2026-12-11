# 0013 — Visión menos exigente: umbrales adaptativos, ángulos en 3D, fases y fin de serie

- **Estado:** aceptada
- **Fecha:** 2026-12-11

## Contexto

El usuario reportó errores en la visión y pidió que sea más fácil de usar. Concretamente:
- menos exigente y que funcione desde más ángulos;
- más precisa y con más datos;
- con voz;
- que indique las fases del movimiento, las correcciones técnicas, cuándo terminar la serie y el RIR.

La revisión del código encontró estas causas de fallo:

1. **El lado se fijaba para siempre** en el primer fotograma. Si ese fotograma elegía el brazo equivocado, o te girabas, no contaba nada en toda la serie.
2. **Umbrales fijos de la ficha** (50 % y 35 % del recorrido ideal). Con un recorrido algo menor que el ideal, o con la cámara en diagonal (la proyección 2D "acorta" los ángulos), nunca se llegaba al umbral y no contaba.
3. **Encuadre estricto:** había que estar exactamente de perfil o de frente y ver también los puntos de los fallos. Si no, la serie no empezaba.
4. **Errores del modelo silenciosos:** una excepción de ML Kit en cada fotograma no se veía en ninguna parte.
5. **Solo cámara trasera:** con el teléfono apuntándote, no veías la pantalla.

## Opciones

| Opción | A favor | En contra |
|---|---|---|
| Bajar los umbrales fijos | Simple | Cuenta balanceos como repeticiones; no arregla la vista en diagonal |
| **Umbrales adaptativos a tu recorrido + 3D fuera de la vista ideal** | Cuenta tu recorrido real desde más ángulos; el aviso de recorrido parcial sigue comparando con la ficha | Más lógica que calibrar; la z de ML Kit es ruidosa |
| Cambiar a MediaPipe (modelo heavy) | Más preciso en 3D | Canal nativo nuevo; habría que validarlo antes (CLAUDE.md) |

## Decisión

- **Umbrales adaptativos:** la primera repetición usa umbrales de la ficha más permisivos (42 % y 30 %). Las siguientes, el 50 % y el 30 % de TU recorrido medido, con un mínimo del 30 % del de la ficha.
- **Ángulos en 3D** con la profundidad de ML Kit cuando la vista no es la ideal. En la vista ideal se sigue usando 2D, que es más estable.
- **Encuadre:**
  - solo bloquea si no se ven los tres puntos del ángulo que cuenta;
  - lo demás son notas: "para revisar la técnica necesito ver la cadera", "mido en 3D".
- **Cambio de lado** si el brazo vigilado se pierde 0,5 s, solo entre repeticiones.
- **Fases** (reposo, esfuerzo, giro, control):
  - en pantalla, con color y un medidor del recorrido;
  - por voz, una palabra por fase, adaptada al ejercicio; se puede apagar.
- **Fin de serie** (4 s quieto o 3 s fuera de cámara): voz y aviso con cuántas hiciste, el RIR estimado y un botón para guardar. **No rellena tu RIR**, para no contaminar la calibración.
- **Aviso de esfuerzo en dos escalones:** "una más y termina" al llegar a tu RIR objetivo, y "para aquí" al pasarlo. En la última serie de un aislamiento no pide parar.
- **Más datos:**
  - por repetición: pico de velocidad, pausa en el giro, tiempo bajo tensión y si se midió en 3D;
  - en el resumen: tempo medio, tiempo bajo tensión total y velocidad máxima.

  El final de cada repetición se estima con la velocidad del momento.
- **Cámara:**
  - frontal por defecto (te ves) y conmutable;
  - esqueleto dibujado, con el segmento que cuenta resaltado y su ángulo;
  - fps reales a la vista;
  - errores del modelo visibles en pantalla.
- Constantes y fundamento en `docs/science/vision-coach.md`.

## Consecuencias

- **Probado solo con poses sintéticas** (`test/vision/rep_analyzer_adaptive_test.dart`), no con video real. La precisión en 3D y los umbrales nuevos deben validarse con grabaciones anotadas en `test/fixtures/vision/` (sigue vacío).
- **Recorrido parcial constante:** cuenta todas las repeticiones, pero el aviso de recorrido parcial sigue saltando. Es lo esperado: cuenta lo que haces y te dice cómo mejorarlo.
- **Cámara frontal:** suele tener menos resolución que la trasera. Si la precisión baja, se cambia con un toque.
- **Rendimiento:** el vidrio de los controles de la sesión puede quedar sobre la cámara si desplazas la lista. Si el Motorola baja de 20 fps, se quita ahí.
