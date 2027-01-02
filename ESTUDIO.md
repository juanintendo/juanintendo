# Los Cremosos · el estudio de miniaturas

Los dos modelos se construyeron en Blender 4.3.2 a partir de las fotos de los carritos. El script talla las cajas, añade letras en relieve, una horquilla, un neumático ancho con aros esmaltados, tapas y asas, e ilumina cada modelo con paneles grandes. El relieve fino, el brillo irregular y los rebotes magenta y cian dan a la superficie un aspecto de plastilina barnizada.

## Fotogramas de cada carrito

| Fotogramas en Blender | Acción |
| --- | --- |
| 1 a 8 | Rodaje con vibración de la suspensión |
| 9 a 40 | Una vuelta sobre el eje de avance |
| 41 a 64 | Una vuelta sobre el eje vertical |
| 65 a 80 | Compresión y rebote de la caja |

Abre los archivos de Blender y arrastra el cursor de tiempo para examinar las poses. Cada modelo conserva sus piezas, luces, cámara ortográfica y controles de transformación. Los modelos son independientes del juego. Para llevar cambios manuales al juego, renderiza los 80 fotogramas de cada modelo sobre fondo transparente a 160 × 160. Los archivos van de `build/renders/cart0_00.png` a `cart0_79.png` para EFE y de `cart1_00.png` a `cart1_79.png` para Tío Rico. La pose grande del menú tiene cámara y encuadre propios.

La cámara de carrera mira directamente al costado del carrito. En Godot, la distancia recorrida elige la pose de rodaje. Al entrar en un tramo de acero, la posición sobre el riel determina el ángulo de giro. El carrito recorre los 32 fotogramas del tirabuzón en uno u otro sentido según el tramo.

La malla del riel se construye una vez por circuito y queda fija. El recorrido se integra por longitud de arco a intervalos de cuatro píxeles. El ángulo local controla las curvas y permite subir una pared de 90° o incluso sobrepasar la vertical. El radio de giro suma los seis píxeles del tubo y la distancia del pivote al borde del neumático. La proyección de ese radio sobre la normal local coloca la rueda a cada lado. El signo de la profundidad determina cuándo el tubo tapa parte de la cava.

En los tornillos de retorno, dos diagonales enlazadas por una pared vertical invierten el sentido de marcha. El suelo sigue fijo y la gravedad de los saltos en el techo apunta hacia arriba. La inclinación a máxima velocidad alcanza unos 42° y pivota sobre el eje de la rueda.

## Los doce principios en carrera

| Principio | Aplicación |
| --- | --- |
| Compresión y estiramiento | La caja se comprime antes del muelle y al aterrizar. La silueta se estira durante el despegue. |
| Anticipación | La suspensión se carga al aproximarse a la rampa y una línea de puntos avisa del hueco. |
| Puesta en escena | La cámara muestra la salida de la curva y deja el horizonte estable en las paredes. |
| Acción directa y pose a pose | Las poses del modelo se combinan con partículas simuladas libremente. |
| Acción continuada y superposición | La inclinación responde con inercia y la tapa rebota al recuperar altura. |
| Aceleración y desaceleración | Las acrobacias suavizan la entrada y la salida del giro. |
| Arcos | Los saltos siguen una trayectoria balística y los tornillos describen una hélice alrededor del tubo. |
| Acción secundaria | Las banderas ondean y las estelas siguen la trayectoria reciente de la rueda. |
| Ritmo | La velocidad regula el rodaje, el tiempo en el aire, el margen al saltar tarde y la velocidad de los trucos. |
| Exageración | El impulso abre líneas de velocidad. Las caídas incluyen una voltereta antes de reaparecer. |
| Dibujo sólido | La horquilla, las llantas y las caras de la cava se renderizan desde un modelo tridimensional. |
| Atractivo | Las siluetas compactas conservan los colores, los rótulos propios y la iluminación de contorno. |

## Escenas nocturnas

Los dos primeros circuitos recorren cinco fondos cada uno. En Oso Ácido la ciudad da paso a un remolino de tinta, franjas de caramelo, un eclipse solar y una bandera psicodélica. Pulso Polar atraviesa un eclipse frío, ondas de sonido, un túnel cuadrado, una aurora y cristales. Los cambios se activan por distancia. El oso, el imperdible, la paleta, el disco, el casete y la proyección ASCII ocupan cada uno una sola zona del recorrido.

## Prisma

En Sol de Sal el sombreado de la cava aísla las tintas de los logotipos en los fotogramas de carrera. El sol se refleja en franjas de agua desplazadas de forma independiente, con islas y veleros en distintos planos. En Flíper Lunar la cámara pasa de un planeta anillado a un túnel de cuadros y un campo de bolas de acero.

El oso de gomita y el platillo se modelaron en Blender para que cada abertura coincida con la pista al cruzar el centro. Sus renders se copian con `cp build/renders/{gate,saucer}.png art/` en Bash después de ejecutar Blender.

## Vértigo

El contragiro utiliza una lámina de 16 columnas y 32 filas por equipo. Cada columna avanza el giro opuesto de la horquilla y la cava. El neumático rota sobre su propio eje dentro de la horquilla. Cada fila representa el ángulo de la pista alrededor del tubo. Godot escoge ambas coordenadas por separado para que la velocidad del truco sea independiente de la trayectoria.

El giro hacia la cámara usa seis poses de la cava. Las dos parábolas cortas y la compresión antes y después del salto solo se aplican al dibujo. El piloto puede acelerar en cualquier momento. En Sol de Sal, el primer contraluz entra entre el 4,2 % y el 9,5 % de la carrera.

## Regeneración opcional

Para jugar basta con el contenido de `art/`. Para regenerar los modelos y los gráficos desde cero en Linux necesitas Blender 4.3.2, las fuentes DejaVu Sans y Serif Bold en `/usr/share/fonts/truetype/dejavu`, Python 3 y Pillow 13. Los comandos se ejecutan desde la raíz del proyecto. La regeneración desde el script vuelve a crear los modelos. Guarda las modificaciones manuales por separado.

```sh
mkdir -p build/renders
touch build/.gdignore
for team in 0 1; do
  for job in hero frames seat counter model; do
    blender -b -t 4 --factory-startup --python-exit-code 1 --python tools/studio.py -- "$job" "$team"
  done
done
for job in bear pin fruit gate saucer; do
  blender -b -t 4 --factory-startup --python-exit-code 1 --python tools/studio.py -- "$job"
done
python3 tools/art.py
python3 tools/counter.py
godot --headless --import
```

La serie de 80 imágenes se guarda en una lámina de diez columnas y ocho filas por carrito. El trabajo adicional `seat` genera 24 poses por equipo donde solo gira la cava. Se empaquetan en una lámina de seis columnas por cuatro filas, que se usa también en el rollout y los mortales combinados. Las láminas ya están incluidas en el proyecto.
