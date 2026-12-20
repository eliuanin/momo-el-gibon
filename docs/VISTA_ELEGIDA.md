# Gibón: vista y look elegidos (referencia para desarrollo)

Imagen de referencia: `gibon_noche_espalda.png` (en esta misma carpeta).

## Cámara
- Tercera persona, **detrás y por encima** del gibón: el jugador lo ve **de espaldas**.
- Plano abierto que deja ver el camino hacia adelante (el río entre los árboles).
- Valores de la referencia (unidades ≈ metros, gibón ≈ 1,8 de alto):
  - cámara ~3 detrás y ~0,6 por encima de las manos del gibón,
  - mira hacia adelante y abajo (punto a ~30 de distancia, ~6 más bajo),
  - FOV vertical ≈ 75° (focal 1,3 en pantalla normalizada).
- El gibón queda abajo y al centro del cuadro, en el tercio inferior.

## Look gráfico (estilo PS1)
- Render interno **320×240**, escalado ×4 con vecino más cercano (sin suavizado).
- Modelos low-poly con sombreado plano por cara.
- Texturas de **16×16** sin filtrar y mapeo afín, sin corrección de perspectiva (se deforman).
- Vértices redondeados a píxel entero (el temblor típico de PS1).
- Color cuantizado a 15 bits (5 bits por canal) con dithering ordenado Bayer 4×4.
- Niebla por distancia que funde con el color del horizonte.

## Ambiente de referencia: selva cerrada de noche
- **Nada de ruinas, columnas ni construcciones.** Todo es selva: árboles grandes a los dos lados, copas que cierran arriba, lianas colgando y mucho sotobosque (arbustos, helechos, tocones y troncos con musgo) donde se esconden los bichos.
- **Río en el centro:** marca el camino hacia adelante y refleja la luna.
- Cielo azul noche en degradé, luna y estrellas que se ven entre las copas.
- Niebla azul oscuro (≈ RGB 30,45,85), luz de luna fría (0.65, 0.76, 1.0) y ambiente 0.42.
- Luciérnagas como píxeles verde-amarillo.
- Otras horas del día (atardecer, día con niebla, lluvia) usan la misma selva, con otra paleta.

## Gibón
- Pelaje marrón oscuro, pecho más claro, manos y pies blancos, anillo blanco en la cara.
- Brazos muy largos. La pose de referencia lo muestra colgado con un brazo en cada rama, en V.

## Código de referencia
- `eng.py`: mini rasterizador en Python/numpy con texturas, niebla, dithering y modelo del gibón.
- `hero2.py`: arma esta escena con la selva cerrada (usa `ritmo.py`, `momo.py` y `scenes.py`).

## Selva del nivel (aprobado el 18/12)
Capturas de referencia: `momo_godot_selva.png` y `momo_godot_selva_grande.png`. Look de las láminas `gibon_noche_espalda.png`, `momo_ritmo.png`, `momo_aviso_hojas.png` y `momo_bestiario.png`.

- **Centro despejado.** El medio de la pantalla queda libre para ver a Momo, las ramas donde se agarra y el bicho que aparece. La vegetación densa va a los costados y abajo.
- **Cámara más cerca y más baja** que la primera versión: a la altura de la rama, ~2,6 detrás. Momo se ve grande.
- **Muchos árboles en capas.** Árbol de cada rama + árboles cerca del camino de los dos lados (ahí van a estar los bichos) + pared de troncos de fondo que se pierde en la niebla.
- **Copas grandes y verdes** arriba a los costados, que dejan ver un poco de cielo en el medio (forma de V).
- **Casi no se ve pasto pelado.** El piso es de parches verde azulados y está cubierto de helechos, arbustos, matas de pasto, raíces, troncos caídos, flores grandes y hongos. Abajo a la izquierda y abajo a la derecha, mucho sotobosque.
- **Río que serpentea** por debajo del camino, con cauce hundido, orillas, piedras con musgo y nenúfares (algunos con flor).
- **Lianas colgando** de las copas a los costados, nunca en el centro.
- **Rayos de luz de luna** que bajan entre las copas (transparencia con tramado, estilo PS1).
- **Niebla azul al fondo** para dar profundidad; luciérnagas por todos lados.
