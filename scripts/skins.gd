extends CanvasLayer
## Autoload "Skins": owns the active skin and the always-on-top toggle button.
## Every SkinnedSprite listens to skin_changed, so swapping is instant at any time.

signal skin_changed(skin: String)

const SKINS: Array[String] = ["animals", "humans"]
const SETTINGS_PATH := "user://settings.cfg"

var current: String = "animals"
var _button: Button


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		var saved := str(cfg.get_value("skin", "current", current))
		if saved in SKINS:
			current = saved
	_button = Button.new()
	_button.name = "SkinToggle"
	_button.focus_mode = Control.FOCUS_NONE
	_button.custom_minimum_size = Vector2(200.0, 32.0)
	_button.anchor_left = 1.0
	_button.anchor_right = 1.0
	_button.offset_left = -212.0
	_button.offset_right = -12.0
	_button.offset_top = 8.0
	_button.offset_bottom = 40.0
	_button.add_theme_font_size_override("font_size", 15)
	_button.pressed.connect(toggle)
	add_child(_button)
	_refresh_label()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_TAB:
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	set_skin(SKINS[(SKINS.find(current) + 1) % SKINS.size()])


func set_skin(skin: String) -> void:
	if skin == current or not skin in SKINS:
		return
	current = skin
	var cfg := ConfigFile.new()
	cfg.set_value("skin", "current", current)
	cfg.save(SETTINGS_PATH)
	_refresh_label()
	skin_changed.emit(current)


func frames_path(group: String, asset: String, skin: String = "") -> String:
	return "res://skins/%s/%s/%s_frames.tres" % [skin if skin != "" else current, group, asset]


func load_frames(group: String, asset: String) -> SpriteFrames:
	return load(frames_path(group, asset)) as SpriteFrames


func _refresh_label() -> void:
	_button.text = "SKIN: %s   [TAB]" % current.to_upper()
