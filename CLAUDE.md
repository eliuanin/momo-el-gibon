# Momo el Gibón: guía para Claude

Juego en Godot 4.8 (GDScript, renderer GL Compatibility). El dueño juega en Windows y no programa: hablale en español rioplatense, simple.

## Diseño
La fuente de verdad son `docs/VISTA_ELEGIDA.md`, `docs/PERSONAJE_MOMO.md` y `docs/MECANICAS.md` (con las láminas `.png` al lado). Si algo del código contradice esos documentos, preguntá antes de cambiar el diseño.

## Convenciones
- Todo se arma por código (`scripts/main.gd`); `main.tscn` solo tiene el nodo raíz.
- Nombres de variables y comentarios en español.
- Todo objeto 3D usa `PS1.mat(...)` (shader `shaders/ps1.gdshader`) para mantener el look PS1. Nada de luces de Godot: la luz, el ambiente y la niebla son `shader_globals` en `project.godot`.
- Constantes de juego para balancear arriba de `main.gd`.

## Probar sin jugar
```
godot --headless --import --path .            # chequea que todo cargue
xvfb-run -a godot --path . --rendering-driver opengl3 --quit-after 1500 -- --autoplay
```
Con `--autoplay` Momo juega solo (siempre PERFECTO) y guarda capturas `captura_N.png` en la carpeta de datos del usuario (`user://`).

## Skills instaladas
Están en `.claude/skills/` (origen, versión y cambios en `.claude/skills/ORIGEN.md`). Lo que dice este archivo y lo que pide el dueño va antes que cualquier skill.
- `karpathy-guidelines`: al escribir o revisar código.
- Superpowers (`brainstorming`, `writing-plans`, `systematic-debugging`, etc.): solo para cambios grandes o errores difíciles. Para ajustes chicos no hacen falta, y gastan tokens. No usar subagentes salvo que el dueño lo pida.
- `earshot`: efectos de sonido. Si falta el comando `earshot`: `uv tool install "git+https://github.com/Leonxlnx/earshot@613c86743cc912c1dbbbf7a8c54ac472184b5b05"`. Pedirle los sonidos en inglés.
