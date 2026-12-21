# Diseños de Momo en Blender

Pruebas del modelo de Momo hechas por código en Blender 5.3. Godot ignora esta carpeta (`.gdignore`).

## Brazos articulados (`momo_brazos.*`)
Comparación entre los brazos actuales del juego (A, un tubo recto) y una versión articulada (B): hombro, brazo, codo, antebrazo, muñeca y mano blanca con dedos en gancho. La B tiene esqueleto con IK: se mueve la mano y el codo acompaña.

- `momo_brazos.blend`: la escena para abrir en Blender.
- `momo_brazos.py`: el script que arma todo, renderiza y exporta.
- `momo_brazos_B.glb`: la versión B con esqueleto, para importar en Godot.
- `renders/`: imágenes de la comparación (de espaldas como en el juego, y de frente).

Regenerar todo:
```
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --python blender/momo_brazos.py
```

![Comparación de espaldas](renders/1_espalda_comparacion.png)
