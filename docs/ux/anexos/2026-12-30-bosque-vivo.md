# Bosque vivo, la dirección nueva del juego

Escrito el 2026-12-30. Diego dijo que el juego se veía demasiado sencillo y pidió rehacerlo con más
jugabilidad, movimiento, diálogos y un mundo menos plano. Esto es un tramo jugable suelto para
decidir la dirección antes de rehacer las siete zonas. No toca la partida guardada.

## Referentes

| Referente | Observación | Decisión |
|---|---|---|
| [Hyper Light Drifter](https://store.steampowered.com/app/257850/Hyper_Light_Drifter/) | El esquive corta la espada y casi no hay espera entre acciones | Combo de tres golpes que se corta con el esquive |
| [Quejas sobre su esquive](https://steamcommunity.com/app/257850/discussions/0/357284131788100228) | La gente no ve cuándo puede volver a esquivar | La pose, la estela y el polvo marcan inicio y final |
| [Eastward](https://www.gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures) | La luz da el ánimo y las animaciones pequeñas dan vida | Penumbra violeta con fuegos cálidos, sombras de nubes, aves, peces y viento |
| [Sea of Stars](https://store.steampowered.com/app/1244090/) | Alturas, agua y copas en capas | Tres alturas, dos cascadas, cueva y puente |
| [Moonlighter](https://store.steampowered.com/app/606150/) | Quien habla sale con su propia cara junto al globo | Busto sacado del sprite y globo con cola |
| [CrossCode](https://store.steampowered.com/app/368340/) | El combate se lee por el brillo de cada golpe | Medias lunas claras que no se apagan con la penumbra |
| [Voces de Undertale](https://itch.io/devlog/80977/dialog-sfx.amp) | Un solo tono repetido cansa | Sílabas con altura propia por personaje y variación |

Las listas de itch.io pidieron una verificación contra bots el 2026-12-30 y no se consultaron.

## Contrato

- **Mundo.** Casillas de 32 px, tres alturas y borde que se puede saltar. Los árboles enmarcan y el
  centro de cada sala queda libre.
- **Dos estados.** Enfermo es otoño seco con penumbra violeta y brasas. Sano es verano con haces de sol.
- **Movimiento.** 118 px por segundo con aceleración. El esquive dura 0,17 s y protege.
- **Combate.** Todo ataque enemigo avisa antes. Las brasas se turnan. El jefe queda sin aire después
  de cada ataque y ahí recibe el doble.
- **Diálogo.** Globo junto a quien habla, pausas en la puntuación, palabras que se mueven y respuestas.
- **Movimiento reducido.** Sin sacudida ni parón, y el globo aparece sin animación.

## Verificación

`tools/verify_living.tscn` juega el tramo entero y pasa 9 de 9. Mide la aceleración, el combo, el
golpe cargado, el salto del borde, el corazón del mirador, el daño recibido y que todo el mapa sane.

## Falta

- Que lo jueguen personas. La música y los sonidos no se han juzgado de oído.
- El templo con su herramienta, el resto del grupo y las otras seis zonas.
- Llevar aquí las opciones, el guardado y el mando.
- Decidir qué se conserva de los puzzles y las habilidades actuales.
