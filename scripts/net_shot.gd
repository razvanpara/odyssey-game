class_name NetShot
extends Node2D
## Thrown net: flies forward and entangles the first hittable it touches.

var vel := Vector2.ZERO
var life := 0.55


func _physics_process(delta: float) -> void:
	global_position += vel * delta
	rotation += delta * 9.0
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	for node in get_tree().get_nodes_in_group("hittable"):
		if not is_instance_valid(node) or not node.has_method("get_hit_rect"):
			continue
		var rect: Rect2 = node.call("get_hit_rect")
		if rect.grow(8.0).has_point(global_position):
			node.call("take_hit", "net", signf(vel.x))
			Fx.burst(get_parent(), global_position, Color("#efe3b8"), 8, 60.0)
			queue_free()
			return


func _draw() -> void:
	var c := Color("#f1e6bd")
	draw_arc(Vector2.ZERO, 9.0, 0.0, TAU, 16, c, 1.5)
	draw_line(Vector2(-9.0, 0.0), Vector2(9.0, 0.0), c, 1.0)
	draw_line(Vector2(0.0, -9.0), Vector2(0.0, 9.0), c, 1.0)
	draw_line(Vector2(-6.0, -6.0), Vector2(6.0, 6.0), c, 1.0)
	draw_line(Vector2(-6.0, 6.0), Vector2(6.0, -6.0), c, 1.0)
