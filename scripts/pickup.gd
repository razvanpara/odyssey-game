class_name Pickup
extends Node2D
## Collectable icon; origin sits on the ground.

var level: Level
var kind := "heart"
var callback := Callable()
var sprite: Sprite2D
var t := 0.0
var icon_scale := 1.0


func setup(lvl: Level, kind_name: String, texture_path: String, cb: Callable = Callable()) -> Pickup:
	level = lvl
	kind = kind_name
	callback = cb
	sprite = Sprite2D.new()
	sprite.texture = load(texture_path) as Texture2D
	sprite.position = Vector2(0.0, -16.0)
	add_child(sprite)
	return self


func _physics_process(delta: float) -> void:
	t += delta
	sprite.position.y = -16.0 + sin(t * 3.0) * 2.0
	sprite.scale = Vector2.ONE * icon_scale
	var p: Player = level.player
	if p == null or not visible:
		return
	if p.get_hit_rect().grow(6.0).has_point(global_position + Vector2(0.0, -16.0)):
		if callback.is_valid():
			callback.call(self)
		Fx.burst(level, global_position + Vector2(0.0, -16.0), Color("#ffe08a"), 8, 70.0)
		queue_free()
