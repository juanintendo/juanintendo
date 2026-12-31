# Jodaracers · Vértigo 0.7.0

Carreras de cavas EFE y Tío Rico sobre una rueda en Godot 4.7.2. Cada bando conserva su acabado original y ofrece cinco variantes de color. La elección es visual y ambos usan la misma física.

**[Descarga Vértigo para Windows y Linux](https://github.com/juanintendo/juanintendo/releases/tag/v0.7.0-vertigo)**

![Carrera a contraluz sobre el agua en Sol de Sal](docs/sal.jpg)

## Circuitos

| Circuito | Longitud | Por dónde pasar |
| --- | ---: | --- |
| Oso Ácido | 5,696 km | Bajo la cara del oso de gomita |
| Pulso Polar | 6,016 km | Entre dos bobinas animadas |
| Sol de Sal | 4,872 km | Bajo las costillas de un fósil en la costa |
| Flíper Lunar | 5,172 km | Por el haz del platillo y después entre las paletas |

Deja la rueda apoyada al cruzar el centro de cada paso y ganarás 400 puntos e impulso. Las paletas de Flíper Lunar también te lanzan al aire. Las zonas de práctica alternan entre rectas de entrada, techos y salidas de curvas. Las simulaciones de carrera duraron entre 1 min 24 s y 1 min 58 s.

![Puerta de gomita de Oso Ácido](docs/oso.jpg)



**Para ver una carrera**, pulsa ↓ en el menú para elegir **Exhibición** y luego Enter. Dos pilotos automáticos corren con los carritos elegidos. Puedes pausar y volver al menú con Esc y Q. Esta modalidad deja intactos tus récords y fantasmas.

## Primera carrera

En Windows x64, extrae el ZIP. Ejecuta `Jodaracers.exe` para jugar o `Instalar-Jodaracers.exe` para tenerlo en Inicio. El instalador solo afecta al usuario actual. Los binarios de prueba no tienen firma digital. En Linux, extrae el ZIP y ejecuta `Jodaracers.x86_64`. Si se perdió el permiso, usa `chmod +x Jodaracers.x86_64`. Para la edición HTML usa un navegador reciente con WebGL 2 y DecompressionStream. Si el navegador bloquea los archivos locales, ejecuta `python3 -m http.server 7711 --bind 127.0.0.1` en la carpeta del HTML y ábrelo desde ese servidor.

Usa ← y → en el menú para elegir uno de los cuatro circuitos. En **Duelo CPU** gana quien cruza antes. En **Crono** corres contra el fantasma de tu mejor tiempo en ese circuito, registrado en Duelo CPU o Crono. Cada circuito tiene sus propias marcas para Vértigo.

| Acción | Teclado | Mando tipo Xbox |
| --- | --- | --- |
| Cambiar circuito / modo | ← → / ↑ ↓ | Cruceta |
| Cambiar bando | B | B |
| Cambiar color / ver controles | Tab / H | Y / X |
| Jugar | Enter | A |
| Acelerar / frenar | Mantén el sentido de avance / pulsa el contrario | Cruceta o palanca izquierda |
| Saltar | Espacio o ↑ | A |
| Mortal adelante / atrás | Z / X | RB / LB |
| Giro de cava / Z flip | C / V | B / Y |
| Giro completo de 360° | ↓ | Cruceta ↓ |
| Contragiro | H | X |
| Roll / mesa | F / G | Cruceta ↑ / LB + RB |
| Pausa / reintentar | Esc / R | Start / View (Select) |
| Volver al menú en pausa | Q | B |
| Volver al menú tras la meta | Esc | B |
| Silenciar todo | M | |

En pantalla táctil, toca los selectores y Jugar. La aceleración es automática. Usa los botones sobre el marcador inferior para frenar, saltar y hacer trucos. Toca la franja superior para pausar.

## El contragiro

Pulsa **X** en el mando o **H** en teclado para que la cava y la rueda giren en sentidos contrarios sobre la pista. Cuesta tres segundos de recarga y dura 0,58 s. El indicador **CONTRA** se vuelve azul cuando está listo. Da 150 puntos en pista normal o 350 si lo inicias en un tornillo. Cruza el aro dorado durante el giro para activar **Vórtice**, sumar 600 puntos y acelerar. También puedes combinarlo con un mortal.

![Contragiro en una recta](docs/contragiro.webp)

## Cómo volar

- Toca **RB** o **LB** en el aire para completar un mortal. Mantén **RB** para inclinar la punta y caer antes, o **LB** para levantarla y prolongar el vuelo. En teclado usa **Z** y **X**, respectivamente. Suelta para centrarte. El indicador junto a la rueda muestra la inclinación.
- Si mantienes la aceleración, conservas la velocidad al terminar el turbo y al subir una pendiente. Los golpes, las trampas, una caída o un aterrizaje fallido sí te frenan.

- Mantén → desde la salida aunque el tornillo te dé la vuelta. Si sueltas, vuelve a acelerar en la dirección de las flechas. Al parar, la cava se balancea y al cabo de 2,2 s señala el camino. Después gira hacia la cámara y da dos saltitos sin mover la posición de carrera.
- Las rectas **Flatland** y los techos tienen aceleradores y espacio para practicar sin trampas. En el techo, el salto sale hacia abajo y la rueda vuelve a pegarse por debajo. Pulsa ↑ en la cruceta o F en el teclado sobre el suelo para un rollout.
- Los muelles amarillos te lanzan solos. Recoge las cerezas en el aire para ganar 150 puntos e impulso sin interrumpir el movimiento.
- El **acero azul** sujeta la rueda al tubo, incluso en los tramos invertidos. En el centro del tornillo pulsa salto al pasar por el **aro dorado**. Ganas 250 puntos y otro impulso. Una salida limpia por encima de 66,6 km/h suma 500 puntos y 0,72 segundos de turbo.
- Pisa las flechas verdes para acelerar y enlaza trucos para alcanzar 226 km/h. El jarabe rosa te frena, las púas te hacen rebotar y ambos cortan el turbo. Salta para esquivarlos.
- Sigue la línea punteada en los huecos. Aún puedes saltar entre 95 y 141 ms después de salir del borde, según la velocidad. Los megasaltos llevan un muelle de lanzamiento. Si caes, reapareces en el siguiente borde tras perder tiempo y combo.
- En el aire, pulsa LB y B juntos (X y C en teclado) para hacer **Hélice**. La cava gira mientras la rueda completa el mortal. Puedes dejar un truco en cola mientras gira el anterior. En teclado prueba Z y luego X para **Péndulo**, V + C para **Supernova** o X + V para **Eclipse**. Pulsa las teclas en secuencia.
- Aterriza con el giro terminado para sumar puntos y turbo. Un giro a medias rompe la cadena y te frena. El multiplicador de puntos llega a ×8. Repetir el mismo truco vale el 60 %.
- Salta de nuevo en menos de 1,45 s para mantener la cadena. Pulsa salto en los últimos 115 ms del vuelo antes de clavar un truco para enlazar un salto, con 250 puntos extra y 0,35 s adicionales de turbo.
- Para un **rebote de cabeza**, empieza un mortal tarde y pulsa salto justo antes de aterrizar con la cava hacia el suelo. Solo puedes usarlo una vez por vuelo.

## Música

Los ejecutables de Vértigo incluyen Neon Apocalypse – J.B – Mix en Oso Ácido y Sol de Sal, y Chroma Velocity en Pulso Polar y Flíper Lunar. La iluminación responde a la energía de las frecuencias graves. Los MP3 y sus curvas de energía son archivos locales excluidos de Git. Puedes abrir el proyecto sin ellos. Para usar otros temas, arrastra un MP3 u OGG al menú de cada circuito en escritorio. El tema que importes tendrá prioridad.

Si reemplazas los archivos locales `audio/sierra.mp3` y `audio/fundicion.mp3`, regenera las curvas antes de exportar con `python3 tools/pulses.py`. Necesitarás FFmpeg y NumPy. También puedes consultar las [propuestas para Suno](audio/SUNO.md).

## Desarrollo

Importa `project.godot` en Godot 4.7.2 y pulsa F5. No necesitas complementos. El juego dibuja a 960 × 540 sobre una cuadrícula lógica de 480 × 270. La simulación de 120 Hz se separa del renderizado. Las marcas y preferencias se guardan en `user://marcas.cfg`.

```sh
godot --headless --import
godot --headless -s tests/race.gd
godot --headless -s tests/flow.gd
godot --headless -s tests/magnet.gd
godot --headless -s tests/vertigo.gd
godot --path .
```

- `scripts/course.gd` define las alturas, puentes, giros, muelles y cerezas de cada circuito. Cada muestra corresponde a cuatro píxeles de recorrido por el riel.
- `scripts/racer.gd` contiene la física, las reglas de puntuación y el piloto automático.
- `scripts/game.gd` gestiona los controles, el estado de carrera, la cámara y las repeticiones. `scripts/view.gd` dibuja el juego. `scripts/sound.gd` controla efectos y pistas importadas.
- `art/` contiene gráficos listos para usar. Los scripts para regenerarlos están en `tools/`. Consulta [el proceso de animación](ESTUDIO.md).
- `tests/race.gd` compara cinco estrategias en cada pista y comprueba frenado, rebote, caída y continuidad de los puentes. `tests/flow.gd` comprueba los selectores, la órbita de la rueda en los 66 tornillos y la presencia de paredes verticales. Completa los cuatro circuitos, reproduce los fantasmas y verifica que Exhibición preserve los récords usando un archivo temporal propio. `tests/magnet.gd` verifica los botones del mando mediante llamadas simuladas, los dos ejes de giro, la dirección al salir del techo, el reposo y las acrobacias. `tests/vertigo.gd` comprueba la conservación de velocidad, la duración de vuelo según el botón, los saltitos de espera, el contragiro y la recarga en los cuatro circuitos.

Para generar los binarios instala las plantillas oficiales de Godot 4.7.2 y ejecuta desde la raíz en una terminal Bash.

```sh
mkdir -p build/linux build/windows build/web
touch build/.gdignore
godot --headless --export-release Linux
godot --headless --export-release Windows
godot --headless --export-release Web
python3 tools/standalone.py
```

El último paso empaqueta la exportación web en `build/Jodaracers.html`. Incluye los avisos de licencia de Godot. Distribuye también `GODOT-NOTICES.txt` con los binarios nativos.


Para compilar el instalador tras exportar Windows usa NSIS 3.11 y ejecuta `makensis tools/instalar.nsi`. El resultado queda en `build/Instalar-Jodaracers.exe`. Para crear los tres ZIP de distribución, ejecuta `bash tools/paquetes.sh`.

## Referencias de diseño

Las notas comunitarias sobre [tramos especiales](https://github.com/malmazuke/unirally-reconstruction/blob/HEAD/docs/research/R-0047-special-tiles.md) describen barro, elevación, impulso y tornillo. Las [notas sobre Hunter](https://github.com/malmazuke/unirally-reconstruction/blob/HEAD/docs/research/R-0052-hunter-effects.md) documentan, entre otros efectos, ralentización, rebotes y cambio de controles. Vértigo adapta las ideas de pérdida de velocidad y rebote en forma de jarabe y púas con aviso. Los trazados, valores de física, gráficos y reglas de puntuación son propios.

Las notas comunitarias sobre [familias de acrobacias](https://github.com/malmazuke/unirally-reconstruction/blob/HEAD/docs/research/R-0042-stunt-name-captions.md) y [pruebas de mando](https://github.com/gamesbyian/UR-Recomp/blob/HEAD/docs/knowledge/movement-physics-and-stunts.md) orientaron los trucos. Los botones se adaptaron a los carritos y a los mandos actuales.
