class_name Player
extends CharacterBody2D
## Kalli. Origin = feet. Handles movement, swimming, climbing and every power.

const RUN_SPEED := 112.0
const JUMP_SPEED := -335.0
const GRAVITY := 860.0
const MAX_FALL := 420.0
const SWIM_SPEED := 78.0
const CLIMB_SPEED := 78.0
const COYOTE_TIME := 0.1
const BUFFER_TIME := 0.12
const STAND_H := 38.0
const DUCK_H := 22.0

var game: Node
var level: Level
var sprite: SkinnedSprite
var shape: CollisionShape2D
var capsule: CapsuleShape2D
var facing := 1.0
var auto_run := 0.0
var controls_reversed := false
var locked := false
var ducking := false
var swimming := false
var climbing := false
var attack_t := 0.0
var strike_resolved := true
var strike_cd := 0.0
var net_cd := 0.0
var siren_cd := 0.0
var invuln := 0.0
var coyote := 0.0
var buffer := 0.0
var wall_t := 0.0
var wall_dir := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	capsule = CapsuleShape2D.new()
	capsule.radius = 8.0
	capsule.height = STAND_H
	shape = CollisionShape2D.new()
	shape.shape = capsule
	shape.position = Vector2(0.0, -STAND_H * 0.5)
	add_child(shape)
	sprite = SkinnedSprite.new()
	sprite.name = "Sprite"
	add_child(sprite)
	sprite.setup("characters", "kalli", &"idle")
	floor_snap_length = 6.0


func get_hit_rect() -> Rect2:
	var h := DUCK_H if ducking else STAND_H
	return Rect2(global_position.x - 8.0, global_position.y - h, 16.0, h)


func _physics_process(delta: float) -> void:
	invuln = maxf(0.0, invuln - delta)
	strike_cd = maxf(0.0, strike_cd - delta)
	net_cd = maxf(0.0, net_cd - delta)
	siren_cd = maxf(0.0, siren_cd - delta)
	attack_t = maxf(0.0, attack_t - delta)
	wall_t = maxf(0.0, wall_t - delta)
	sprite.visible = invuln <= 0.0 or int(invuln * 16.0) % 2 == 0
	if locked or game.state != "playing":
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		move_and_slide()
		sprite.play(&"idle")
		return
	var dir := Input.get_axis("move_left", "move_right")
	if controls_reversed:
		dir = -dir
	var vert := Input.get_axis("move_up", "duck")
	if controls_reversed:
		vert = -vert
	var on_floor := is_on_floor()
	coyote = COYOTE_TIME if on_floor else maxf(0.0, coyote - delta)
	if Input.is_action_just_pressed("jump"):
		buffer = BUFFER_TIME
	else:
		buffer = maxf(0.0, buffer - delta)
	var in_water: bool = game.has_ability("swim") and not level.water_at(global_position + Vector2(0.0, -14.0)).is_empty() and not bool(level.water_at(global_position + Vector2(0.0, -14.0)).harmful)
	swimming = in_water
	var want_duck := Input.is_action_pressed("duck") and on_floor and not swimming and not controls_reversed
	_set_ducking(want_duck)
	# Climbing (Kraken's Grip)
	var grip_held: bool = game.has_ability("grip") and Input.is_action_pressed("grip")
	if grip_held and (wall_t > 0.0 or level.in_climbable(global_position + Vector2(0.0, -16.0))):
		climbing = true
	elif not grip_held or on_floor and vert > 0.0:
		climbing = false
	if climbing:
		_climb(delta, dir, vert)
	elif swimming:
		_swim(delta, dir, vert)
	else:
		_walk(delta, dir, on_floor)
	_actions()
	move_and_slide()
	if is_on_wall():
		wall_t = 0.18
		wall_dir = -get_wall_normal().x
	if auto_run <= 0.0 and absf(dir) > 0.01:
		facing = signf(dir)
	elif auto_run > 0.0:
		facing = 1.0
	sprite.flip_h = facing < 0.0
	_animate(dir, on_floor)


func _set_ducking(value: bool) -> void:
	if value == ducking:
		return
	ducking = value
	var h := DUCK_H if ducking else STAND_H
	capsule.height = h
	shape.position = Vector2(0.0, -h * 0.5)


func _walk(delta: float, dir: float, on_floor: bool) -> void:
	var target := 0.0
	if auto_run > 0.0:
		target = auto_run + dir * 32.0
	else:
		target = dir * RUN_SPEED * (0.4 if ducking else 1.0)
	velocity.x = move_toward(velocity.x, target, 900.0 * delta)
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	if buffer > 0.0 and coyote > 0.0 and not ducking:
		velocity.y = JUMP_SPEED
		buffer = 0.0
		coyote = 0.0
	if Input.is_action_just_released("jump") and velocity.y < -140.0:
		velocity.y = -140.0


func _swim(delta: float, dir: float, vert: float) -> void:
	velocity.x = move_toward(velocity.x, dir * SWIM_SPEED, 500.0 * delta)
	var target_y := 14.0
	if vert < -0.1:
		target_y = -SWIM_SPEED
	elif vert > 0.1:
		target_y = SWIM_SPEED
	if Input.is_action_pressed("jump"):
		target_y = -SWIM_SPEED
	velocity.y = move_toward(velocity.y, target_y, 420.0 * delta)
	var head_free := level.water_at(global_position + Vector2(0.0, -34.0)).is_empty()
	if head_free and buffer > 0.0:
		velocity.y = JUMP_SPEED * 0.9
		buffer = 0.0


func _climb(delta: float, dir: float, vert: float) -> void:
	velocity.x = wall_dir * 24.0 if wall_t > 0.0 else dir * 30.0
	if dir != 0.0 and signf(dir) != wall_dir and wall_t <= 0.0:
		climbing = false
		return
	velocity.y = move_toward(velocity.y, vert * CLIMB_SPEED, 700.0 * delta)
	if wall_t <= 0.0 and vert < 0.0 and not level.in_climbable(global_position + Vector2(0.0, -16.0)):
		# Reached the lip of the wall: vault over it.
		velocity = Vector2(wall_dir * 40.0, -170.0)
		climbing = false
	if Input.is_key_pressed(KEY_SPACE):
		# Kick off the wall.
		velocity = Vector2(-wall_dir * 110.0, JUMP_SPEED * 0.9)
		climbing = false
		wall_t = 0.0
		buffer = 0.0


func _actions() -> void:
	if Input.is_action_just_pressed("strike") and strike_cd <= 0.0:
		strike_cd = 0.34
		attack_t = 0.3
		strike_resolved = false
		sprite.play(&"attack")
	if not strike_resolved and attack_t <= 0.2:
		strike_resolved = true
		_resolve_strike()
	if Input.is_action_just_pressed("net") and net_cd <= 0.0 and game.has_ability("net"):
		net_cd = 0.6
		var n := NetShot.new()
		n.position = global_position + Vector2(facing * 14.0, -22.0)
		n.vel = Vector2(facing * 270.0, -10.0)
		level.add_child(n)
	if Input.is_action_just_pressed("siren") and siren_cd <= 0.0 and game.has_ability("siren"):
		siren_cd = 2.0
		Fx.ring(level, global_position + Vector2(0.0, -20.0), 130.0, Color("#8fe3ef"), 0.5)
		for node in get_tree().get_nodes_in_group("hittable"):
			if is_instance_valid(node) and node.has_method("get_hit_rect"):
				var r: Rect2 = node.call("get_hit_rect")
				if r.get_center().distance_to(global_position + Vector2(0.0, -20.0)) <= 130.0:
					node.call("take_hit", "siren", signf(r.get_center().x - global_position.x))
		game.on_siren()
	if Input.is_action_just_pressed("eye") and game.has_ability("eye"):
		game.activate_eye()
	if Input.is_action_just_pressed("interact"):
		game.try_interact()


func _resolve_strike() -> void:
	var reach := Rect2(global_position.x + (4.0 if facing > 0.0 else -46.0), global_position.y - 44.0, 42.0, 44.0)
	var hit_any := false
	for node in get_tree().get_nodes_in_group("hittable"):
		if is_instance_valid(node) and node.has_method("get_hit_rect"):
			var r: Rect2 = node.call("get_hit_rect")
			if reach.intersects(r):
				node.call("take_hit", "strike", facing)
				hit_any = true
	if hit_any:
		game.shake(1.5)


func _animate(dir: float, on_floor: bool) -> void:
	if attack_t > 0.0:
		return
	var target: StringName = &"idle"
	if climbing:
		target = &"jump"
	elif not on_floor and not swimming:
		target = &"jump"
	elif absf(velocity.x) > 8.0 and (absf(dir) > 0.01 or auto_run > 0.0):
		target = &"run"
	sprite.play(target)
	sprite.modulate = Color("#b9dcff") if swimming else Color.WHITE
	sprite.scale.y = 0.8 if ducking else 1.0


func hurt(from_x: float, amount: int = 1) -> void:
	if invuln > 0.0 or game.state != "playing":
		return
	invuln = 1.2
	var away := -1.0 if from_x > global_position.x else 1.0
	velocity = Vector2(away * 130.0, -170.0)
	game.damage_player(amount)
