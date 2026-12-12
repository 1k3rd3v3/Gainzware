# 0019 · Figura 2D biomecánica: cuerpo con forma, músculos activos, ROM y fases

Fecha: 2026-12-11 · Estado: aceptada · Evoluciona el ADR 0007

## Contexto

El usuario quería animaciones 3D anatómicas de alta fidelidad. El ADR 0018 dejó la 3D fuera por ahora:
- el pack barato no cubre los ejercicios;
- Mixamo exige una cuenta;
- haría falta un motor 3D nativo, todavía en beta.

Así que pidió mejorar la figura 2D. La figura del ADR 0007 era un maniquí de cilindros con un parche de color por músculo, sin fases ni recorrido.

## Opciones

1. **Ilustraciones por ejercicio (SVG o Lottie):** encargarlas, o crearlas una a una para 54 ejercicios. No escala; cada ejercicio nuevo requeriría arte nuevo.
2. **Mejorar la figura generada por datos:** el mismo esqueleto 3D de la ficha (`figure:`), dibujado con formas anatómicas. Sirve para todos los ejercicios sin trabajo extra.

## Decisión

Opción 2, en `lib/app/ui/exercise_figure.dart`, `lib/library/figure.dart` y `lib/library/technique_guide.dart`:

- **Segmentos anatómicos:** cada hueso es una forma con grosor al inicio, en el vientre y al final (deltoides y bíceps en el brazo, antebrazo que se afina, muslo que se estrecha hacia la rodilla, gemelo alto), con sombreado cilíndrico. El tronco tiene volumen y forma de V: hombros anchos, cintura y caderas.
- **Músculos encima de su segmento:** pectoral, dorsal, trapecio, glúteo, abdomen, deltoides, bíceps, tríceps, cuádriceps, isquiotibiales y gemelo, cada uno delante o detrás del hueso.
  - Los principales se pintan con el acento y su intensidad sigue la fase: concéntrica 100 %, giro 90 %, excéntrica 70 %, inicio 35 % (`FigurePhase.activation`).
  - Los secundarios, más tenues.
  - La activación por fase es una **ayuda visual**, no una medición de EMG.
- **Arco del ROM** en la articulación que mide la visión: punteado de la posición de inicio a la de giro y sólido hasta donde va ahora. Va acompañado del rótulo "Codo 55° · ROM 160→55°".
- **Rótulo de la fase** con su duración y una barra de avance ("CONCÉNTRICA · 1,0 s"), derivado del tempo de la animación (`FigureSpec.phaseAt`).
- **Paso a paso en la ficha:** una línea de tiempo con inicio, concéntrica, giro y excéntrica, en el orden en que ocurren.
  - Se genera desde el patrón de movimiento, los ángulos de `vision.rep` y el tempo (`phaseGuide`), así que todo ejercicio nuevo la tiene sin escribir texto.
  - Las instrucciones de la ficha quedan debajo como "Detalles de la ejecución", y los errores comunes siguen igual.

## Consecuencias

- No hay dependencias nuevas ni assets: todo sale de la ficha YAML.
- Sigue siendo un maniquí estilizado, no un render anatómico. La ficha lo dice: "guía aproximada, no una medición".
- Si algún día se compran o encargan animaciones 3D (ADR 0018), esta figura queda como respaldo sin conexión.
- Probado con `test/library/technique_guide_test.dart`: las cuatro fases en los 54 ejercicios, el orden en curl y en press, y las fases de la animación. También se revisó visualmente con capturas renderizadas y en el emulador.
