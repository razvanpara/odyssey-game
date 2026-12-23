class_name Inputs
extends RefCounted
## Registers every gameplay action at runtime so bindings live in one readable place.

const BINDINGS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"duck": [KEY_S, KEY_DOWN],
	"jump": [KEY_SPACE, KEY_W, KEY_UP],
	"strike": [KEY_X, KEY_J],
	"net": [KEY_C],
	"interact": [KEY_E],
	"siren": [KEY_V],
	"eye": [KEY_F],
	"grip": [KEY_G],
	"confirm": [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE],
	"answer_1": [KEY_1],
	"answer_2": [KEY_2],
	"answer_3": [KEY_3],
	"skip_chapter": [KEY_F10],
}


static func setup() -> void:
	for action: String in BINDINGS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action)
		for keycode: int in BINDINGS[action]:
			var ev := InputEventKey.new()
			ev.keycode = keycode as Key
			InputMap.action_add_event(action, ev)
