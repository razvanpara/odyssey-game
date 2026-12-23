class_name Fx
extends RefCounted
## Tiny visual-effect helpers (particles and expanding rings).


class Ring extends Node2D:
	var radius := 40.0
	var color := Color.WHITE
	var life := 0.4
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
		if t >= life:
			queue_free()

	func _draw() -> void:
		var k := clampf(t / life, 0.0, 1.0)
		draw_arc(Vector2.ZERO, radius * k, 0.0, TAU, 40, Color(color, 1.0 - k), 2.0)


static func ring(parent: Node, pos: Vector2, radius: float, color: Color, life: float = 0.4) -> void:
	var r := Ring.new()
	r.radius = radius
	r.color = color
	r.life = life
	r.position = pos
	r.z_index = 20
	parent.add_child(r)


static func burst(parent: Node, pos: Vector2, color: Color, count: int = 10, speed: float = 90.0) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 20
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = 0.55
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0.0, 320.0)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color = color
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
