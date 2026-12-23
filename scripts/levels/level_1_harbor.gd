extends Level
## 1. Harbor Trials (tutorial): oar, net, swimming, crab dockworkers, Big Barnaby,
## and a golden shell hidden under the third dock.

const PIER_END := 2392.0
var crates_left := 2
var barnaby: Barnaby


class Barnaby extends Actor:
	var falling := false

	func take_hit(kind: String, from_dir: float) -> void:
		if not alive or falling:
			return
		if kind == "strike":
			if netted_t <= 0.0:
				Fx.ring(level, global_position + Vector2(0.0, -20.0), 18.0, Color.WHITE, 0.2)
				level.game.say("Big Barnaby", "Hah! My claws are iron! (Net them first, C.)", 2.5)
				return
			hp -= 1
			flash = 0.15
			netted_t = maxf(netted_t, 1.8)
			level.game.shake(3.0)
			Fx.burst(level, global_position + Vector2(0.0, -24.0), Color("#ffb08a"), 12, 110.0)
			var tw := create_tween()
			tw.tween_property(self, "position:x", position.x + from_dir * 85.0, 0.22)
			if hp <= 0:
				falling = true
				remove_from_group("hittable")
				collision_mask = 0
				contact_enabled = false
				velocity = Vector2(from_dir * 40.0, -90.0)
		else:
			super.take_hit(kind, from_dir)

	func _physics_process(delta: float) -> void:
		if falling:
			velocity.y += 700.0 * delta
			global_position += velocity * delta
			sprite.rotation += delta * 5.0
			if global_position.y > 330.0:
				Fx.burst(level, Vector2(global_position.x, 296.0), Color("#bfe6ff"), 24, 140.0)
				alive = false
				died.emit(self)
				queue_free()
			return
		super._physics_process(delta)


func _init() -> void:
	super._init()
	bounds = Rect2(0.0, 0.0, 2560.0, 416.0)
	background = "res://backgrounds/01_harbor.png"


func build() -> void:
	# Seabed and docks (A, B, third dock C, pier D).
	fill(0, 12, 80, 14, SAND)
	ground(0.0, 640.0, GROUND_Y, DOCK, STONE, 384.0)
	ground(800.0, 1280.0, GROUND_Y, DOCK, STONE, 384.0)
	fill(45, 9, 55, 10, DOCK)  # third dock: a single plank layer, open water beneath
	ground(1760.0, 2400.0, GROUND_Y, DOCK, STONE, 384.0)
	add_water(Rect2(640.0, 296.0, 160.0, 88.0))
	add_water(Rect2(1280.0, 296.0, 160.0, 88.0))
	add_water(Rect2(1440.0, 320.0, 320.0, 64.0))
	add_water(Rect2(2400.0, 296.0, 160.0, 88.0))
	# Tutorial crates, crabs and Methuselos.
	add_npc("characters", "methuselos", Vector2(100.0, GROUND_Y))
	for x in [230.0, 262.0]:
		add_crate(Vector2(x, GROUND_Y)).broken.connect(_on_crate_broken)
	var crab_cfg := {"anim": &"walk", "hp": 2, "speed": 30.0, "hit_size": Vector2(34.0, 26.0), "drop_heart": 0.3}
	add_actor("enemies", "crab", Vector2(460.0, GROUND_Y), crab_cfg.merged({"x_min": 380.0, "x_max": 560.0}))
	add_actor("enemies", "crab", Vector2(940.0, GROUND_Y), crab_cfg.merged({"x_min": 860.0, "x_max": 1060.0}))
	add_actor("enemies", "crab", Vector2(1160.0, GROUND_Y), crab_cfg.merged({"x_min": 1080.0, "x_max": 1250.0}))
	add_actor("enemies", "crab", Vector2(1850.0, GROUND_Y), crab_cfg.merged({"x_min": 1800.0, "x_max": 1960.0}))
	add_actor("enemies", "crab", Vector2(2020.0, GROUND_Y), crab_cfg.merged({"x_min": 1980.0, "x_max": 2100.0}))
	add_heart(Vector2(1000.0, GROUND_Y - 36.0))
	add_heart(Vector2(1900.0, GROUND_Y - 36.0))
	# Secret: golden shell under the third dock.
	add_pickup("shell", "res://items/golden_shell.png", Vector2(1610.0, 384.0), _on_shell)
	# Big Barnaby, lobster foreman.
	barnaby = Barnaby.new()
	barnaby.setup(self, "enemies", "crab", {"anim": &"walk", "behavior": "chase", "aggro": 280.0, "speed": 48.0, "hp": 3, "net_only": true, "hit_size": Vector2(52.0, 42.0), "sprite_scale": 2.0, "tint": Color(1.0, 0.55, 0.5), "x_min": 1800.0, "x_max": 2480.0})
	barnaby.position = Vector2(2180.0, GROUND_Y)
	barnaby.died.connect(_on_barnaby_down)
	add_child(barnaby)
	# Teaching beats.
	add_zone(Rect2(40, 200, 120, 100), func() -> void: game.say("Methuselos", "Welcome to the harbor, rookie. Swing that oar with X, and mind the crates.", 5.0))
	add_zone(Rect2(560, 200, 60, 100), func() -> void: game.say("Methuselos", "Water ahead! Hold DOWN to sink, UP or SPACE to kick to the surface. Swim across!", 6.0))
	add_zone(Rect2(1290, 150, 40, 150), func() -> void: game.say("Methuselos", "Funny. Sunlight keeps glinting from under the third dock...", 5.0))
	add_zone(Rect2(380, 200, 40, 100), func() -> void: game.say("Methuselos", "A dockhand! Throw your net with C, then clobber him while he's tangled.", 5.0))
	add_zone(Rect2(1790, 200, 40, 100), _enter_pier)
	add_zone(Rect2(820, 200, 40, 100), func() -> void: game.set_checkpoint(Vector2(830.0, GROUND_Y)))


func begin() -> void:
	game.set_objective("Learn the oar and net. Beat Big Barnaby at the end of the pier.")
	game.say("Methuselos", "Move with A/D, jump with SPACE, strike with X. Try the crates.", 5.0)


func _enter_pier() -> void:
	game.set_checkpoint(Vector2(1800.0, GROUND_Y))
	game.say("Big Barnaby", "This pier's mine, little fry! Come get dumped in the harbor!", 5.0)


func _on_crate_broken(_crate: Crate) -> void:
	crates_left -= 1
	if crates_left == 0:
		game.say("Methuselos", "See? Your new strength breaks nearly everything. Careful where you swing it.", 5.0)


func _on_shell(_p: Pickup) -> void:
	game.got_shell = true
	game.say("", "Secret found: a golden shell, hidden under the third dock!", 5.0)


func _on_barnaby_down(_actor: Actor) -> void:
	game.add_deed("dumped Big Barnaby into the harbor")
	game.say("Methuselos", "That's my girl! Barnaby's taking a swim!", 3.0)
	get_tree().create_timer(1.4).timeout.connect(func() -> void: game.complete_level("Barnaby tumbles off the pier. The harbor is yours." + ("\nYou also found the golden shell." if game.got_shell else "")))
