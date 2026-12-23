class_name Actor
extends CharacterBody2D
## Generic skinned creature: patrols, chases, flees or flies. Origin = feet.
## Reacts to the player's strike (damage), net (entangle) and siren voice (stun).

signal died(actor: Actor)
signal netted(actor: Actor)

const GRAVITY := 800.0

var level: Level
var sprite: SkinnedSprite
var behavior := "patrol"        # patrol | chase | flee | fly | static
var anim := &"walk"
var speed := 36.0
var hp := 1
var damage := 1
var hit_size := Vector2(26.0, 26.0)
var x_min := -1.0e9
var x_max := 1.0e9
var aggro := 150.0
var dir := 1.0
var net_only := false           # strike does nothing unless the target is netted
var drop_heart := 0.0
var contact_enabled := true
var tint := Color.WHITE
var sprite_scale := 1.0
var netted_t := 0.0
var stunned_t := 0.0
var knock := 0.0
var alive := true
var flash := 0.0
var fly_base_y := 0.0
var phase := 0.0


func setup(lvl: Level, group: String, asset: String, cfg: Dictionary = {}) -> Actor:
	level = lvl
	for key: String in cfg:
		set(key, cfg[key])
	sprite = SkinnedSprite.new()
	sprite.name = "Sprite"
	add_child(sprite)
	sprite.setup(group, asset, anim)
	sprite.scale = Vector2.ONE * sprite_scale
	sprite.modulate = tint
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = hit_size
	shape.shape = rect
	shape.position = Vector2(0.0, -hit_size.y * 0.5)
	add_child(shape)
	collision_layer = 0
	collision_mask = 0 if behavior == "fly" else 1
	add_to_group("hittable")
	return self


func _ready() -> void:
	fly_base_y = global_position.y
	phase = randf() * TAU


func get_hit_rect() -> Rect2:
	return Rect2(global_position.x - hit_size.x * 0.5, global_position.y - hit_size.y, hit_size.x, hit_size.y)


func is_disabled() -> bool:
	return netted_t > 0.0 or stunned_t > 0.0


func _physics_process(delta: float) -> void:
	if not alive:
		return
	phase += delta
	netted_t = maxf(0.0, netted_t - delta)
	stunned_t = maxf(0.0, stunned_t - delta)
	flash = maxf(0.0, flash - delta)
	var p: Player = level.player
	var move := 0.0
	if not is_disabled():
		match behavior:
			"patrol":
				move = dir
				if global_position.x <= x_min:
					dir = 1.0
				elif global_position.x >= x_max:
					dir = -1.0
				elif is_on_wall():
					dir = -dir
			"chase":
				if p != null and absf(p.global_position.x - global_position.x) < aggro and absf(p.global_position.y - global_position.y) < 70.0:
					dir = signf(p.global_position.x - global_position.x)
					move = dir
			"flee":
				if p != null and absf(p.global_position.x - global_position.x) < aggro:
					dir = signf(global_position.x - p.global_position.x)
					if dir == 0.0:
						dir = 1.0
					move = dir
					if (dir < 0.0 and global_position.x <= x_min) or (dir > 0.0 and global_position.x >= x_max):
						move = 0.0
			"fly":
				move = dir
				if global_position.x <= x_min:
					dir = 1.0
				elif global_position.x >= x_max:
					dir = -1.0
	knock = move_toward(knock, 0.0, 500.0 * delta)
	velocity.x = move * speed + knock
	if behavior == "fly":
		velocity.y = 0.0
		global_position.y = fly_base_y + sin(phase * 2.0) * 6.0
	elif is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y += GRAVITY * delta
	move_and_slide()
	global_position.x = clampf(global_position.x, x_min, x_max)
	if absf(velocity.x) > 1.0 and not is_disabled():
		sprite.flip_h = velocity.x < 0.0
	sprite.speed_scale = 0.0 if is_disabled() else 1.0
	var c := tint
	if netted_t > 0.0:
		c = Color("#cfe3c0")
	elif stunned_t > 0.0:
		c = Color("#8fd3df")
	if flash > 0.0:
		c = Color.WHITE * 2.0
	sprite.modulate = c
	if netted_t > 0.0:
		queue_redraw()
	if contact_enabled and not is_disabled() and p != null and p.get_hit_rect().intersects(get_hit_rect()):
		p.hurt(global_position.x, damage)


func take_hit(kind: String, from_dir: float) -> void:
	if not alive:
		return
	match kind:
		"net":
			netted_t = 3.0
			netted.emit(self)
		"strike":
			if net_only and netted_t <= 0.0:
				Fx.ring(level, global_position + Vector2(0.0, -hit_size.y * 0.5), 14.0, Color("#ffffff"), 0.2)
				return
			hp -= 1
			flash = 0.12
			knock = from_dir * 150.0
			Fx.burst(level, global_position + Vector2(0.0, -hit_size.y * 0.5), Color("#fff0c8"), 6, 80.0)
			if hp <= 0:
				_die()
		"siren":
			stunned_t = 3.5
	queue_redraw()


func _die() -> void:
	alive = false
	remove_from_group("hittable")
	if randf() < drop_heart:
		level.add_heart(global_position)
	died.emit(self)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 0.25)
	tw.tween_callback(queue_free)


func _draw() -> void:
	if netted_t > 0.0:
		var r := Rect2(-hit_size.x * 0.5 - 3.0, -hit_size.y - 3.0, hit_size.x + 6.0, hit_size.y + 6.0)
		var c := Color("#f1e6bd")
		draw_rect(r, c, false, 1.5)
		for i in range(1, 4):
			var f := float(i) / 4.0
			draw_line(Vector2(r.position.x + r.size.x * f, r.position.y), Vector2(r.position.x + r.size.x * f, r.end.y), c, 1.0)
			draw_line(Vector2(r.position.x, r.position.y + r.size.y * f), Vector2(r.end.x, r.position.y + r.size.y * f), c, 1.0)
