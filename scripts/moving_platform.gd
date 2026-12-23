class_name MovingPlatform
extends AnimatableBody2D
## One-way platform that glides between two points (gears, lifts).

var from_pos := Vector2.ZERO
var to_pos := Vector2.ZERO
var speed := 40.0
var t := 0.0
var forward := true
var width := 64.0


func build(atlas: Vector2i, w: float) -> void:
	width = w
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, 12.0)
	shape.shape = rect
	shape.position = Vector2(0.0, 6.0)
	shape.one_way_collision = true
	add_child(shape)
	var tex := load("res://tiles/tiles.png") as Texture2D
	for i in range(int(w / 32.0)):
		var s := Sprite2D.new()
		s.texture = tex
		s.region_enabled = true
		s.region_rect = Rect2(atlas.x * 32, atlas.y * 32, 32, 14)
		s.centered = false
		s.position = Vector2(-w * 0.5 + i * 32.0, 0.0)
		add_child(s)


func _physics_process(delta: float) -> void:
	var total := from_pos.distance_to(to_pos)
	if total <= 0.0:
		return
	t += speed * delta / total * (1.0 if forward else -1.0)
	if t >= 1.0:
		t = 1.0
		forward = false
	elif t <= 0.0:
		t = 0.0
		forward = true
	global_position = from_pos.lerp(to_pos, t)
