# Propuesta desde el inicio para Ecos de la Tierra

30 de diciembre de 2026. Responde al tercer rechazo del aspecto del juego. Lo que se mantiene es la
historia, la luz y la sombra. Lo demás se vuelve a decidir aquí.

## Qué estaba mal

| Queja | Causa comprobada |
|---|---|
| Los sprites se ven quietos y suaves | Ilan tenía 4 cuadros dibujados para caminar. El golpe, la esquiva y el daño eran el mismo dibujo inclinado por código. Los monstruos eran una sola imagen |
| El personaje pasa por encima de los árboles | Solo el tronco era sólido. El 84 % del área de las copas se podía pisar, y el árbol se volvía transparente encima de Ilan |

## Reglas del mundo

1. Primero se dibuja por dónde se camina. El bosque se planta alrededor de los claros y los senderos.
2. Un árbol es sólido entero, de la punta de la copa al pie del tronco.
3. Nada se vuelve transparente. Si algo tapa a Ilan, por ahí no se camina.
4. Lo que se ve más abajo en la pantalla se dibuja delante, sin excepciones.
5. Los bordes se saltan hacia abajo y se suben por escalera. El agua se cruza por puente.
6. Lo que cierra el paso es un problema de la historia, como un fuego vivo. No hay paredes invisibles.

## Reglas del movimiento

1. Cada acción tiene cuadros dibujados propios. No se inclina ni se estira un dibujo para fingirla.
2. Los pies avanzan según la distancia recorrida, así no resbalan.
3. Un golpe tiene impulso, contacto y recogida. La recogida dura más que el golpe.
4. La ropa se retrasa respecto al cuerpo.
5. Un enemigo avisa con el cuerpo antes de atacar y queda cansado después.

## La historia manda

Cada región se cuenta en cinco tiempos y dura entre 20 y 30 minutos.

| Tiempo | Qué pasa | En el Bosque de las Cenizas |
|---|---|---|
| Llegada | Se ve el daño antes de que alguien lo explique | La ceniza y el río que todavía baja |
| Alguien de ahí | Una persona que perdió algo se suma | Bruma, que lleva tres días echando agua |
| Rasgo | Defiende a la Compañía con una razón que duele | «Da pan a mil familias» |
| La Llama | El monstruo es la tierra enferma | Brota del suelo cuando Rasgo se va |
| La cura | Se le devuelve lo que le quitaron y el mapa cambia | El árbol recuerda que era un árbol |

Lo que se elige con Rasgo en cada región suma para los tres finales que ya están escritos.

## Tres direcciones

| | A. Aventura de acción con historia | B. Viaje narrativo | C. Mundo que se restaura |
|---|---|---|---|
| Cómo se juega | Explorar, pelear en tiempo real, hablar y elegir | Hablar, elegir y resolver acertijos, casi sin pelea | Limpiar, sembrar y ver volver la vida, con jefes sueltos |
| Referentes | Zelda Minish Cap, CrossCode, Hyper Light Drifter | Eastward, Undertale | Terra Nil, Stardew Valley, Terraria |
| A favor | Usa lo que ya mejoró y la historia entera cabe | Es la más rápida de terminar | Es la más distinta |
| En contra | Cada región necesita su jefe con cuadros propios | Pierde a los monstruos como momento fuerte | Obliga a rehacer sistemas y diluye a Rasgo |

Se recomienda la **A**, con la restauración de C como premio de cada región. Es la que muestra la prueba.

## Qué demuestra la prueba

El tramo del Bosque, de la entrada a la cura, con las reglas de arriba.

| Medida | Antes | Ahora |
|---|---|---|
| Cuadros de Ilan | 5 por dirección, el resto inclinados | 240 en 12 acciones |
| Cuadros de la Llama | 1 | 48 en 9 acciones |
| Enemigos del Bosque | 1 dibujo con dos colores | 3 con cuerpo y ataque propios |
| Suelo pisable detrás de las copas | 84 % de su área | Ninguno de los 7.430 puntos alcanzables |
| Partida automática completa | 1,4 min | 1,6 min, con la escena de Rasgo |

Se comprueba con `tools/verify_living_rules.tscn` y `tools/verify_living.tscn`.

## Decisión del 30 de diciembre

Diego eligió la **A** y pidió rehacer los enemigos, que ya no cuadraban con el mapa ni con el reparto.
Los de antes venían de otra herramienta, con otro contorno y otra luz. Los nuevos se dibujan con la
paleta de los troncos del mapa y a la misma densidad de píxel que Ilan.

| Enemigo | Qué es en la historia | Cómo ataca |
|---|---|---|
| Tocón ardiente | Lo que quedó de un árbol talado | Se agacha y salta encima |
| Piña encendida | La semilla que no pudo caer | Abre las escamas y escupe |
| Talador de la Compañía | Una persona que cobra por árbol | Levanta el hacha y descarga. Al perder la suelta y huye |
| Llama de la Deforestación | El árbol más viejo, talado y todavía ardiendo | Golpe con los dos brazos, fuego y embestida |

El Guardián que aparece al sanar tiene el mismo cuerpo que la Llama, con hojas en lugar de fuego.
En la primera versión los brazos le tapaban los ojos. Ahora salen de los lados y pasan por detrás.

## Referentes nuevos

| Observación | Decisión | Qué no se copia |
|---|---|---|
| [Slynyrd, ataque visto desde arriba](https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation) alarga la recogida para dar peso | Recogida más larga que el contacto | Sus tiempos exactos |
| [Adobe, ciclo de carrera](https://www.adobe.com/uk/creativecloud/animation/discover/animation-run-cycle.html) pide al menos ocho cuadros | Ocho para caminar y ocho para correr | Nada más |
| [Mourning Wood, de Terraria](https://terraria.wiki.gg/wiki/Mourning_Wood) se reconoce por las ramas y por la cara encendida | Ramas quemadas como cuernos y cara grande, siempre a la vista | Su dibujo y su color |
| [Pinterest, jefes árbol](https://www.pinterest.com/search/pins/?q=pixel%20art%20tree%20boss%20treant%20game) con brazos separados del tronco | Brazos por fuera de la silueta | Ninguna pieza concreta |
| [Universal LPC](https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator) dibuja cada acción por capas de cuerpo y ropa | Todo el reparto comparte cuerpo y cambia de ropa | Sus combinaciones de fábrica |

Los demás referentes, con su enlace, están en el anexo `2026-12-30-bosque-vivo.md`.

## Pendiente

- El oído y el gusto no se miden con una prueba. Falta que una persona juegue el tramo.
- Tito no tiene carrera dibujada.
- Faltan Yara, Coral, Nix y Suri con este método.
- Los créditos del arte tienen que verse dentro del juego antes de publicarlo.
- Parte de la ropa y del pelo es CC-BY-SA 3.0. Las hojas de personajes que salen de ahí se comparten con esa misma licencia.
