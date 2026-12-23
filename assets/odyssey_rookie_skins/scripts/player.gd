extends CharacterBody2D

const SPEED := 160.0
const JUMP := -310.0
const GRAVITY := 750.0

@onready var sprite: AnimatedSprite2D = $Sprite
var attacking := false

func _ready() -> void:
	sprite.animation_finished.connect(func(): attacking = false)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	if event.keycode in [KEY_SPACE, KEY_UP, KEY_W] and is_on_floor():
		velocity.y = JUMP
	elif event.keycode in [KEY_X, KEY_J]:
		attacking = true
		sprite.play("attack")

func _physics_process(delta: float) -> void:
	var dir := 0.0
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		dir -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		dir += 1.0
	velocity.x = dir * SPEED
	velocity.y += GRAVITY * delta
	move_and_slide()
	if dir != 0.0:
		sprite.flip_h = dir < 0.0
	if not attacking:
		if not is_on_floor():
			sprite.play("jump")
		else:
			sprite.play("run" if dir != 0.0 else "idle")
