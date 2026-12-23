extends Level
## 4. The Sphinx's Market: explore freely, chase fox pickpockets, help merchant mice, solve
## three riddles (wrong answers release guard jackals), then face the Lynx Sphinx.
## Reward: Cat's Eye.

const GATE_X := 3000.0
const RIDDLES: Array[Dictionary] = [
	{"q": "I have a face and two hands, but no arms or legs. What am I?", "c": ["A fish", "A clock", "A statue"], "a": 2, "hint": "Merchants glance at it all day, and it never leaves the wall."},
	{"q": "The more of me you take, the more you leave behind. What am I?", "c": ["Footsteps", "Coins", "Shadows"], "a": 1, "hint": "Walk across the sand, then look back over your shoulder."},
	{"q": "I speak without a mouth and answer without ears. What am I?", "c": ["A bell", "An echo", "A parrot"], "a": 2, "hint": "Shout into a cave and I shout right back."},
]

var riddles_solved := 0
var bells := 0
var hints_given := 0
var gate_block: StaticBody2D
var jackals: Array[Actor] = []
var sphinx: Sphinx
var statues: Array[Statue] = []
var final_open := false


class Statue extends Node2D:
	var kind := "cat"
	var level: Level
	var flash := 0.0

	func _ready() -> void:
		add_to_group("hittable")

	func get_hit_rect() -> Rect2:
		return Rect2(global_position.x - 16.0, global_position.y - 60.0, 32.0, 60.0)

	func take_hit(k: String, _d: float) -> void:
		if k == "strike":
			flash = 0.5
			(level as Object).call("on_statue", self)

	func _process(delta: float) -> void:
		flash = maxf(0.0, flash - delta)
		queue_redraw()

	func _draw() -> void:
		var stone := Color("#bdb6a6") if flash <= 0.0 else Color("#ffe7a0")
		draw_rect(Rect2(-16.0, -18.0, 32.0, 18.0), Color("#8b8574"))
		match kind:
			"cat":
				draw_colored_polygon(PackedVector2Array([Vector2(-10, -18), Vector2(-12, -46), Vector2(-5, -40), Vector2(5, -40), Vector2(12, -46), Vector2(10, -18)]), stone)
				draw_circle(Vector2(-4.0, -32.0), 1.8, Color("#2a2a2a"))
				draw_circle(Vector2(4.0, -32.0), 1.8, Color("#2a2a2a"))
			"owl":
				draw_circle(Vector2(0.0, -32.0), 13.0, stone)
				draw_circle(Vector2(-5.0, -34.0), 4.0, Color("#f4f0e0"))
				draw_circle(Vector2(5.0, -34.0), 4.0, Color("#f4f0e0"))
				draw_circle(Vector2(-5.0, -34.0), 1.6, Color("#2a2a2a"))
				draw_circle(Vector2(5.0, -34.0), 1.6, Color("#2a2a2a"))
			_:
				draw_colored_polygon(PackedVector2Array([Vector2(-14, -32), Vector2(-4, -42), Vector2(8, -40), Vector2(14, -32), Vector2(24, -42), Vector2(24, -22), Vector2(14, -32), Vector2(8, -24), Vector2(-4, -22)]), stone)
				draw_circle(Vector2(-8.0, -33.0), 1.6, Color("#2a2a2a"))


class Sphinx extends Actor:
	var state := "idle"
	var timer := 1.6
	var pounces := 0
	var from_x := 0.0
	var to_x := 0.0
	var riddle_mode := false
	var calm := false
	var arena_min := 3060.0
	var arena_max := 3380.0

	func take_hit(_kind: String, _d: float) -> void:
		Fx.ring(level, global_position + Vector2(0.0, -30.0), 16.0, Color.WHITE, 0.2)

	func _physics_process(delta: float) -> void:
		if not alive or calm:
			return
		phase += delta
		timer -= delta
		var p: Player = level.player
		match state:
			"idle":
				sprite.modulate = tint
				if timer <= 0.0:
					state = "windup"
					timer = 0.8
					to_x = clampf(p.global_position.x, arena_min, arena_max)
					level.game.set_extra("SPHINX: DODGE!  pounces %d" % pounces)
			"windup":
				sprite.modulate = Color(1.7, 0.9, 0.7) if int(timer * 14.0) % 2 == 0 else tint
				to_x = lerpf(to_x, clampf(p.global_position.x, arena_min, arena_max), 0.06)
				if timer <= 0.0:
					state = "pounce"
					timer = 0.7
					from_x = global_position.x
			"pounce":
				var k := clampf(1.0 - timer / 0.7, 0.0, 1.0)
				global_position.x = lerpf(from_x, to_x, k)
				global_position.y = Level.GROUND_Y - sin(k * PI) * 80.0
				sprite.flip_h = to_x < from_x
				if p.get_hit_rect().intersects(get_hit_rect()):
					p.hurt(global_position.x, 1)
				if timer <= 0.0:
					global_position.y = Level.GROUND_Y
					state = "land"
					timer = 1.1
					pounces += 1
					level.game.shake(5.0)
					Fx.burst(level, global_position, Color("#e8d9a8"), 14, 120.0)
					if p.is_on_floor() and absf(p.global_position.x - global_position.x) < 38.0:
						p.hurt(global_position.x, 1)
					(level as Object).call("on_sphinx_pounce", pounces)
			"land":
				if timer <= 0.0:
					state = "idle"
					timer = 1.2 if not riddle_mode else 2.4
					global_position.y = Level.GROUND_Y


func _init() -> void:
	super._init()
	bounds = Rect2(0.0, 0.0, 3400.0, 384.0)
	background = "res://backgrounds/04_market.png"


func build() -> void:
	fill(0, 12, 107, 13, SAND)
	ground(0.0, 3400.0, GROUND_Y, SAND, SAND)
	# Rooftops and awnings.
	solid_block(Rect2(420, 256, 64, 32), STONE)
	solid_block(Rect2(484, 224, 96, 64), STONE)
	solid_block(Rect2(580, 224, 180, 64), MARBLE)
	plank(800.0, 192.0, 96.0, DOCK)
	solid_block(Rect2(1900, 256, 64, 32), STONE)
	solid_block(Rect2(1964, 224, 64, 64), STONE)
	solid_block(Rect2(2028, 192, 96, 96), MARBLE)
	plank(2150.0, 160.0, 96.0, DOCK)
	plank(1180.0, 232.0, 96.0, DOCK)
	plank(2580.0, 232.0, 120.0, DOCK)
	add_heart(Vector2(840.0, 192.0))
	add_heart(Vector2(2190.0, 160.0))
	add_heart(Vector2(1210.0, 232.0))
	# Merchant mice.
	for mx in [200.0, 1250.0, 2330.0]:
		var m := add_npc("characters", "pip", Vector2(mx, GROUND_Y), &"idle", 1.0, Color(0.85, 0.85, 1.0))
		m.flip_h = true
		add_interactable("Talk to the merchant mouse", "", Vector2(mx, GROUND_Y), _talk_mouse).radius = 48.0
	# Fox pickpockets (netted foxes give back the stolen bells).
	var fox_cfg := {"anim": &"run", "behavior": "flee", "speed": 118.0, "aggro": 170.0, "hp": 1, "net_only": true, "tint": Color(1.0, 0.6, 0.25), "hit_size": Vector2(24.0, 30.0), "contact_enabled": false}
	for range_x in [Vector2(350.0, 820.0), Vector2(1320.0, 1800.0), Vector2(2380.0, 2860.0)]:
		var f := add_actor("characters", "nyx", Vector2((range_x.x + range_x.y) * 0.5, GROUND_Y), fox_cfg.merged({"x_min": range_x.x, "x_max": range_x.y}))
		f.netted.connect(_on_fox_netted)
	# Riddle stones.
	_riddle_stone(Vector2(670.0, 224.0), 0)
	_riddle_stone(Vector2(1560.0, GROUND_Y), 1)
	_riddle_stone(Vector2(2076.0, 192.0), 2)
	# Gate to the Sphinx.
	gate_block = solid_block(Rect2(GATE_X, 128, 32, 160), MARBLE)
	# Sphinx arena.
	var kinds := ["owl", "cat", "fish"]
	kinds.shuffle()
	for i in range(3):
		var s := Statue.new()
		s.kind = kinds[i]
		s.level = self
		s.position = Vector2(3130.0 + i * 100.0, GROUND_Y)
		add_child(s)
		statues.append(s)
	sphinx = Sphinx.new()
	sphinx.setup(self, "characters", "nyx", {"anim": &"idle", "behavior": "static", "hp": 99, "sprite_scale": 2.0, "tint": Color(1.0, 0.85, 0.4), "hit_size": Vector2(44.0, 56.0), "contact_enabled": false})
	sphinx.position = Vector2(3340.0, GROUND_Y)
	sphinx.calm = true
	add_child(sphinx)
	add_zone(Rect2(GATE_X - 120.0, 150, 20, 150), func() -> void: game.set_checkpoint(Vector2(GATE_X - 100.0, GROUND_Y)))
	for cx in [900.0, 1700.0, 2500.0]:
		add_zone(Rect2(cx, 150, 16, 150), func() -> void: game.set_checkpoint(Vector2(cx + 8.0, GROUND_Y)))


func begin() -> void:
	game.set_objective("Explore the market. Net the foxes, help the mice, solve three riddles to open the gate.")
	game.say("Methuselos", "Foxes are stealing the merchants' bells. Net them (C). The mice may reward you with hints.", 6.0)


func _riddle_stone(pos: Vector2, idx: int) -> void:
	var it := add_interactable("Read riddle stone %d" % (idx + 1), "res://items/lantern.png", pos, _read_riddle.bind(idx))
	it.radius = 44.0


func _read_riddle(it: Interactable, idx: int) -> void:
	var r: Dictionary = RIDDLES[idx]
	game.ask(str(r.q), r.c, int(r.a), func(ok: bool, _choice: int) -> void: _riddle_result(it, idx, ok))


func _riddle_result(it: Interactable, idx: int, ok: bool) -> void:
	if ok:
		it.enabled = false
		it.sprite.modulate = Color(0.6, 1.0, 0.7)
		riddles_solved += 1
		Fx.ring(self, it.global_position + Vector2(0.0, -16.0), 70.0, Color("#9dffb0"), 0.6)
		if riddles_solved >= 3:
			game.say("", "All three riddles answered. The gate to the Sphinx rumbles open!", 5.0)
			erase_rect(Rect2(GATE_X, 128.0, 32.0, 160.0))
			gate_block.queue_free()
			game.shake(5.0)
		else:
			game.say("", "Correct! Riddle %d of 3 solved." % riddles_solved, 3.0)
	else:
		game.say("", "Wrong! The gate guards unleash the jackals!", 3.0)
		for i in range(2):
			var jk := add_actor("enemies", "goat", player.global_position + Vector2(-150.0 + i * 300.0, 0.0), {"anim": &"run", "behavior": "chase", "speed": 72.0, "aggro": 400.0, "hp": 2, "tint": Color(0.5, 0.4, 0.38), "hit_size": Vector2(40.0, 28.0), "drop_heart": 0.4})
			jackals.append(jk)
			get_tree().create_timer(14.0).timeout.connect(func() -> void:
				if is_instance_valid(jk):
					jk.queue_free())


func _talk_mouse(it: Interactable) -> void:
	if bells > 0 and hints_given < RIDDLES.size():
		bells -= 1
		var r: Dictionary = RIDDLES[hints_given]
		game.say("Merchant mouse", "My bell! Bless you. A hint for riddle %d: %s" % [hints_given + 1, str(r.hint)], 7.0)
		hints_given += 1
		Fx.burst(self, it.global_position + Vector2(0.0, -20.0), Color("#ffe08a"), 10, 70.0)
	elif hints_given >= RIDDLES.size():
		game.say("Merchant mouse", "You've already helped us all. The Sphinx waits beyond the gate.", 4.0)
	else:
		game.say("Merchant mouse", "A fox stole my bell! Net those thieves (C) and bring it back, please.", 5.0)


func _on_fox_netted(fox: Actor) -> void:
	if fox.has_meta("robbed"):
		return
	fox.set_meta("robbed", true)
	game.say("", "Fox netted! The stolen bell tumbles out.", 3.0)
	add_pickup("bell", "res://items/bell.png", fox.global_position, func(_p: Pickup) -> void:
		bells += 1
		game.say("", "Merchant's bell recovered. Return it to a mouse (E).", 3.0))


func tick(_delta: float) -> void:
	if not final_open:
		game.set_extra("RIDDLES %d/3     BELLS %d" % [riddles_solved, bells])
	if sphinx != null and sphinx.calm and player.global_position.x > GATE_X + 60.0 and riddles_solved >= 3:
		sphinx.calm = false
		sphinx.sprite.play(&"run")
		game.set_objective("Dodge the Lynx Sphinx's pounces. Then strike the right statue to answer her riddle.")
		game.say("Lynx Sphinx", "Little legend... dodge my claws, then answer my last riddle.", 5.0)
		game.set_checkpoint(Vector2(GATE_X + 50.0, GROUND_Y))


func on_sphinx_pounce(count: int) -> void:
	if count == 3 and not sphinx.riddle_mode:
		sphinx.riddle_mode = true
		final_open = true
		game.set_extra("FINAL RIDDLE")
		game.set_objective("Strike (X) the statue that answers the riddle. Keep dodging!")
		game.say("Lynx Sphinx", "Which statue sees in the dark, hunts by night, and never flies? STRIKE it!", 9.0)


func on_statue(statue: Statue) -> void:
	if not final_open or not sphinx.alive:
		return
	if statue.kind == "cat":
		sphinx.calm = true
		sphinx.alive = false
		sphinx.sprite.modulate = Color.WHITE
		final_open = false
		game.set_extra("")
		game.add_deed("answered the Lynx Sphinx")
		game.say("Lynx Sphinx", "The cat. Of course. Take my Eye, little legend.", 4.0)
		game.unlock("eye", "CAT'S EYE learned! Press F to reveal hidden doors for a few seconds.")
		get_tree().create_timer(2.6).timeout.connect(func() -> void: game.complete_level("The Sphinx yields. Reward: Cat's Eye (F)."))
	else:
		game.say("Lynx Sphinx", "WRONG! Claws out!", 2.0)
		sphinx.state = "idle"
		sphinx.timer = 0.2
