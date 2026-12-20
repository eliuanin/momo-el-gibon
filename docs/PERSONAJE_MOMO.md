# Momo: ficha de personaje

Lámina de referencia: `momo_lamina.png`. Vista y look del juego: `VISTA_ELEGIDA.md`.

## Quién es
- **Nombre:** Momo.
- **Especie:** gibón, todavía cría.
- **Personalidad:** joven, muy confiado y risueño: cuando cachetea no se enoja, se caga de risa. Todavía está aprendiendo a balancearse y se cree mejor de lo que es. Le sale bien más por entusiasmo que por técnica.
- **Objetivo:** conseguir una banana. Es el motor de toda la aventura.

## Rasgos cómicos
1. **Casco de banana.** Lleva una banana entera atada a la cabeza con una liana, de adelante hacia atrás como una cresta. Le queda grande. Se le cae cuando lo golpea un animal (ver MECANICAS.md).
2. **Brazos ridículamente largos.** Parado, las manos le llegan al piso. En el juego siempre está en los árboles, así que esto se luce en el balanceo y en el cachetazo. En pantallas de menú o de final, si camina, arrastra los brazos.

## Habilidad: el cachetazo
- Los gibones de verdad cachetean a otros animales. Momo lo usa con los bichos que **salen desde abajo** (arbustos, tocones, troncos) a la **izquierda o a la derecha** mientras se balancea.
- Se cachetea con teclas propias: **A** para el bicho de la izquierda y **D** para el de la derecha. Las flechas ← → son solo para agarrar ramas.
- El golpe es un **barrido hacia abajo** con el brazo larguísimo, que está libre en ese momento. Momo gira un poco el cuerpo hacia el lado del bicho, así el brazo no cruza feo, y vuelve al balanceo sin perder el ritmo.
- Se ve un "¡PLAC!" con estrellitas y Momo **se caga de risa** ("jaja"), nunca se enoja. Con combos altos la risa crece hasta la carcajada.
- **El casco NO se cae al cachetear.** Se cae solo si a Momo le pega un bicho o si el macaco ladrón se lo roba.
- La calidad del cachetazo (Perfecto, Bueno o Fulero) cambia los puntos y el impulso (ver MECANICAS.md).

## Diseño visual (low-poly, look PS1)
- **Proporciones de cría:** cabeza unas 1,3 veces más grande que la de un adulto, ojos enormes con un brillo blanco y cuerpo chico.
- **Pelaje:** marrón oscuro, con el pecho y la panza de un tono más claro.
- **Detalles blancos:** el anillo que rodea la cara, las manos y los pies, como un gibón de manos blancas.
- **Cara:** oscura, con una boca chiquita en línea. **Cara de risa** (la más usada): ojos cerrados en ^ ^ y bocota abierta con lengua rosa.
- **Casco (versión B, elegida):** una banana entera curva, apoyada de adelante hacia atrás. La punta oscura cae sobre la frente y el cabito queda en la nuca. Va atada bajo el mentón con una liana verde.
- **Altura:** unos 1,3 de alto parado, con los brazos más largos que el cuerpo.
- **En el juego** lo vemos casi siempre de espaldas, así que la silueta tiene que leerse desde atrás: el casco amarillo arriba y los dos brazos largos en V.

## Animaciones a hacer
Todas se ven casi siempre **de espaldas** (la cámara va detrás), en la **selva cerrada**.
- **Balanceo:** colgado de un brazo como un péndulo automático, con el otro brazo listo.
- **Agarre** con ← / →, en tres versiones según el timing:
  - **Perfecto:** agarre firme, destello en la mano y un tirón de impulso extra.
  - **Bueno:** agarre normal.
  - **Fulero:** se resbala, queda medio colgando de los dedos y pierde impulso.
- **Giro de medio cuerpo** en el vuelo entre agarres, cuando dos ramas seguidas caen del mismo lado: la mano libre siempre llega del lado de la rama.
- **Soltar y volar** sobre los huecos, con el cuerpo estirado.
- **Cachetazo hacia abajo**, a la izquierda (A) y a la derecha (D), riéndose. Con variantes Perfecto, Bueno y Fulero (en Fulero le pega de refilón).
- **Risa:** risita después de cada cachetazo, que crece con el combo hasta la carcajada con la liana dorada.
- **Liana dorada:** sale lanzado lejísimo, riéndose a carcajadas.
- **Recibir un golpe:** el casco sale volando y Momo queda sin casco, con cara de sorpresa.
- **Le roban el casco:** el macaco se lo lleva y Momo se toca la cabeza.
- **Recuperar el casco:** lo agarra en el camino y se lo pone de un manotazo.
- **Caer** a una rama de rescate, o caerse al piso (fin de la partida).
- **Final:** abraza la banana premio, que puede ser más grande que él, y se ríe con orgullo.
- **Menú o título:** quieto con los nudillos en el piso, saludando.

## Código de referencia
- `momo.py` arma el modelo (`momo()` con `laugh=True` para la cara de risa, y `helmet()`).
- `lamina2.py` arma la lámina actual (usa `bichos2.py`, `ritmo.py`, `eng.py` y `scenes.py`).
