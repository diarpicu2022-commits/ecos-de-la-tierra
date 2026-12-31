<div align="center">

<img src="docs/readme/icono.svg" width="104" alt="Ícono de Ecos de la Tierra" />

# Ecos de la Tierra

**Al monstruo no se le gana a golpes. Se le gana atacando la causa.**

Aventura de acción en pixel art sobre el cuidado del medio ambiente. Cada región está enferma<br/>
por un problema real, y al sanarla vuelven el color, el agua y la música.

![Godot](https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-100%25-355570)
![Plataforma](https://img.shields.io/badge/PC-teclado-4CAF6A)
![Estado](https://img.shields.io/badge/historia-completa-C2552B)
![Datos](https://img.shields.io/badge/sin%20internet%20·%20sin%20datos-12241C)

[Cómo jugarlo](#cómo-jugarlo) · [Controles](#controles) · [Propuesta completa](EcosDeLaTierra%20Propuesta%20Videojuego.md) · [Portafolio](https://mi-portafolio-beta-kohl.vercel.app)

</div>

---

## La idea

Los problemas ambientales no se arreglan atacando los síntomas. En Ecos de la Tierra esa idea no se lee en un texto, se juega. Cada guardián se enfermó por un daño real, como la deforestación o el monocultivo, y **se recupera** mientras tenga de qué alimentarse. El jugador aprende en una cueva cómo se quita ese daño y después lo usa en la pelea. Cuando lo logra, el guardián se levanta sano y la región reverdece.

```mermaid
flowchart LR
    A[Región enferma] --> P[Acertijo que enseña<br/>la solución]
    P --> B[Guardián enfermo<br/>de esa causa]
    B --> C{¿Qué usa<br/>el jugador?}
    C -- Solo golpes --> D[El guardián<br/>se recupera]
    D --> C
    C -- Lo que aprendió --> E[El guardián sana]
    E --> F[La región reverdece<br/>y también el pueblo]
```

## Capturas

<div align="center">

| Portada | Valdehoja sana |
|:---:|:---:|
| <img src="docs/readme/titulo.webp" width="400" alt="Portada del juego sobre el Bosque de las Cenizas enfermo" /> | <img src="docs/readme/valdehoja.webp" width="400" alt="La plaza de Valdehoja verde, con la ceiba y los niños jugando" /> |
| **Pelea contra la Llama de la Deforestación** | **La Cuenca después de sanar** |
| <img src="docs/readme/combate.webp" width="400" alt="Ilan esquiva a la Llama de la Deforestación en un claro quemado" /> | <img src="docs/readme/victoria.webp" width="400" alt="La serpiente de la Cuenca ya sana junto a una laguna azul" /> |
| **La acequia del pueblo** | **La cueva de hielo de la Cumbre** |
| <img src="docs/readme/puzzle.webp" width="400" alt="Acertijo de girar canales hasta que el agua llega a las terrazas" /> | <img src="docs/readme/mapa.webp" width="400" alt="El grupo sobre el hielo resbaloso de una cueva" /> |
| **Encargos** | **La Cripta después de la Avaricia** |
| <img src="docs/readme/cuaderno.webp" width="400" alt="Página de encargos con lo que falta por hacer" /> | <img src="docs/readme/claro.webp" width="400" alt="La rotonda de la Cripta con luz, raíces y flores" /> |

</div>

## Qué se puede jugar hoy

**La historia completa**, de la llegada a Valdehoja a los créditos.

1. Ilan empieza en **Valdehoja**, un pueblo donde el río ya no llega limpio, y sale a buscar dónde comienza el daño.
2. Recorre cinco regiones a pie, que son el Bosque de las Cenizas, la Cuenca de Alquitrán, la Costa Quebrada, la Llanura Marchita y la Cumbre Menguante. En cada una hay gente, una cueva con un acertijo, una pelea y un guardián enfermo.
3. Cada región que sana cambia el pueblo. Reverdece desde la ceiba hacia afuera y llega gente nueva.
4. Con las cinco sanas se abre la **Cripta de la Avaricia**, con cinco cámaras y un jefe que copia lo que el jugador aprendió.
5. La historia termina en la plaza. Hay tres finales, según cómo se trató al Comandante Rasgo.

## Qué tiene

### Combate que se lee

- Golpe en tres tiempos, giro cargado y esquive. Los enemigos avisan antes de atacar y después se cansan.
- Cada jefe tiene su regla. La Llama come madera, el Devorador bebe petróleo, el Gólem se arma con basura, el Espectro se copia y el Coloso se derrite con el calor.
- **La compañía aprende de ti.** Cada compañero tiene una red neuronal pequeña que se ajusta con lo que hace el jugador. Si esquivas y golpeas a tiempo, ellos también.

### Una historia con decisiones

- Cuatro personas se unen al grupo, una por región, y cada una conoce el lugar.
- Las decisiones con Rasgo se guardan y cambian el final.
- Los vecinos dicen cosas distintas a medida que el mundo sana.

### Cosas por hacer fuera del camino

- Cinco encargos, uno por vecino. Hay que perseguir una cometa, seguir el sonido de un cencerro o encontrar la mata que se mueve contra el viento. Cada uno enseña algo que sirve en la pelea.
- Veinte semillas antiguas, cuatro por región, para llenar las camas del semillero.
- La acequia de las terrazas, que se arregla girando canales, y las cuatro campanas, que se tocan de memoria.
- La noche de la ceiba, una defensa de cuatro oleadas con todo el pueblo, y tres pruebas en la cancha.
- El ave de Yara lleva a cualquier región ya visitada.

### Regiones que no se parecen

- Cada región tiene su terreno, sus matas, sus casas y sus caminos. En el Bosque son raíces y piedra, en la Cuenca tablas, en la Costa conchas, en la Llanura tierra roja y en la Cumbre losas.
- Cada una tiene su música. Suena apagada mientras está enferma y completa cuando sana.

### Guardado y opciones

- La partida se guarda sola.
- Volumen por separado, velocidad del texto, tamaño de la ventana, movimiento reducido, combate tranquilo y cambio de teclas.

## Controles

| Acción | Tecla |
|---|---|
| Moverse | Flechas o `W` `A` `S` `D` |
| Golpear | `Z`. Si se deja apretada, da un giro |
| Esquivar | `X` |
| Hablar, tomar o usar la herramienta | `C` |
| Pasar el diálogo o confirmar | `Enter`, `Espacio` o `Z` |
| Pausa y encargos | `Esc` o `M` |

Para bajar un peñasco basta caminar hacia el borde. Para subir se usa la escalera. Las teclas de combate se cambian en Opciones.

## Cómo jugarlo

1. Instala **[Godot 4.7](https://godotengine.org/download)**, la versión estándar. La .NET no hace falta porque el proyecto no usa C#. Lo probamos en 4.7.2.
2. En Godot entra a **Import** y elige el `project.godot` de esta carpeta.
3. Dale **F5**. Se abre la portada, en `scenes/living_forest.tscn`.

La primera versión del juego sigue en el repositorio y se abre con `scenes/game.tscn`.

En Windows también está `Jugar.bat`, que abre el juego sin el editor. Busca Godot 4.7.2 en la carpeta de Descargas, así que si lo tienes en otra parte toca cambiar la ruta dentro del archivo.

El juego no necesita cuenta ni internet.

### Correr las pruebas

Cada prueba juega sola su parte y dice cuántas comprobaciones pasaron.

```bash
godot --headless --path . --import                                              # la primera vez
godot --headless --fixed-fps 60 --path . res://tools/verify_living.tscn         # el Bosque completo
godot --headless --fixed-fps 60 --path . res://tools/verify_crypt.tscn          # la Cripta y su jefe
godot --headless --fixed-fps 60 --path . res://tools/verify_village.tscn        # el pueblo, los encargos y los finales
godot --headless --fixed-fps 60 --path . res://tools/verify_living_save.tscn    # guardado, menús y paso entre regiones
```

También están `verify_basin`, `verify_coast`, `verify_plain`, `verify_peak`, `verify_living_band`, `verify_living_stairs` y `verify_living_rules`.

## Stack

| Parte | Tecnología |
|---|---|
| Motor | Godot 4 |
| Lenguaje | GDScript. Cada región hereda de `LivingForest` y cada jefe de `LivingBoss` |
| IA de la compañía | Una red neuronal pequeña por compañero, en `PartyMind` |
| Arte | Scripts de Python en `tools/` sobre terreno y personajes de Liberated Pixel Cup |
| Audio | Música por código, y efectos y temas CC0 |
| Exportación | PC y Android desde el mismo proyecto |

```
ecos-de-la-tierra
├── project.godot   configuración y mapa de teclas
├── scenes/         escenas (las del juego nuevo empiezan por living_)
├── src/            todo el código (el juego nuevo está en src/living)
├── assets/         sprites, mapas, audio y fuentes
├── data/           mapas de las regiones, salidas y datos de combate
├── tools/          generadores de arte y pruebas
└── docs/
    ├── ux/         sistema de diseño Tierra Viva y anexos
    ├── legal/      aviso de privacidad
    └── plan-para-terminar-la-historia.md
```

**Convenciones.** El código va en inglés (clases, métodos, variables y archivos) y el español en lo que ve el jugador y en los comentarios. Archivos en `snake_case` y clases en `PascalCase` con `class_name`. La lógica compartida vive en la clase base y no se repite en cada subclase.

## Cómo lo diseñamos

El juego tiene su propio sistema de diseño, «Tierra Viva», en `docs/ux/sistema-de-diseno/` (abre su `index.html`). Ahí están el mundo, las regiones, los interiores, el HUD de acción y cada componente. Cada pantalla pasó por investigación de referentes, propuestas, una elegida y verificación medida, y queda escrita en `docs/ux/anexos/`. Por ejemplo, el combate empezó por turnos en una pantalla aparte y lo cambiamos a acción en el mismo mapa porque por turnos se sentía como cualquier otro RPG de monstruos.

## Privacidad

El juego no recoge datos de nadie ni se conecta a internet. La partida y las opciones se guardan solo en tu equipo, y la partida se borra desde Opciones. El aviso es un borrador que falta que revise un abogado. El detalle está en [`docs/legal/privacidad.md`](docs/legal/privacidad.md), y las licencias del audio en `docs/licencias-audio.md`.

## Hoja de ruta

El diseño del juego y lo que encontraron las pruebas están en [`docs/ux/anexos/2026-12-30-propuesta-desde-el-inicio.md`](docs/ux/anexos/2026-12-30-propuesta-desde-el-inicio.md).

- Probarlo con personas y ajustar la dificultad.
- Que un abogado revise el aviso de privacidad.
- Exportar a Android con controles táctiles.

---

<div align="center">

Proyecto final de **Diseño de Interfaces de Software** · 5.º semestre · Universidad Cooperativa de Colombia

Hecho por **Diego Armando Pinta Cuasquen** y **Juan José Rueda**

</div>
