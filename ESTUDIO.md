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

La cámara de carrera mira directamente al costado del carrito. En Godot, la distancia recorrida elige la pose de rodaje. Al entrar en un tramo de acero, la posición sobre el riel determina el ángulo de giro. El carrito recorre los 32 fotogramas del tirabuzón en uno u otro sentido según el tramo.

La pista se construye una vez por circuito. Su perfil siempre mide 12 píxeles lógicos de altura y cada segmento toma su color de la textura de esmalte o de acero. En las zonas de giro la superficie queda horizontal. Cada pose se apoya en el riel según el borde inferior de su silueta. Si cambias la forma o el encuadre del modelo, revisa los 32 valores de `CONTACT` en `scripts/view.gd`. Cada valor es la coordenada del límite inferior de la región opaca menos 80, medida en el fotograma de 160 × 160.

Si saltas a mitad del giro, la caja termina de rotar en el aire y pierdes el bono de esa sección. La cámara mantiene la escala y anticipa la caída. El contraluz mezcla el color elegido con la iluminación de la ciudad.

## Escena nocturna

`prism.gdshader` dibuja el cielo, el sol a franjas de Oso Ácido, el eclipse de Boca Disco y la cuadrícula del horizonte. Los edificios y los objetos de primer plano se desplazan a velocidades distintas. `print.gdshader` proyecta las miniaturas del oso y la boca en semitonos o caracteres de la tipografía del juego. `gel.gdshader` ilumina el contorno de los carritos.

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
