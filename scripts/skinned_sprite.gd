class_name SkinnedSprite
extends AnimatedSprite2D
## An AnimatedSprite2D whose SpriteFrames follow the active skin.
## group: "characters" or "enemies"; asset: e.g. "kalli", "crab".

@export var group: String = "characters"
@export var asset: String = "kalli"

const FOOT_PAD := 3.0


func _ready() -> void:
	Skins.skin_changed.connect(_on_skin_changed)
	_apply()


func setup(new_group: String, new_asset: String, anim: StringName = &"idle") -> SkinnedSprite:
	group = new_group
	asset = new_asset
	_apply()
	if sprite_frames.has_animation(anim):
		play(anim)
	return self


func _on_skin_changed(_skin: String) -> void:
	var anim := animation
	var frame_index := frame
	var was_playing := is_playing()
	_apply()
	if sprite_frames != null and sprite_frames.has_animation(anim):
		animation = anim
		frame = mini(frame_index, sprite_frames.get_frame_count(anim) - 1)
		if was_playing:
			play(anim)


func _apply() -> void:
	sprite_frames = Skins.load_frames(group, asset)
	if sprite_frames == null:
		return
	var names := sprite_frames.get_animation_names()
	var first := sprite_frames.get_frame_texture(names[0], 0)
	# Anchor the frame's bottom edge at the node origin so origin == feet.
	if first != null:
		offset = Vector2(0.0, -(first.get_height() * 0.5 - FOOT_PAD))
	centered = true
