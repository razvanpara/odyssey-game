extends Level
## 7. The Clockwork Colossus: climb the legs with Kraken's Grip, ride moving gears, dodge saw
## blades, brace through quakes, smash three power cores, then search the head.

var cores: Array[Core] = []
var cores_smashed := 0
var saws: Array[Saw] = []
var quake_t := 7.0
var quake_phase := 0
var quake_left := 0.0
var head_it: Interactable
var done := false


class Core extends Node2D:
	var level: Level
	var hp := 3
	var flash := 0.0
	var t := 0.0
	signal smashed(core: Core)

	func _ready() -> void:
		add_to_group("hittable")

	func get_hit_rect() -> Rect2:
		return Rect2(global_position.x - 16.0, global_position.y - 36.0, 32.0, 36.0)

	func take_hit(kind: String, _d: float) -> void:
		if kind != "strike" or hp <= 0:
			return
		hp -= 1
		flash = 0.2
		level.game.shake(4.0)
		Fx.burst(level, global_position + Vector2(0.0, -18.0), Color("#ffb27a"), 10, 100.0)
		if hp <= 0:
			Fx.burst(level, global_position + Vector2(0.0, -18.0), Color("#ffe08a"), 26, 160.0)
			smashed.emit(self)
			queue_free()

	func _process(delta: float) -> void:
		t += delta
		flash = maxf(0.0, flash - delta)
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(0.0, -18.0)
		for i in range(10):
			var a := t * 0.8 + i * TAU / 10.0
			draw_circle(c + Vector2(cos(a), sin(a)) * 17.0, 3.5, Color("#8a5a2b"))
		draw_circle(c, 15.0, Color("#b87a3a"))
		var glow := Color("#ff5a3a") if flash <= 0.0 else Color("#ffffff")
		draw_circle(c, 9.0 + sin(t * 4.0) * 1.2, glow)
		draw_circle(c, 4.0, Color("#ffd27a"))
		for i in range(hp):
			draw_circle(Vector2(-8.0 + i * 8.0, -42.0), 2.0, Color("#ffe08a"))


class Saw extends Node2D:
	var level: Level
	var x0 := 0.0
	var x1 := 0.0
	var speed := 36.0
	var dir := 1.0
	var spin := 0.0

	func _physics_process(delta: float) -> void:
		position.x += dir * speed * delta
		if position.x >= x1:
			dir = -1.0
		elif position.x <= x0:
			dir = 1.0
		spin += delta * 9.0
		queue_redraw()
		var rect := Rect2(global_position.x - 9.0, global_position.y - 20.0, 18.0, 20.0)
		if level.player.get_hit_rect().intersects(rect):
			level.player.hurt(global_position.x, 1)

	func _draw() -> void:
		var c := Vector2(0.0, -10.0)
		for i in range(8):
			var a := spin + i * TAU / 8.0
			draw_colored_polygon(PackedVector2Array([c + Vector2(cos(a - 0.2), sin(a - 0.2)) * 9.0, c + Vector2(cos(a), sin(a)) * 13.0, c + Vector2(cos(a + 0.2), sin(a + 0.2)) * 9.0]), Color("#cfd3d8"))
		draw_circle(c, 9.0, Color("#8a9097"))
		draw_circle(c, 3.0, Color("#3a3f45"))


class GearView extends Node2D:
	var t := 0.0
	var radius := 40.0
	var speed := 0.4

	func _process(delta: float) -> void:
		t += delta * speed
		queue_redraw()

	func _draw() -> void:
		for i in range(12):
			var a := t + i * TAU / 12.0
			draw_circle(Vector2(cos(a), sin(a)) * radius, radius * 0.16, Color("#6d4a22"))
		draw_circle(Vector2.ZERO, radius, Color("#8a5a2b"))
		draw_arc(Vector2.ZERO, radius * 0.6, 0.0, TAU, 24, Color("#5a3a18"), 3.0)
		draw_circle(Vector2.ZERO, radius * 0.2, Color("#5a3a18"))


class BullView extends Node2D:
	func _draw() -> void:
		# Backdrop silhouette of the bronze bull's legs and belly plates.
		draw_rect(Rect2(0.0, 0.0, 640.0, 1424.0), Color(0.36, 0.22, 0.1, 0.55))
		for y in range(0, 1424, 96):
			draw_line(Vector2(0.0, y), Vector2(640.0, y), Color(0.2, 0.12, 0.05, 0.5), 3.0)
		for x in range(40, 640, 120):
			for y in range(24, 1424, 96):
				draw_circle(Vector2(x, y), 3.0, Color(0.7, 0.5, 0.25, 0.6))


func _init() -> void:
	super._init()
	bounds = Rect2(0.0, 0.0, 640.0, 1424.0)
	background = "res://backgrounds/07_colossus.png"
	spawn = Vector2(64.0, 1376.0)


func build() -> void:
	var bull := BullView.new()
	bull.z_index = -3
	add_child(bull)
	fill(0, 43, 20, 45, BRONZE)
	ground(0.0, 640.0, 1376.0, BRONZE, BRONZE, 1424.0)
	# Stage 1: climb the first leg, ride the gear.
	solid_block(Rect2(296, 1216, 48, 160), BRONZE)
	_gear_deco(Vector2(432.0, 1210.0), 44.0)
	mover(Vector2(352.0, 1168.0), Vector2(512.0, 1168.0), 64.0, 38.0)
	plank(528.0, 1120.0, 112.0, BRONZE)
	_core(Vector2(592.0, 1120.0))
	# Stage 2: stairway of ledges, then the vertical lift.
	plank(416.0, 1072.0, 96.0, BRONZE)
	plank(280.0, 1024.0, 96.0, BRONZE)
	plank(144.0, 976.0, 96.0, BRONZE)
	plank(24.0, 928.0, 96.0, BRONZE)
	_gear_deco(Vector2(330.0, 880.0), 52.0)
	mover(Vector2(132.0, 928.0), Vector2(132.0, 704.0), 64.0, 34.0)
	plank(208.0, 704.0, 104.0, BRONZE)
	_core(Vector2(268.0, 704.0))
	# Stage 3: ledges to the second climbable wall.
	plank(336.0, 656.0, 96.0, BRONZE)
	plank(464.0, 608.0, 128.0, BRONZE)
	solid_block(Rect2(592, 352, 48, 256), BRONZE)
	plank(480.0, 320.0, 96.0, BRONZE)
	plank(340.0, 288.0, 96.0, BRONZE)
	plank(200.0, 256.0, 96.0, BRONZE)
	_gear_deco(Vector2(500.0, 470.0), 48.0)
	_core(Vector2(250.0, 256.0))
	# Stage 4: the head.
	plank(80.0, 208.0, 96.0, BRONZE)
	plank(200.0, 168.0, 96.0, BRONZE)
	plank(320.0, 128.0, 200.0, BRONZE)
	head_it = add_interactable("Search the Colossus' head", "res://items/lantern.png", Vector2(440.0, 128.0), _enter_head)
	head_it.radius = 60.0
	head_it.enabled = false
	# Saw blades.
	_saw(464.0, 560.0, 608.0, 30.0)
	_saw(340.0, 424.0, 288.0, 34.0)
	_saw(280.0, 360.0, 1024.0, 28.0)
	_saw(336.0, 416.0, 656.0, 28.0)
	add_heart(Vector2(180.0, 976.0))
	add_heart(Vector2(130.0, 208.0))
	add_heart(Vector2(520.0, 608.0))
	# Pip waits at the foot of the leg.
	add_npc("characters", "pip", Vector2(150.0, 1376.0))
	for item in [[540.0, 1120.0], [300.0, 704.0], [260.0, 256.0]]:
		add_zone(Rect2(item[0] - 40.0, item[1] - 60.0, 80.0, 70.0), _set_checkpoint.bind(Vector2(item[0], item[1])))


func _set_checkpoint(pos: Vector2) -> void:
	game.set_checkpoint(pos)


func _gear_deco(pos: Vector2, r: float) -> void:
	var g := GearView.new()
	g.position = pos
	g.radius = r
	g.z_index = -2
	add_child(g)


func _core(pos: Vector2) -> void:
	var c := Core.new()
	c.level = self
	c.position = pos
	c.smashed.connect(_on_core_smashed)
	add_child(c)
	cores.append(c)


func _saw(x0: float, x1: float, y: float, speed: float) -> void:
	var s := Saw.new()
	s.level = self
	s.x0 = x0
	s.x1 = x1
	s.speed = speed
	s.position = Vector2((x0 + x1) * 0.5, y)
	add_child(s)
	saws.append(s)


func begin() -> void:
	game.set_objective("Smash the 3 power cores. Hold G against walls to climb; hold G to brace when the bull lurches.")
	game.say("Pip", "Climb its legs! Press toward a wall and hold G. The gears will carry you.", 6.0)


func _on_core_smashed(_c: Core) -> void:
	cores_smashed += 1
	game.say("", "Power core smashed! %d of 3." % cores_smashed, 3.0)
	if cores_smashed >= 3:
		head_it.enabled = true
		game.set_objective("All cores are dark. Reach the head and search it (E).")
		game.say("Pip", "That's all three! Get to its head!", 4.0)


func _enter_head(it: Interactable) -> void:
	if done:
		return
	done = true
	it.enabled = false
	game.add_deed("broke the Clockwork Colossus")
	game.say("", "Inside the head: heaps of silver moth dust. Lethon's dust. Someone set this Colossus loose on purpose.", 7.0)
	get_tree().create_timer(3.5).timeout.connect(func() -> void: game.complete_level("The three cores are dark. In its head you find Lethon's moth dust: someone set the Colossus loose on purpose."))


func tick(delta: float) -> void:
	game.set_extra("CORES  %d / 3" % cores_smashed)
	# Quakes: the Colossus tries to shake you off unless you brace with G.
	quake_t -= delta
	if quake_phase == 0 and quake_t <= 0.0:
		quake_phase = 1
		quake_t = 1.2
		game.say("", "The Colossus LURCHES! Hold G to brace!", 2.0)
	elif quake_phase == 1:
		game.shake(1.5)
		if quake_t <= 0.0:
			quake_phase = 2
			quake_left = 1.0
			quake_t = 9.0
	if quake_phase == 2:
		game.shake(5.0)
		quake_left -= delta
		var bracing: bool = game.has_ability("grip") and Input.is_action_pressed("grip")
		if not bracing and not player.locked:
			player.velocity.x += signf(sin(Time.get_ticks_msec() * 0.01)) * 520.0 * delta
			if player.is_on_floor() and randf() < delta * 2.0:
				player.velocity.y = -150.0
			player.climbing = false
			player.wall_t = 0.0
		if quake_left <= 0.0:
			quake_phase = 0
	# Falls just drop you to a lower ledge; give a free lift back to the last checkpoint if far below.
	if player.global_position.y > game.checkpoint.y + 320.0:
		game.say("", "The gears catch you and lift you back up.", 2.5)
		game.respawn_player()
