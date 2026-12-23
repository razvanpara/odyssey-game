extends Node
## Headless smoke test:  godot --headless --path . res://tests/campaign_smoke.tscn
## Exercises every chapter's build, the skin hot-swap and the key mechanics of each level.

var failures := 0
var game: Node


func _ready() -> void:
	call_deferred("_run")


func check(cond: bool, message: String) -> void:
	if not cond:
		failures += 1
		push_error("FAIL: " + message)
	else:
		print("ok   - ", message)


func frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func begin_chapter(index: int) -> void:
	game.call("start_chapter", index)
	await frames(2)
	game.call("_begin_play")
	await frames(2)


func _run() -> void:
	var skins := get_node("/root/Skins")
	game = (load("res://scenes/campaign.tscn") as PackedScene).instantiate()
	add_child(game)
	await frames(2)
	check(game.get("state") == "title", "starts on the title card")

	# --- skins -------------------------------------------------------------
	await begin_chapter(0)
	skins.call("set_skin", "animals")
	await frames(1)
	var animals_ok := true
	var sprite_count := 0
	for s in game.find_children("*", "AnimatedSprite2D", true, false):
		sprite_count += 1
		if not (s as AnimatedSprite2D).sprite_frames.resource_path.contains("/skins/animals/"):
			animals_ok = false
	check(sprite_count >= 3 and animals_ok, "animals skin applied to %d sprites" % sprite_count)
	skins.call("set_skin", "humans")
	await frames(1)
	var humans_ok := true
	for s in game.find_children("*", "AnimatedSprite2D", true, false):
		if not (s as AnimatedSprite2D).sprite_frames.resource_path.contains("/skins/humans/"):
			humans_ok = false
	check(humans_ok, "humans skin hot-swapped every sprite")
	skins.call("set_skin", "animals")

	# --- every chapter builds and runs ----------------------------------------
	for i in range(8):
		await begin_chapter(i)
		await frames(20)
		check(game.get("level") != null and game.get("player") != null and game.get("state") == "playing", "chapter %d builds and runs" % (i + 1))

	# --- chapter 1: Barnaby, shell ------------------------------------------------
	await begin_chapter(0)
	var l1: Node = game.get("level")
	var barnaby: Actor = l1.get("barnaby")
	barnaby.call("take_hit", "strike", 1.0)
	check(barnaby.hp == 3, "Barnaby ignores strikes until netted")
	barnaby.call("take_hit", "net", 1.0)
	for k in range(3):
		barnaby.call("take_hit", "strike", 1.0)
		await frames(20)
	await frames(220)
	check(game.get("state") == "complete", "net + 3 strikes knock Barnaby off the pier")
	game.set("state", "playing")

	# --- chapter 2: pit respawn + goat gap ----------------------------------------------
	await begin_chapter(1)
	var p2: Node2D = game.get("player")
	p2.global_position = Vector2(560.0, 300.0)
	await frames(60)
	check(game.get("health") <= 3, "falling into a gap is punished")

	# --- chapter 3: rhythm harmony and reversal --------------------------------------------
	await begin_chapter(2)
	var l3: Node = game.get("level")
	var p3: Player = game.get("player")
	p3.global_position = Vector2(900.0, 288.0)
	l3.set("harmony_t", 0.0)
	await frames(3)
	check(p3.controls_reversed, "controls reverse inside a siren zone")
	l3.set("beat_t", 0.0)
	l3.call("on_drum", l3.get("drums")[0])
	await frames(3)
	check(not p3.controls_reversed and float(l3.get("harmony_t")) > 5.0, "an on-beat drum hit restores controls")
	var diva: Actor = l3.get("diva")
	for k in range(3):
		diva.call("take_hit", "echo", 0.0)
	await frames(5)
	check(game.has_ability("siren"), "defeating the Heron Diva unlocks Siren Voice")

	# --- chapter 4: riddles, gate, Cat's Eye -----------------------------------------------
	await begin_chapter(3)
	var l4: Node = game.get("level")
	var dummy := Interactable.new()
	dummy.sprite = Sprite2D.new()
	for idx in range(3):
		l4.call("_riddle_result", dummy, idx, true)
	check(int(l4.get("riddles_solved")) == 3, "three riddles solved")
	check(l4.get("terrain").get_cell_source_id(Vector2i(int(3000 / 32), 5)) == -1, "gate removed after three riddles")
	game.set("eye_t", 0.0)
	var sphinx: Actor = l4.get("sphinx")
	check(sphinx != null, "Lynx Sphinx exists")
	l4.set("final_open", true)
	for st in l4.get("statues"):
		if st.kind == "cat":
			l4.call("on_statue", st)
	await frames(3)
	check(game.has_ability("eye"), "striking the cat statue unlocks Cat's Eye")

	# --- chapter 5: arms wrap round pillars ---------------------------------------------------
	await begin_chapter(4)
	var l5: Node = game.get("level")
	var arms: Array = l5.get("arms")
	var left_arm = arms[0]
	left_arm.call("begin_attack", 300.0)
	check(left_arm.wrap_pos != Vector2.ZERO, "an arm aimed past a pillar wraps around it")
	var open_arm = arms[1]
	open_arm.call("begin_attack", 100.0)
	check(open_arm.wrap_pos == Vector2.ZERO, "an unobstructed arm slams the floor instead")
	for a in arms:
		a.state = "wrapped"
		a.call("take_hit", "net", 1.0)
	await frames(5)
	check(game.has_ability("grip"), "tying all four arms unlocks Kraken's Grip")

	# --- chapter 6: Nyx choice -----------------------------------------------------------------
	await begin_chapter(5)
	var l6: Node = game.get("level")
	l6.call("_nyx_falls")
	await frames(70)
	l6.get("nyx_it").call("activate")
	check(game.get("saved_nyx"), "saving Nyx persists")

	# --- chapter 7: cores -----------------------------------------------------------------------
	await begin_chapter(6)
	var l7: Node = game.get("level")
	for c in l7.get("cores").duplicate():
		for k in range(3):
			c.call("take_hit", "strike", 1.0)
	await frames(3)
	check(int(l7.get("cores_smashed")) == 3 and l7.get("head_it").enabled, "three cores smashed opens the head")

	# --- chapter 8: lanterns and bells ---------------------------------------------------------------
	await begin_chapter(7)
	var l8: Node = game.get("level")
	check(l8.get("nyx_ally") != null, "Nyx fights beside you in the finale if saved")
	for k in range(5):
		l8.call("light", k)
	await frames(2)
	check(bool(l8.get("boss_active")), "five lanterns wake Lethon")
	for it in l8.get("bell_its"):
		l8.call("_ring_bell", it)
	await frames(2)
	check(l8.get("lethon").hp <= 0, "three bells defeat Lethon")

	print("Campaign smoke finished with %d failure(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
