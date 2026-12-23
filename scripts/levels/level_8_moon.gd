extends Level
## 8. The Moon's Edge (finale): Methuselos has forgotten Kalli's name. Light five memory
## lanterns, each needing a different power, then ring three memory bells to beat Lethon,
## who erases platforms and even your hearts. Nyx fights beside you if you saved her.

const NAME := "KALLI"
const GATE_X := 2600.0

var lit := 0
var lanterns_done: Array[bool] = [false, false, false, false, false]
var gate_block: StaticBody2D
var shades: Array[Shade] = []
var lethon: Lethon
var boss_active := false
var bells_rung := 0
var bell_its: Array[Interactable] = []
var arena_planks: Array[StaticBody2D] = []
var erase_t := 9.0
var erase_state := 0        # 0 = normal, 1 = flickering, 2 = erased
var erase_left := 0.0
var dust_t := 2.5
var gulls: Array[SkinnedSprite] = []
var nyx_ally: SkinnedSprite
var ally_t := 1.5
var last_ground_y := 288.0
var net_lantern: NetLantern


class NetLantern extends Node2D:
	var level: Level
	var lit := false
	var t := 0.0

	func _ready() -> void:
		add_to_group("hittable")

	func get_hit_rect() -> Rect2:
		return Rect2(global_position.x - 14.0, global_position.y - 36.0, 28.0, 40.0)

	func take_hit(kind: String, _d: float) -> void:
		if kind == "net" and not lit:
			lit = true
			Fx.burst(level, global_position + Vector2(0.0, -16.0), Color("#ffe08a"), 14, 90.0)
			(level as Object).call("light", 0)

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		draw_line(Vector2(0.0, -36.0), Vector2(0.0, -150.0), Color("#8a7a5a"), 1.5)
		var c := Color("#ffe08a") if lit else Color("#6a6a7a")
		draw_rect(Rect2(-8.0, -30.0, 16.0, 24.0), Color("#3a3a4a"))
		draw_rect(Rect2(-6.0, -28.0, 12.0, 20.0), c)
		if lit:
			draw_circle(Vector2(0.0, -18.0), 22.0 + sin(t * 4.0) * 2.0, Color(1.0, 0.9, 0.5, 0.18))


class Shade extends Actor:
	func take_hit(kind: String, _d: float) -> void:
		if kind == "siren":
			stunned_t = 4.0
		else:
			Fx.ring(level, global_position + Vector2(0.0, -16.0), 14.0, Color("#b0a0ff"), 0.2)


class Lethon extends Actor:
	func take_hit(_kind: String, _d: float) -> void:
		Fx.ring(level, global_position + Vector2(0.0, -40.0), 22.0, Color("#d0c0ff"), 0.2)


class Dust extends Node2D:
	var level: Level
	var vel := Vector2.ZERO
	var life := 6.0

	func _physics_process(delta: float) -> void:
		global_position += vel * delta
		life -= delta
		queue_redraw()
		if life <= 0.0:
			queue_free()
			return
		if level.player.get_hit_rect().grow(3.0).has_point(global_position):
			level.player.hurt(global_position.x, 1)
			queue_free()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 6.0, Color(0.85, 0.8, 1.0, 0.45))
		draw_circle(Vector2.ZERO, 3.0, Color("#f4f0ff"))


func _init() -> void:
	super._init()
	bounds = Rect2(0.0, 0.0, 3300.0, 420.0)
	background = "res://backgrounds/08_moon_edge.png"


func build() -> void:
	for seg in [Vector2(0, 400), Vector2(480, 800), Vector2(960, 1300), Vector2(1380, 1700), Vector2(1860, 2060), Vector2(2100, 2640)]:
		ground(seg.x, seg.y, GROUND_Y, MARBLE, STONE, 352.0)
	ground(2640.0, 3300.0, GROUND_Y, MARBLE, STONE, 352.0)
	# Hidden bridge (revealed by Cat's Eye).
	var bridge := plank(1700.0, GROUND_Y, 160.0, MARBLE)
	add_hidden(bridge)
	# Moonlit pool with the fifth lantern.
	erase_rect(Rect2(2380.0, 288.0, 160.0, 64.0))
	fill(74, 11, 79, 12, MARBLE)
	add_water(Rect2(2380.0, 296.0, 160.0, 56.0))
	# Climbable tower for the fourth lantern.
	solid_block(Rect2(2200.0, 96.0, 48.0, 192.0), MARBLE)
	# Methuselos.
	add_npc("characters", "methuselos", Vector2(150.0, GROUND_Y))
	add_interactable("Talk to Methuselos", "", Vector2(150.0, GROUND_Y), _talk_meth).radius = 50.0
	# Lantern 1: net the rope.
	net_lantern = NetLantern.new()
	net_lantern.level = self
	net_lantern.position = Vector2(880.0, 270.0)
	add_child(net_lantern)
	# Lantern 2: shades guard it; stun them with Siren Voice.
	for i in range(3):
		var s := Shade.new()
		s.setup(self, "enemies", "seagull", {"anim": &"fly", "behavior": "fly", "speed": 30.0, "hp": 99, "sprite_scale": 1.0, "tint": Color(0.45, 0.35, 0.7), "hit_size": Vector2(30.0, 28.0), "x_min": 1120.0, "x_max": 1290.0})
		s.position = Vector2(1170.0 + i * 50.0, 250.0 - i * 14.0)
		s.dir = 1.0 if i % 2 == 0 else -1.0
		add_child(s)
		shades.append(s)
	var l2 := add_interactable("Light the guarded lantern", "res://items/lantern.png", Vector2(1230.0, GROUND_Y), _light_guarded)
	l2.radius = 38.0
	# Lantern 3: beyond the hidden bridge.
	var l3 := add_interactable("Light the lantern", "res://items/lantern.png", Vector2(1960.0, GROUND_Y), func(it: Interactable) -> void: _light_item(it, 2))
	l3.radius = 38.0
	# Lantern 4: top of the tower (climb with Kraken's Grip).
	var l4 := add_interactable("Light the lantern", "res://items/lantern.png", Vector2(2224.0, 96.0), func(it: Interactable) -> void: _light_item(it, 3))
	l4.radius = 38.0
	# Lantern 5: bottom of the pool (swim).
	var l5 := add_interactable("Light the lantern", "res://items/lantern.png", Vector2(2460.0, 352.0), func(it: Interactable) -> void: _light_item(it, 4))
	l5.radius = 38.0
	gate_block = solid_block(Rect2(GATE_X, 128.0, 32.0, 160.0), MARBLE)
	# Arena: platforms, bells, Lethon, seagulls.
	arena_planks.append(plank(2830.0, 232.0, 100.0, MARBLE))
	arena_planks.append(plank(2960.0, 196.0, 90.0, MARBLE))
	arena_planks.append(plank(3090.0, 160.0, 110.0, MARBLE))
	for pos in [Vector2(2740.0, GROUND_Y), Vector2(3005.0, 196.0), Vector2(3145.0, 160.0)]:
		var b := add_interactable("Ring the memory bell", "res://items/bell.png", pos, _ring_bell)
		b.radius = 40.0
		b.enabled = false
		bell_its.append(b)
	lethon = Lethon.new()
	lethon.setup(self, "enemies", "lethon", {"anim": &"fly", "behavior": "fly", "speed": 28.0, "hp": 3, "sprite_scale": 1.5, "tint": Color(0.85, 0.8, 1.0), "hit_size": Vector2(86.0, 70.0), "x_min": 2750.0, "x_max": 3200.0, "contact_enabled": false})
	lethon.position = Vector2(2950.0, 196.0)
	add_child(lethon)
	for i in range(4):
		var g := add_npc("enemies", "seagull", Vector2(2720.0 + i * 150.0, 76.0 + (i % 2) * 18.0), &"fly", 1.0, Color(1.0, 1.0, 1.0))
		g.z_index = 1
		gulls.append(g)
	if game.saved_nyx:
		nyx_ally = add_npc("characters", "nyx", Vector2(110.0, GROUND_Y), &"idle")
		nyx_ally.z_index = 2
	add_heart(Vector2(700.0, GROUND_Y - 36.0))
	add_heart(Vector2(1500.0, GROUND_Y - 36.0))
	add_heart(Vector2(2700.0, GROUND_Y - 36.0))
	for cx in [480.0, 960.0, 1380.0, 1860.0, 2110.0, 2660.0]:
		add_zone(Rect2(cx + 10.0, 150, 16, 150), _set_checkpoint.bind(cx + 18.0))
	add_zone(Rect2(1660, 150, 30, 150), func() -> void: game.say("Methuselos", "Something shimmers in that gap... Cat's Eye (F) could show a hidden bridge!", 5.0))
	add_zone(Rect2(1010, 150, 30, 150), func() -> void: game.say("", "Shades guard that lantern. Siren Voice (V) will stun them for a few seconds.", 5.0))
	add_zone(Rect2(760, 150, 30, 150), func() -> void: game.say("", "A lantern hangs over the gap. Throw your net (C) at it!", 5.0))
	add_zone(Rect2(2110, 150, 30, 150), func() -> void: game.say("", "A lantern waits atop that tower. Hold G against the wall to climb.", 5.0))
	add_zone(Rect2(2330, 150, 30, 150), func() -> void: game.say("", "Something glows at the bottom of that moonlit pool. Dive!", 5.0))


func begin() -> void:
	game.set_objective("Light the 5 memory lanterns, each needs a different power. Then ring the bells.")
	game.say("Methuselos", "Hm? Child... I don't recall your name. Have we met? Please, help me remember.", 6.0)


func _set_checkpoint(x: float) -> void:
	game.set_checkpoint(Vector2(x, GROUND_Y))


func _talk_meth(_it: Interactable) -> void:
	var lines := [
		"I know that voice... and that oar. Is it... K?",
		"K... A... something? The lanterns help me remember. Light them all.",
		"Kal... I can almost hear it.",
		"Kall... Almost, almost!",
		"KALLI! Your name is Kalli! Now, finish this: the bells!",
	]
	game.say("Methuselos", lines[mini(lit, lines.size() - 1)], 5.0)


func light(idx: int) -> void:
	if lanterns_done[idx]:
		return
	lanterns_done[idx] = true
	lit += 1
	Fx.ring(self, player.global_position + Vector2(0.0, -20.0), 90.0, Color("#ffe08a"), 0.7)
	game.shake(2.0)
	var msgs := ["Lantern 1: the rope-lantern glows.", "Lantern 2: the shades scatter. A memory returns.", "Lantern 3: lit across the hidden bridge.", "Lantern 4: lit atop the tower.", "Lantern 5: lit under the moon-pool."]
	game.say("", "%s  (%d of 5)" % [msgs[idx], lit], 4.0)
	if lit >= 5:
		game.say("Methuselos", "KALLI! That's your name! Hurry, the bell tower, before Lethon finishes erasing us!", 6.0)
		erase_rect(Rect2(GATE_X, 128.0, 32.0, 160.0))
		gate_block.queue_free()
		game.set_objective("Ring the three memory bells (E). Lethon erases the ruins and your hearts. Rings restore them.")
		boss_active = true
		lethon.contact_enabled = true
		for b in bell_its:
			b.enabled = true


func _light_item(it: Interactable, idx: int) -> void:
	it.enabled = false
	it.sprite.modulate = Color(1.4, 1.2, 0.7)
	light(idx)


func _light_guarded(it: Interactable) -> void:
	for s in shades:
		if is_instance_valid(s) and s.stunned_t <= 0.0 and s.global_position.distance_to(it.global_position + Vector2(0.0, -20.0)) < 130.0:
			game.say("", "The shades are guarding it! Stun them with Siren Voice (V).", 3.0)
			return
	_light_item(it, 1)


func _ring_bell(it: Interactable) -> void:
	it.enabled = false
	it.sprite.modulate = Color(1.4, 1.3, 0.8)
	bells_rung += 1
	lethon.hp -= 1
	lethon.flash = 0.5
	Fx.ring(self, it.global_position + Vector2(0.0, -20.0), 140.0, Color("#ffe08a"), 0.8)
	game.shake(5.0)
	_restore_world()
	var deeds: Array[String] = game.deeds
	var deed := "Kalli! KALLI!"
	if not deeds.is_empty():
		deed = "KALLI %s!" % deeds[(bells_rung - 1) % deeds.size()].to_upper()
	game.say("Seagulls", deed, 5.0)
	if lethon.hp <= 0:
		boss_active = false
		lethon.contact_enabled = false
		game.add_deed("remembered by the whole island")
		game.say("", "The three bells ring out. Lethon's silence breaks, and the moon remembers.", 5.0)
		var tw := create_tween()
		tw.tween_property(lethon.sprite, "modulate:a", 0.0, 1.2)
		get_tree().create_timer(3.0).timeout.connect(func() -> void: game.complete_level("The memory bells outlast Lethon's silence. The seagulls shout Kalli's deeds across the moonlit ruins."))


func _restore_world() -> void:
	erase_state = 0
	erase_t = 9.0
	game.hearts_hidden = false
	for p in arena_planks:
		if is_instance_valid(p):
			p.visible = true
			p.collision_layer = 1


func tick(delta: float) -> void:
	var name_text := ""
	for i in range(NAME.length()):
		name_text += (NAME[i] if i < lit else "_") + " "
	if boss_active:
		game.set_extra("LETHON  " + "<3 ".repeat(maxi(lethon.hp, 0)) + "     MEMORY  " + name_text)
	else:
		game.set_extra("MEMORY  " + name_text)
	if player.is_on_floor():
		last_ground_y = player.global_position.y
	_tick_ally(delta)
	if boss_active:
		_tick_boss(delta)


func _tick_ally(delta: float) -> void:
	if nyx_ally == null:
		return
	var target := Vector2(player.global_position.x - player.facing * 34.0, last_ground_y)
	nyx_ally.position = nyx_ally.position.lerp(target, clampf(delta * 5.0, 0.0, 1.0))
	nyx_ally.flip_h = player.facing < 0.0
	nyx_ally.play(&"run" if absf(nyx_ally.position.x - target.x) > 6.0 else &"idle")
	ally_t -= delta
	if ally_t <= 0.0:
		ally_t = 1.6
		for n in get_tree().get_nodes_in_group("hittable"):
			if n is Actor and not n is Lethon and is_instance_valid(n) and n.alive and n.global_position.distance_to(nyx_ally.position) < 170.0:
				nyx_ally.play(&"attack")
				n.take_hit("siren", 1.0)
				Fx.ring(self, n.global_position + Vector2(0.0, -16.0), 24.0, Color("#ff9ad0"), 0.3)
				game.say("Nyx", "Hands off my friend!", 1.5)
				break


func _tick_boss(delta: float) -> void:
	if lethon.hp <= 0:
		return
	# Moth dust.
	dust_t -= delta
	if dust_t <= 0.0:
		dust_t = 2.3
		var d := Dust.new()
		d.level = self
		d.position = lethon.global_position + Vector2(0.0, -40.0)
		d.vel = (player.global_position + Vector2(0.0, -20.0) - d.position).normalized() * 96.0
		add_child(d)
	# Erasure cycle.
	erase_t -= delta
	match erase_state:
		0:
			if erase_t <= 0.0:
				erase_state = 1
				erase_left = 1.2
				game.say("Lethon", "Forgotten... all of it... forgotten.", 3.0)
		1:
			erase_left -= delta
			for p in arena_planks:
				if is_instance_valid(p):
					p.visible = int(erase_left * 14.0) % 2 == 0
			if erase_left <= 0.0:
				erase_state = 2
				erase_left = 6.0
				game.hearts_hidden = true
				for p in arena_planks:
					if is_instance_valid(p):
						p.visible = false
						p.collision_layer = 0
				game.say("", "Lethon erased the ruins and your hearts! Ring a bell to restore them.", 4.0)
		2:
			erase_left -= delta
			if erase_left <= 0.0:
				_restore_world()
				game.say("", "The ruins flicker back into being.", 2.5)
