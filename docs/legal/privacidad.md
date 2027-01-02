# Aviso de privacidad de *Ecos de la Tierra*

Versión 6. Vigente desde el 2026-12-30. Es un borrador técnico y lo debe revisar un
abogado antes de publicar el juego para terceros.

**El juego no recoge datos de nadie.** No pide cuenta, no se conecta a internet
y no lleva analítica ni publicidad. Nada de lo que hagas en él sale de tu equipo.

## Qué queda en tu equipo

- **La partida** (`partida.json`). Guarda la zona y la casilla donde quedaste, tu grupo,
  la bolsa y las decisiones de la historia. No lleva tu nombre ni ningún dato tuyo.
- **La partida del Bosque, la Cuenca y la Costa** (`bosque vivo.json`). La usa la versión nueva. Guarda en qué
  región estás, hasta dónde llegaste en cada una, cuántos corazones tienes y lo que decidiste con el
  soldado, con el capataz y con la prensa. También guarda números sobre cómo peleas, que solo
  sirven para que tus compañeros aprendan de ti.
- **Las opciones** (`opciones.json`). Guarda el volumen, la velocidad del texto, el tamaño
  de la ventana, el movimiento reducido, el combate tranquilo y las teclas que cambiaste.
- **Una partida dañada** (`partida dañada.json`). Solo aparece si el archivo de la partida
  no se pudo leer y empezaste otra. Se aparta para que la puedas mirar.
- **Registros técnicos.** El motor Godot escribe registros de ejecución, con mensajes del
  juego y datos técnicos como la versión del motor y la tarjeta gráfica. No se envían a nadie.

En Windows están en `%APPDATA%\Godot\app_userdata\Ecos de la Tierra\`.

## Cómo ver tus datos y borrarlos

Estos archivos son texto y se abren con cualquier editor. Para borrar la partida, entra a
Opciones desde la pantalla de título y elige «Borrar la partida guardada». El juego pregunta
dos veces porque no se puede recuperar. Si borras la carpeta entera, desaparece todo.

## Dónde se lee dentro del juego

En la pantalla de título, en «Privacidad». Ese texto está en `data/legal/privacidad.txt` y
resume este aviso. Si uno cambia, cambia el otro.

## Si esto cambia

Si algún día el juego usa red, cuentas o analítica, este aviso se sustituirá por una política
de privacidad completa antes de publicar esa versión.
