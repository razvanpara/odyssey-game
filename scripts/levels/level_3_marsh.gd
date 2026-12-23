extends Level
## 3. The Singing Marsh: heron sirens reverse your controls unless you strike drums on the
## beat. Meet Pip (rolls into switches to raise walkways). Boss: the Heron Diva, whose echoes
## you throw back with temple gongs. Reward: Siren Voice.

const BEAT := 0.75
const SONG_ZONES: Array[Vector2] = [Vector2(800, 1180), Vector2(1500, 1900), Vector2(2180, 2420)]

var beat_t := 0.0
var harmony_t := 0.0
var in_song := false
var drums: Array[Drum] = []
var pip: SkinnedSprite
var pip_met := false
var pip_busy := false
var walkways: Array[StaticBody2D] = []
var walkway_up: Array[bool] = [false, false]
var diva: Diva
var echoes: Array[Echo] = []
var echo_t := 3.0
var gongs: Array[Gong] = []


class Drum extends Node2D:
	var level: Level
	var sprite: Sprite2D
	var pulse := 0.0

	func _ready() -> void:
		add_to_group("hittable")
		sprite = Sprite2D.new()
		sprite.texture = load("res://items/drum.png") as Texture2D
		sprite.position = Vector2(0.0, -16.0)
		add_child(sprite)

	func get_hit_rect() -> Rect2:
		return Rect2(global_position.x - 14.0, global_position.y - 30.0, 28.0, 30.0)

	func take_hit(kind: String, _d: float) -> void:
		if kind == "strike":
			(level as Object).call("on_drum", self)

	func _process(delta: float) -> void:
		pulse = maxf(0.0, pulse - delta * 4.0)
		sprite.scale = Vector2.ONE * (1.0 + 0.25 * pulse)


class Gong extends Node2D:
	var level: Level
	var flash := 0.0

	func _ready() -> void:
		add_to_group("hittable")

	func get_hit_rect() -> Rect2:
		return Rect2(global_position.x - 16.0, global_position.y - 70.0, 32.0, 56.0)

	func take_hit(kind: String, _d: float) -> void:
		if kind == "strike":
			flash = 0.4
			Fx.ring(level, global_position + Vector2(0.0, -40.0), 70.0, Color("#ffd27a"), 0.5)
			(level as Object).call("on_gong", self)

	func _process(delta: float) -> void:
		flash = maxf(0.0, flash - delta)
		queue_redraw()

	func _draw() -> void:
		draw_line(Vector2(-18.0, 0.0), Vector2(-18.0, -76.0), Color("#5a3b20"), 4.0)
		draw_line(Vector2(18.0, 0.0), Vector2(18.0, -76.0), Color("#5a3b20"), 4.0)
		draw_line(Vector2(-18.0, -76.0), Vector2(18.0, -76.0), Color("#5a3b20"), 4.0)
		var c := Color("#e8b94a") if flash <= 0.0 else Color("#fff3c0")
		draw_circle(Vector2(0.0, -42.0), 20.0, Color("#7a5a1c"))
		draw_circle(Vector2(0.0, -42.0), 17.0, c)
		draw_circle(Vector2(0.0, -42.0), 6.0, Color("#b8892a"))


class Echo extends Node2D:
	var level: Level
	var vel := Vector2.ZERO
	var reflected := false
	var life := 7.0

	func _physics_process(delta: float) -> void:
		global_position += vel * delta
		life -= delta
		queue_redraw()
		if life <= 0.0:
			queue_free()
			return
		if not reflected and level.player.get_hit_rect().grow(4.0).has_point(global_position):
			level.player.hurt(global_position.x, 1)
			Fx.burst(level, global_position, Color("#ffd0f0"), 8, 70.0)
			queue_free()

	func _draw() -> void:
		var c := Color("#9fe0ff") if reflected else Color("#ff9fd6")
		draw_circle(Vector2.ZERO, 7.0, Color(c, 0.35))
		draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 20, c, 2.0)
		draw_arc(Vector2.ZERO, 3.5, 0.0, TAU, 14, c, 1.5)


class Diva extends Actor:
	func take_hit(kind: String, _d: float) -> void:
		if not alive:
			return
		if kind == "echo":
			hp -= 1
			flash = 0.2
			Fx.burst(level, global_position + Vector2(0.0, -30.0), Color("#bfe3ff"), 16, 120.0)
			level.game.shake(4.0)
			if hp <= 0:
				_die()
		elif kind == "strike" or kind == "net":
			Fx.ring(level, global_position + Vector2(0.0, -30.0), 20.0, Color.WHITE, 0.2)


func _init() -> void:
	super._init()
	bounds = Rect2(0.0, 0.0, 2800.0, 384.0)
	background = "res://backgrounds/03_marsh.png"


func build() -> void:
	fill(0, 12, 88, 13, DIRT)
	ground(0.0, 520.0, GROUND_Y, MARSH, DIRT)
	ground(800.0, 1180.0, GROUND_Y, MARSH, DIRT)
	ground(1500.0, 1900.0, GROUND_Y, MARSH, DIRT)
	ground(2180.0, 2800.0, GROUND_Y, MARSH, DIRT)
	# Bogs (harmful) with walkways that start sunken.
	add_water(Rect2(520.0, 296.0, 280.0, 88.0), true, true)
	add_water(Rect2(1900.0, 296.0, 280.0, 88.0), true, true)
	walkways.append(plank(520.0, 344.0, 288.0, MARBLE))
	walkways.append(plank(1900.0, 344.0, 288.0, MARBLE))
	# Swim pool with lily pads.
	add_water(Rect2(1180.0, 296.0, 320.0, 88.0))
	fill(37, 12, 47, 13, SAND)
	for x in [1210.0, 1308.0, 1406.0]:
		plank(x, 291.0, 56.0, MARSH)
	# Pip and his switches.
	pip = add_npc("characters", "pip", Vector2(260.0, GROUND_Y))
	add_interactable("Meet Pip", "", Vector2(260.0, GROUND_Y), _meet_pip).radius = 46.0
	_switch(Vector2(496.0, GROUND_Y), 0)
	_switch(Vector2(1876.0, GROUND_Y), 1)
	# Drums, herons, crabs.
	for x in [850.0, 1550.0, 2230.0]:
		var d := Drum.new()
		d.level = self
		d.position = Vector2(x, GROUND_Y)
		add_child(d)
		drums.append(d)
	for hx in [1010.0, 1700.0, 2300.0]:
		var h := add_npc("enemies", "seagull", Vector2(hx, 150.0), &"fly", 2.0, Color(0.6, 0.78, 1.0))
		h.z_index = 1
	var crab_cfg := {"anim": &"walk", "hp": 2, "speed": 28.0, "hit_size": Vector2(34.0, 26.0), "tint": Color(0.7, 1.0, 0.7), "drop_heart": 0.35}
	add_actor("enemies", "crab", Vector2(950.0, GROUND_Y), crab_cfg.merged({"x_min": 880.0, "x_max": 1120.0}))
	add_actor("enemies", "crab", Vector2(1700.0, GROUND_Y), crab_cfg.merged({"x_min": 1600.0, "x_max": 1860.0}))
	add_heart(Vector2(1000.0, GROUND_Y - 36.0))
	add_heart(Vector2(1750.0, GROUND_Y - 36.0))
	# Boss arena.
	for gx in [2440.0, 2720.0]:
		var g := Gong.new()
		g.level = self
		g.position = Vector2(gx, GROUND_Y)
		add_child(g)
		gongs.append(g)
	diva = Diva.new()
	diva.setup(self, "enemies", "seagull", {"anim": &"fly", "behavior": "fly", "speed": 26.0, "hp": 3, "sprite_scale": 3.0, "tint": Color(0.55, 0.7, 1.0), "hit_size": Vector2(70.0, 54.0), "x_min": 2500.0, "x_max": 2700.0, "contact_enabled": false})
	diva.position = Vector2(2600.0, 170.0)
	diva.died.connect(_on_diva_down)
	add_child(diva)
	add_zone(Rect2(830, 150, 20, 150), func() -> void: game.say("Methuselos", "Sirens! Their song twists your steps. Strike a drum right ON the beat to break it!", 6.0))
	add_zone(Rect2(2200, 150, 20, 150), func() -> void: game.say("Heron Diva", "Sing with me, little legend. Sing until you forget your feet!", 5.0))
	add_zone(Rect2(2440, 150, 20, 150), _enter_arena)
	for cx in [820.0, 1520.0, 2200.0]:
		add_zone(Rect2(cx, 150, 16, 150), _set_checkpoint.bind(cx + 8.0))


func begin() -> void:
	game.set_objective("Cross the marsh. Hit drums on the beat to silence the sirens. Reach the Heron Diva.")
	game.say("Methuselos", "Quiet marsh. Too quiet. Say hello to that hedgehog by the reeds.", 5.0)


func _set_checkpoint(x: float) -> void:
	game.set_checkpoint(Vector2(x, GROUND_Y))


func _meet_pip(it: Interactable) -> void:
	pip_met = true
	it.enabled = false
	game.say("Pip", "I'm Pip! I roll into switches and walkways pop up. Press E at a switch and I'll go.", 7.0)
	game.set_objective("Pip will roll into switches for you (E at the switch). Cross the marsh.")


func _switch(pos: Vector2, idx: int) -> void:
	var node := SwitchView.new()
	node.position = pos
	add_child(node)
	var it := add_interactable("Send Pip rolling into the switch", "", pos, func(i: Interactable) -> void: _roll_pip(i, node, idx))
	it.radius = 50.0
	it.enabled = false
	node.set_meta("it", it)


class SwitchView extends Node2D:
	var pressed := false

	func _draw() -> void:
		draw_rect(Rect2(-12.0, -6.0, 24.0, 6.0), Color("#5a4a3a"))
		draw_rect(Rect2(-8.0, -12.0 + (6.0 if pressed else 0.0), 16.0, 8.0), Color("#d96a4a") if not pressed else Color("#6ad98a"))


func _roll_pip(it: Interactable, node: SwitchView, idx: int) -> void:
	if not pip_met:
		game.say("", "A small hole only a hedgehog could squeeze into. Find Pip first.", 3.0)
		it.enabled = true
		return
	if pip_busy:
		return
	pip_busy = true
	it.enabled = false
	var tw := create_tween()
	tw.tween_property(pip, "position", node.position + Vector2(-16.0, 0.0), 0.7)
	tw.tween_property(pip, "position", node.position + Vector2(0.0, 0.0), 0.35)
	tw.parallel().tween_property(pip, "rotation", TAU * 2.0, 0.35)
	tw.tween_callback(func() -> void:
		node.pressed = true
		node.queue_redraw()
		pip.rotation = 0.0
		var w := walkways[idx]
		var rise := create_tween()
		rise.tween_property(w, "position:y", GROUND_Y, 1.4)
		walkway_up[idx] = true
		pip_busy = false
		game.shake(2.0)
		game.say("Pip", "Walkway's up! Go go go!", 3.0))


func _process(delta: float) -> void:
	beat_t += delta
	for sw in get_children():
		if sw is SwitchView:
			var it: Interactable = sw.get_meta("it", null)
			if it != null and not (sw as SwitchView).pressed and not pip_busy:
				it.enabled = pip_met


func on_drum(drum: Drum) -> void:
	drum.pulse = 1.0
	var phase := fmod(beat_t, BEAT)
	var off := minf(phase, BEAT - phase)
	if off <= 0.16:
		harmony_t = 12.0
		Fx.ring(self, drum.global_position + Vector2(0.0, -16.0), 60.0, Color("#9dffb0"), 0.5)
		game.say("", "On the beat! The siren song breaks for a while.", 2.0)
	else:
		Fx.ring(self, drum.global_position + Vector2(0.0, -16.0), 40.0, Color("#ff8a8a"), 0.4)
		game.say("", "Off the beat! Wait for the pulse and strike again.", 2.0)


func tick(delta: float) -> void:
	harmony_t = maxf(0.0, harmony_t - delta)
	var px := player.global_position.x
	in_song = false
	for z in SONG_ZONES:
		if px >= z.x and px <= z.y:
			in_song = true
	player.controls_reversed = in_song and harmony_t <= 0.0
	var phase := fmod(beat_t, BEAT)
	var on_beat := minf(phase, BEAT - phase) <= 0.16
	for d in drums:
		if phase < 0.05:
			d.pulse = maxf(d.pulse, 0.5)
	if player.controls_reversed:
		game.set_extra("SIREN SONG: CONTROLS REVERSED!   Strike a drum ON the beat " + ("[ NOW ]" if on_beat else "[  .  ]"))
	elif harmony_t > 0.0:
		game.set_extra("HARMONY  %.1fs" % harmony_t)
	else:
		game.set_extra("")
	if diva != null and is_instance_valid(diva) and diva.alive and px >= 2440.0:
		game.set_extra("HERON DIVA  " + "<3 ".repeat(diva.hp))
	_tick_boss(delta)


func _enter_arena() -> void:
	game.say("Methuselos", "Echoes! Stand by a gong and strike it when her echo is close. Send it right back!", 7.0)
	game.set_objective("Strike a gong (X) while an echo is near to throw it back at the Diva.")
	game.set_checkpoint(Vector2(2450.0, GROUND_Y))


func _tick_boss(delta: float) -> void:
	if diva == null or not is_instance_valid(diva) or not diva.alive:
		return
	if player.global_position.x < 2440.0:
		return
	echo_t -= delta
	if echo_t <= 0.0:
		echo_t = 3.2
		var e := Echo.new()
		e.level = self
		e.position = diva.global_position + Vector2(0.0, -28.0)
		e.vel = (player.global_position + Vector2(0.0, -20.0) - e.position).normalized() * 88.0
		echoes.append(e)
		add_child(e)
	# Reflected echoes strike the Diva.
	for e in echoes.duplicate():
		if not is_instance_valid(e):
			echoes.erase(e)
			continue
		if e.reflected and diva.get_hit_rect().grow(6.0).has_point(e.global_position):
			diva.take_hit("echo", 0.0)
			e.queue_free()
			echoes.erase(e)


func on_gong(gong: Gong) -> void:
	for e in echoes:
		if is_instance_valid(e) and not e.reflected and e.global_position.distance_to(gong.global_position + Vector2(0.0, -40.0)) < 140.0:
			e.reflected = true
			e.vel = (diva.global_position + Vector2(0.0, -28.0) - e.global_position).normalized() * 190.0
			game.say("", "The gong throws her echo back!", 2.0)


func _on_diva_down(_actor: Actor) -> void:
	game.add_deed("silenced the Heron Diva")
	game.set_extra("")
	player.controls_reversed = false
	game.unlock("siren", "SIREN VOICE learned! Press V to stun nearby enemies.")
	get_tree().create_timer(2.2).timeout.connect(func() -> void: game.complete_level("The Diva's own echo shatters her song. The marsh is quiet. Reward: Siren Voice (V)."))
