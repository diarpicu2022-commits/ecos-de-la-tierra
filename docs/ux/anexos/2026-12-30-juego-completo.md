# El juego completo, de la historia a los créditos

Escrito el 2026-12-30. Diego pidió terminar todo el juego de una vez. Por eso este anexo reúne lo
que la guía repartía en las partes 6 a 12, y todo va dentro del contrato «Tierra Viva» ya
aprobado. No hay colores, tipografías ni marcos nuevos. Las decisiones que normalmente se le
preguntan a Diego se tomaron por la opción más prudente y están al final.

## Lectura de diseño

- **Quién juega.** Compañeros de la carrera y personas que juegan en computador con teclado.
  Muchas no han jugado un RPG, así que cada mecánica se ensaya antes de necesitarla.
- **Qué se cuida.** El HUD, el cuaderno y las opciones se juzgan como producto. El título, el
  final y los créditos se juzgan como marca.
- **Tesis.** Lo que el jugador sana se ve en el mundo y queda anotado en un cuaderno de papel.
- **Repertorio.** El papel es para leer, la pizarra es para actuar, el verde solo dice
  «purificado» y la ola solo sale cuando algo se cura.

## Referentes

Son los que ya estaban registrados en los anexos del proyecto. Aquí se dice qué se aplicó.

| Referente | Qué se tomó | Qué no |
|---|---|---|
| Concepto de título y créditos (`docs/ux/tierra-viva/titulo-y-creditos.md`) | Créditos como paseo de cámara por lo que se devolvió | El fondo del título en vivo, porque Diego eligió la portada |
| Componentes `TvFrame`, `DialogBox` y `CommandMenu` del sistema | Cuaderno, decisiones y avisos | Marcos nuevos |
| Contrato «Tajo» (`2026-11-04-combate-accion.md`) | Aviso en el suelo y golpe a la causa | Pantalla de combate aparte |
| Guía de continuación, partes 6 a 12, IA-3, IA-5 e IA-6 | Actos de Rasgo, puzzles, pistas y sintonía | Red neuronal en el combate de acción |

En esta sesión no se consultaron fuentes externas nuevas.

## Contrato

### Puzzles

Cada región ensaya su contramedida en el mundo, sin monstruo delante. Resolverlo es lo que
desbloquea la habilidad eco de esa región.

| Región | Puzzle | Regla |
|---|---|---|
| Bosque | Cortafuegos | Se despejan tres matas y el fuego no debe llegar al nido |
| Cuenca | Barreras | Se empujan tres barreras hasta cerrar el canal |
| Costa | Separación | Cada fardo va a su contenedor |
| Llanura | Rotación | Ninguna parcela repite el cultivo de al lado y no queda maíz |
| Cumbre | Mantos | Tres mantos tapan toda la roca oscura |

El poste de cada puzzle lo devuelve a su estado inicial. Al tercer intento fallido, quien
acompaña a Ilan da una pista. El cursor enseña la tecla y el verbo de lo que está al frente.

### Combates

| Monstruo | Lo que hay que leer |
|---|---|
| Llama | Una zona bajo los pies |
| Devorador | Tres charcos que se quedan en el suelo y queman |
| Gólem | Un golpe en línea. Solo se abre después de golpear |
| Espectro | Dos ecos. Mientras quede uno, no se le puede tocar |
| Coloso | Una avalancha en corro con un hueco |
| Sombra | Los golpes de todos. Pide las cinco habilidades eco seguidas y sin repetir |

Desde la Cuenca el daño tiene capas. Al quitar una, el monstruo se cierra hasta dar dos golpes.
Un héroe caído se levanta a los doce segundos con la cuarta parte de la vida, porque la
contramedida de cada región vive en una sola persona. Alejarse mucho termina la pelea sin castigo.

### Cuaderno de campo

Se abre con `M`, `Tab` o `Esc`, y el mundo se detiene. Lleva cinco pestañas, que son Grupo,
Bolsa, Habilidades, Ecos y Opciones. Arriba siempre dice qué toca hacer ahora. Lo que no se ha
visitado aparece como «Sin visitar» y no adelanta nada.

### Guardado

La partida se guarda sola al cambiar de zona, al hablar, al resolver un puzzle y al purificar.
En los semilleros se guarda a mano y el grupo se recupera. Se escribe en un archivo aparte y
se cambia de nombre al final, así un corte no daña la partida anterior.

### Rasgo y los finales

Hay cinco decisiones, una por región. Con cuatro o cinco a favor de su gente, Rasgo es aliado.
Con dos o tres se retira. Con menos se queda del lado de la Sombra. El juego no marca ninguna
opción como buena.

### Movimiento

Nada cambia de golpe. Con movimiento reducido, los créditos no pasean y cada lugar entra con un
fundido.

## Verificación

| Prueba | Resultado |
|---|---|
| `verify_story` con los finales aliado, retirada y enemigo | 60 de 60 en cada uno |
| `verify_extras` partes menus, fuerza, peleas y final | 50 comprobaciones, sin fallas |
| Resto de pruebas del proyecto (20) | Sin fallas |
| `verify_dialogue.py` | Todas las cajas caben en dos líneas de 72 caracteres |
| Contraste de tinta sobre papel | 14,6:1, y 12,0:1 en la fila elegida |
| Contraste del texto apagado sobre papel | 7,5:1, y 6,1:1 en la fila elegida |
| Contraste de blanco y dorado sobre pizarra | 17,0:1 y 11,5:1 |

`verify_story` juega la partida entera con teclas simuladas, sin teletransportarse. Una partida
que va directo dura unos diez minutos de juego. Una persona que explora tarda bastante más.

### Fallos que encontraron las pruebas

- Los jefes caían en dos o tres segundos si se jugaba bien. De ahí salen las capas.
- La Sombra golpeaba a cualquier distancia y empujaba al jugador fuera de la sala.
- Los ecos del Espectro podían aparecer dentro de una pared, donde nadie los alcanzaba.
- Quien no hablaba con Yara se quedaba sin objetos. Ahora la bolsa llega con su llamada.
- La fuente Brote no tiene los signos «×» ni «…», y se veían como un cuadro vacío.
- `verify_talk` ya fallaba antes de este trabajo porque buscaba a Yara en el mapa anterior.

## Pendiente de probar con personas

Las pruebas dicen que el juego se puede terminar y que nada se rompe. No dicen si es divertido
ni si la dificultad está bien para alguien que juega por primera vez. Eso falta.

## Preguntas para Diego

1. ¿El nombre completo de tu compañero es solo «Juan José Rueda»? Así sale en los créditos.
2. Rasgo y sus soldados usan arte provisional, hecho con los tokens a partir de un vecino.
   ¿Los generas en PixelLab o se quedan así?
3. Cuando hables por primera vez con alguien nuevo vas a leer nombres que puse yo. La hermana
   de la pescadora es Amparo, el niño de la costa es Milo, la campesina es Eulalia, la niña de
   la llanura es Inés y la abuela del páramo es Mama Tona. ¿Te gustan?
4. ¿Está bien que Rasgo sea aliado con cuatro de cinco decisiones a favor?
5. La música de la Sombra y la del final salen de código. Hay que oírlas con audífonos, porque
   yo solo pude medirlas.
