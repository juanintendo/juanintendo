# Jodaracers · Órbita 0.4.0

Carreras de cavas EFE y Tío Rico sobre una rueda en Godot 4.7.2. Cada bando conserva su acabado original y ofrece cinco variantes de color. La elección es visual y ambos usan la misma física.

[Descargar la edición jugable para Windows y Linux](https://github.com/juanintendo/juanintendo/releases/tag/v0.4.0-orbita)

![Tornillo vertical en Oso Ácido](docs/twist.webp)

**Para ver una carrera**, pulsa ↓ en el menú para elegir **Exhibición** y luego Enter. Dos pilotos automáticos corren con los carritos elegidos. Puedes pausar y volver al menú con Esc y Q. Esta modalidad deja intactos tus récords y fantasmas.

## Primera carrera

En Windows x64, extrae el ZIP. Ejecuta `Jodaracers.exe` para jugar o `Instalar-Jodaracers.exe` para tenerlo en Inicio. El instalador solo afecta al usuario actual. Los binarios de prueba no tienen firma digital. En Linux, extrae el ZIP y ejecuta `Jodaracers.x86_64`. Si se perdió el permiso, usa `chmod +x Jodaracers.x86_64`. Para la edición HTML usa un navegador reciente con WebGL 2 y DecompressionStream. Si el navegador bloquea los archivos locales, ejecuta `python3 -m http.server 7711 --bind 127.0.0.1` en la carpeta del HTML y ábrelo desde ese servidor.

Elige **Oso Ácido** (1,6 km) para empezar y **Pulso Polar** (1,92 km) para apretar. En **Duelo CPU** gana quien cruza antes. En **Crono** corres contra el fantasma de tu mejor tiempo en ese circuito, registrado en Duelo CPU o Crono. Cada circuito tiene sus propias marcas para Órbita.

| Acción | Teclado | Mando tipo Xbox |
| --- | --- | --- |
| Cambiar circuito / modo | ← → / ↑ ↓ | Cruceta |
| Cambiar bando | B | B |
| Cambiar color / ver controles | Tab / H | Y / X |
| Jugar | Enter | A |
| Acelerar / frenar | Mantén → / ← o D / A | Cruceta o palanca izquierda |
| Saltar | Espacio o ↑ | A |
| Front / Back | Z / X | X / Y |
| Giro / Cometa | C / V | B / RB |
| Pausa / reintentar | Esc / R | Start / LB |
| Volver al menú en pausa | Q | B |
| Volver al menú tras la meta | Esc | B |
| Silenciar todo | M | |

En pantalla táctil, toca los selectores y Jugar. La aceleración es automática. Usa los botones sobre el marcador inferior para frenar, saltar y hacer trucos. Toca la franja superior para pausar.

## Cómo volar

- Mantén la aceleración desde la salida. Los muelles amarillos te lanzan solos. Recoge las cerezas en el aire para ganar 150 puntos e impulso sin interrumpir el movimiento.
- El **acero azul** sujeta la rueda al tubo, incluso en los tramos invertidos. En el centro del tornillo pulsa salto al pasar por el **aro dorado**. Ganas 250 puntos y otro impulso. Una salida limpia por encima de 66,6 km/h suma 500 puntos y 0,72 segundos de turbo.
- Pisa las flechas verdes para alcanzar 226 km/h. El jarabe rosa te frena, las púas te hacen rebotar y ambos cortan el turbo. Salta para esquivarlos.
- Sigue la línea punteada en los huecos. Aún puedes saltar entre 95 y 141 ms después de salir del borde, según la velocidad. Los megasaltos llevan un muelle de lanzamiento. Si caes, reapareces en el siguiente borde tras perder tiempo y combo.
- En el aire, pulsa Z y después C para hacer **Hélice**. Puedes dejar un truco en cola mientras gira el anterior. Prueba Z + X para **Péndulo**, V + C para **Supernova** o X + V para **Eclipse**. Pulsa las teclas en secuencia.
- Aterriza con el giro terminado para sumar puntos y turbo. Un giro a medias rompe la cadena y te frena. El multiplicador de puntos llega a ×8. Repetir el mismo truco vale el 60 %.
- Salta de nuevo en menos de 1,45 s para mantener la cadena. Pulsa salto en los últimos 115 ms del vuelo antes de clavar un truco para hacer **Rebote**, con 250 puntos extra y 0,35 s adicionales de turbo.
- Arrastra tu propio MP3 u OGG al menú del circuito. Consulta [las dos propuestas para Suno](audio/SUNO.md). La distribución incluye efectos, sin temas musicales.

## Desarrollo

Importa `project.godot` en Godot 4.7.2 y pulsa F5. No necesitas complementos. El juego dibuja a 960 × 540 sobre una cuadrícula lógica de 480 × 270. La simulación de 120 Hz se separa del renderizado. Las marcas y preferencias se guardan en `user://marcas.cfg`.

```sh
godot --headless --import
godot --headless -s tests/race.gd
godot --headless -s tests/flow.gd
godot --path .
```

- `scripts/course.gd` define las alturas, puentes, giros, muelles y cerezas de cada circuito. Cada muestra corresponde a cuatro píxeles de recorrido por el riel.
- `scripts/racer.gd` contiene la física, las reglas de puntuación y el piloto automático.
- `scripts/game.gd` gestiona los controles, el estado de carrera, la cámara y las repeticiones. `scripts/view.gd` dibuja el juego. `scripts/sound.gd` controla efectos y pistas importadas.
- `art/` contiene gráficos listos para usar. Los scripts para regenerarlos están en `tools/`. Consulta [el proceso de animación](ESTUDIO.md).
- `tests/race.gd` compara cinco estrategias en cada pista y comprueba frenado, rebote, caída y continuidad de los puentes. `tests/flow.gd` comprueba los selectores, la órbita de la rueda en los 14 tornillos y la presencia de paredes verticales. Completa ambos circuitos, reproduce los fantasmas y verifica que Exhibición preserve los récords usando un archivo temporal propio.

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


Para compilar el instalador tras exportar Windows usa NSIS 3.11 y ejecuta `makensis tools/instalar.nsi`. El resultado queda en `build/Instalar-Jodaracers.exe`. Para crear los dos ZIP de distribución, ejecuta `bash tools/paquetes.sh`.

## Referencias de diseño

Las notas comunitarias sobre [tramos especiales](https://github.com/malmazuke/unirally-reconstruction/blob/HEAD/docs/research/R-0047-special-tiles.md) describen barro, elevación, impulso y tornillo. Las [notas sobre Hunter](https://github.com/malmazuke/unirally-reconstruction/blob/HEAD/docs/research/R-0052-hunter-effects.md) documentan, entre otros efectos, ralentización, rebotes y cambio de controles. Órbita adapta las ideas de pérdida de velocidad y rebote en forma de jarabe y púas con aviso. Los trazados, valores de física, gráficos y reglas de puntuación son propios.
