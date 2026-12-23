# Momo el Gibón 🐒🍌

## 🌐 Jugar en el navegador

**[Jugar Momo el Gibón](https://eliuanin.github.io/momo-el-gibon/)** (en computadora con teclado, o en el celular con los dedos). Hacé clic en el juego para que arranque el sonido.

Se publica solo: cada vez que se sube algo a `main`, GitHub lo exporta a Web y actualiza la página (`.github/workflows/web.yml`).

**Controles:** ◀ / ▶ agarrar la próxima rama al ritmo · A / D cachetazo a los bichos (¡a las abejas no!) · Esc sonido (antes de arrancar o al perder).

---

# Momo el Gibón

Momo, una cría de gibón con una banana atada en la cabeza, cruza la selva colgándose de rama en rama **al ritmo**. Juego en **Godot 4** con look de PlayStation 1.

## Cómo abrirlo y jugarlo (Windows)

1. Abrí **Godot 4.8** (o más nuevo) → **Import** → elegí `project.godot` de la carpeta → **Import & Edit**.
2. Apretá **F5** (o el ▶ de arriba a la derecha) para jugar.

## Controles

| Mano | Teclado | Joystick |
|---|---|---|
| ◀ izquierda (celeste) | ← | LB |
| ▶ derecha (naranja) | → | RB |

| Cachetazo | Teclado | Joystick |
|---|---|---|
| bicho a la izquierda | A | LT |
| bicho a la derecha | D | RT |

**En el celular** (el mismo juego y el mismo link): tocá **arriba** a la izquierda o a la derecha para agarrar, y **abajo** a la izquierda o a la derecha para cachetear. La pausa es el botón de arriba al centro.

Antes de que salga un bicho se sacuden las hojas del tocón de ese lado y el bicho se asoma: las hojas rojas arrancan ahí. Cuando las puntas tocan el circulito blanco, cacheteá con A o D. Cada bicho suma al combo, y cada 2 bichos seguidos sube el multiplicador de puntos (x1, x2, x3…). Un cachetazo al aire corta el combo. **Ojo con el panal de abejas** (anillo a rayas amarillas y negras con un "NO", y suena un zumbido): no hay que cachetearlo; si le pegás, perdés el combo y te persiguen las abejas. Dejarlo pasar no cuenta como bicho perdido. Si dejás pasar 3 bichos seguidos, perdés 50 puntos.

Se juega con **toques**, nunca manteniendo. Momo se balancea solo; vos marcás cuándo agarrar la próxima rama: cuando las hojas de color tocan el circulito blanco. Las ramas no siempre alternan: tocá la flecha del lado de la rama. Si te adelantás o usás la mano equivocada y venías en racha, perdés la racha; si no venías en racha o lo hacés dos ramas seguidas, Momo se cae. Si llegás tarde, también se cae.

## Qué hay hasta ahora

- Balanceo automático tipo péndulo, una tecla por mano, ventanas de **Perfecto** (±60 ms) y **Bien** (±140 ms).
- Ramas infinitas alternando izquierda/derecha con alturas escalonadas.
- Tempo que sube con la distancia (80 → 160 pulsos por minuto).
- Momo low-poly con casco de banana y brazos larguísimos.
- Look PS1: 320×240 escalado, vértices que tiemblan, texturas 16×16 deformadas, color de 15 bits con dithering y niebla.
- Selva cerrada de noche: río que serpentea, árboles en capas, sotobosque, lianas, rayos de luna, luciérnagas y niebla azul.
- Bichos (cálao y loris) que salen de troncos rotos con aviso de hojitas, cachetazo con A/D, "¡PLAC!" con estrellitas y risa de Momo, combo con multiplicador y castigo por dejar pasar 3.
- Música estilo hard bounce (referencia: 240 KM/H) generada por código: bombo en cada agarre, bajo rebotando en el contratiempo, clap y riff de supersaw. Mientras el juego va lento suena a doble tiempo. Con racha de 5 suma hats y bongós; con racha de 10, hoover y redoble (modo tenso).
- Avisos de sonido para jugar sin mirar: un "toc" suave medio pulso antes y uno fuerte justo en el agarre, del lado de la rama (izquierda grave, derecha agudo). Los bichos avisan con hojas y un silbido del lado donde salen.
- **Cocodrilo** (desde los 80 m): asoma los ojos en un charco y salta con la boca abierta. Hay que cachetearlo; si no, te come y termina la partida.
- **Eventos** (el primero a los 120 m, después cada 150 a 260 m, duran 22 ramas):
  - Tormenta tropical: lluvia, relámpagos con trueno, nubes que tapan la luna, y las ramas resbalan (la ventana para tocar es un 25 % más chica).
  - Apagón de luciérnagas: la selva queda a oscuras y se ilumina un instante en cada pulso. Los bichos brillan en la oscuridad.
- Puntaje = metros × multiplicador del combo. Sonidos de `sonidos/` y por código, y récord guardado.

## Próximos pasos (ver `docs/MECANICAS.md`)

Perfecto/Bueno/Fulero en agarres y cachetazos, el resto de los bichos, ramas de rescate, huecos con vuelo, casco como vida extra, combo y liana dorada, biomas de día y atardecer, banana premio al final.

## Estructura

```
project.godot        configuración (320×240, controles, colores de niebla y luz)
main.tscn            escena principal (vacía: todo se arma en main.gd)
scripts/main.gd      juego: ritmo, balanceo, mundo, cámara, HUD
scripts/momo.gd      modelo de Momo y sus skins
scripts/sombreros.gd modelos de los sombreros
scripts/audio_web.gd audio en el celular (lo mezcla el navegador)
scripts/tactil.gd    controles con los dedos (celular)
scripts/tienda.gd    tienda: precios, compra, guardado y pantalla
scripts/bicho.gd     bichos: tocón, aviso, salida y reacción al cachetazo
scripts/ps1.gd       materiales, texturas 16×16 y mallas low-poly
scripts/sfx.gd       efectos de sonido: los .wav de sonidos/ y los generados por código
sonidos/             efectos grabados, hechos con earshot (.wav)
scripts/musica.gd    música hard bounce pegada al ritmo y avisos de sonido
shaders/rayo.gdshader rayos de luz de luna
shaders/ps1.gdshader look PS1 de todos los objetos
shaders/sky.gdshader cielo de noche
scripts/selva.gd     arma cada tramo de selva
docs/                documentos de diseño y láminas de referencia (docs/bichos: los 8 bichos)
```
