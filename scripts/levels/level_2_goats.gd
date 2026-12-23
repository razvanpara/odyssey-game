extends Level
## 2. Goat Stampede (rush): a runaway fish cart on a cliff road. Jump the gaps, duck the
## hanging logs, outrun the goats, dodge Nyx's bumps, and leap as the last bridge collapses.

const RUN := 150.0
const ROAD: Array[Vector2] = [Vector2(0, 800), Vector2(880, 1500), Vector2(1590, 2300)]
const BRIDGE := Vector2(2300.0, 3300.0)
const FAR_SIDE := Vector2(3400.0, 3800.0)
const GAPS: Array[Vector2] = [Vector2(800, 880), Vector2(1500, 1590), Vector2(3300, 3400)]
## [x, kind, look]
const OBSTACLES: Array = [
	[430.0, "high", "branch"], [640.0, "low", "rock"],
	[1040.0, "high", "branch"], [1210.0, "low", "rock"], [1380.0, "high", "branch"],
	[1760.0, "low", "rock"], [1930.0, "high", "branch"], [2090.0, "low", "rock"],
	[2580.0, "low", "wreck"], [2780.0, "high", "wreck"], [2980.0, "low", "wreck"],
]
const COLLAPSE_TRIGGER := 2420.0
const GOAT_START := 210.0

var goat_gap := GOAT_START
var goats: Array[SkinnedSprite] = []
var nyx: SkinnedSprite
var nyx_state := "pace"
var nyx_t := 9.0
var nyx_x := 0.0
var collapsing := false
var collapse_x := 0.0
var cart: CartView
var bridge_view: BridgeView
var collapse_zone: Dictionary


class CartView extends Node2D:
	var wheel := 0.0

	func _draw() -> void:
		draw_rect(Rect2(-22.0, -18.0, 44.0, 10.0), Color("#8a5a2b"))
		draw_rect(Rect2(-22.0, -18.0, 44.0, 10.0), Color("#4a2f16"), false, 1.5)
		for i in range(5):
			draw_circle(Vector2(-14.0 + i * 7.0, -20.0 - (i % 2) * 2.0), 4.0, Color("#79b8c9"))
		for sx in [-13.0, 13.0]:
			draw_circle(Vector2(sx, -6.0), 7.0, Color("#3b2a1a"))
			draw_circle(Vector2(sx, -6.0), 5.0, Color("#a77a45"))
			draw_line(Vector2(sx, -6.0), Vector2(sx, -6.0) + Vector2(cos(wheel), sin(wheel)) * 5.0, Color("#3b2a1a"), 1.5)
			draw_line(Vector2(sx, -6.0), Vector2(sx, -6.0) - Vector2(cos(wheel), sin(wheel)) * 5.0, Color("#3b2a1a"), 1.5)


class ChasmView extends Node2D:
	var gaps: Array[Vector2] = []

	func _draw() -> void:
		for g in gaps:
			draw_rect(Rect2(g.x, 288.0, g.y - g.x, 200.0), Color("#1d1722"))
			draw_rect(Rect2(g.x, 288.0, g.y - g.x, 60.0), Color("#33283a"))
			# Jagged cliff walls.
			draw_colored_polygon(PackedVector2Array([Vector2(g.x, 288), Vector2(g.x + 9, 320), Vector2(g.x + 4, 352), Vector2(g.x + 12, 400), Vector2(g.x, 400)]), Color("#4a3a52"))
			draw_colored_polygon(PackedVector2Array([Vector2(g.y, 288), Vector2(g.y - 9, 326), Vector2(g.y - 3, 360), Vector2(g.y - 12, 400), Vector2(g.y, 400)]), Color("#4a3a52"))


class BridgeView extends Node2D:
	var x0 := 0.0
	var x1 := 0.0
	var cut := -1.0   # everything left of this x has collapsed

	func _draw() -> void:
		var x := maxf(x0, cut)
		var top := PackedVector2Array()
		var px := x
		while px <= x1:
			top.append(Vector2(px, 252.0 + sin((px - x0) * 0.02) * 3.0))
			px += 16.0
		if top.size() > 1:
			draw_polyline(top, Color("#b59a6a"), 2.0)
		var post := ceilf(x / 125.0) * 125.0
		while post <= x1:
			draw_line(Vector2(post, 252.0), Vector2(post, 288.0), Color("#6b4a2c"), 3.0)
			post += 125.0


class TreeView extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(-5.0, -70.0, 10.0, 70.0), Color("#5a3b20"))
		draw_circle(Vector2(0.0, -82.0), 24.0, Color("#3d6b3a"))
		draw_circle(Vector2(-14.0, -70.0), 16.0, Color("#4a7d44"))
		draw_circle(Vector2(14.0, -72.0), 16.0, Color("#356333"))


func _init() -> void:
	super._init()
	bounds = Rect2(0.0, 0.0, 3800.0, 420.0)
	rush = true
	auto_run = RUN


func build() -> void:
	for r in ROAD:
		ground(r.x, r.y, GROUND_Y, STONE, DIRT, 448.0)
	fill(int(BRIDGE.x / TS), 9, int(BRIDGE.y / TS), 10, DOCK)
	ground(FAR_SIDE.x, FAR_SIDE.y, GROUND_Y, STONE, DIRT, 448.0)
	var chasm := ChasmView.new()
	chasm.gaps = GAPS.duplicate()
	chasm.z_index = -1
	add_child(chasm)
	bridge_view = BridgeView.new()
	bridge_view.x0 = BRIDGE.x
	bridge_view.x1 = BRIDGE.y
	bridge_view.z_index = 1
	add_child(bridge_view)
	for tx in [120.0, 330.0, 960.0, 1130.0, 1650.0, 1850.0, 2200.0, 3480.0, 3660.0]:
		var t := TreeView.new()
		t.position = Vector2(tx, GROUND_Y)
		t.z_index = -2
		add_child(t)
	for o in OBSTACLES:
		add_obstacle(str(o[1]), float(o[0]), str(o[2]))
	add_heart(Vector2(1300.0, GROUND_Y - 40.0))
	add_heart(Vector2(2500.0, GROUND_Y - 40.0))
	for i in range(4):
		var g := add_npc("enemies", "goat", Vector2(-200.0, GROUND_Y), &"run", 1.0, Color(0.85, 0.8, 0.8))
		g.z_index = 1
		goats.append(g)
	nyx = add_npc("characters", "nyx", Vector2(120.0, GROUND_Y), &"run")
	nyx.z_index = 2
	nyx.visible = false
	cart = CartView.new()
	cart.z_index = 2
	add_child(cart)
	for x in [900.0, 1610.0, 2320.0]:
		add_zone(Rect2(x, 150, 24, 150), _set_checkpoint.bind(x + 8.0))
	add_zone(Rect2(1000, 150, 30, 150), _nyx_arrives)
	add_zone(Rect2(COLLAPSE_TRIGGER, 150, 40, 150), _start_collapse)
	collapse_zone = zones.back()
	add_zone(Rect2(300, 150, 30, 150), func() -> void: game.say("Methuselos", "Logs ahead! Hold S to duck under them.", 3.5))
	add_zone(Rect2(560, 150, 30, 150), func() -> void: game.say("Methuselos", "Rocks! Press SPACE to jump over them.", 3.5))
	add_zone(Rect2(720, 150, 30, 150), func() -> void: game.say("Methuselos", "A gap! Jump just before the edge. Hold D to go a little farther.", 4.5))


func begin() -> void:
	game.set_objective("The cart is loose! SPACE jumps, S ducks. Keep ahead of the goats.")
	game.say("Methuselos", "The cart's loose! You can't stop, so jump the gaps and duck the logs!", 5.0)


func _set_checkpoint(x: float) -> void:
	game.set_checkpoint(Vector2(x, GROUND_Y))


func _nyx_arrives() -> void:
	nyx.visible = true
	nyx_t = 3.0
	game.say("Nyx", "Out of my lane, rookie! These fish are MINE!", 3.5)


func on_respawn() -> void:
	goat_gap = GOAT_START
	nyx_state = "pace"
	nyx_t = 5.0
	collapsing = false
	collapse_zone.done = false
	bridge_view.cut = -1.0
	bridge_view.queue_redraw()
	# Rebuild the bridge if it had started to collapse.
	fill(int(BRIDGE.x / TS), 9, int(BRIDGE.y / TS), 10, DOCK)
	player.auto_run = RUN


func on_player_hurt() -> void:
	goat_gap -= 45.0


func _start_collapse() -> void:
	collapsing = true
	collapse_x = BRIDGE.x
	game.say("", "The bridge is collapsing behind you! Keep running!", 4.0)
	game.shake(4.0)


func _in_gap(x: float) -> bool:
	for g in GAPS:
		if x > g.x - 8.0 and x < g.y + 8.0:
			return true
	return false


func tick(delta: float) -> void:
	var p := player.global_position
	player.sprite.position.y = -7.0
	# The cart is the player's ride: it jumps, tilts and falls into gaps with her.
	cart.position = p
	cart.rotation = lerpf(cart.rotation, clampf(player.velocity.y * 0.0018, -0.35, 0.5), minf(1.0, delta * 10.0))
	cart.visible = true
	cart.wheel += delta * RUN / 6.0
	cart.queue_redraw()
	goat_gap = minf(GOAT_START, goat_gap + 8.0 * delta)
	for i in range(goats.size()):
		var g := goats[i]
		g.position = Vector2(p.x - goat_gap - i * 30.0, GROUND_Y - (6.0 if i % 2 == 1 else 0.0))
	if goat_gap <= 30.0:
		goat_gap = GOAT_START
		game.fall_respawn("The goats trample you!")
		return
	var bars := int(clampf(goat_gap / GOAT_START, 0.0, 1.0) * 8.0)
	game.set_extra("GOATS BEHIND  [" + "#".repeat(bars) + "-".repeat(8 - bars) + "]")
	if nyx.visible:
		_tick_nyx(delta)
	if collapsing:
		var new_x := collapse_x + 146.0 * delta
		erase_rect(Rect2(collapse_x, 288.0, new_x - collapse_x + 2.0, 32.0))
		Fx.burst(self, Vector2(collapse_x, 296.0), Color("#8a6238"), 4, 70.0)
		collapse_x = new_x
		bridge_view.cut = collapse_x
		bridge_view.queue_redraw()
		game.shake(1.2)
	if p.x > FAR_SIDE.x + 100.0:
		game.complete_level("You leap for the far side as the bridge falls into the gorge.")


func _tick_nyx(delta: float) -> void:
	var px := player.global_position.x
	if px > BRIDGE.x - 60.0:
		nyx.visible = false
		return
	nyx_t -= delta
	match nyx_state:
		"pace":
			nyx_x = px + 80.0 + sin(Time.get_ticks_msec() * 0.003) * 10.0
			if nyx_t <= 0.0 and not _near_hazard(px):
				nyx_state = "windup"
				nyx_t = 1.1
				game.say("Nyx", "Heads up, rookie!", 1.2)
		"windup":
			nyx_x = px + 80.0
			nyx.modulate = Color(1.7, 0.8, 0.8) if int(nyx_t * 10.0) % 2 == 0 else Color.WHITE
			if nyx_t <= 0.0:
				nyx_state = "lunge"
				nyx_t = 0.9
				nyx.modulate = Color.WHITE
		"lunge":
			nyx_x = move_toward(nyx_x, px - 20.0, 230.0 * delta)
			var rect := Rect2(nyx_x - 12.0, GROUND_Y - 34.0, 24.0, 34.0)
			if rect.intersects(player.get_hit_rect()) and player.is_on_floor():
				player.hurt(nyx_x, 1)
			if nyx_t <= 0.0:
				nyx_state = "pace"
				nyx_t = 8.0
	nyx.position = Vector2(nyx_x, GROUND_Y - (22.0 if _in_gap(nyx_x) else 0.0))


func _near_hazard(px: float) -> bool:
	for g in GAPS:
		if absf(g.x - px) < 220.0:
			return true
	for o in OBSTACLES:
		if absf(float(o[0]) - px) < 160.0:
			return true
	return false
