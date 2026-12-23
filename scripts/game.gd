extends Node2D
## Campaign controller: title/intro/complete/ending screens, HUD, camera, progress.

const CHAPTERS: Array[Dictionary] = [
	{"title": "HARBOR TRIALS", "setting": "Kalli's fishing village, at sunrise", "reward": "", "script": "res://scripts/levels/level_1_harbor.gd"},
	{"title": "GOAT STAMPEDE", "setting": "A steep mountain road of cliffs and rope bridges", "reward": "", "script": "res://scripts/levels/level_2_goats.gd"},
	{"title": "THE SINGING MARSH", "setting": "Misty reeds, sunken temples and lily pads", "reward": "Reward: SIREN VOICE", "script": "res://scripts/levels/level_3_marsh.gd"},
	{"title": "THE SPHINX'S MARKET", "setting": "A crowded hillside town of awnings, rooftops and alleys", "reward": "Reward: CAT'S EYE", "script": "res://scripts/levels/level_4_market.gd"},
	{"title": "THE KRAKEN'S INN", "setting": "A rickety tavern on stilts during high tide", "reward": "Reward: KRAKEN'S GRIP", "script": "res://scripts/levels/level_5_inn.gd"},
	{"title": "STORM RUN", "setting": "Open sea under a purple sky", "reward": "", "script": "res://scripts/levels/level_6_storm.gd"},
	{"title": "THE CLOCKWORK COLOSSUS", "setting": "A bronze bull the size of a hill, walking across the island", "reward": "", "script": "res://scripts/levels/level_7_colossus.gd"},
	{"title": "THE MOON'S EDGE", "setting": "Floating ruins under a huge full moon", "reward": "", "script": "res://scripts/levels/level_8_moon.gd"},
]
const ABILITY_ORDER: Array[String] = ["net", "swim", "siren", "eye", "grip"]
const ABILITY_LABEL := {"net": "NET", "swim": "SWIM", "siren": "VOICE", "eye": "CAT'S EYE", "grip": "GRIP"}
const BACKDROPS := [
	"res://backgrounds/01_harbor.png", "res://backgrounds/02_goat_road.png", "res://backgrounds/03_marsh.png",
	"res://backgrounds/04_market.png", "res://backgrounds/05_kraken_inn.png", "res://backgrounds/06_storm.png",
	"res://backgrounds/07_colossus.png", "res://backgrounds/08_moon_edge.png",
]

var state := "title"           # title | intro | playing | riddle | complete | ending
var chapter := 0
var health := 3
var max_health := 3
var abilities := {"net": true, "swim": true, "siren": false, "eye": false, "grip": false}
var saved_nyx := false
var got_shell := false
var got_pearl := false
var deeds: Array[String] = []
var level: Level
var player: Player
var camera: Camera2D
var world: Node2D
var checkpoint := Vector2.ZERO
var eye_t := 0.0
var shake_amp := 0.0
var hearts_hidden := false
var intro_t := 0.0
var talk_t := 0.0
var riddle_cb := Callable()
var riddle_correct := 0
var complete_message := ""

var backdrop_layer: CanvasLayer
var backdrop: Sprite2D
var hud: CanvasLayer
var hearts_box: HBoxContainer
var chapter_label: Label
var objective_label: Label
var extra_label: Label
var ability_label: RichTextLabel
var prompt_label: Label
var talk_panel: ColorRect
var talk_label: Label
var card: ColorRect
var card_title: Label
var card_body: Label
var card_prompt: Label
var riddle_panel: ColorRect
var riddle_q: Label
var riddle_buttons: Array[Button] = []
var fade: ColorRect
var heart_tex: Texture2D = preload("res://items/heart.png")


func _ready() -> void:
	Inputs.setup()
	_build_camera()
	_build_hud()
	world = Node2D.new()
	world.name = "World"
	add_child(world)
	var start := -1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--chapter="):
			start = clampi(int(arg.get_slice("=", 1)) - 1, 0, CHAPTERS.size() - 1)
	if start >= 0:
		_unlock_for_chapter(start)
		start_chapter(start)
	else:
		_show_card("ODYSSEY ROOKIE", "A small legend starts at the edge of the sea.\n\nKalli is a fisher's kid with a new, very strong oar.\nMethuselos has a tortoise's patience and a trainer's temper.\nEight chapters. One island. Press TAB at any time to swap skins.", "ENTER  BEGIN")
		_update_hud()


func _unlock_for_chapter(index: int) -> void:
	abilities["siren"] = index >= 3
	abilities["eye"] = index >= 4
	abilities["grip"] = index >= 5
	if index >= 7:
		saved_nyx = true


# ---- frame loop ----------------------------------------------------------

func _process(delta: float) -> void:
	match state:
		"title", "complete", "ending":
			if Input.is_action_just_pressed("confirm"):
				_on_card_confirm()
		"intro":
			intro_t -= delta
			if intro_t <= 0.0 or Input.is_action_just_pressed("confirm"):
				_begin_play()
		"riddle":
			for i in range(3):
				if Input.is_action_just_pressed("answer_%d" % (i + 1)):
					_answer(i + 1)
	if state == "playing":
		if eye_t > 0.0:
			eye_t = maxf(0.0, eye_t - delta)
			if eye_t <= 0.0 and level != null:
				level.reveal_hidden(false)
		_update_prompt()
	talk_t = maxf(0.0, talk_t - delta)
	talk_panel.visible = talk_t > 0.0
	_update_camera(delta)
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("skip_chapter") and OS.is_debug_build() and state == "playing":
		complete_level("(debug) chapter skipped", true)


func _update_camera(delta: float) -> void:
	if player == null or level == null or not is_instance_valid(player):
		return
	var lead := 70.0 if level.rush else 0.0
	var target := player.global_position + Vector2(lead, -34.0)
	var half := Vector2(320.0, 180.0)
	target.x = clampf(target.x, level.bounds.position.x + half.x, maxf(level.bounds.position.x + half.x, level.bounds.end.x - half.x))
	target.y = clampf(target.y, level.bounds.position.y + half.y, maxf(level.bounds.position.y + half.y, level.bounds.end.y - half.y))
	camera.global_position = camera.global_position.lerp(target, clampf(delta * 7.0, 0.0, 1.0))
	shake_amp = move_toward(shake_amp, 0.0, delta * 14.0)
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_amp
	if backdrop != null:
		var span := maxf(1.0, level.bounds.size.x - 640.0)
		var t := clampf((camera.global_position.x - 320.0 - level.bounds.position.x) / span, 0.0, 1.0)
		backdrop.position = Vector2(-70.0 - (t - 0.5) * 100.0, -40.0)


func _build_camera() -> void:
	camera = Camera2D.new()
	camera.zoom = Vector2(2.0, 2.0)
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()
	backdrop_layer = CanvasLayer.new()
	backdrop_layer.layer = -10
	add_child(backdrop_layer)
	backdrop = Sprite2D.new()
	backdrop.centered = false
	backdrop.scale = Vector2(2.2, 2.2)
	backdrop_layer.add_child(backdrop)


func shake(amount: float) -> void:
	shake_amp = maxf(shake_amp, amount)


# ---- chapters ------------------------------------------------------------

func start_chapter(index: int) -> void:
	chapter = index
	health = max_health
	hearts_hidden = false
	eye_t = 0.0
	if level != null:
		level.queue_free()
		level = null
	if player != null and is_instance_valid(player):
		player.queue_free()
		player = null
	backdrop.texture = load(BACKDROPS[index]) as Texture2D
	level = (load(CHAPTERS[index].script) as GDScript).new() as Level
	level.game = self
	world.add_child(level)
	player = Player.new()
	player.game = self
	player.level = level
	level.player = player
	level.build()
	player.position = level.spawn
	player.auto_run = level.auto_run
	level.add_child(player)
	player.z_index = 3
	checkpoint = level.spawn
	camera.limit_left = int(level.bounds.position.x)
	camera.limit_right = int(level.bounds.end.x)
	camera.limit_top = int(level.bounds.position.y)
	camera.limit_bottom = int(level.bounds.end.y)
	camera.global_position = player.global_position
	player.locked = true
	state = "intro"
	intro_t = 2.6
	var c: Dictionary = CHAPTERS[index]
	_show_card("%d / 8   %s" % [index + 1, c.title], str(c.setting), str(c.reward))
	card_prompt.text = "ENTER  SKIP"
	fade_in()


func _begin_play() -> void:
	state = "playing"
	_hide_card()
	player.locked = false
	level.begin()


func complete_level(message: String, _skip: bool = false) -> void:
	if state != "playing":
		return
	state = "complete"
	complete_message = message
	player.locked = true
	var last := chapter == CHAPTERS.size() - 1
	var title := "LETHON DEFEATED" if last else "CHAPTER COMPLETE"
	_show_card(title, "%s\n\n%s" % [CHAPTERS[chapter].title, message], "ENTER  SEE THE ENDING" if last else "ENTER  CONTINUE")


func _on_card_confirm() -> void:
	match state:
		"title":
			start_chapter(0)
		"complete":
			if chapter == CHAPTERS.size() - 1:
				_show_ending()
			else:
				start_chapter(chapter + 1)
		"ending":
			abilities = {"net": true, "swim": true, "siren": false, "eye": false, "grip": false}
			saved_nyx = false
			got_shell = false
			got_pearl = false
			max_health = 3
			deeds.clear()
			start_chapter(0)


func _show_ending() -> void:
	state = "ending"
	var text := "Kalli is offered a place among the legends.\nMethuselos finally remembers one hero's name: hers."
	if saved_nyx:
		text = "Kalli is offered a place among the legends, and she shares it with Nyx.\nMethuselos finally remembers one hero's name: hers."
	if got_shell:
		text += "\n\nThe golden shell from under the third dock hangs above the hearth."
	_show_card("A NAME REMEMBERED", text, "ENTER  SAIL AGAIN")


func fade_in() -> void:
	fade.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.5)


# ---- abilities & health --------------------------------------------------

func has_ability(name: String) -> bool:
	return bool(abilities.get(name, false))


func unlock(name: String, message: String) -> void:
	abilities[name] = true
	say("", message, 6.0)
	_update_hud()


func activate_eye() -> void:
	eye_t = 4.0
	level.reveal_hidden(true)
	Fx.ring(level, player.global_position + Vector2(0.0, -24.0), 160.0, Color("#ffe27a"), 0.6)
	level.on_eye()


func on_siren() -> void:
	if level != null:
		level.on_siren()


func damage_player(amount: int) -> void:
	health -= amount
	shake(3.0)
	level.on_player_hurt()
	if health <= 0:
		health = max_health
		say("Methuselos", "Easy, easy. Patch up and try again.", 3.0)
		respawn_player()


func heal(amount: int) -> void:
	health = mini(max_health, health + amount)


func respawn_player() -> void:
	player.global_position = checkpoint
	player.velocity = Vector2.ZERO
	player.invuln = 1.5
	level.on_respawn()


func fall_respawn(message: String) -> void:
	if state != "playing":
		return
	say("", message, 2.0)
	health -= 1
	shake(3.0)
	if health <= 0:
		health = max_health
	respawn_player()


func set_checkpoint(pos: Vector2) -> void:
	checkpoint = pos


func add_deed(text: String) -> void:
	deeds.append(text)


# ---- interaction ---------------------------------------------------------

func _nearest_interactable() -> Interactable:
	var best: Interactable = null
	var best_d := 1.0e9
	for node in get_tree().get_nodes_in_group("interactable"):
		var it := node as Interactable
		if it != null and is_instance_valid(it) and it.in_range(player):
			var d := player.global_position.distance_to(it.global_position)
			if d < best_d:
				best = it
				best_d = d
	return best


func try_interact() -> void:
	if state != "playing":
		return
	var it := _nearest_interactable()
	if it != null:
		it.activate()


func _update_prompt() -> void:
	if player == null or not is_instance_valid(player):
		prompt_label.text = ""
		return
	var it := _nearest_interactable()
	prompt_label.text = "[E]  %s" % it.label if it != null else ""


# ---- riddles / dialogue --------------------------------------------------

func ask(question: String, choices: Array, correct: int, cb: Callable) -> void:
	state = "riddle"
	player.locked = true
	riddle_correct = correct
	riddle_cb = cb
	riddle_q.text = question
	for i in range(3):
		riddle_buttons[i].text = "%d    %s" % [i + 1, str(choices[i])]
	riddle_panel.visible = true


func _answer(choice: int) -> void:
	if state != "riddle":
		return
	riddle_panel.visible = false
	state = "playing"
	player.locked = false
	if riddle_cb.is_valid():
		riddle_cb.call(choice == riddle_correct, choice)


func say(speaker: String, text: String, seconds: float = 4.0) -> void:
	talk_label.text = ("%s:  %s" % [speaker, text]) if speaker != "" else text
	talk_t = seconds


func set_objective(text: String) -> void:
	objective_label.text = text


func set_extra(text: String) -> void:
	extra_label.text = text


# ---- HUD -----------------------------------------------------------------

func _label(size: int, color: Color = Color("#fff0cf")) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.06, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	return l


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 10
	add_child(hud)
	var top := ColorRect.new()
	top.color = Color(0.05, 0.09, 0.12, 0.7)
	top.size = Vector2(1280.0, 92.0)
	hud.add_child(top)
	hearts_box = HBoxContainer.new()
	hearts_box.position = Vector2(20.0, 10.0)
	hearts_box.add_theme_constant_override("separation", 2)
	hud.add_child(hearts_box)
	chapter_label = _label(20)
	chapter_label.position = Vector2(20.0, 44.0)
	hud.add_child(chapter_label)
	objective_label = _label(15, Color("#d3e2d7"))
	objective_label.position = Vector2(20.0, 68.0)
	hud.add_child(objective_label)
	extra_label = _label(20, Color("#f3c977"))
	extra_label.position = Vector2(380.0, 12.0)
	extra_label.size = Vector2(520.0, 30.0)
	extra_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(extra_label)
	ability_label = RichTextLabel.new()
	ability_label.bbcode_enabled = true
	ability_label.fit_content = true
	ability_label.scroll_active = false
	ability_label.position = Vector2(700.0, 52.0)
	ability_label.size = Vector2(570.0, 28.0)
	ability_label.add_theme_font_size_override("normal_font_size", 15)
	ability_label.add_theme_font_size_override("bold_font_size", 15)
	hud.add_child(ability_label)
	prompt_label = _label(20, Color("#ffe08a"))
	prompt_label.position = Vector2(340.0, 560.0)
	prompt_label.size = Vector2(600.0, 30.0)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(prompt_label)
	talk_panel = ColorRect.new()
	talk_panel.color = Color(0.05, 0.09, 0.12, 0.85)
	talk_panel.position = Vector2(100.0, 610.0)
	talk_panel.size = Vector2(1080.0, 84.0)
	talk_panel.visible = false
	hud.add_child(talk_panel)
	talk_label = _label(18)
	talk_label.position = Vector2(16.0, 8.0)
	talk_label.size = Vector2(1048.0, 68.0)
	talk_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	talk_panel.add_child(talk_label)
	_build_riddle_panel()
	card = ColorRect.new()
	card.color = Color(0.02, 0.05, 0.07, 0.86)
	card.size = Vector2(1280.0, 720.0)
	hud.add_child(card)
	var plate := ColorRect.new()
	plate.color = Color(0.11, 0.16, 0.17, 0.97)
	plate.position = Vector2(160.0, 180.0)
	plate.size = Vector2(960.0, 360.0)
	card.add_child(plate)
	var accent := ColorRect.new()
	accent.color = Color("#e5ad59")
	accent.position = Vector2(160.0, 180.0)
	accent.size = Vector2(9.0, 360.0)
	card.add_child(accent)
	card_title = _label(42)
	card_title.position = Vector2(200.0, 208.0)
	card_title.size = Vector2(880.0, 60.0)
	card.add_child(card_title)
	card_body = _label(20, Color("#d4dfd5"))
	card_body.position = Vector2(202.0, 290.0)
	card_body.size = Vector2(880.0, 190.0)
	card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(card_body)
	card_prompt = _label(18, Color("#f3c977"))
	card_prompt.position = Vector2(202.0, 490.0)
	card_prompt.size = Vector2(880.0, 30.0)
	card.add_child(card_prompt)
	fade = ColorRect.new()
	fade.color = Color(0.0, 0.0, 0.0, 0.0)
	fade.size = Vector2(1280.0, 720.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fade)


func _build_riddle_panel() -> void:
	riddle_panel = ColorRect.new()
	riddle_panel.color = Color(0.05, 0.09, 0.12, 0.94)
	riddle_panel.position = Vector2(240.0, 200.0)
	riddle_panel.size = Vector2(800.0, 300.0)
	riddle_panel.visible = false
	hud.add_child(riddle_panel)
	riddle_q = _label(22)
	riddle_q.position = Vector2(24.0, 20.0)
	riddle_q.size = Vector2(752.0, 100.0)
	riddle_q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	riddle_panel.add_child(riddle_q)
	for i in range(3):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(24.0, 130.0 + i * 52.0)
		b.size = Vector2(752.0, 44.0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(_answer.bind(i + 1))
		riddle_panel.add_child(b)
		riddle_buttons.append(b)


func _show_card(title: String, body: String, prompt: String) -> void:
	card.visible = true
	card_title.text = title
	card_body.text = body
	card_prompt.text = prompt


func _hide_card() -> void:
	card.visible = false


func _update_hud() -> void:
	if hearts_box == null:
		return
	var shown := hearts_box.get_child_count()
	if shown != max_health:
		for c in hearts_box.get_children():
			c.queue_free()
		for i in range(max_health):
			var tr := TextureRect.new()
			tr.texture = heart_tex
			tr.custom_minimum_size = Vector2(32.0, 32.0)
			tr.stretch_mode = TextureRect.STRETCH_KEEP
			hearts_box.add_child(tr)
	for i in range(hearts_box.get_child_count()):
		var node := hearts_box.get_child(i) as TextureRect
		if node == null or node.is_queued_for_deletion():
			continue
		node.visible = not hearts_hidden
		node.modulate = Color.WHITE if i < health else Color(0.25, 0.25, 0.3, 0.7)
	if state == "title":
		chapter_label.text = "ODYSSEY ROOKIE"
		objective_label.text = "A / D move   SPACE jump   S duck / dive   X oar   C net   E use"
	else:
		chapter_label.text = "%d / 8   %s%s" % [chapter + 1, CHAPTERS[chapter].title, "     HEARTS  ?  ?  ?" if hearts_hidden else ""]
	var parts: Array[String] = []
	for key in ABILITY_ORDER:
		var label: String = ABILITY_LABEL[key]
		parts.append(("[color=#f3c977]%s[/color]" % label) if has_ability(key) else ("[color=#5d6b70]%s[/color]" % label))
	ability_label.text = "[right]%s[/right]" % "   ".join(parts)
