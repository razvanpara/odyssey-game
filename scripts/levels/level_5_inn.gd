extends Level
## 5. The Kraken's Inn: a pure boss fight on a tavern floor that keeps shrinking.
## The octopus innkeeper smashes floorboards with four arms. Stand so a pillar sits between
## an arm and you: it wraps the pillar, and you tie it with your net. Reward: Kraken's Grip.

const PILLARS: Array[float] = [210.0, 430.0]
const FLOOR_X0 := 32.0
const FLOOR_X1 := 608.0

var arms: Array[Arm] = []
var attack_t := 3.0
var won := false


class Arm extends Node2D:
	var level: Level
	var side := -1.0            # -1 = reaches in from the left, +1 = from the right
	var base := Vector2.ZERO
	var tip := Vector2.ZERO
	var state := "idle"         # idle | telegraph | slam | stuck | wrapped | retract | tied
	var timer := 0.0
	var target_x := 0.0
	var wrap_pos := Vector2.ZERO
	var lane := 0.0
	var t := 0.0

	func _ready() -> void:
		add_to_group("hittable")
		tip = _rest_tip()

	func _rest_tip() -> Vector2:
		return base + Vector2(-side * -30.0 + lane * 10.0, -28.0)

	func get_hit_rect() -> Rect2:
		if state == "wrapped" or state == "stuck":
			return Rect2(tip.x - 24.0, tip.y - 30.0, 48.0, 50.0)
		return Rect2(-9999.0, -9999.0, 1.0, 1.0)

	func take_hit(kind: String, _d: float) -> void:
		if kind == "net" and (state == "wrapped" or state == "stuck"):
			state = "tied"
			Fx.burst(level, tip, Color("#efe3b8"), 14, 90.0)
			level.game.shake(3.0)
			(level as Object).call("on_arm_tied", self)

	func begin_attack(player_x: float) -> void:
		target_x = player_x
		timer = 1.0
		state = "telegraph"
		# Is a pillar between this arm's base and the target?
		wrap_pos = Vector2.ZERO
		for px: float in Level5PillarList.XS:
			var between := (px > base.x and px < target_x) if side < 0.0 else (px < base.x and px > target_x)
			if between:
				var near_face := px - 20.0 if side < 0.0 else px + 20.0
				if wrap_pos == Vector2.ZERO or absf(near_face - base.x) < absf(wrap_pos.x - base.x):
					wrap_pos = Vector2(near_face, 262.0)

	func _process(delta: float) -> void:
		t += delta
		timer -= delta
		match state:
			"idle":
				tip = tip.lerp(_rest_tip() + Vector2(0.0, sin(t * 2.0 + lane) * 4.0), 0.1)
			"telegraph":
				var hover := Vector2(target_x, 170.0) if wrap_pos == Vector2.ZERO else Vector2(wrap_pos.x - side * 60.0, 190.0)
				tip = tip.lerp(hover + Vector2(sin(t * 30.0) * 2.0, 0.0), 0.12)
				if timer <= 0.0:
					if wrap_pos == Vector2.ZERO:
						state = "slam"
						timer = 0.18
					else:
						state = "wrapped"
						timer = 5.5
						tip = wrap_pos
						level.game.say("Octopus Innkeeper", "Gah! My arm is stuck round the pillar!", 3.0)
			"slam":
				tip = tip.lerp(Vector2(target_x, 288.0), 0.5)
				if timer <= 0.0:
					tip = Vector2(target_x, 288.0)
					(level as Object).call("on_slam", self, target_x)
					state = "stuck"
					timer = 1.6
			"stuck", "wrapped":
				if state == "wrapped":
					tip = tip.lerp(wrap_pos + Vector2(sin(t * 18.0) * 1.5, 0.0), 0.5)
				if timer <= 0.0:
					state = "retract"
					timer = 0.8
			"retract":
				tip = tip.lerp(_rest_tip(), 0.1)
				if timer <= 0.0:
					state = "idle"
			"tied":
				pass
		queue_redraw()

	func _draw() -> void:
		var pts := PackedVector2Array()
		var from_p := to_local(base)
		var to_p := to_local(tip)
		var mid := (from_p + to_p) * 0.5 + Vector2(0.0, -24.0 - absf(to_p.x - from_p.x) * 0.12)
		for i in range(21):
			var k := float(i) / 20.0
			pts.append(from_p.lerp(mid, k).lerp(mid.lerp(to_p, k), k))
		var col := Color("#7a5aa0") if state != "tied" else Color("#6a6580")
		draw_polyline(pts, Color("#3b2a52"), 13.0)
		draw_polyline(pts, col, 9.0)
		for i in range(2, 20, 3):
			draw_circle(pts[i] + Vector2(0.0, 3.0), 1.8, Color("#e6c8f0"))
		draw_circle(to_p, 6.0, col)
		if state == "tied" or state == "wrapped":
			for i in range(1, 8):
				draw_line(pts[pts.size() - 1 - i] + Vector2(-6.0, 0.0), pts[pts.size() - 1 - i] + Vector2(6.0, 0.0), Color("#f1e6bd"), 1.5)
		if state == "telegraph" and wrap_pos == Vector2.ZERO:
			draw_line(to_local(Vector2(target_x, 288.0)), to_local(Vector2(target_x, 150.0)), Color(1.0, 0.4, 0.4, 0.7), 2.0)


class Level5PillarList:
	const XS: Array[float] = [210.0, 430.0]


class BossBody extends Node2D:
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in range(28):
			var a := TAU * i / 28.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		return pts

	func _draw() -> void:
		var bob := sin(t * 1.5) * 3.0
		var o := Vector2(0.0, bob)
		var dark := Color("#3a2a58")
		var mid := Color("#6a4f94")
		var light := Color("#8d70b8")
		# Tall mantle (the dome of the head).
		draw_colored_polygon(_ellipse(Vector2(0.0, 22.0) + o, 52.0, 66.0), dark)
		draw_colored_polygon(_ellipse(Vector2(0.0, 24.0) + o, 47.0, 61.0), mid)
		draw_colored_polygon(_ellipse(Vector2(-12.0, 4.0) + o, 20.0, 26.0), light)
		for sp in [Vector2(14, -8), Vector2(26, 8), Vector2(-30, 18), Vector2(8, 22), Vector2(-8, -22)]:
			draw_circle(sp + o + Vector2(0.0, 20.0), 3.5, Color("#5a3f82"))
		# Face.
		for sx in [-20.0, 20.0]:
			draw_circle(Vector2(sx, 52.0) + o, 15.0, Color("#241a33"))
			draw_circle(Vector2(sx, 52.0) + o, 13.0, Color("#f4efe0"))
			var look := Vector2(sin(t) * 3.0, 1.0)
			draw_circle(Vector2(sx, 53.0) + o + look, 6.0, Color("#241a33"))
			draw_circle(Vector2(sx - 2.0, 50.0) + o + look, 1.8, Color.WHITE)
			draw_line(Vector2(sx - 14.0, 36.0 + (4.0 if sx < 0.0 else 0.0)) + o, Vector2(sx + 14.0, 36.0 + (0.0 if sx < 0.0 else 4.0)) + o, dark, 3.0)
		draw_arc(Vector2(0.0, 72.0) + o, 14.0, 0.3, PI - 0.3, 12, Color("#241a33"), 3.0)
		# Innkeeper hat and apron.
		draw_rect(Rect2(-26.0, -48.0, 52.0, 10.0), Color("#e9e3cf"))
		draw_colored_polygon(_ellipse(Vector2(0.0, -54.0) + o, 22.0, 14.0), Color("#f4efe0"))
		draw_rect(Rect2(-26.0, -48.0, 52.0, 10.0), Color("#b9b29a"), false, 1.5)
		draw_rect(Rect2(-42.0, 80.0, 84.0, 14.0) , Color("#c9b27a"))
		draw_rect(Rect2(-42.0, 80.0, 84.0, 14.0), Color("#7d6a3a"), false, 2.0)


func _init() -> void:
	super._init()
	bounds = Rect2(0.0, 0.0, 640.0, 360.0)
	background = "res://backgrounds/05_kraken_inn.png"
	spawn = Vector2(320.0, GROUND_Y)


func build() -> void:
	fill(1, 9, 19, 10, DOCK)
	add_water(Rect2(0.0, 322.0, 640.0, 60.0), true, false)
	# Pillars: a solid base the arms cannot cross, with a decorative post above it.
	for px in PILLARS:
		solid_block(Rect2(px - 16.0, 240.0, 32.0, 48.0), STONE)
		var post := Polygon2D.new()
		post.polygon = PackedVector2Array([Vector2(px - 10.0, 240.0), Vector2(px - 10.0, 60.0), Vector2(px + 10.0, 60.0), Vector2(px + 10.0, 240.0)])
		post.color = Color("#6b4a2c")
		post.z_index = -1
		add_child(post)
	var body := BossBody.new()
	body.position = Vector2(320.0, 92.0)
	body.scale = Vector2(0.85, 0.85)
	body.z_index = -2
	add_child(body)
	for i in range(4):
		var arm := Arm.new()
		arm.level = self
		arm.side = -1.0 if i < 2 else 1.0
		arm.lane = float(i % 2)
		arm.base = Vector2(-6.0 if i < 2 else 646.0, 330.0)
		add_child(arm)
		arms.append(arm)
	add_heart(Vector2(60.0, GROUND_Y - 6.0))
	add_heart(Vector2(580.0, GROUND_Y - 6.0))


func begin() -> void:
	game.set_objective("Lure each arm round a pillar, then net it (C). Tie all four arms.")
	game.say("Octopus Innkeeper", "NO TAB, NO ROOM! I'll smash every plank in this inn!", 5.0)
	game.say("Methuselos", "Stand between the pillars! Arms can't reach past them. Net the ones that wrap!", 6.0)


func on_arm_tied(_arm: Arm) -> void:
	var tied := 0
	for a in arms:
		if a.state == "tied":
			tied += 1
	game.say("", "Arm tied! %d of 4." % tied, 2.0)
	add_heart(_arm.tip + Vector2(0.0, 30.0))
	if tied >= 4 and not won:
		won = true
		game.add_deed("tied up the Kraken innkeeper")
		game.unlock("grip", "KRAKEN'S GRIP learned! Hold G against a wall to climb it.")
		get_tree().create_timer(2.5).timeout.connect(func() -> void: game.complete_level("All four arms are knotted. The innkeeper pays your tab. Reward: Kraken's Grip (G)."))


func on_slam(arm: Arm, x: float) -> void:
	game.shake(5.0)
	Fx.burst(self, Vector2(x, 288.0), Color("#c9a26a"), 18, 150.0)
	erase_rect(Rect2(x - 36.0, 288.0, 72.0, 32.0))
	var p := player.global_position
	if player.is_on_floor() and absf(p.x - x) < 36.0:
		player.hurt(x, 1)


func tick(delta: float) -> void:
	if won:
		return
	var tied := 0
	var free_arms: Array[Arm] = []
	for a in arms:
		if a.state == "tied":
			tied += 1
		elif a.state == "idle":
			free_arms.append(a)
	game.set_extra("ARMS TIED  %d / 4" % tied)
	attack_t -= delta
	if attack_t <= 0.0 and not free_arms.is_empty():
		attack_t = 2.3 - 0.2 * tied
		var arm: Arm = free_arms[randi() % free_arms.size()]
		arm.begin_attack(clampf(player.global_position.x, FLOOR_X0 + 20.0, FLOOR_X1 - 20.0))


func on_respawn() -> void:
	# Respawn on the surviving plank closest to the middle of the room.
	var best := -1.0
	var best_d := 1.0e9
	var x := FLOOR_X0 + 16.0
	while x < FLOOR_X1:
		if terrain.get_cell_source_id(Vector2i(int(x / TS), 9)) != -1:
			var d := absf(x - 320.0)
			if d < best_d:
				best_d = d
				best = x
		x += TS
	if best < 0.0:
		best = 320.0
		fill(9, 9, 11, 10, DOCK)
	player.global_position = Vector2(best, GROUND_Y - 2.0)
	player.velocity = Vector2.ZERO
