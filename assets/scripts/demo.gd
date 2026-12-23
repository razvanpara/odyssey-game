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
