extends Node
## Checks that the chapter 2 cart falls into a gap together with the player.

func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = (load("res://scenes/campaign.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().physics_frame
	game.call("start_chapter", 1)
	await get_tree().physics_frame
	game.call("_begin_play")
	var level: Node = game.get("level")
	var p: Player = game.get("player")
	p.auto_run = 0.0
	p.global_position = Vector2(838.0, 280.0)
	p.velocity = Vector2.ZERO
	var cart: Node2D = level.get("cart")
	var lowest := 0.0
	var ok := false
	for i in range(18):
		await get_tree().physics_frame
		lowest = maxf(lowest, cart.global_position.y)
		if cart.global_position.y > 300.0 and absf(cart.global_position.y - p.global_position.y) < 10.0:
			ok = true
	print("cart lowest y=%.0f player y=%.0f cart_follows=%s" % [lowest, p.global_position.y, ok])
	get_tree().quit()
