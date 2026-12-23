extends Node2D

func _ready() -> void:
	var map: TileMapLayer = $Ground
	for x in range(0, 20):
		map.set_cell(Vector2i(x, 10), 0, Vector2i(2, 0))
		map.set_cell(Vector2i(x, 11), 0, Vector2i(1, 0))
	for x in range(9, 13):
		map.set_cell(Vector2i(x, 8), 0, Vector2i(3, 0))
	for y in range(0, 11):
		map.set_cell(Vector2i(-1, y), 0, Vector2i(3, 0))
		map.set_cell(Vector2i(20, y), 0, Vector2i(3, 0))

const SKINS := ["animals", "humans"]
var skin := 0

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_TAB:
		skin = (skin + 1) % SKINS.size()
		apply_skin(self, SKINS[skin])

## Swaps every AnimatedSprite2D under node to the same file in another skin folder.
func apply_skin(node: Node, skin_name: String) -> void:
	if node is AnimatedSprite2D:
		var parts: PackedStringArray = node.sprite_frames.resource_path.split("/")
		parts[parts.find("skins") + 1] = skin_name
		var anim: StringName = node.animation
		node.sprite_frames = load("/".join(parts))
		node.play(anim)
	for child in node.get_children():
		apply_skin(child, skin_name)
