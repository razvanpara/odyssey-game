# Odyssey Rookie

Eight-chapter pixel-art platformer. Kalli, a fisher's kid with a very strong oar, becomes a legend.

## Run
Open this root `project.godot` in Godot 4.7 and press F5. Press Enter at the title card.
The game renders at 640x360 world units (64x64 character sprites, 32x32 tiles, nearest filtering),
zoomed 2x into a 1280x720 window.

## Skins (hot-swap)
Two skins live in `skins/animals/` and `skins/humans/` (same file names, frame sizes and animations).
Click the **SKIN** button at the top right, or press **Tab**, at any time, even mid-level. Every
character and enemy swaps instantly and your choice is remembered (`user://settings.cfg`).
To add a third skin, copy a skin folder, repaint the PNGs, fix the `res://skins/<name>/...` paths
inside each `.tres`, and add the folder name to `Skins.SKINS` in `scripts/skins.gd`.
Tiles, items and backgrounds are shared between skins.

## Controls
| Action | Keys |
| --- | --- |
| Move | A/D or Left/Right |
| Jump | Space (W / Up also work) |
| Duck / dive | S or Down |
| Oar strike | X or J |
| Throw net | C |
| Interact / ring / light | E |
| Siren Voice (from chapter 3) | V |
| Cat's Eye (from chapter 4) | F |
| Kraken's Grip, hold against walls (from chapter 5) | G (Space kicks off a wall) |
| Skin swap | Tab or the top-right button |
| Skip chapter (debug builds only) | F10 |

Riddles are answered with 1/2/3 or by clicking.

## Chapters
1. **Harbor Trials**: oar, net, swimming; crab dockworkers; Big Barnaby (net his claws, knock him off the pier); golden shell under the third dock.
2. **Goat Stampede** (rush): fish cart; jump gaps, duck branches, outrun the goats, dodge Nyx's bumps, leap off the collapsing bridge.
3. **The Singing Marsh**: sirens reverse your controls unless you hit drums on the beat; meet Pip (rolls into switches to raise walkways); Heron Diva (throw echoes back with gongs). Reward: Siren Voice.
4. **The Sphinx's Market**: net fox pickpockets, help merchant mice, three riddles (wrong answers release jackals), Lynx Sphinx (dodge pounces, strike the right statue). Reward: Cat's Eye.
5. **The Kraken's Inn**: boss fight on a shrinking floor; lure arms round pillars and net them. Reward: Kraken's Grip.
6. **Storm Run** (rush): surf a waterspout, wreckage, lightning; Nyx falls in: take the storm pearl (+1 max heart) or save her (she fights beside you in the finale and shares the ending).
7. **The Clockwork Colossus**: climb with Kraken's Grip, ride gears, dodge saws, brace through quakes, smash three cores, find Lethon's moth dust.
8. **The Moon's Edge**: light five lanterns (net, Siren Voice, Cat's Eye, Kraken's Grip, swimming), then ring three bells to beat Lethon, who erases platforms and your hearts.

## Tests
```
godot --headless --path . res://tests/campaign_smoke.tscn --quit-after 4000
```
Builds every chapter, checks the skin swap and exercises the key mechanics of each level.

## Layout
- `scripts/game.gd` campaign flow, HUD, camera; `scripts/level.gd` base class; `scripts/levels/` one script per chapter
- `scripts/skins.gd` (autoload) + `scripts/skinned_sprite.gd` skin system
- `skins/`, `tiles/`, `items/`, `backgrounds/` art
- `assets/` is the original asset drop (it contains its own `project.godot`, so Godot ignores it); the game uses the copies above.
