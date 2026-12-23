extends Node
## Bot that plays the two auto-run chapters through real input actions and reports how it fared.
##   godot --headless --path . res://tests/rush_bot.tscn --quit-after 20000

var game: Node
var hits := 0
var last_health := 3
var falls := 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	game = (load("res://scenes/campaign.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().physics_frame
	var list: Array = [1, 5]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			list = [int(arg.get_slice("=", 1))]
	for chapter in list:
		await _play(chapter)
	get_tree().quit()


func _play(chapter: int) -> void:
	game.call("_unlock_for_chapter", chapter)
	game.call("start_chapter", chapter)
	await get_tree().physics_frame
	game.call("_begin_play")
	hits = 0
	falls = 0
	last_health = int(game.get("health"))
	var level: Node = game.get("level")
	var gaps: Array = []
	var consts: Dictionary = level.get_script().get_script_constant_map()
	if consts.has("GAPS"):
		gaps = consts["GAPS"]
	var frames := 0
	while game.get("state") == "playing" and frames < 3600 * 2:
		_drive(level, gaps)
		await get_tree().physics_frame
		frames += 1
		var h := int(game.get("health"))
		if h < last_health:
			hits += 1
			var pl: Player = game.get("player")
			var why := ""
			for hz in level.hazards:
				if (hz.rect as Rect2).grow(14.0).intersects(pl.get_hit_rect()):
					why += " hazard@%d" % int((hz.rect as Rect2).position.x)
			for c in level.get_children():
				if c.get("striking") != null:
					why += " bolt@%d(striking=%s,t=%.2f)" % [int((c as Node2D).position.x), c.get("striking"), c.get("timer")]
			print("  why:" + why + " talk=" + str((game.get("talk_label") as Label).text) + " goat_gap=" + str(level.get("goat_gap")) + " inv=" + str(pl.invuln))
			print("  hit at x=%d y=%d on_floor=%s ducking=%s nyx=%s" % [int(pl.global_position.x), int(pl.global_position.y), pl.is_on_floor(), pl.ducking, str(level.get("nyx_state"))])
		last_health = h
		if frames % 600 == 0:
			print("  ch%d t=%ds x=%d health=%d" % [chapter + 1, frames / 60, int((game.get("player") as Node2D).global_position.x), h])
	for a in ["jump", "duck", "move_right"]:
		Input.action_release(a)
	print("chapter %d: state=%s after %.1fs, hearts lost=%d" % [chapter + 1, game.get("state"), frames / 60.0, hits])


func _drive(level: Node, gaps: Array) -> void:
	var p: Player = game.get("player")
	var x := p.global_position.x
	var want_jump := false
	var want_duck := false
	for g in gaps:
		var edge: float = (g as Vector2).x
		if edge - x > 0.0 and edge - x <= 12.0 and p.is_on_floor():
			want_jump = true
	for h in level.hazards:
		var r: Rect2 = h.rect
		var ahead := r.position.x - (x + 8.0)
		if r.position.y < 250.0:
			if ahead < 46.0 and x < r.end.x + 14.0:
				want_duck = true
		elif ahead > 0.0 and ahead <= 46.0 and p.is_on_floor():
			want_jump = true
	# Lightning telegraphs: slow down so the bolt lands ahead of us.
	var dodge := false
	for c in level.get_children():
		if c.get("striking") != null and not c.get("striking"):
			var bx: float = (c as Node2D).position.x
			if absf(bx - x) < 220.0 and bx >= x - 10.0:
				dodge = true
	if dodge:
		if Engine.get_physics_frames() % 20 == 0:
			print("    dodge x=%d vx=%d axis=%.1f" % [int(x), int(p.velocity.x), Input.get_axis("move_left", "move_right")])
		Input.action_press("move_left")
	else:
		Input.action_release("move_left")
	if want_jump:
		Input.action_press("jump")
	else:
		Input.action_release("jump")
	if want_duck:
		Input.action_press("duck")
	else:
		Input.action_release("duck")
