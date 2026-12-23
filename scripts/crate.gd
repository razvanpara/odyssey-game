class_name Crate
extends Node2D
## A harbor crate: the training dummy for "your new strength breaks nearly everything".

signal broken(crate: Crate)
var level: Level
var alive := true


func _ready() -> void:
	add_to_group("hittable")


func get_hit_rect() -> Rect2:
	return Rect2(global_position.x - 12.0, global_position.y - 24.0, 24.0, 24.0)


func take_hit(kind: String, _dir: float) -> void:
	if not alive or kind != "strike":
		return
	alive = false
	Fx.burst(get_parent(), global_position + Vector2(0.0, -12.0), Color("#a9783f"), 14, 110.0)
	broken.emit(self)
	queue_free()


func _draw() -> void:
	draw_rect(Rect2(-12.0, -24.0, 24.0, 24.0), Color("#a9783f"))
	draw_rect(Rect2(-12.0, -24.0, 24.0, 24.0), Color("#5a3b20"), false, 2.0)
	draw_line(Vector2(-12.0, -24.0), Vector2(12.0, 0.0), Color("#5a3b20"), 2.0)
	draw_line(Vector2(12.0, -24.0), Vector2(-12.0, 0.0), Color("#5a3b20"), 2.0)
