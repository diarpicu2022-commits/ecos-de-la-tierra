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

## El Bosque completo

Diego aprobó los enemigos el 30 de diciembre. Con eso el Bosque pasó de ser un tramo suelto a una
región que se empieza, se guarda y se termina.

| Pieza | Qué hace | Por qué |
|---|---|---|
| La Raíz Hueca | Cueva junto a la escalera del occidente. Ahí está la azada y sale al claro de la Llama | El puente arde y no se apaga a golpes, así que hay que aprender algo antes de seguir |
| Azada de Bruma | Abre zanjas en la hojarasca y corta raíces secas. Aguantan tres zanjas a la vez | Con tres hay que pensar dónde cortar |
| Línea Cortafuegos | El fuego camina por las hojas y no cruza la tierra pelada | Es la práctica real que enseña esta región |
| La Llama come | Dos veces en la pelea llama a las hojas. Si una línea llega, recupera vida. Si se cortan todas, queda rendida más tiempo | Lo aprendido en la cueva se usa en la pelea |
| El soldado herido | Darle agua cuesta un corazón y cambia lo que dice Rasgo | Ayudar tiene un precio y una consecuencia |
| Partida | Se guarda sola en siete momentos y avisa en pantalla | Nadie pierde lo andado |
| Portada y pausa | Continuar, opciones, créditos y privacidad sobre papel | El mismo papel de los diálogos y del cuaderno |

Al perder en la cueva el brote se cierra, no muere, y caen hojas nuevas. Desde el segundo intento Bruma
da una pista. El combate tranquilo alarga la protección tras un golpe y frena el fuego.

En la pelea Bruma se queda a un lado de la Llama. Antes se paraba delante y le tapaba la cara.

| Medida | Resultado |
|---|---|
| Partida automática de principio a fin | 3,2 min, con un intento perdido a propósito en la cueva |
| Tiempo de pelea con Bruma delante de la Llama | 0 % |
| Continuar desde cada una de las siete marcas | Las siete quedan como estaban |
| Texto de créditos y privacidad | Cabe en el papel y se lee hasta el final |

Se comprueba con `tools/verify_living.tscn`, `tools/verify_living_rules.tscn` y `tools/verify_living_save.tscn`.

## La Cuenca de Alquitrán, arte

Primero va el arte y después la jugabilidad, porque los dibujos son lo que más se ha corregido.

| Pieza | Decisión | De dónde sale |
|---|---|---|
| Devorador de Petróleo | Serpiente de alquitrán con brillo tornasolado, un tubo roto en el cuello y un barril entre los anillos | La identidad que ya tenía en el juego |
| Serpiente del río | El mismo cuerpo, limpio, con escamas y corona de loto | Su versión purificada de antes |
| Rana de brea | Una rana del río cubierta de alquitrán. Al ganarle queda limpia y se va saltando | Nadie en la Cuenca es malo por gusto |
| Barril andante | Avisa abriendo la tapa, se acuesta y rueda en línea recta | La chatarra que dejó la Compañía |
| Operario y capataz | Personas con overol, casco y sombrero | El capataz ya tenía su escena |
| Coral | Impermeable amarillo, camiseta de rayas, moños y sombrero de lluvia con una hoja de junco | Su retrato |
| Refinería | Cada pieza tiene versión sana. Los tanques guardan lluvia y los barriles son materas | La reparación no borra lo que pasó |

La herramienta será la barrera absorbente, en el orden que enseña Coral, primero contener y después
absorber. Es también el orden de la [guía de ITOPF sobre barreras](https://www.itopf.org/fileadmin/uploads/itopf/data/Documents/TIPS_TAPS_new/TIP_3_Use_of_Booms_in_Oil_Pollution_Response.pdf).

El mapa se revisa con `tools/verify_basin_map.py`. Se llega a pie a los siete lugares de la historia.

## Pendiente

- Montar la jugabilidad y la historia de la Cuenca sobre este arte.
- El oído y el gusto no se miden con una prueba. Falta que una persona juegue el tramo.
- Tito no tiene carrera dibujada.
- Faltan Yara, Nix y Suri con este método.
- Parte de la ropa y del pelo es CC-BY-SA 3.0. Las hojas de personajes que salen de ahí se comparten con esa misma licencia.

## La Cuenca de Alquitrán, jugable

Diego aprobó el arte y pidió seguir. La región ya se juega completa, de la entrada por el occidente al río sano.

### Lo que se juega

1. Coral aparece trabajando en la orilla y se une al grupo. Camina detrás de Bruma, por donde pisó Bruma.
2. Abajo están las ranas cubiertas de brea. Al vencerlas pierden la brea y se van brincando limpias. Ahí Coral entrega sus tres barreras.
3. En el Desagüe Viejo el alquitrán baja por tres canales. La barrera se pone antes de que llegue, se llena y hay que usarla otra vez para absorber. Si nadie la atiende, se rompe a los siete segundos.
4. En el patio hay barriles que avisan y ruedan derecho, y un operario con su llave que al perder suelta la herramienta y corre.
5. El capataz pregunta a dónde manda a su gente. La respuesta cambia lo que dice Rasgo después y queda guardada para el final.
6. El Devorador muerde sobre una franja marcada, escupe charcos y se hunde para salir debajo de Ilan. Dos veces vuelve al centro a beber. Con las barreras a tiempo se queda rendido, y si bebe recupera vida.
7. La serpiente del río despierta y el agua sana se abre desde ella.

La regla de Coral, contener primero y absorber después, se aprende en el desagüe y es la misma que gana la pelea. La barrera también limpia los charcos del suelo, que frenan y queman.

### Paso entre regiones y partida

Con el Bosque sano, el borde del oriente lleva a la Cuenca y se puede volver. La partida guarda cada región por separado y conserva las que se hicieron con la versión anterior.

### Lo que encontró la revisión

- Un canal de la pelea quedaba debajo de la barra de vida y otro debajo del jefe. Se movieron los tres al occidente del claro.
- El canal seco no se distinguía del lleno. Ahora el seco es de piedra clara.
- La tercera barrera se perdía por menos de un segundo. El alquitrán baja más despacio en la pelea.
- Ilan podía quedar parado dentro de los anillos del Devorador. Ahora son macizos.
- Empezar de nuevo dejaba guardada una partida vacía. Ya no.

### Verificación

`tools/verify_basin.tscn` juega sola la región y pasa sus 10 comprobaciones en 3,4 minutos de juego. Pierde el desagüe una vez a propósito, deja beber al jefe una vez y lo deja sin beber la otra. Los compañeros no tapan al jefe en ningún momento de la pelea. `tools/verify_living_save.tscn` pasa 34 de 34, con las siete marcas de la Cuenca y el paso entre regiones. El Bosque sigue en 14 de 14 y sus reglas en 23 de 23.

Falta que una persona la juegue. La dificultad, el ritmo y el volumen no están medidos.

## La Costa Quebrada, arte

Diego dijo que la Cuenca le gustó y pidió seguir. La Costa se dibuja antes de volverla jugable, igual que las anteriores.

### Forma propia

La Cuenca y el Bosque son claros rodeados de monte. La Costa se abre. El acantilado baja en diagonal, la playa ocupa la mitad del mapa y el mar llega hasta el borde. La orilla es curva porque la arena y el agua se dibujan por aparte y no con las piezas cuadradas del terreno. El río llega limpio de la Cuenca y se ensucia al tocar la playa, para que se vea que lo hecho antes sirvió.

### Lo que hay

- La prensa de la Compañía traga envases y saca fardos. Sana es el taller de Nix, y de la banda salen tejas y juguetes.
- Cada fardo se vuelve un guacal sembrado y cada envase de la playa se vuelve concha, estrella o mata.
- Un cangrejo ermitaño usa un balde de casa. Al vencerlo recupera una concha.
- Una bolsa que infla el viento lleva una tortuga adentro. Al vencerla, la tortuga sale para el mar.
- El Gólem de Plástico está hecho de fardos con zuncho, brazos de bolsa retorcida y un bidón por cabeza. El pecho es un candado que solo se abre después de golpear, como dice Nix en su diálogo. Debajo tenía coral.
- El reparto nuevo es Nix, fiel a su retrato con gafas, guantes y morral, la gemela pescadora, el niño que colecciona tapas y un vigilante de la planta.

### Lo que encontró la revisión

- Había palmas dentro del mar en el borde de abajo. Se quitaron.
- La prensa quedaba cortada por arriba del mapa. Bajó a la terraza del medio.
- Los puños del Gólem se cortaban al levantarlos y sus ojos salían a rayas. Se corrigieron los dos.
- La bolsa parecía un lobo. Ahora tiene asas huecas y tiras delgadas.

### Verificación

`python tools/verify_basin_map.py coast` recorre el mapa con las reglas de paso y llega a los nueve lugares de la historia. Falta montar el juego encima.

## La Costa Quebrada, jugable

Diego aprobó el arte. La región se juega completa, desde el camino del sur de la Cuenca hasta que el mar queda sano.

### Lo que se juega

1. Nix se une en la terraza. Ya son tres los que caminan detrás de Ilan, cada uno por donde pisó el anterior.
2. En la playa están los cangrejos con balde y la bolsa que lleva una tortuga adentro. Al vencerlos recuperan su concha y su libertad, y Nix recupera su gancho.
3. En la Bodega de la Marea bajan envases, latas y hojas por tres carriles. El gancho pasa cada pieza al carril hacia donde mira Ilan. Se perdonan dos errores.
4. En el patio de la prensa hay dos bolsas y un vigilante.
5. La prensa se reconvierte o se destruye. Si se destruye queda un montón de hierro en su lugar. Detrás aparece la placa de la Expedición Siete con los nombres de los padres de Ilan.
6. Rasgo recuerda lo que pasó con el soldado del Bosque. Es la primera vez que una decisión de otra región cambia una conversación.
7. El Gólem está cerrado y así no recibe daño. Después de cada golpe se le abre el pecho un momento. Dos veces llama fardos para armarse, y el gancho se los saca del camino.
8. Al sanar aparece el arrecife que había debajo y cuatro tortugas cruzan la playa.

El sonido del mar está hecho por código en `tools/gen_living_hold.py`.

### Lo que encontró la revisión

- El Gólem caía sin alcanzar a mostrar todos sus ataques. La pelea pasó a durar cerca de un minuto con el jugador automático.
- Un fardo salía por debajo de la barra de vida. Se cambió de lugar.
- El letrero del gancho se montaba sobre un diálogo. Ahora la conversación espera a que se vaya.
- El marcador de la bodega quedaba debajo del piso. El mismo error escondía la franja de agua limpia del Desagüe Viejo, en la Cuenca, y se corrigieron los dos.

### Verificación

`tools/verify_coast.tscn` juega sola la región y pasa 13 de 13. La del guardado pasa 45 de 45, con las siete marcas de la Costa y el paso de ida y vuelta con la Cuenca. Falta que una persona la juegue.

## La compañía, escaleras y sintonía

Diego encontró dos errores al jugar la Costa. En la escalera un compañero daba vueltas, y en la pelea nadie usaba la red neuronal que sí tenía el combate por turnos.

### La escalera

El compañero iba más rápido que Ilan en la escalera, así que avanzaba y frenaba muchas veces. Cada frenada lo ponía de frente y se veía como un giro. Una prueba nueva contó 25 giros de Bruma en una sola bajada. Ahora todos siguen las huellas de Ilan con velocidad continua, se quedan agarrados si paran y al bajar mueven los pies al revés. La misma prueba cuenta cero giros al bajar y al subir.

### La sintonía en la pelea en vivo

1. Cada compañero tiene su propia red, la misma `PartyMind` de antes, con 12 entradas, 16 neuronas y 4 salidas. Las salidas son golpe rápido, golpe cargado, apartarse y esperar.
2. La red aprende de cada golpe, esquive y espera de quien juega, y por eso copia su estilo.
3. La sintonía sube al golpear cuando el rival se abre y al esquivar a tiempo. Baja al recibir daño, al golpear al aire y al pegarle a un jefe cerrado.
4. Con sintonía alta esquivan, van sobre el mismo rival y golpean juntos cuando se abre. Con sintonía baja dudan, pierden golpes y los tumban.
5. Los jefes a veces le apuntan a un compañero. Si cae, se levanta solo a los dos segundos.
6. El medidor «Grupo» aparece bajo los corazones durante la pelea. Un signo de admiración marca un golpe bien visto y uno de pregunta marca una duda.

Los golpes de los compañeros no reciben el doble de daño que sí tiene Ilan cuando el jefe se abre. El Devorador y el Gólem tienen más vida que antes, y ningún jefe cae antes de su segunda fase.

### Verificación

`tools/verify_living_band.tscn` juega la misma pelea bien y mal. Con 24 golpes dirigidos a Bruma, en sintonía no la tumban y sin sintonía cae en 20 o más. `tools/verify_living_stairs.tscn` revisa la escalera. En las tres regiones se comprueba además que cada compañero le pegue al jefe. La medida de quién tapa al jefe ya no cuenta a quien está tumbado en el suelo. Falta que una persona diga si la diferencia se siente al jugar.

## Los bordes de peñascos, caminos y orillas

Al bajar la escalera de la Costa se veía que la esquina del peñasco era un cuadro recortado y puesto encima. El defecto venía del generador que comparten las tres regiones, que pegaba mosaicos de 32 píxeles con la esquina ya dibujada.

1. El borde del peñasco es ahora una curva continua, calculada en cada columna de píxeles. La pared es esa misma curva bajada en vertical, así que cima, pared y pie coinciden.
2. El suelo de cada región pasa por debajo del peñasco. Ya no queda un triángulo de pasto sobre la arena.
3. La sombra del pie sigue la curva y afloja poco a poco junto a la escalera.
4. Los caminos y las orillas usan el mismo dibujo de pasto y barranco, llevado a lo largo de la curva.
5. De la escalera quedan solo los peldaños, sobre la roca que ya estaba.

El choque y los mapas no cambiaron. `tools/verify_seams.py` cuenta los tramos rectos de 14 píxeles o más donde el color cambia de golpe. En vertical pasaron de 60 a 6 en las seis imágenes, y los que quedan son cambios de tono dentro del agua, en la boca del río de la Costa. Esa boca era un canal de regla y ahora serpentea y se abre hacia el mar. En horizontal siguen contando los peldaños, las tablas y las vetas, que son rectos a propósito. El antes y después está en `docs/ux/capturas/2026-12-30-bordes antes y despues.png`.

## La Llanura Marchita, arte

Diego pidió seguir con la Llanura después de arreglar los bordes. Se dibuja antes de volverla jugable, igual que las anteriores.

### Forma propia

Enferma, la Llanura es la misma mata copiada en filas exactas. La misma pieza se repite en todo el mapa a propósito. Sana, cada franja es distinta, con maíz, fríjol trepador, calabaza y girasol. La quebrada nace en la loma, cruza la llanura y cae a una laguna. Seca es barro cuarteado, y al sanar vuelve el agua, que es lo que Suri dice al final.

### Lo que hay

- En la loma está la casa de los Rasgo con su pozo, porque el diálogo de Suri dice que eran «los del pozo».
- Junto a la entrada están las nueve parcelas que Suri menciona. Cada una es una pieza aparte para poder rotarla.
- El silo de la Compañía lleva tres mazorcas iguales en el letrero. Sano es una casa de semillas con tres distintas.
- El espantapájaros está triste, como cuenta la niña, y al sanar tiene un pájaro en el hombro.
- El Espectro es un atado de cañas con cabeza de mazorca y una etiqueta de semilla patentada. Se copia, y cuando se agota abre el pecho y deja ver la única semilla de la que salieron todas.
- Un gusano cogollero metido en una mazorca se vuelve mariposa. Un armadillo enredado en un bulto de abono se hace bola y rueda.
- El reparto nuevo es Suri, fiel a su retrato con sombrero, trenza y ruana morada, la campesina, la niña y un fumigador de la Compañía.

### Lo que encontró la revisión

- El árbol de la entrada tapaba el camino y no se podía entrar al mapa.
- Los brazos del Espectro se cortaban al levantarlos.
- La ruana se disparaba hacia un lado al trepar. También le pasaba a Ilan y a Coral, y quedó corregido en todos.

### Corrección de Diego sobre los cultivos

Diego vio la imagen y dijo que las líneas de cultivo parecían huesos. Las hojas pálidas salían en pares iguales a lado y lado de la caña, como costillas, y las rayas claras del arado reforzaban esa lectura.

1. El maíz enfermo usa la misma silueta del sano, con hojas largas y matas de distinta altura. Las de abajo cuelgan cafés, las de arriba son ocres y la mazorca queda a la vista.
2. El suelo perdió las rayas parejas. Es tierra movida con terrones, y en la versión sana el pasto deja ver parches de tierra.
3. Las parcelas secas tienen matitas marchitas sobre tierra suelta.
4. Se probaron y se descartaron un maíz verde apagado, porque parecía sano, y uno de hojas anchas y colgantes, porque de lejos parecía un techo de tejas.

La idea de la copia se mantiene. En todo el mapa enfermo se repite la misma pieza, y en el sano cada franja cambia.

### Verificación

`python tools/verify_basin_map.py plain` llega a los diez lugares de la historia.

## La Llanura Marchita, jugable

Diego aprobó el arte y pidió volverla jugable. Se llega caminando por la playa del oriente de la Costa sana, y se puede volver.

### Recorrido

1. Suri detiene al grupo para que no corten las matas. El cogollero y un armadillo enredado en un bulto de abono ocupan las nueve parcelas.
2. En la bodega de su abuelo hay tres tinajas con maíz, fríjol y calabaza. En la pared están tallados el apellido de Suri y el de los vecinos del pozo.
3. Se siembran las nueve parcelas dos veces. Después el puente queda libre.
4. En el patio del silo hay un fumigador, y adentro un libro de compras. La familia de Suri y los Rasgo perdieron la tierra el mismo año.
5. Rasgo aparece en el claro. Ilan decide si deja que Suri cuente lo de su madre, y eso queda guardado para el final del juego.
6. Al vencer al Espectro vuelve el agua a la quebrada, que estuvo seca todo el tiempo.

### La regla que se aprende y se usa

La rotación tiene dos reglas. Ninguna parcela repite lo que ya tuvo y ninguna queda junto a otra igual. Un letrero en cada parcela muestra qué hubo antes, una raya roja separa a dos vecinas iguales y un sol marca lo que falta para la cosecha. Son dos cosechas porque con una sola no hay rotación, solo un tablero. Si el sol llega al final, el cogollero se come todo y se repite. Suri da la pista del tablero al segundo intento.

El Espectro hace lo contrario. Se copia en dos o tres ecos, se cierra y recupera vida mientras quede uno. Cuando se acaban los ecos abre el pecho. Dos veces en la pelea siembra surcos de una sola planta, y la misma bolsa de semillas los corta con fríjol. Con menos de la mitad de la vida repite el golpe de garras.

### El grupo

Suri es la cuarta compañera y pelea con la azada. Aprende con la misma red que los demás. Los compañeros ya no le pegan a un jefe cerrado y van primero por lo que tenga alrededor.

### Lo que encontraron las pruebas

- La pelea duraba 36 segundos y el Espectro se copiaba una sola vez.
- Los letreros de las parcelas tenían una raya encima que no dejaba leer el dibujo.
- El rastrojo del puente alumbraba en rojo, como si fuera fuego.
- Un surco salía detrás de un letrero del camino.
- Al continuar la partida junto a las parcelas, el grupo entraba en pelea de una vez.
- La caída de agua se alcanzaba a ver en el primer instante, con la quebrada seca.

### Verificación

`tools/verify_plain.tscn` juega la región entera y revisa 17 puntos. Pasó con siete semillas distintas. La pelea dura cerca de 50 segundos en manos de la prueba, que esquiva casi todo, así que a una persona le tomará más. La prueba acepta que un compañero tape al jefe hasta el 3 % de la pelea, cuando en la Costa el límite es 2 %, porque ahora son cuatro. `tools/verify_living_save.tscn` continúa la partida desde cada marca y cruza de ida y vuelta con la Costa.

Falta que una persona diga si sesenta segundos por cosecha son muchos o pocos, y si la pelea se siente difícil.

## Por dónde se camina

Diego vio a dos personajes parados sobre la baranda del puente. La causa era que el paso se decidía por celdas de 32 píxeles y el dibujo tiene curvas. Desde el 31 de diciembre cada mapa tiene una máscara de 4 píxeles sacada del propio dibujo (`tools/gen_living_walk.py`). El puente se cruza solo por las tablas, y la baranda de adelante tapa las piernas de quien pasa. La misma regla vale para el héroe, la compañía, los enemigos y los niños del pueblo.

## Regiones que no se parecen

Diego pidió casas menos sencillas y regiones distintas entre sí. Cada una quedó con su casa, su camino y su vegetación.

| Región | Casa | Camino | Lo que crece |
|---|---|---|---|
| Bosque de las Cenizas | Cabaña de troncos con chimenea | Tierra con piedras y raíces | Robles, pinos y helechos |
| Cuenca de Alquitrán | Palafito de lata y madera | Tablas sobre grava | Sauces, guadua y juncos |
| Costa Quebrada | Choza de palma sobre pilotes | Arena con borde de conchas | Palmas y almendros |
| Llanura Marchita | Casa de bahareque con corredor | Tierra roja con huellas de carreta | Guásimos, maíz y girasoles |
| Cumbre Menguante | Refugio de piedra | Losas y nieve pisada | Frailejones |
| Valdehoja | Casa de dos pisos con balcón | Piedra de río alrededor de una ceiba | Huerta, guásimos y guadua |

## La Cumbre Menguante, jugable

El problema es el deshielo. La caldera de la Compañía tizna el hielo, la roca oscura guarda calor y el glaciar se achica. Unas piedras con el año pintado muestran hasta dónde llegaba.

- El nevado Santa Isabel perdió el glaciar Conejeras ([IDEAM](https://ideam.gov.co/file-download/download/public/18158) y [RTVC](https://www.rtvcnoticias.com/nevado-santa-isabel-extincion-masa-glaciar-conejeras)). De ahí salen las piedras con el año y el tono de la región, triste sin ser fúnebre.
- En el Ródano tapan el hielo con mantas claras para que devuelvan el sol ([Foro Económico Mundial](https://weforum.org/agenda/2018/03/swiss-residents-are-wrapping-glaciers-in-blankets-to-keep-them-from-melting)). De ahí sale la herramienta, tres mantos que enfrían la roca que tapan y las vecinas. No se copia la idea de que eso salva un glaciar. La historia dice que solo compra tiempo.

Se aprende en una cueva de hielo resbaloso y en tres tiempos de sol. El Coloso se calienta con las rocas oscuras y los mismos mantos se las quitan.

## La Cripta de la Avaricia, jugable

Es el examen final. Cinco cámaras piden, una por una, lo que enseñó cada región, y cada una enciende un sello de la compuerta. La Sombra se abre solo con algo que todavía no conoce. Lo que aprende lo usa después contra el grupo, así que repetir no sirve. Al final se arrodilla en vez de morir, y las cinco raíces crecen por donde estaba el tesoro.

Rasgo llega como enemigo, se retira o ayuda. Depende de a cuánta gente trató bien Ilan en el camino.

## Valdehoja y lo que alarga la aventura

Diego pidió una historia más larga sin que canse. La regla fue no repetir. Nada de lo que se añadió es una pelea más del mismo tipo, y todo se ve desde la plaza.

| Lo que se añade | Qué se hace | Qué deja |
|---|---|---|
| El pueblo como casa | Volver después de cada región | Reverdece por anillos y llega gente |
| Cinco encargos | Perseguir, escuchar o buscar la mata distinta | Una ayuda para la pelea |
| Veinte semillas antiguas | Salirse del camino | Cuatro camas del semillero y más respiro después de un golpe |
| La acequia | Girar canales hasta que pase el agua | Las terrazas vuelven a sembrarse |
| Las cuatro campanas | Repetir tres tonadas de memoria | Los compañeros caídos se levantan antes |
| La noche de la ceiba | Cuidar el tronco en cuatro oleadas | Un corazón |
| Tres pruebas en la cancha | Tandas cada vez más duras, con enemigos de varias regiones | Un golpe final más fuerte |

La página Encargos de la pausa dice qué falta y dónde. Sobre la cabeza de Ilan sale la tecla solo cuando hay algo que hacer ahí. El ave de Yara evita caminar de nuevo lo ya andado.

## Música que también sana

Todo el juego usaba la misma melodía. Ahora Valdehoja, la Cripta y cuatro regiones tienen una propia, escrita en `tools/gen_living_music.py`. La versión enferma lleva solo el bajo, el colchón y el comienzo de cada frase a lo lejos. La sana trae la melodía completa, con quena, cuerdas, marimba o campanas. El Bosque conserva el tema que Diego ya había aprobado.

Se midió la afinación de cada instrumento, que se desvía menos de un cent, el volumen y el salto entre el final y el comienzo. **Nadie la ha oído todavía.** Que sea bonita lo tiene que decir una persona.

## Revisión píxel por píxel

- Las cinco cuevas se dibujaban por bloques, con la pared pegada encima y el borde aserrado. Era lo que Diego había visto en el desagüe de la Cuenca. Ahora la pared, el piso y el filo de roca salen de una sola curva, y cada cueva tiene su color.
- Un programa buscó dibujos cortados por el borde de su propia imagen. Encontró el humo de la prensa y del horno, las flores de los montones y de los tambores, y las copas de la ceiba, el guásimo y la guadua. Se corrigieron todos.
- En las plazas de la Cuenca quedaban cuñas de tabla sueltas. Una punta corta pegada a la plaza ahora es plaza.
- Los niños del pueblo se montaban uno sobre otro y atravesaban los puestos.
- El borde del círculo sano se veía picado en el pueblo, donde se queda quieto. Ahora va ondulado.

## Verificación del 31 de diciembre

| Prueba | Resultado |
|---|---|
| Bosque, Cuenca, Costa, Llanura y Cumbre | 15, 12, 14, 17 y 16 puntos, todos bien |
| Cripta, con los tres finales | 13 de 13 en cada uno |
| Valdehoja, en seis partes | Todas bien |
| Guardado, menús y música | 91 de 91 |
| Reglas del mundo, compañía y escaleras | 38, 8 y 8, todos bien |
| Las 19 pruebas de la versión anterior | Sin fallas |

Las pruebas juegan solas y esquivan casi todo. Sirven para saber que el juego se puede terminar, no para saber si es difícil. Falta probarlo con personas.
