class_name Level
extends Node2D
## Base class for the eight chapters. Subclasses override build() and tick().
## Coordinates are in a 640x360 world (the camera zooms 2x onto the 1280x720 window).

const TS := 32
const GROUND_Y := 288.0
const TILES_TEX := preload("res://tiles/tiles.png")
const TILESET := preload("res://tiles/tileset.tres")
const GRASS := Vector2i(0, 0)
const DIRT := Vector2i(1, 0)
const DOCK := Vector2i(2, 0)
const STONE := Vector2i(3, 0)
const SAND := Vector2i(0, 1)
const MARSH := Vector2i(1, 1)
const MARBLE := Vector2i(2, 1)
const BRONZE := Vector2i(3, 1)

var game: Node
var player: Player
var bounds := Rect2(0.0, 0.0, 1280.0, 360.0)
var spawn := Vector2(48.0, GROUND_Y)
var background := "res://backgrounds/01_harbor.png"
var terrain: TileMapLayer
var water: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var hidden_nodes: Array[Node] = []
var auto_run := 0.0
var rush := false


class WaterView extends Node2D:
	var rect := Rect2()
	var harmful := false
	var bog := false
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var fill := Color(0.45, 0.7, 0.25, 0.55) if bog else Color(0.16, 0.5, 0.78, 0.42)
		draw_rect(rect, fill)
		var pts := PackedVector2Array()
		var x := rect.position.x
		while x <= rect.end.x:
			pts.append(Vector2(x, rect.position.y + sin(x * 0.09 + t * 2.2) * 1.6))
			x += 6.0
		pts.append(Vector2(rect.end.x, rect.position.y))
		if pts.size() > 1:
			draw_polyline(pts, Color(0.85, 0.95, 1.0, 0.8) if not bog else Color(0.8, 0.95, 0.4, 0.9), 1.5)


func _init() -> void:
	terrain = TileMapLayer.new()
	terrain.tile_set = TILESET
	terrain.name = "Terrain"
	add_child(terrain)


func build() -> void:
	pass


func tick(_delta: float) -> void:
	pass


## Called once the intro card closes and the player gains control.
func begin() -> void:
	pass


func on_eye() -> void:
	pass


func on_siren() -> void:
	pass


## Called by the game whenever Kalli loses a heart.
func on_player_hurt() -> void:
	pass


func on_respawn() -> void:
	pass


func _physics_process(delta: float) -> void:
	if player == null or game.state != "playing":
		return
	var prect := player.get_hit_rect()
	for h in hazards:
		if h.rect.intersects(prect):
			player.hurt(h.rect.get_center().x, int(h.damage))
	for z in zones:
		if z.done:
			continue
		if z.rect.intersects(prect):
			if z.once:
				z.done = true
			(z.cb as Callable).call()
	player.global_position.x = clampf(player.global_position.x, bounds.position.x + 10.0, bounds.end.x - 10.0)
	var feet := water_at(player.global_position + Vector2(0.0, -4.0))
	if not feet.is_empty() and feet.harmful:
		game.fall_respawn("The bog swallows you.")
	if player.global_position.y > bounds.end.y + 70.0:
		game.fall_respawn("You fell.")
	tick(delta)


# ---- terrain -------------------------------------------------------------

func fill(tx0: int, ty0: int, tx1: int, ty1: int, atlas: Vector2i) -> void:
	for y in range(ty0, ty1):
		for x in range(tx0, tx1):
			terrain.set_cell(Vector2i(x, y), 0, atlas)


func ground(x0: float, x1: float, top_y: float, top_tile: Vector2i, fill_tile: Vector2i, bottom_y: float = 384.0) -> void:
	var tx0 := int(floorf(x0 / TS))
	var tx1 := int(ceilf(x1 / TS))
	var ty0 := int(floorf(top_y / TS))
	var ty1 := int(ceilf(bottom_y / TS))
	fill(tx0, ty0, tx1, ty0 + 1, top_tile)
	if ty1 > ty0 + 1:
		fill(tx0, ty0 + 1, tx1, ty1, fill_tile)


func erase_rect(rect: Rect2) -> void:
	for y in range(int(floorf(rect.position.y / TS)), int(ceilf(rect.end.y / TS))):
		for x in range(int(floorf(rect.position.x / TS)), int(ceilf(rect.end.x / TS))):
			terrain.erase_cell(Vector2i(x, y))


func plank(x: float, y: float, w: float, atlas: Vector2i = DOCK) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = Vector2(x, y)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, 12.0)
	shape.shape = rect
	shape.position = Vector2(w * 0.5, 6.0)
	shape.one_way_collision = true
	body.add_child(shape)
	for i in range(int(ceilf(w / TS))):
		var s := Sprite2D.new()
		s.texture = TILES_TEX
		s.region_enabled = true
		s.region_rect = Rect2(atlas.x * 32, atlas.y * 32, minf(32.0, w - i * 32.0), 14)
		s.centered = false
		s.position = Vector2(i * 32.0, 0.0)
		body.add_child(s)
	add_child(body)
	return body


func mover(from_pos: Vector2, to_pos: Vector2, w: float, speed: float, atlas: Vector2i = BRONZE) -> MovingPlatform:
	var m := MovingPlatform.new()
	m.from_pos = from_pos
	m.to_pos = to_pos
	m.speed = speed
	m.position = from_pos
	m.build(atlas, w)
	add_child(m)
	return m


# ---- water, hazards, zones ----------------------------------------------

func add_water(rect: Rect2, harmful: bool = false, bog: bool = false) -> void:
	water.append({"rect": rect, "harmful": harmful})
	var view := WaterView.new()
	view.rect = rect
	view.harmful = harmful
	view.bog = bog
	view.z_index = 6
	add_child(view)


func water_at(point: Vector2) -> Dictionary:
	for w in water:
		if (w.rect as Rect2).has_point(point):
			return w
	return {}


func add_hazard(rect: Rect2, dmg: int = 1) -> Dictionary:
	var h := {"rect": rect, "damage": dmg}
	hazards.append(h)
	return h


func add_zone(rect: Rect2, cb: Callable, once: bool = true) -> void:
	zones.append({"rect": rect, "cb": cb, "once": once, "done": false})


func in_climbable(_point: Vector2) -> bool:
	return false


## Obstacles for the auto-run chapters. "low" must be jumped, "high" must be ducked.
class ObstacleView extends Node2D:
	var kind := "low"
	var look := "rock"

	func _draw() -> void:
		if kind == "high":
			# A log hanging from two ropes; duck beneath it.
			var wood := Color("#7a5230") if look == "branch" else Color("#5a4636")
			var dark := Color("#3f2a16")
			draw_line(Vector2(-14.0, -300.0), Vector2(-14.0, -50.0), Color("#b59a6a"), 2.0)
			draw_line(Vector2(14.0, -300.0), Vector2(14.0, -50.0), Color("#b59a6a"), 2.0)
			draw_rect(Rect2(-22.0, -52.0, 44.0, 24.0), wood)
			draw_rect(Rect2(-22.0, -52.0, 44.0, 24.0), dark, false, 2.0)
			draw_circle(Vector2(-22.0, -40.0), 12.0, dark)
			draw_circle(Vector2(-22.0, -40.0), 9.0, Color("#c79a5e"))
			draw_circle(Vector2(22.0, -40.0), 12.0, dark)
			draw_circle(Vector2(22.0, -40.0), 9.0, Color("#c79a5e"))
			draw_line(Vector2(-12.0, -44.0), Vector2(10.0, -44.0), dark, 1.5)
			draw_line(Vector2(-8.0, -36.0), Vector2(14.0, -36.0), dark, 1.5)
			if look == "branch":
				for lx in [-30.0, -22.0, 24.0, 32.0]:
					draw_circle(Vector2(lx, -56.0), 6.0, Color("#3f7a3a"))
		else:
			if look == "rock":
				draw_colored_polygon(PackedVector2Array([Vector2(-17, 0), Vector2(-13, -20), Vector2(-2, -28), Vector2(11, -22), Vector2(17, 0)]), Color("#7d7a86"))
				draw_colored_polygon(PackedVector2Array([Vector2(-13, -20), Vector2(-2, -28), Vector2(2, -14), Vector2(-8, -8)]), Color("#9c99a6"))
				draw_line(Vector2(5.0, -20.0), Vector2(8.0, -6.0), Color("#4a4850"), 2.0)
			else:
				draw_rect(Rect2(-17.0, -10.0, 34.0, 10.0), Color("#6b4a2c"))
				draw_line(Vector2(-12.0, -10.0), Vector2(-4.0, -30.0), Color("#8a6238"), 5.0)
				draw_line(Vector2(6.0, -10.0), Vector2(14.0, -26.0), Color("#8a6238"), 5.0)
				draw_line(Vector2(-4.0, -30.0), Vector2(-4.0, -34.0), Color("#c9b27a"), 2.0)


func add_obstacle(kind: String, x: float, look: String = "rock") -> void:
	var v := ObstacleView.new()
	v.kind = kind
	v.look = look
	v.position = Vector2(x, GROUND_Y)
	v.z_index = 2
	add_child(v)
	if kind == "high":
		add_hazard(Rect2(x - 20.0, 238.0, 40.0, 24.0))
	else:
		add_hazard(Rect2(x - 12.0, GROUND_Y - 24.0, 24.0, 24.0))


# ---- spawning ------------------------------------------------------------

func add_actor(group: String, asset: String, pos: Vector2, cfg: Dictionary = {}) -> Actor:
	var a := Actor.new()
	a.setup(self, group, asset, cfg)
	a.position = pos
	add_child(a)
	return a


func add_pickup(kind: String, texture_path: String, pos: Vector2, cb: Callable = Callable()) -> Pickup:
	var p := Pickup.new()
	p.setup(self, kind, texture_path, cb)
	p.position = pos
	add_child(p)
	return p


func add_heart(pos: Vector2) -> Pickup:
	return add_pickup("heart", "res://items/heart.png", pos, func(_p: Pickup) -> void: game.heal(1))


func add_interactable(text: String, texture_path: String, pos: Vector2, cb: Callable) -> Interactable:
	var i := Interactable.new()
	i.setup(self, text, texture_path, cb)
	i.position = pos
	add_child(i)
	return i


func add_crate(pos: Vector2) -> Crate:
	var c := Crate.new()
	c.level = self
	c.position = pos
	add_child(c)
	return c


func add_npc(group: String, asset: String, pos: Vector2, anim: StringName = &"idle", scale_factor: float = 1.0, tint: Color = Color.WHITE, flip: bool = false) -> SkinnedSprite:
	var s := SkinnedSprite.new()
	s.position = pos
	add_child(s)
	s.setup(group, asset, anim)
	s.scale = Vector2.ONE * scale_factor
	s.modulate = tint
	s.flip_h = flip
	return s


func add_hidden(node: Node2D) -> void:
	hidden_nodes.append(node)
	node.visible = false
	if node is CollisionObject2D:
		(node as CollisionObject2D).collision_layer = 0


func reveal_hidden(on: bool) -> void:
	for n in hidden_nodes:
		if not is_instance_valid(n):
			continue
		(n as Node2D).visible = on
		if n is CollisionObject2D:
			(n as CollisionObject2D).collision_layer = 1 if on else 0
		if n.has_method("set_revealed"):
			n.call("set_revealed", on)


func solid_block(rect: Rect2, atlas: Vector2i = MARBLE) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.position
	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = rect.size
	shape.shape = rs
	shape.position = rect.size * 0.5
	body.add_child(shape)
	for ty in range(int(ceilf(rect.size.y / TS))):
		for tx in range(int(ceilf(rect.size.x / TS))):
			var s := Sprite2D.new()
			s.texture = TILES_TEX
			s.region_enabled = true
			var w := minf(32.0, rect.size.x - tx * 32.0)
			var h := minf(32.0, rect.size.y - ty * 32.0)
			s.region_rect = Rect2(atlas.x * 32, atlas.y * 32, w, h)
			s.centered = false
			s.position = Vector2(tx * 32.0, ty * 32.0)
			body.add_child(s)
	add_child(body)
	return body
