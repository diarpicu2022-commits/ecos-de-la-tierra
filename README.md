<div align="center">

<img src="docs/readme/icono.svg" width="104" alt="Ícono de Ecos de la Tierra" />

# Ecos de la Tierra

**Al monstruo no se le gana a golpes. Se le gana atacando la causa.**

RPG 2D en pixel art sobre el cuidado del medio ambiente. Cada región está enferma<br/>
por un problema real, y solo la habilidad ecológica correcta la cura.

![Godot](https://img.shields.io/badge/Godot-4.3%2B-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-100%25-355570)
![Plataforma](https://img.shields.io/badge/PC-teclado-4CAF6A)
![Estado](https://img.shields.io/badge/historia-completa-C2552B)
![Datos](https://img.shields.io/badge/sin%20internet%20·%20sin%20datos-12241C)

[Cómo jugarlo](#cómo-jugarlo) · [Controles](#controles) · [Propuesta completa](EcosDeLaTierra%20Propuesta%20Videojuego.md) · [Portafolio](https://mi-portafolio-beta-kohl.vercel.app)

</div>

---

## La idea

Los problemas ambientales no se arreglan atacando los síntomas. En Ecos de la Tierra esa idea no se lee en un texto, se juega. Cada monstruo nace de un daño real, como la deforestación o el monocultivo, y **se regenera** mientras el jugador no use la habilidad ecológica que ataja la causa. Cuando la usa, la región se cura y el color vuelve a la pantalla.

```mermaid
flowchart LR
    A[Región dañada] --> B[Monstruo de<br/>esa causa]
    B --> C{¿Qué usa<br/>el jugador?}
    C -- Solo golpes --> D[El monstruo<br/>se regenera]
    D --> C
    C -- La habilidad<br/>ecológica correcta --> E[El monstruo cae]
    E --> F[La región se cura<br/>y se abre el camino]
```

## Capturas

<div align="center">

| Pantalla de título | Valdehoja |
|:---:|:---:|
| <img src="docs/readme/titulo.webp" width="400" alt="Pantalla de título de Ecos de la Tierra" /> | <img src="docs/readme/valdehoja.webp" width="400" alt="La plaza de Valdehoja, donde empieza el juego" /> |
| **Un claro escondido en la Costa** | **El mapa del cuaderno** |
| <img src="docs/readme/claro.webp" width="400" alt="Ilan junto a una semilla nativa en un claro con una poza" /> | <img src="docs/readme/mapa.webp" width="400" alt="Mapa del Bosque de las Cenizas ya sano en el cuaderno" /> |
| **Puzzle de la Costa Quebrada** | **Cuaderno de campo** |
| <img src="docs/readme/puzzle.webp" width="400" alt="Puzzle de separar residuos en la Costa Quebrada" /> | <img src="docs/readme/cuaderno.webp" width="400" alt="Cuaderno de campo abierto en la pestaña Grupo" /> |
| **Combate contra la Llama de la Deforestación** | **Región purificada** |
| <img src="docs/readme/combate.webp" width="400" alt="Combate de acción en el Bosque de las Cenizas" /> | <img src="docs/readme/victoria.webp" width="400" alt="Pantalla de victoria después de purificar al jefe" /> |

</div>

## Qué se puede jugar hoy

**La historia completa**, de la llamada de Yara a los créditos.

1. Ilan empieza en **Valdehoja** y sale a buscar dónde empieza el daño.
2. Recorre cinco regiones, que son el Bosque de las Cenizas, la Cuenca de Alquitrán, la Costa Quebrada, la Llanura Marchita y la Cumbre Menguante. En las cuatro primeras se le une alguien que conoce el lugar.
3. En cada una resuelve un puzzle que enseña la solución ecológica y después la usa contra el monstruo.
4. Con las cinco sanas baja a la **Cripta de la Avaricia**, donde hacen falta las cinco habilidades seguidas y sin repetir.
5. El final cambia según cómo trató a la gente del Comandante Rasgo. Hay tres.

## Qué tiene

### Combate de acción en el mismo mapa

- Manejas a un héroe, cambias entre los del grupo, golpeas, esquivas y usas las habilidades y la bolsa, que siempre están a la vista.
- **Debilidad ambiental.** Cada monstruo se regenera hasta que recibe la habilidad que ataja su causa.
- **Monstruos que piensan.** Deciden por pesos y el jefe final aprende con una tabla Q. Si repites siempre la misma habilidad la empieza a resistir, y toca combinarlas.

- **Cada jefe se lee distinto.** El Devorador deja charcos, el Gólem solo se abre después de golpear, el Espectro se copia y el Coloso suelta avalanchas con un hueco.

### Una historia con decisiones

- Cinco puzzles, uno por región. Un cortafuegos, un canal que se cierra, basura que se separa, cultivos que se rotan y roca que se tapa.
- Cinco decisiones sobre la gente de Rasgo, que llevan a tres finales.
- Yara manda pistas con su ave, de la más sutil a la más directa, y solo a quien se atasca.

### Un mapa para salirse del camino

- Quince claros escondidos, tres por región. En cada uno hay una semilla nativa de verdad, como el yarumo, el mangle rojo o el frailejón.
- Juntar las tres semillas de una región le da vida al grupo y hace crecer un brote en el jardín de Yara.
- Cinco vecinos piden algo que se perdió en una región, y lo agradecen.
- Las criaturas enfermas se agachan antes de saltar. A los tres golpes se sueltan y sale una mariposa.

### Cuaderno, guardado y opciones

- El mapa se dibuja con lo que se va andando, marca la próxima meta y permite viajar de un semillero a otro.
- El cuaderno de campo dice qué toca hacer ahora y guarda el grupo, la bolsa, las habilidades y lo que volvió a cada región.
- La partida se guarda sola, y en los semilleros el grupo descansa.
- Opciones de volumen por separado, velocidad del texto, ventana, movimiento reducido, combate tranquilo y cambio de teclas.

### Un mundo que se cura

- Regiones con su propio problema ambiental y su propio monstruo.
- El mundo está apagado y el color vuelve cuando el jugador purifica una región.
- Diálogos con la caja del sistema de diseño y personajes con retrato.

### Arte con sistema

- Todo lo visual sigue el sistema de diseño **«Tierra Viva»**.
- Personajes y monstruos del mapa hechos con PixelLab, y decorados y marcos generados por los scripts de `tools/`.

## Controles

| Acción | Tecla |
|---|---|
| Moverse | Flechas o `W` `A` `S` `D` |
| Correr | `Shift` |
| Hablar o confirmar | `Enter` o `Espacio` |
| Volver o abrir el cuaderno | `Esc` |
| Golpear | `Z` |
| Esquivar | `X` |
| Habilidad ecológica | `C` |
| Usar objeto | `V` |
| Cambiar de héroe | `Q` y `E` |
| Cuaderno de campo | `M` o `Tab` |

Las teclas de combate, la de correr y la del cuaderno se cambian en Opciones.

## Cómo jugarlo

1. Instala **[Godot 4.3 o superior](https://godotengine.org/download)**, la versión estándar. La .NET no hace falta porque el proyecto no usa C#. Lo probamos en 4.3 y en 4.7.2.
2. En Godot entra a **Import** y elige el `project.godot` de esta carpeta.
3. Dale **F5**. La escena principal es `scenes/game.tscn`.

En Windows también está `Jugar.bat`, que abre el juego sin el editor. Busca Godot 4.7.2 en la carpeta de Descargas, así que si lo tienes en otra parte toca cambiar la ruta dentro del archivo.

El juego no necesita cuenta ni internet.

### Correr las pruebas

Las verificaciones de movimiento, cámara, combate de acción, flujo y usabilidad corren sin interfaz.

```bash
godot --headless --path . --quit-after 3                 # comprobar que el proyecto abre
godot --headless --path . res://tools/verify_action_combat.tscn
godot --fixed-fps 60 --path . res://tools/verify_explore.tscn              # semillas, encargos, criaturas, mapa y viaje
godot --headless --fixed-fps 60 --path . res://tools/verify_story.tscn -- aliado   # juega la partida entera sola
```

## Stack

| Parte | Tecnología |
|---|---|
| Motor | Godot 4 |
| Lenguaje | GDScript, orientado a objetos con clases base (`Combatant`, `Monster`, `Skill`, `StatusEffect`, `Item`) |
| IA de los monstruos | Decisión por pesos y aprendizaje por refuerzo (tabla Q) en el jefe |
| Arte | PixelLab para personajes y scripts de Python para decorados, marcos y fuente |
| Exportación | PC y Android desde el mismo proyecto |

```
ecos-de-la-tierra
├── project.godot   configuración y mapa de teclas
├── scenes/         escenas (juego, batalla, mundo)
├── src/            todo el código (ver src/README.md)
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

Lo que se decidió para terminar la historia está en [`docs/ux/anexos/2026-12-30-juego-completo.md`](docs/ux/anexos/2026-12-30-juego-completo.md).

- Probarlo con personas y ajustar la dificultad.
- Arte propio para Rasgo y sus soldados, que hoy es provisional.
- Exportar a Android con controles táctiles.

---

<div align="center">

Proyecto final de **Diseño de Interfaces de Software** · 5.º semestre · Universidad Cooperativa de Colombia

Hecho por **Diego Armando Pinta Cuasquen** y **Juan José Rueda**

</div>
