extends Level
## 6. Storm Run (rush): surf a waterspout across the open sea. Weave through wreckage while
## ram spirits hurl lightning. Nyx falls in: grab the storm pearl or save her.

const RUN := 150.0
const END_X := 3080.0

var rams: Array[SkinnedSprite] = []
var bolts: Array[Bolt] = []
var bolt_t := 3.5
var nyx_node: SkinnedSprite
var nyx_it: Interactable
var pearl: Pickup
var choice_made := false
var nyx_drift := false
var board: BoardView


class Bolt extends Node2D:
	var level: Level
	var timer := 1.25
	var striking := false

	func _process(delta: float) -> void:
		timer -= delta
		if timer <= 0.0 and not striking:
			striking = true
			timer = 0.12
			level.game.shake(5.0)
			Fx.burst(level, Vector2(position.x, 286.0), Color("#fff6b0"), 16, 150.0)
		elif timer <= 0.0 and striking:
			queue_free()
			return
		if striking:
			var rect := Rect2(position.x - 11.0, 0.0, 22.0, 292.0)
			if level.player.get_hit_rect().intersects(rect):
				level.player.hurt(position.x, 1)
		queue_redraw()

	func _draw() -> void:
		if striking:
			var pts := PackedVector2Array([Vector2(0, 0), Vector2(-9, 60), Vector2(7, 110), Vector2(-8, 170), Vector2(5, 230), Vector2(0, 288)])
			draw_polyline(pts, Color("#fff9c4"), 5.0)
			draw_polyline(pts, Color("#ffffff"), 2.0)
		else:
			var a := 0.4 + 0.5 * absf(sin(timer * 14.0))
			draw_line(Vector2(0.0, 40.0), Vector2(0.0, 288.0), Color(1.0, 0.9, 0.5, a), 2.0)
			draw_circle(Vector2(0.0, 286.0), 13.0, Color(1.0, 0.9, 0.5, a * 0.5))


class BoardView extends Node2D:
	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(-26, -4), Vector2(26, -4), Vector2(34, -9), Vector2(-26, -9)]), Color("#9a6a38"))
		draw_line(Vector2(-26.0, -4.0), Vector2(34.0, -4.0), Color("#4a2f16"), 2.0)


class SeaView extends Node2D:
	var t := 0.0
	var width := 3300.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0.0, 288.0, width, 100.0), Color("#1f3d5c"))
		var top := PackedVector2Array()
		var x := 0.0
		while x <= width:
			top.append(Vector2(x, 288.0 + sin(x * 0.05 + t * 4.0) * 3.0))
			x += 8.0
		draw_polyline(top, Color("#9fd0ea"), 2.0)
		var x2 := 0.0
		while x2 < width:
			draw_line(Vector2(x2, 302.0), Vector2(x2 + 12.0, 302.0), Color("#3e6f96"), 2.0)
			x2 += 46.0


class SpoutView extends Node2D:
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		for i in range(14):
			var y := 288.0 - i * 20.0
			var w := 26.0 + i * 5.0
			var off := sin(t * 3.0 + i * 0.7) * 8.0
			draw_arc(Vector2(off, y), w, 0.0, PI, 16, Color(0.7, 0.85, 1.0, 0.7), 2.0)
			draw_arc(Vector2(-off, y - 8.0), w * 0.8, PI, TAU, 16, Color(0.55, 0.7, 0.95, 0.6), 2.0)


func _init() -> void:
	super._init()
	bounds = Rect2(0.0, 0.0, 3300.0, 360.0)
	background = "res://backgrounds/06_storm.png"
	rush = true
	auto_run = RUN


func build() -> void:
	var sea := SeaView.new()
	sea.z_index = 1
	add_child(sea)
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(3300.0, 60.0)
	shape.shape = rect
	shape.position = Vector2(1650.0, 288.0 + 30.0)
	floor_body.add_child(shape)
	add_child(floor_body)
	board = BoardView.new()
	board.z_index = 2
	add_child(board)
	var spout := SpoutView.new()
	spout.position = Vector2(END_X + 90.0, 0.0)
	spout.z_index = 1
	add_child(spout)
	# Wreckage: low pieces to jump, hanging masts to duck.
	var layout := [[480.0, "low"], [700.0, "high"], [930.0, "low"], [1150.0, "high"], [1380.0, "low"], [1600.0, "high"], [1830.0, "low"], [2050.0, "high"]]
	for item in layout:
		add_obstacle(str(item[1]), float(item[0]), "wreck")
	add_heart(Vector2(1200.0, GROUND_Y - 40.0))
	add_heart(Vector2(2050.0, GROUND_Y - 40.0))
	# Ram spirits.
	for i in range(3):
		var r := add_npc("enemies", "goat", Vector2(0.0, 100.0), &"run", 1.0, Color(0.7, 0.8, 1.6))
		r.z_index = 3
		rams.append(r)
	# Nyx falls in; pearl platform sits above the same stretch.
	nyx_node = add_npc("characters", "nyx", Vector2(2790.0, -60.0), &"jump")
	nyx_node.visible = false
	nyx_node.z_index = 3
	var shelf := plank(2480.0, 232.0, 96.0, BRONZE)
	shelf.z_index = 1
	pearl = add_pickup("pearl", "res://items/golden_shell.png", Vector2(2528.0, 232.0), _take_pearl)
	pearl.sprite.modulate = Color(0.85, 0.65, 1.2)
	pearl.visible = false
	nyx_it = add_interactable("Pull Nyx aboard", "", Vector2(2790.0, GROUND_Y), _save_nyx)
	nyx_it.radius = 120.0
	nyx_it.enabled = false
	add_zone(Rect2(2180, 0, 20, 400), _nyx_falls)
	for x in [1100.0, 2200.0]:
		add_zone(Rect2(x, 0, 20, 400), _set_checkpoint.bind(x + 10.0))


func begin() -> void:
	game.set_objective("Surf the spout. SPACE jumps wreckage, S ducks masts. Dodge the lightning marks.")
	game.say("Nyx", "Race you to the eye of the storm, rookie!", 4.0)


func _set_checkpoint(x: float) -> void:
	game.set_checkpoint(Vector2(x, GROUND_Y))


func on_respawn() -> void:
	player.auto_run = RUN


func _nyx_falls() -> void:
	nyx_node.visible = true
	nyx_node.position = Vector2(2790.0, 60.0)
	pearl.visible = true
	nyx_drift = true
	game.say("Nyx", "KALLI! I'm falling! HELP!", 3.5)
	game.set_objective("Choose: jump to the high shelf for the STORM PEARL (+1 max heart), or press E near Nyx to save her.")
	var tw := create_tween()
	tw.tween_property(nyx_node, "position:y", GROUND_Y - 6.0, 0.9)
	tw.tween_callback(func() -> void:
		nyx_it.enabled = true
		Fx.burst(self, Vector2(nyx_node.position.x, 290.0), Color("#bfe6ff"), 16, 120.0)
		nyx_node.play(&"idle"))


func _take_pearl(_p: Pickup) -> void:
	if choice_made:
		return
	choice_made = true
	game.got_pearl = true
	game.max_health += 1
	game.heal(9)
	game.saved_nyx = false
	nyx_it.enabled = false
	game.say("", "You seize the storm pearl (+1 max heart). Nyx vanishes beneath the waves.", 5.0)
	var tw := create_tween()
	tw.tween_property(nyx_node, "modulate:a", 0.0, 0.8)


func _save_nyx(_it: Interactable) -> void:
	if choice_made:
		return
	choice_made = true
	game.saved_nyx = true
	nyx_it.enabled = false
	if pearl != null and is_instance_valid(pearl):
		pearl.queue_free()
	game.add_deed("saved Nyx from the storm")
	game.say("Nyx", "...You came back for me? Fine. I owe you one.", 5.0)
	Fx.ring(self, nyx_node.global_position + Vector2(0.0, -20.0), 60.0, Color("#9dffb0"), 0.6)
	var tw := create_tween()
	tw.tween_property(nyx_node, "position:y", 150.0, 0.8)
	tw.parallel().tween_property(nyx_node, "modulate:a", 0.0, 0.8)


func tick(delta: float) -> void:
	var p := player.global_position
	board.position = Vector2(p.x, GROUND_Y + 1.0)
	player.sprite.position.y = -6.0
	if nyx_drift and not choice_made:
		nyx_node.position.x += 80.0 * delta
		nyx_it.position.x = nyx_node.position.x
	# Ram spirits hover ahead and throw lightning.
	for i in range(rams.size()):
		var r := rams[i]
		r.position = Vector2(p.x + 90.0 + i * 70.0, 96.0 + sin(Time.get_ticks_msec() * 0.003 + i) * 8.0 + i * 14.0)
	bolt_t -= delta
	if bolt_t <= 0.0 and p.x < 2300.0:
		bolt_t = 2.3
		var b := Bolt.new()
		b.level = self
		b.position = Vector2(p.x + RUN * 1.25, 0.0)
		b.z_index = 4
		add_child(b)
	game.set_extra("STORM RUN")
	if p.x >= END_X:
		var text := "You ride the waterspout out of the storm."
		if game.saved_nyx:
			text += " Nyx grumbles a thank-you."
		elif game.got_pearl:
			text += " The storm pearl hums in your pocket... and Nyx is gone."
		else:
			text += " You were too busy to choose. The sea kept Nyx."
		game.complete_level(text)
