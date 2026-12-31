# Jodaracers · el estudio de miniaturas

Los dos modelos se construyeron en Blender 4.3.2 a partir de las fotos de los carritos. El script talla las cajas, añade letras en relieve, ejes, llantas, tapas y asas, e ilumina cada modelo con paneles grandes. El relieve fino, el brillo irregular y los rebotes magenta y cian dan a la superficie un aspecto de plastilina barnizada.

## Fotogramas de cada carrito

| Fotogramas en Blender | Acción |
| --- | --- |
| 1 a 8 | Rodaje con vibración de la suspensión |
| 9 a 40 | Una vuelta sobre el eje de avance |
| 41 a 64 | Una vuelta sobre el eje vertical |
| 65 a 80 | Compresión y rebote de la caja |

Abre los archivos de Blender y arrastra el cursor de tiempo para examinar las poses. Cada modelo conserva sus piezas, luces, cámara ortográfica y controles de transformación. Los modelos son independientes del juego. Para llevar cambios manuales al juego, renderiza los 80 fotogramas de cada modelo sobre fondo transparente a 160 × 160. Los archivos van de `build/renders/cart0_00.png` a `cart0_79.png` para EFE y de `cart1_00.png` a `cart1_79.png` para Tío Rico. La pose grande del menú tiene cámara y encuadre propios.

En Godot, la rueda elige la pose de rodaje según la distancia recorrida. Para cada giro de la cinta, la posición longitudinal determina un ángulo de 0 a 360 grados. La malla de la pista y el carrito consultan ese mismo ángulo. En el punto medio las ruedas quedan encima de la caja. La cámara se aparta para dejar ver la salida y el jugador conserva el control del salto. El sombreado de contraluz se aplica en tiempo real y mezcla el color del escenario con el del carrito.

## Regeneración opcional

Para jugar basta con el contenido de `art/`. Para regenerar los modelos y los gráficos desde cero en Linux necesitas Blender 4.3.2, las fuentes DejaVu Sans y Serif Bold en `/usr/share/fonts/truetype/dejavu`, Python 3 y Pillow 13. Los comandos se ejecutan desde la raíz del proyecto. La regeneración desde el script vuelve a crear los modelos. Guarda las modificaciones manuales por separado.

```sh
mkdir -p build/renders
touch build/.gdignore
for team in 0 1; do
  for job in hero frames model; do
    blender -b -t 4 --factory-startup --python-exit-code 1 --python tools/studio.py -- "$job" "$team"
  done
done
for job in bear pin mouth fruit; do
  blender -b -t 4 --factory-startup --python-exit-code 1 --python tools/studio.py -- "$job"
done
python3 tools/art.py
godot --headless --import
```

La serie de 80 imágenes se guarda en una lámina de diez columnas y ocho filas por carrito. Los gráficos de los circuitos y las láminas ya están incluidos en el proyecto.
