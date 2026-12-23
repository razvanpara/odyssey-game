# Odyssey Rookie - two skins (Godot 4.3+)

Import project.godot and press F5. Press Tab to switch between animals and humans.
Move: A/D or arrows. Jump: Space, W or Up. Attack: X or J.

skins/animals/ and skins/humans/ hold identical file names, frame sizes and animations.
To ship one look, point your nodes at that folder. To add a third skin, copy a folder,
repaint the PNGs, update the res:// path inside each .tres and add its name to SKINS in scripts/demo.gd.

File name  : animal / human
kalli      : otter / fisher girl
methuselos : tortoise / old trainer
pip        : hedgehog / young mapmaker
nyx        : cat / rival thief
crab       : crab / dockworker
goat       : goat / bandit
seagull    : seagull / harpy
lethon     : moth god / moth-cloaked sorcerer

Tiles, items and backgrounds are shared. No sound, UI, damage or enemy behavior yet.
