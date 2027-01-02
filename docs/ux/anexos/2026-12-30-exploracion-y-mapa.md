# Exploración, mapa y golpes

Escrito el 2026-12-30. Diego jugó la versión completa y pidió más jugabilidad y mejor mapa, con
referencias de juegos y de Pinterest. Todo va dentro del contrato «Tierra Viva».

## Qué le faltaba

Se miraron las siete zonas desde arriba. Cada región era un solo camino con bosque macizo a los
lados. Se caminaba, se hacía el puzzle, se peleaba y se salía. No había nada que buscar ni razón
para desviarse, y entre el puzzle y el jefe no pasaba nada.

## Referentes

| Referente | Observación | Decisión | Límite |
|---|---|---|---|
| [Kinstones de *The Minish Cap*](https://zeldadungeon.net/?p=223573) | Lo opcional nace de la gente del pueblo y vuelve denso un mapa pequeño | Cinco encargos de vecinos, uno por región | No hay piezas al azar ni recompensas que dependan de un vecino sin relación |
| [*Less is more* en Zelda](https://goombastomp.com/legend-of-zelda-less-is-more/) | Demasiado contenido opcional le quita valor al que hay | Tres claros por región y nada más | No hay cien coleccionables |
| [*Terra Nil*](https://pcgamer.com/terra-nil-review) | Lo que gusta es ver la tierra muerta volverse verde | El mapa pasa de pardo a verde, y las semillas crecen en el jardín de Yara | No se copia la gestión |
| [Frenado y sacudida en un golpe](https://molbv.github.io/blog/2025-06-24-juice-polish.html) y [en pixel art](https://gamineai.com/blog/pixel-art-combat-fx-hitstop-smear-frames-impact-timing-2026) | De 2 a 6 cuadros de parón y de 1 a 8 px de sacudida que se apaga | 3 cuadros y 2 px en el tajo, 7 cuadros y 4 px en la habilidad eco | Nunca con movimiento reducido |
| [Pinterest, mapas de exploración](https://co.pinterest.com/search/pins/?q=pixel%20art%20top%20down%20rpg%20map%20exploration) | Los claros con agua o ruina en el centro se recuerdan. El borde es irregular | Claros de borde orgánico, uno con charca por región | No se copió ninguna imagen |
| [Pinterest, mapas en papel](https://co.pinterest.com/search/pins/?q=pixel%20art%20game%20world%20map%20ui%20parchment) | El mapa vive en el cuaderno y tiene lista de lugares al lado | Pestaña Mapa en el cuaderno que ya había | Sin pergamino quemado ni rosa de los vientos |

Game UI Database pidió una verificación contra bots el 2026-12-30 y no se consultó. Canva no se
usó, porque el arte del juego sale de los tokens y del código, y una imagen de Canva rompería la
paleta.

## Contrato

- **Claros.** Los talla `tools/carve_clearings.py` solo donde había follaje sólido. Lo que ya se
  podía andar no cambia. El programa no escribe nada si un claro abre una salida o se salta al jefe.
- **Semillas.** Quince especies reales. Tres de una región dan 8 de vida máxima a cada uno, también
  a quien se una después, y un brote en el jardín de Yara.
- **Criaturas.** Cinco por región enferma. Se agachan 25 cuadros, saltan en línea recta y quitan 5
  de vida, nunca la última. A los tres golpes se sueltan y alivian a quien esté más herido.
- **Mapa.** Dibuja lo andado por bloques de 4 casillas. Una región sana se ve entera y muestra las
  semillas que faltan. Cada señal tiene su propia forma y no depende del color.
- **Viaje.** De un semillero a otro ya visitado, con el fundido de siempre. La Cripta no tiene
  semillero, así que a ella se llega a pie.
- **Golpes.** Astillas de color, parón corto, sacudida y retroceso del dibujo. Ni el daño ni las
  reglas cambian.

## Verificación

| Prueba | Resultado |
|---|---|
| `verify_explore` | 35 de 35 |
| `verify_story` con los tres finales | 60 de 60 en cada uno |
| `verify_zone` en las cinco regiones talladas | Sin fallas |
| `verify_extras` y las 20 pruebas anteriores | Sin fallas |
| `carve_clearings.py --check` | El mapa guardado es el que sale del programa |
| Colores de los sprites nuevos | Ninguno fuera de los tokens |
| `Ecos de la Tierra completo.exe` | Se exporta y arranca sin errores. No se jugó entero desde el `.exe` |

Fallos propios que salieron al comprobar. Al tallar se perdía la última fila del decorado, el
Hollín se confundía con los tocones y el mapa de Valdehoja salía en blanco aunque Ilan creció allí.

## Falta

Que lo jueguen personas. No se sabe todavía si las criaturas estorban, si 8 de vida se siente como
premio ni si alguien encuentra los claros sin ayuda.
