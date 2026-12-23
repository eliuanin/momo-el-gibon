# Momo: mecánicas de juego

Documentos relacionados: `VISTA_ELEGIDA.md` (cámara y look PS1) y `PERSONAJE_MOMO.md` (personaje). Las láminas están en esta misma carpeta.

## 1. Control: trepar con flechas, cachetear con A/D, por ritmo ("pac, plac, pac")
Referencia visual: `momo_ritmo.png`.

- **Trepar (agarrar ramas):** flechas **← mano izquierda** (color celeste) y **→ mano derecha** (color naranja). En joystick: LB/RB.
- **Cachetear:** teclas separadas, **A = bicho de la izquierda** y **D = bicho de la derecha** (anillo rojo con la letra al lado). En joystick: LT/RT. Trepar y cachetear nunca comparten tecla.
- Al cachetear, Momo usa el brazo que esté libre en ese momento. Gira un poco el cuerpo hacia el lado del bicho (el mismo giro de la sección de dos ramas del mismo lado), así el brazo nunca cruza feo.
- **Se juega con toques, nunca manteniendo apretado.** Cada toque significa "agarrá la próxima rama con esta mano". Al agarrarla, la otra mano se suelta sola.
- **El balanceo es automático.** Momo se balancea solo como un péndulo. El jugador solo marca **cuándo** agarrar. Avanzar es alternar ◀ ▶ ◀ ▶ al ritmo.

### ¿Cómo sabe el jugador cuándo tocar?
Usa dos señales, sin barras ni pistas en pantalla, para que la imagen quede limpia:
1. **Anillo chico que se cierra** sobre el punto donde se agarra la próxima rama, del color de la mano que corresponde, con el ícono de la tecla al lado. Las ramas se agarran **hacia los costados**, así el anillo nunca tapa el centro de la pantalla ni a Momo. El color del anillo indica **qué mano usar** (siempre la mano libre), no de qué lado está la rama. Cuando el anillo de color toca el círculo blanco, ese es el momento.
2. **Sonido:** un tic suave por cada balanceo y un "¡PAC!" cuando el agarre es justo. Las ramas están puestas para que los toques caigan en los tiempos de la música.

**Alturas escalonadas:** dos ramas seguidas nunca quedan a la misma altura. La próxima va un poco más arriba o más abajo que la actual (unos 40 a 60 cm, alternando), así desde la cámara de atrás se distingue cuál está adelante y cuál atrás, y no se leen como una sola rama continua.

### Ramas del mismo lado y toques antes de tiempo (cambio del 18/12, ya en el juego)
- **Las ramas no siempre alternan.** Después de las primeras 6, la próxima puede repetir lado (derecha, derecha), con una chance que sube con la distancia (25 % → 45 %), y nunca más de 3 seguidas del mismo lado.
- **La tecla es la del lado de la rama:** rama a la derecha = →, aunque se repita. Si se repite, la misma mano suelta la rama al final del balanceo y vuela a agarrar la próxima; la otra cuelga suelta. Esto reemplaza la solución de abajo.
- **Racha** = agarres seguidos sin errores (Perfecto o Bueno).
- **Tocar antes de tiempo o con la mano equivocada:** si venías en racha, la primera vez solo te corta la racha. Si no estabas en racha, o ya erraste en este balanceo o en el anterior (dos ramas seguidas), Momo se cae. En la primera rama de la partida solo avisa.

### Dos ramas seguidas del mismo lado (solución anterior, reemplazada)
- **Problema:** si la rama siguiente está del mismo lado que la mano que está agarrada, la mano libre tendría que cruzar el brazo por delante del cuerpo, y la animación queda fea o se rompe.
- **Solución elegida:** igual que los gibones de verdad, **Momo gira medio cuerpo en el vuelo entre agarres** (rota sobre el brazo que lo sostiene). Así la **mano libre siempre queda del lado de la rama siguiente** y nunca cruza el brazo por delante.
- Consecuencias:
  - Las teclas **siempre alternan** (◀ ▶ ◀ ▶), estén las ramas de un lado o del otro. El anillo muestra en su color qué mano toca.
  - El giro es parte de la animación del balanceo, no lo controla el jugador. Si dos ramas seguidas caen del mismo lado, la cámara (que va detrás) ve a Momo girar de costado en el aire, lo que además queda lindo.
  - La excepción de "dos toques con la misma mano" queda solo para la rama que se quiebra (se vuelve a agarrar con la misma mano).

### Calidad del toque: Perfecto, Bueno o Fulero
Vale para **los agarres y para los cachetazos**. La idea es que tocar justito dé más puntos que pegarle medio fulero.

| Nivel | Ventana (propuesta) | Agarre | Cachetazo |
|---|---|---|---|
| **Perfecto** | ±60 ms | Destello en la mano y "¡PERFECTO!". **Bonus de puntos** y **un poco de impulso extra**: el próximo balanceo es más largo. | Destello grande y ¡PLAC! fuerte. **Bonus de puntos** (por ejemplo, x2 para ese animal) y un poquito de impulso. |
| **Bueno** | ±140 ms | Agarra normal. Puntos normales, sin cambio de impulso. | Cachetazo normal. Suma al combo, sin bonus. |
| **Fulero** | ±220 ms | **Momo se resbala**: agarra de una mano medio colgando y **pierde impulso**. Sin bonus. | Le pega de refilón: el animal apenas gira. Suma al combo, pero **sin bonus** y Momo pierde un poco de impulso. |
| **Fallo** | fuera de la ventana | La mano manotea el aire. Si la ventana sigue abierta se puede volver a tocar; si no, cae a una rama de rescate o al piso. | Animal perdido (cuenta para el castigo del combo). |

- Cada nivel tiene su sonido: "¡PAC!" agudo y brillante en Perfecto, "pac" normal en Bueno y un "fsss" de resbalón en Fulero.
- **Racha de Perfectos:** varios Perfectos seguidos acumulan impulso y dejan volar más lejos en los huecos.
- Las ventanas se ajustan probando. Con la distancia se pueden achicar un poco.

### Huecos y vuelo
- Cuando no hay rama al alcance, Momo **vuela solo**: el balanceo anterior lo lanza y se dibuja la parábola prevista.
- El anillo de la rama de aterrizaje se cierra justo cuando Momo llega: se toca al final del vuelo para agarrarse.
- Con impulso acumulado (varios Perfectos seguidos), Momo vuela más lejos y puede saltearse ramas: así se recorre más distancia.

### Tempo y dificultad
- El tempo arranca lento y sube con la distancia (por ejemplo, de 90 a 160 pulsos por minuto).
- Más adelante aparecen patrones que rompen la alternancia simple: dos toques seguidos con la misma mano (una rama que se quiebra y hay que volver a agarrar), síncopas en los huecos, o ramas que se mueven y corren el momento justo.

### Cachetazo dentro del ritmo
- **Los bichos pueden salir del lado izquierdo o del derecho**, al azar (la lámina `momo_bestiario.png` muestra los dos casos).
- **Los animales nunca están en las ramas donde se salta. Siempre están abajo:** en arbustos, tocones, troncos con musgo o el piso del sotobosque.
- **Aparecen saltando o asomándose hacia arriba justo en el punto más bajo del balanceo,** que es cuando Momo pasa más cerca de ellos.
- Sobre el animal aparece un **anillo rojo** (a rayas amarillas y negras si es trampa) que se cierra. Se toca **A** si el bicho sale a la izquierda o **D** si sale a la derecha: ¡PLAC! Momo baja el brazo larguísimo, lo cachetea, se ríe y sigue el balanceo sin perder el ritmo.
- El cachetazo cae **con el clap de la música** (tiempos 2 y 4 del compás). Al principio, con la música a doble tiempo, eso es **entre dos agarres**: agarre, cachetazo abajo, agarre ("pac, plac, pac"). Cuando el juego acelera y la música deja de ir doble, el cachetazo cae **junto con el agarre 2 o 4** del compás (flecha y A/D a la vez). Cada 10 a 15 bichos, uno sale de **destiempo**, en el tiempo 3. Ver "Bichos al compás (21/12)".
- Si no tocás el anillo de un animal, cuenta como animal perdido para el combo (ver sección 4).

### Aviso de hojitas (antes de que salga un bicho)
Referencia visual: `momo_aviso_hojas.png`.
- Los bichos salen de sorpresa, pero **siempre con aviso**: un rato antes se sacuden las hojitas del arbusto, tocón o tronco **del lado por donde va a salir** (izquierda o derecha). Saltan unas hojas, se ve una rayita de movimiento y suena un "frrsh" de hojas.
- Eso le dice al jugador qué mano va a tener que usar y le da tiempo de prepararse.
- **La dificultad sube con la distancia:** el tiempo entre las hojas y el bicho se va achicando. Propuesta para probar:
  - 0–300 m: unos 1,5 s (casi dos balanceos de aviso),
  - 300–800 m: unos 1,0 s,
  - 800–1500 m: unos 0,6 s,
  - más de 1500 m: unos 0,35 s (casi reflejo).
- Más adelante también aparecen **avisos dobles** (dos arbustos se mueven a la vez y sale uno solo) y **avisos falsos** (se mueven las hojas y no sale nada, o sale el panal-trampa).

## 2. Nivel infinito por tramos
- El mundo se genera solo, en **tramos** (chunks) de unos 30 a 50 m que se van encadenando. Cada tramo sale de una plantilla con variaciones al azar: distancia entre ramas, alturas, lianas, huecos y animales.
- Los tramos que quedan atrás se descargan de memoria.
- **La dificultad sube con la distancia:**
  - ramas más separadas y a alturas más irregulares,
  - ramas que se quiebran o se mueven,
  - más animales en el camino,
  - menos ramas "de rescate" bajas.
- **Escenario:** selva cerrada, todo árboles, con un río en el medio que marca el camino. Nada de ruinas ni construcciones. Los biomas cambian la hora y el clima (noche con luna, atardecer, día con niebla, lluvia), pero siempre es selva densa, con mucho sotobosque para que salgan bichos.
- **Fin de la partida:** cuando Momo cae al piso de la selva, o cuando recibe un golpe sin casco (ver sección 6).

## 3. Puntaje
- **Puntaje base = distancia recorrida en metros.**
- Se suman y se restan puntos por combo (ver sección 4).
- **Sin coleccionables** (decidido): no hay bananas ni objetos para juntar durante la partida. El puntaje sale solo de la distancia, el timing y los cachetazos.

## 4. Combo de cachetazos
- En el camino aparecen animales: tucanes, monos ladrones, serpientes colgando, murciélagos de noche, etc.
- El **cachetazo** se hace tocando cuando se cierra el anillo rojo del animal (ver sección 1).
- Cada animal cacheteado **suma 1 al combo**. El combo multiplica los puntos de distancia mientras dura (x1, x2, x3…).
- **Castigo:** si dejás pasar **3 animales seguidos** sin pegarles, perdés puntos (por ejemplo, −50 m equivalentes) y el combo vuelve a cero. El número 3 es una propuesta para balancear probando.
- **Premio por combo lleno (por ejemplo, 10 seguidos):** aparece una **liana dorada** más adelante. Si la agarrás, te lanza muy lejos de un tirón, con estela dorada y cámara lenta al soltar. Después el combo se reinicia.

### Lo que ya está en el juego (etapa 2, 18/12)
- Bichos: cálao y loris, en troncos rotos altos a los costados del río. Desde la rama 8, con chance de 30 % a 55 %, solo en el clap de la música (ver "Bichos al compás (21/12)").
- El bicho asoma 3/4 de balanceo antes del cachetazo; el cachetazo cae con el clap (en el medio del balanceo a doble tiempo, junto con el agarre a tiempo normal).
- Combo: cada 2 bichos seguidos sube el multiplicador en 1 (x1, x2, x3…). Puntaje = metros × multiplicador.
- **Cachetazo al aire** (sin bicho, o del lado equivocado): corta el combo, para que no se pueda spamear A/D.
- 3 bichos perdidos seguidos: −50 puntos y combo a cero.
- Con el aviso de hojas el bicho ya se asoma por el tronco y el anillo arranca ahí (antes salía de golpe, muy en la cara).
- Panal de abejas (trampa) desde el principio: 1 de cada 4 bichos. Anillo a rayas con "NO" y aviso de zumbido.

### Eventos y cocodrilo (19/12, ya en el juego)
- Cocodrilo: sale de un charco; si no lo cacheteás te come (fin de la partida). Desde 80 m, 15 % de los bichos.
- Tormenta tropical: lluvia, relámpagos, ventana de toque 35 % más chica (ver "Pack unificado").
- Apagón de luciérnagas: todo oscuro, se ilumina en cada pulso.
- Primer evento a los 120 m; después cada 150 a 260 m; cada uno dura 22 ramas.

## 4b. Bestiario (animales del camino)
Referencia visual: `momo_bestiario.png`, con cada bicho en la vista del juego, cuando aparece y con su reacción. Además, cada bicho tiene su lámina con vista de frente, perfil y espalda: `bicho_calao.png`, `bicho_loris.png`, `bicho_serpiente.png`, `bicho_ardilla.png`, `bicho_dragon.png`, `bicho_orangutan.png`, `bicho_macaco.png` y `bicho_abejas.png`. Todos aparecen **desde abajo** (ver sección 1).

| # | Animal | Cómo aparece | Cachetazo | Regla especial |
|---|---|---|---|---|
| 1 | **Cálao** | Sale volando hacia arriba desde las copas bajas. | Gira como trompo y sale volando. | Ninguna: es el animal "básico". |
| 2 | **Loris perezoso** | Se asoma arriba de un tronco roto, ojos enormes. | Queda con los ojos dando vueltas en espiral. | Fácil: no se mueve. |
| 3 | **Serpiente arborícola** | Enroscada en la base de un arbusto; se estira hacia arriba como un resorte. | Queda hecha un nudo. | Se estira y se encoge: corre un poco el momento justo. |
| 4 | **Ardilla voladora** | Salta desde un tocón y planea hacia arriba. | Sale disparada como un frisbee. | Ventana corta: pasa rápido. |
| 5 | **Dragón volador** | Lagartija chiquita con alas naranjas. Pega un salto desde un tronco con musgo. | Da vueltas panza arriba. | La más difícil de embocar (ventana chica). |
| 6 | **Orangután** | Parado abajo, estira los brazos hacia arriba. | Al primer golpe se tambalea. Al segundo se ríe a carcajadas con Momo. | **Necesita 2 cachetazos seguidos** (dos anillos rojos). Vale doble para el combo. |
| 7 | **Macaco ladrón** | Salta desde abajo a manotear el casco. | Sale rodando. | **Si no le pegás, te roba el casco** (como recibir un golpe). |
| 8 | **Abejas** | Panal en un arbusto, abajo, con abejas alrededor. | Las abejas te persiguen un rato. | **Trampa: no hay que cachetearlo.** Su anillo es distinto (por ejemplo, con rayas amarillas y negras). Si le pegás, perdés el combo. Dejarlo pasar no cuenta como animal perdido. |

- **Aparición por distancia:** al principio cálaos y loris; después serpientes y ardillas; más adelante dragones, macacos, orangutanes y panales.
- **De noche** se pueden sumar variantes: murciélagos en lugar de cálaos, y luciérnagas como decorado.
- Todas las reacciones son de dibujo animado: estrellitas, mareo, nada de daño. Momo siempre se ríe.

## 5. Momo se ríe, no se enoja
- Momo no pega con bronca: **se caga de risa**. Cachetear es un juego para él.
- **Animaciones:** cachetazo con sonrisa enorme, ojos cerrados de la risa, y una risita en el aire después de cada golpe. Con combos altos se ríe cada vez más fuerte, hasta llegar a la carcajada con la liana dorada.
- **Sonido:** "¡PLAC!" cómico, cada vez más agudo a medida que sube el combo, más la risa de gibón (los gibones de verdad hacen "uuup-uuup" agudos: sirve como base).
- Los animales cacheteados salen girando, mareados y con estrellitas, pero sin daño visible. El tono es de dibujo animado.

## 6. Banana-casco
- Momo arranca la partida con la banana atada en la cabeza.
- **Si a Momo le pega un animal** (por ejemplo, porque chocó de frente con uno que no cacheteó), la banana sale volando y Momo queda sin casco.
- Propuesta de regla: **el casco funciona como una vida extra.** Sin casco, el próximo golpe termina la partida. El casco se recupera agarrando una banana-casco que aparece cada tanto en el camino.

## 7. Final de partida: la banana premio
- Al terminar, Momo recibe **una banana cuyo tamaño depende de la distancia** (y del puntaje). Es la recompensa por la que juega.
- Escalones propuestos: banana chiquita, normal, grande, gigante, banana dorada y la "banana leyenda" para récords enormes.
- Pantalla final: Momo abraza la banana, que puede ser más grande que él, y la muestra con orgullo y risa.
- **Colección de récords:** se guarda cada tamaño de banana conseguido y la mejor distancia, como una vitrina de bananas.

## Puntos abiertos (a definir probando)
- Cuántos animales seguidos llena el combo (propuesta: 10) y cuántos perdidos activan el castigo (propuesta: 3).
- Cuántos puntos resta el castigo.
- Si el combo multiplica los metros o suma puntos aparte.
- Si se puede recuperar el casco en pleno vuelo.
- Las ventanas de tiempo para Perfecto, Bueno y Fulero (propuesta: ±60, ±140 y ±220 ms).
- Si la música se genera según el tempo o se usan temas fijos por bioma.

## Animación del agarre (sin "mini TP")

Al cambiar de rama el cuerpo, la inclinación y las dos manos arrancan desde la pose
que tenían y se acomodan a la nueva en ~0,15 s (`TRANSICION_VEL`). Así, agarrar
antes o después del pulso no hace saltar a Momo. Además, cada agarre tiene un
rebote (`AGARRE_DURACION`): el cuerpo se hunde un poco, se inclina y patea con las piernas.

## Ruedita de sonido

Abajo a la derecha, solo antes de arrancar y al perder (también con Esc). Tiene volumen
de Música y de Efectos (los avisos para jugar a ciegas van con Efectos) y muestra el
récord. Se guarda en `user://ajustes.cfg`.

## Racha con energía

- Desde racha 3 (`RACHA_PALPITO`), cada PERFECTO hace latir la pantalla: golpe de zoom
  y destello, más fuerte cuanto más larga la racha.
- **Brillo de Momo (v1.7.2):** con 10 PERFECTOS seguidos (`PERFECTOS_BRILLO`) le salen
  chispas de la espalda. Es una racha aparte de la de la banana: un BIEN no corta la
  banana, pero sí apaga el brillo (igual que un "casi", un toque errado o caerse).
- El cartel de racha se pone dorado (5) y naranja (10) y salta en cada pálpito.

## Día y noche

Cada `CICLO_DIA_M` (500 m) da una vuelta: noche hasta ~110 m, amanecer, día de ~210 a
330 m, atardecer y de nuevo noche. Cambia la niebla, la luz, el cielo (sol en vez de
luna, sin estrellas) y de día no hay luciérnagas. Los eventos se mezclan encima.

## Profundidad y luz (v1.10)

- **Selva lejana** (`scripts/fondo.gd`): tres capas de siluetas detrás de los árboles de
  verdad. La de cerca se corre más de costado y la lejana casi nada. Van del color de la
  niebla al del cielo, así acompañan la hora del día.
- **Niebla:** usa el color de `MOMENTOS` tal cual (antes se convertía dos veces y salía casi
  negra de noche, distinta de las láminas).
- **Sombra de las hojas:** manchas suaves de luz y sombra sobre la selva (`recibe_sombra` en
  `ps1.gdshader`). Momo y los bichos no la reciben, para que siempre se vean claros.
- **Sombra de Momo:** redonda, en el piso o el río; más chica cuanto más cerca del piso.
- **Rayos:** en manojos, todos con la misma inclinación y con el color de la luz del momento.
- En la tormenta y el apagón, `luz_directa` baja a 0: no hay rayos ni sombras de hojas.

## Sonidos de selva en los perfectos y la racha

- Cada PERFECTO suena con un tambor de selva (tipo djembé) en vez de la campanita. Los
  golpes siguen una frase (grave, grave, agudo, medio).
- La música encadena cada perfecto con un "ta-ka" de tambor hasta el próximo agarre.
  Con racha 5 o más el relleno es más tupido.
- En racha (5 o más) los bongós suenan más al frente y un mono aúlla cada dos compases,
  de un lado y del otro (cada compás desde racha 10).

## Cocodrilo: aviso y animación

- Avisa mucho antes que los otros bichos: con al menos 2 s, o 1,6 veces el aviso normal.
  Tiene anillo verde grueso que titila, cartel "¡COCO!", el texto "¡COCODRILO! D ▶" arriba
  y un gruñido grave del lado donde está. Si queda fuera de pantalla, el anillo se
  pega al borde con una flecha.
- Si te come, Momo queda en la boca con las patas afuera pataleando. El cocodrilo lo
  mastica sacudiendo la cabeza, lo escupe (¡PTUI!) y Momo cae rebotando como en una
  caída normal. El cocodrilo vuelve a su charco.

## Sonido del perfecto

Es una marimba de madera afinada, una octava más grave. Cada perfecto seguido toca la nota siguiente del acorde
seguido (La, Do, Re, Mi, Sol, La...), dos octavas. Arriba de todo va y viene entre las
notas más altas. Si se corta la racha, vuelve a empezar desde abajo.

Cocodrilos más seguidos: aparecen desde los 40 m y son el 35 % de los bichos que no son panal.

Melodía del perfecto: sigue el acorde que suena en la música (Lam, Fa, Sol, Mim). Sube por
las notas del acorde, dos octavas, y arriba de todo va y viene. Así se une con el fondo.

## Etapa 1: "casi" y racha frenética

**Ventanas de agarre** (± desde el pulso): PERFECTO 60 ms, BIEN 140 ms, CASI 220 ms
(con tormenta todas × 0,65).

- **CASI** (141–220 ms, del lado correcto): Momo agarra la rama igual, pero se corta la
  racha. Dice "¡TEMPRANO!" o "¡TARDE!", suena un raspón y la música se apaga 0,3 s
  (pasa-bajos), como si perdieras el envión. Animación de resbalón (0,35 s): se hunde,
  se tuerce para el otro lado de la rama, patalea y el casco casi se le sale. Después,
  un tirón seco para arriba y el casco vuelve rebotando.
- **Dos CASI seguidos: Momo se cae.**
- Si no apretás hasta pasados los 220 ms, se cae (antes era a los 140 ms).

**Racha:**
- **3 (calentando):** pálpito de pantalla y el agarre tiene más rebote de piernas.
- **5 (prendido fuego):** patadita para atrás al soltar la rama, el casco da un
  latigazo en cada cambio y las luciérnagas laten con el bombo.
- **10 (frenesí):** giro de cadera sobrado, piernas abiertas, el FOV abre de 75 a 81
  de a poco, líneas de velocidad en los bordes en cada PERFECTO y la marimba suena
  +3 dB.
- **Al perder una racha de 5 o más:** el FOV vuelve a 75 en 0,4 s.

## Sonido del PERFECTO (versión 3)

- Snap brillante de 40 ms (sin graves, no pisa el bombo) + pluck de sinte estilo hard
  bounce (sierra con filtro que se cierra).
- La nota sigue un arpegio de 8 pasos sobre el acorde que suena (raíz, quinta, tercera,
  quinta, octava, quinta, tercera, quinta).
- Eco ping-pong de 2 repeticiones en corcheas de la música, que llena el hueco hasta el
  próximo agarre.
- Racha 1–4: pluck limpio, registro medio y suave. Racha 5–9: filtro más abierto, una
  octava arriba y más eco. Racha 10+: doble capa (sierras desafinadas + octava).
- Al cortarse la racha, los ecos se apagan en 60 ms (sin clic). Un limitador suave en la
  música evita que sature en racha 10.

## HUD y récord

- Los puntos y metros van sobre un cartel de madera roto con una liana.
- El modo práctica (`--autoplay`, Momo juega solo) no guarda récord.

## Pack unificado: brillito, cachetazo, tormenta y estampida (20/12)

- **Brillito del PERFECTO:** en el punto de agarre aparece un anillo dorado/blanco que se
  expande en 0,15 s, con 4 a 6 chispitas de píxel. Con racha 5 es más grande y con
  racha 10 o más se vuelve naranja.
- **Cachetazo:** el "¡PLAC!" suena más adelante y seco (+5 dB), y se le suma un golpe
  corto afinado al acorde que suena (timbre hermano del pluck del perfecto), para que
  "pac → ¡PLAC! → pac" sea una frase. Un limitador en el bus Master evita que sature
  en racha 10+.
- **Tormenta:** ventana de toque × 0,65 (35 % más chica). Lluvia inclinada por el viento,
  hojas que cruzan la pantalla, salpicadura de gotas al agarrar una rama mojada.
  El relámpago espera al próximo pulso de la música, hace un fogonazo de 2 cuadros y el
  trueno sacude la cámara suave.
- **Estampida de Monos (evento nuevo):** sale con la misma chance que tormenta y apagón.
  2 ramas antes avisa con aullidos lejanos paneados, una risotada, "¿Qué es ese
  ruido...?" y niebla ámbar suave. Dura 18 ramas: BPM × 1,2 (transición de 0,6 s, tope
  185), sin animales ni cocodrilos, gritos de monos variados (chiflido, grito,
  risotada) a los costados cada 3–4 ramas, percusión reforzada (redoblante y bongó),
  FOV +5 y líneas de velocidad. Cartel "¡ESTAMPIDA! ¡A CORRER!" al empezar y
  "¡TE ESCAPASTE! +200 pts" al terminar. Los carteles de evento no se pisan con un
  PERFECTO o BIEN durante 1,2 s.

## Pack 2: cocodrilo, audio que arma la canción y banana de racha (20/12)

- **Cartel del cocodrilo:** caja negra con borde amarillo (#FAD133) y dientes blancos en
  zigzag arriba y abajo (una mandíbula). El texto "¡COCO!" alterna verde (#73FF59) y rojo
  (#FF4033), late y tiembla. Va fijo abajo, del lado del charco, para no tapar los
  anillos. Abajo de ese lado se prende un brillo rojo. Si vienen dos cocodrilos seguidos,
  el cartel es solo del más cercano (no se apilan). El aviso de texto ahora es rojo.
- **La música se arma con la racha:**
  - 0–2: pelada (bombo, bajo, riff mínimo, clap atrás, sin hat abierto).
  - 3–4: entran hats y percusión de selva suave.
  - 5+: hats en semicorcheas, bongós, riff completo, monos; 10+: modo tenso.
- **Sonidos:**
  - PERFECTO: pluck más cálido y redondo (filtro más cerrado, cuerpo de seno), siempre en
    la zona media sobre el acorde; snap más suave.
  - BIEN: golpe de conga apagado afinado a un tono del acorde.
  - Cachetazo: slap de conga seco + "plop" de mono, afinados a la raíz del acorde; en
    racha 5+ siguen la nota del riff que está sonando. La risita queda más atrás.
- **Mezcla:** la música baja ~100 ms con el cachetazo y con los avisos críticos (gruñido
  del cocodrilo, zumbido del panal). Gritos de la estampida más atrás. Limitador del
  Master: techo −1 dB, release 0,12 s.
- **Banana de racha** (reemplaza el texto "Racha N"): apagada (0–2), brillante con
  contorno negro y saltito en cada agarre (3–4), dorada con destellos latiendo con el
  bombo (5–9), naranja-roja en llamas con sacudón (10+). Al perder la racha vuelve de
  golpe a la apagada con una sacudida corta. El combo bajó un renglón para dejarle lugar.

## Fix: anillos sin superponerse, aviso del cocodrilo, banana y estampida (20/12)

- **Un solo anillo por lado:** al generar un bicho se revisa si su anillo empezaría
  mientras otro del mismo lado sigue abierto. Si pasa, va al otro lado; si los dos
  están ocupados, no sale.
- **Aviso del cocodrilo según el BPM:** 1,5 s a 80 BPM, 1,25 s a 120 y 1,0 s a 160 o más
  (interpolado, `clamp(1.5 − (bpm − 80) × 0.00625, 1.0, 1.5)`). Nunca menos que el aviso
  de los demás bichos.
- **Alerta del cocodrilo sin texto:** se sacó "¡COCO!" y el cartel "¡COCODRILO!". Queda
  un ícono de boca con dientes y un "!" amarillo que late, abajo del lado del charco, más
  el brillo rojo. El anillo es verde intenso con borde rojo que destella. Sonido: un solo
  gruñido corto (0,4 s).
- **Banana de racha:** etapas más espaciadas: 0–4 apagada · 5–9 brillante · 10–19 dorada
  con halo y destellos · 20–34 en llamas · 35+ legendaria (blanca-dorada, colores que
  cambian). Cada agarre hace un "pop" con chispitas y el número crece un toque.
- **Estampida:** el primer evento de cada partida (a los 120 m) es siempre la estampida;
  después sale con 1/3 de chance. Aviso "¡SE VIENE UNA ESTAMPIDA DE MONOS!" con 4 gritos
  fuertes paneados, y los gritos durante el evento suenan mucho más fuerte.

## Ajustes: cartel del coco, orangutanes y estampida más difícil (20/12)

- Volvió el cartel "¡COCO!" con texto (caja negra, borde amarillo, dientes en zigzag,
  texto verde/rojo que tiembla), abajo del lado del charco. El anillo sigue verde con
  borde rojo y el gruñido es corto.
- Los monos de la estampida ahora son orangutanes: rugidos graves y ásperos que se
  aceleran y terminan en un bramido, a todo volumen. Suenan dos en el aviso (uno de cada
  lado), dos al arrancar y cada 3–4 ramas durante el evento.
- Estampida más difícil: ritmo +30 % (antes +20 %, tope 185 BPM), ventana de toque 20 %
  más chica, y la cámara tiembla en cada agarre (la manada sacude los árboles).

## Eventos nuevos: Viento Huracanado y Ritmo de Tambores (20/12)

- **Chances de evento** (cada 150–260 m, el primero a 120 m): tormenta, apagón y
  estampida 25 % cada uno, Ritmo de Tambores 15 %, Viento Huracanado 10 %. Ya no se
  fuerza la estampida como primer evento.
- **Viento Huracanado ("¡VIENTO!")**: 15 ramas, sin bichos ni cocodrilos, ritmo ×0,85
  (suave). Las primeras 2 ramas son de gracia; después **los controles van al revés**
  (izquierda agarra la derecha, también en joystick). Hojas cruzando rápido, Momo
  inclinado con el casco flameando, ícono de flechas cruzadas abajo (titila cuando está
  invertido) y ráfagas de viento de fondo. Al terminar: "controles normales".
- **Ritmo de Tambores ("¡ESCUCHÁ!")**: aviso 2 ramas antes con redoble seco e ícono de
  tambor. Dura 16 ramas: los anillos de las ramas quedan al 20 % y un tambor seco, al
  frente y del lado de la rama, marca exactamente cada agarre; la música se corre un
  toque en cada golpe.
- Ajustes (20/12 noche): al invertirse los controles aparece un cartel grande
  "¡CONTROLES INVERTIDOS!" abajo al centro. Mientras dura, el anillo de cada rama toma
  el color y la flecha de la TECLA que hay que apretar (rama izquierda = naranja con →).
  En los Tambores los anillos ya no son transparentes: los tapan hojas que se mueven, y
  el ritmo se marca más (golpe suave de "preparate" medio pulso antes, golpe fuerte en
  el agarre y la música 40 % más baja).
- **21/12: Viento Huracanado apagado por ahora** (`VIENTO_ACTIVO := false` en main.gd).
  Con el viento apagado las chances quedan: tormenta, apagón y estampida ~28 % cada uno,
  tambores ~17 %.

## Esmeraldas (monedas) y tienda (21/12)

- La moneda de la tienda son las **esmeraldas** (antes eran bananas; un save viejo se
  pasa solo a esmeraldas). La banana queda solo para la racha y el casco.
- **Solo se ganan cacheteando bichos**: al cachetear salta una esmeralda con "+N".
  Normal 1, perfecto (★) 2, cocodrilo 3, y +3 extra cada 5 cachetazos seguidos.
  En modo práctica no se ganan.
- Al terminar se suman al total, que se guarda en `user://save.cfg` (clave
  `esmeraldas`), y se muestra al perder ("+N esmeraldas").
- En el menú (y al perder) hay un **contador de esmeraldas** arriba a la derecha:
  esmeralda pixelada con el número adentro, borde negro y un destello que titila.
- Abajo del menú titila "APRETÁ T PARA ABRIR LA TIENDA". **T** (o **Y** en el joystick)
  abre la tienda solo desde el menú principal; T o Esc la cierran.
- **Tienda (22/12, v1.11):** pestañas Skins y Sombreros, una grilla con el precio de cada
  cosa y, a la izquierda, Momo girando con lo elegido puesto antes de comprarlo.
  - Skins: clásico (gratis), pelado (solo la cabeza), dorado y calzones (sin pelo, con
    calzoncillos blancos). Sombreros: banana (gratis), manzana, sandía, uvas, mandarinas
    y pirata. Cualquier sombrero va con cualquier skin.
  - **Todo sale 200 esmeraldas por ahora**; el precio de cada cosa está en `CATALOGO`,
    arriba de `scripts/tienda.gd`.
  - Flechas eligen, Q / E cambian de pestaña, Enter compra o pone. También se puede tocar
    con el mouse. Al comprar algo queda puesto, y se guarda en `user://save.cfg`.
  - Son solo estética: no cambian las reglas. Al perder vuela el sombrero que lleve.

## Bichos al compás (21/12)

- Los bichos ya no salen en cualquier balanceo: el cachetazo cae siempre **con el clap**
  de la música (tiempos 2 y 4 del compás de 4).
- **A doble tiempo** (menos de 95 BPM, el arranque lento, que queda igual): cada agarre son
  2 tiempos de música, los agarres caen en 1 y 3 y el clap en el medio entre dos agarres.
  Ahí va el cachetazo, sin chocar con la flecha.
- **A tiempo normal** (95 BPM o más): el compás son 4 agarres y el cachetazo cae junto con el
  agarre 2 o el 4 (se toca la flecha y A/D a la vez).
- Siguen saliendo al azar con la chance que crece con la distancia (30 % a 55 % por clap a
  doble tiempo; a tiempo normal hay la mitad de claps, así que la chance por clap sube para
  que salgan más o menos los mismos). Nunca dos cachetazos a menos de 1,5 agarres.
  El panal y el cocodrilo salen en los mismos lugares.
- **Destiempo:** cada 10 a 15 bichos, uno sale en el **tiempo 3** del compás, fuera del clap
  (a doble tiempo eso cae junto con un agarre). Es siempre cálao o loris, nunca panal ni cocodrilo.
- Cada bicho se decide unos 4 agarres antes, todavía escondido. Si el ritmo cambia distinto de
  lo previsto (por ejemplo, al empezar una estampida), el bicho escondido que quedó fuera de
  lugar se saca antes de que se vea.
- Al cambiar de doble tiempo a normal (o al revés) la música cambia justo en un agarre; al
  volver a doble tiempo saltea un tiempo si hace falta, para que el clap quede en el medio.
- El silbido de aviso suena en el momento del cachetazo: en el medio entre agarres o junto con
  el agarre, según dónde caiga.
- Para revisarlo: `godot --headless --path . --fixed-fps 60 --quit-after 20000 -- --autoplay --ritmo`
  imprime cada bicho planeado y en qué tiempo del compás cae cada cachetazo.

## Cocodrilo al compás (21/12)

- El cachetazo del cocodrilo ya caía con el clap (sale en los mismos lugares que los bichos).
  Ahora también va a tiempo todo lo demás.
- **Gruñido:** suena en el mismo clap del compás anterior, 4 tiempos de música antes del
  cachetazo. "Gruñe en un clap y lo cacheteás en ese mismo clap del compás siguiente."
  A doble tiempo son 2 agarres (1,5 s a 80 BPM, como antes); a tiempo normal son 4 agarres
  (2,4 s a 100 BPM, 1,5 s a 160). Reemplaza el aviso por segundos (1,5 s a 1,0 s según el BPM).
- **Salto del agua:** un agarre antes del cachetazo (cae en un tiempo; a doble tiempo, en el clap anterior).
- **Círculo verde (v1.6.1):** ya no aparece con el gruñido. Aparece siempre 1,5 ramas antes del
  cachetazo, en un agarre (`COCO_ANILLO_RAMAS`), vaya rápido o lento. Antes, a tiempo normal
  (desde ~225 m) salía 4 ramas antes y tapaba mucho. El gruñido, el cartel ¡COCO! y los ojos en
  el agua siguen avisando antes.
- **¡ÑAM!:** si no lo cacheteás, muerde en el tiempo siguiente de la música.
- **Cartel ¡COCO!, borde rojo del anillo y brillo rojo:** destellan con cada tiempo de la
  música, y el texto cambia de verde a rojo en cada tiempo.
- Los bichos se deciden 5 agarres antes (antes 4), para que alcance el aviso largo del cocodrilo.
- `--autoplay --ritmo` imprime también el gruñido (GRRR) y el ¡ÑAM! de cada cocodrilo.

## Fix: cachetazos al terminar la estampida (21/12)

- Al terminar la estampida el ritmo baja (×1,3 → normal) y, si queda por debajo de 95 BPM,
  la música vuelve a doble tiempo. Antes el ritmo bajaba de a poco durante un balanceo, y los
  bichos y cocodrilos que ya estaban avisando quedaban cayendo en el agarre en vez del clap:
  al ir a tiempo con la música no se les podía pegar.
- Ahora el cambio de ritmo de la estampida (y del viento) se hace justo en el agarre, y los
  bichos se planean sabiendo en qué agarre cambia. Prueba: 6 partidas con estampida,
  0 cachetazos fuera del clap (antes 4).

## Tambores más seguido (21/12)

- Ritmo de Tambores sale igual que los demás: con el viento apagado, estampida, tambores,
  tormenta y apagón 25 % cada uno (antes los tambores ~17 %). Con el viento prendido:
  22,5 % cada uno y viento 10 %.

## Cachetazo nunca junto con un agarre (21/12, v1.3)

- Desde que la música deja de ir a doble tiempo (95 BPM, cerca de los 225 m, cuando ya es de
  día y la música suena más calmada), el clap caía justo con el agarre: había que tocar la
  flecha y A/D a la vez, sin tiempo humano para elegir.
- Ahora, a tiempo normal, el cachetazo va **medio agarre después del clap** (en el "y" del 2 y
  del 4), en el medio entre dos agarres, igual que a doble tiempo. El silbido suena ahí.
- **Destiempo:** a tiempo normal va en el "y" del 3. A doble tiempo el tiempo 3 cae con un
  agarre, así que el de destiempo espera a que la música vaya a tiempo normal.
- **Cocodrilo:** a tiempo normal gruñe un compás antes (4 agarres) en el mismo "y", salta del
  agua un agarre antes y, si no lo cacheteás, muerde medio agarre después.

## Agarre Largo (evento, v1.4)
Como una nota larga de los juegos de ritmo. Se anuncia 2 ramas antes ("Se viene... ¡AGARRE LARGO!",
ícono de barra con dos círculos). En algunas ramas aparece una barra gruesa que va desde la rama hasta
En vez del círculo, la rama tiene una cápsula estirada hacia el lado de la flecha (→ para la derecha,
← para la izquierda), más larga si son 2 tiempos, con un puntito por tiempo y el cartel "MANTENÉ 1" o
"MANTENÉ 2". El anillo que se acerca también es estirado (v1.5): se ve desde antes de apretar.
La cápsula aparece recién cuando es la próxima rama (v1.5.1), para que no se pise con la nota anterior.
- Apretás la flecha en el tiempo, como siempre, y la mantenés 1 o 2 tiempos enteros.
- Momo se balancea fuerte (con 2 tiempos va y vuelve tomando impulso) y la barra se va vaciando hacia
  la rama; cuando se termina, es el tiempo de soltar ("¡SOLTÁ!").
- Soltás en el tiempo: Momo pega un mortal por arriba de las ramas caídas al río y agarra la siguiente,
  que cae en el tiempo de siempre (cada rama hundida cuenta como un tiempo, el ritmo no se corta).
- Soltar a tiempo (hasta 0,22 s antes o después) mantiene la racha y suma uno. Es más generoso que
  apretar, porque soltar justo cuesta más. El cartel "¡SOLTÁ!" aparece recién cuando ya se puede soltar.
- Soltar antes de eso (hasta medio tiempo): llega igual, pero se corta la racha (como un "casi").
- Soltar mucho antes, o no soltar: Momo se cae.
- Si apretás la otra flecha justo al soltar (primera mitad del vuelo), no pasa nada: no corta la racha.
- No hay bichos ni cocodrilo cerca de un agarre largo.
- Chances de los eventos: tambores 25 %; estampida, agarre largo, tormenta y apagón 18,75 % cada uno.
  Sale al azar como los demás (v1.5.2). Con PRIMER_EVENTO_LARGO = true el primer evento es siempre este, para probarlo.

## Pausa (v1.7.1)
- Mientras jugás, **Esc** (o **Start** en el joystick) pausa al instante.
- También se pausa sola cuando el juego deja de estar a la vista: otra pestaña, navegador minimizado u otra ventana encima.
- En pausa se congela todo: el balanceo, la música, los bichos y el cocodrilo. Nada avanza, así que al volver los cachetazos y el agarre largo siguen en su tiempo.
- Para seguir: Esc, Enter, Espacio o una flecha. Antes de seguir hay una cuenta 3, 2, 1 al ritmo de la música.
- Si pausaste sosteniendo un Agarre Largo, se sigue apretando (y manteniendo) esa misma flecha.
- En el menú, al perder y en la pantalla del tag no hay pausa: Esc hace lo de siempre.
- Prueba sin jugar: `-- --autoplay --ritmo --pausas` (12 pausas) y `-- --autoplay --largo --pausa-largo`.

## Sonidos grabados (v1.9)

Los efectos de "cosas reales" ya no se generan por código: son archivos de `sonidos/`,
hechos con earshot a partir de grabaciones de dominio público, al mismo volumen que los
viejos. La música y los sonidos afinados a la canción (pluck, conga, plop) siguen igual.

- **Cachetazo:** una palmada real encima del slap afinado, con 4 tomas que se alternan, y
  la risa de un mono de verdad (3 tomas) en vez de la risita sintética.
- **PERFECTO:** un toque de madera hueca muy bajo, afinado al acorde, debajo del pluck.
- **Empieza a brillar (10 perfectos):** un grito corto de mono.
- **También cambian:** manotazo al aire (3 tomas), resbalón, caída y golpe contra el piso,
  gruñido, mordisco y escupida del cocodrilo, zumbido del panal, hojas, trueno, viento y
  risotada de la estampida.
- Los de `musica.gd` (gruñido, zumbido, hojas, ráfaga y risotada) van en mono a 22050 Hz y
  se importan sin comprimir (`compress/mode=0`), porque se mezclan a mano.

## Hamaca (v1.8)
Momo parecía que trepaba: iba derecho, casi sin bajar y con las dos manos siempre arriba. Ahora se hamaca:
- El cuerpo cuelga de la mano que agarra: baja, pasa por abajo rápido y sube frenándose hasta la rama siguiente.
- Recién agarrado queda atrás de la mano; al subir, las patas van para adelante. También se ladea y gira sobre ese brazo.
- La mano que suelta cae, pasa por abajo al lado del cuerpo y recién al final sube a buscar la próxima rama.
- Dos ramas del mismo lado: la misma mano suelta al final y vuela a la próxima; la otra cuelga y se hamaca.
- Es solo la animación: el ritmo, las ventanas para tocar y los puntos no cambian.
- Se ajusta con `BAJADA`, las `HAMACA_*` y `BRAZO_SUELTO`, arriba de `main.gd`.

## Celular (v1.12)
Es el mismo juego y el mismo código que en la compu: `scripts/tactil.gd` convierte los toques en las mismas acciones que las teclas.
- La pantalla se parte en cuatro: **arriba** izquierda / derecha agarra la rama, **abajo** izquierda / derecha cachetea.
- Agarre Largo: se deja el dedo apoyado y se levanta en ¡SOLTÁ! Con el viento al revés, los toques también van al revés.
- Pausa: botón arriba al centro. Se sigue con un toque; en un Agarre Largo hay que volver a apoyar el dedo de ese lado.
- Tienda, ranking y el tag tienen botones para tocar. En el tag, dejar apoyada una flecha va pasando las letras.
- En las primeras ramas se muestra para qué sirve cada zona, y los bichos llevan una flecha para abajo en vez de A / D.
- Se activa solo en un celular o con el primer toque; al usar una tecla vuelven los carteles de teclado.
- **Pantalla completa (v1.13):** en el celular la imagen llena la pantalla, acostado o parado, y se acomoda al girarlo. Parado, la cámara se abre para que entren las ramas. En la compu sigue siendo 320×240.
- **Música (v1.13):** en el celular los sonidos los mezcla el navegador (`scripts/audio_web.gd`) y el juego solo agenda qué suena y cuándo. Mezclada por Godot se cortaba cada vez que un cuadro tardaba. Son los mismos sonidos, volúmenes y ritmo; un sonido o capa nueva se agrega en `musica.gd` o `sfx.gd` como siempre.
- Para aliviarlo, en el celular la selva se dibuja hasta 50 m (`VISTA_CELULAR`). Las ramas y los eventos se generan igual que en la compu.
- Para ver la pantalla de celular en la compu: `-- --celular`, cambiando el tamaño de la ventana.

## Menú de inicio (v1.14)
- Título MOMO y un cartel con las teclas: ← (celeste) y → (naranja) para agarrar, A y D (rojas) para el cachetazo. Son los mismos colores que en el juego. En el celular muestra las mitades de la pantalla.
- **Los carteles son modelos 3D con el look PS1**, no dibujos: tablas con la corteza de los árboles, lianas y hojas de la selva, y el título del color de la cresta de Momo. Reciben la misma luz que la selva. Lo único plano son los textos y las flechas.
- Tienda y ranking son botones: andan con T / R, con el mouse y con el dedo.
- El cartel de arriba a la izquierda usa las mismas tablas. En el menú muestra tu récord; jugando, los puntos y los metros.
- Está en `scripts/menu.gd` y `scripts/cartel.gd`; las piezas 3D salen de `scripts/madera.gd` y la letra pixelada, de `scripts/letras.gd`.

## Hojas en vez de anillos (v1.15)
El anillo que se cierra ahora es una **corona de 8 hojas** (`scripts/hojas.gd`), elegida por el dueño entre varios bocetos.
- Mismos colores de siempre: **celeste** = izquierda, **naranja** = derecha, **rojo** = bicho. El tallito queda verde.
- La punta de las hojas va por donde iba el anillo: cuando tocan el círculo blanco, ese es el momento. El ritmo y las ventanas no cambian.
- Gira para el lado de la tecla mientras se cierra.
- Siguen con su dibujo de antes, para que se distingan: el cocodrilo (verde), el panal (rayas y "NO"), el Agarre Largo (cápsula) y las ramas en los Tambores (si no, la corona asomaría por afuera de las hojas que tapan).
- El tamaño se ajusta con `HOJA_RAMA` y `HOJA_BICHO` en `main.gd`; la forma y los colores, en `hojas.gd`.
