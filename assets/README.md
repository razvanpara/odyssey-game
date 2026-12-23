# Odyssey Rookie - pixel art assets (Godot 4.3+)

Import project.godot and press F5. Move: A/D or arrows. Jump: Space, W or Up. Attack: X or J.

- characters/  64x64 frames. Rows: idle(4), run(8), jump(1), attack(4)
- enemies/     crab 64x48, goat 64x56, seagull 48x48, lethon 96x80; 6 frames each
- *_frames.tres  use as Sprite Frames on an AnimatedSprite2D
- tiles/       32x32, full-tile collision: grass, dirt, dock, stone / sand, marsh, marble, bronze
- items/       32x32
- backgrounds/ 640x360, one per level

The project is set to 640x360 with nearest filtering and integer scaling.
In your own project, set Default Texture Filter to Nearest or the art will blur.
No sound, UI, damage or enemy behavior yet. Kraken, Sphinx, Heron Diva, Colossus and Big Barnaby are not drawn.
