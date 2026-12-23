class_name Interactable
extends Node2D
## Something the player can use with E. The HUD shows `label` while in range.

var level: Level
var label := "USE"
var radius := 34.0
var enabled := true
var one_shot := false
var callback := Callable()
var sprite: Sprite2D
var t := 0.0


func _ready() -> void:
	add_to_group("interactable")


func setup(lvl: Level, text: String, texture_path: String, cb: Callable) -> Interactable:
	level = lvl
	label = text
	callback = cb
	if texture_path != "":
		sprite = Sprite2D.new()
		sprite.texture = load(texture_path) as Texture2D
		sprite.position = Vector2(0.0, -16.0)
		add_child(sprite)
	return self


func _process(delta: float) -> void:
	t += delta
	if sprite != null:
		sprite.position.y = -16.0 + sin(t * 2.5) * 1.5


func in_range(p: Player) -> bool:
	return enabled and visible and p.global_position.distance_to(global_position + Vector2(0.0, -12.0)) <= radius


func activate() -> void:
	if callback.is_valid():
		callback.call(self)
	if one_shot:
		enabled = false
