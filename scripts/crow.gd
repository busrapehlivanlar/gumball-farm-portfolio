extends "res://scripts/farm_animal.gd"

enum State { WANDER, APPROACH, PECK, FLEE }
@export var speed := 40.0
@export var points: Array[Vector2] = []
@export var first_day := 1
@onready var dog = $"../Dog"
@onready var soil = $"../Soil"
@onready var crops: TileMapLayer = $"../Crops"
var state := State.WANDER
var target_index := 0
var crop: Vector2i
var wait := 2.0
var bite := 0.0
var patrol_time := 0.0

func _ready():
	add_to_group("crows")
	visible = false
	z_index = 2

func raiding() -> bool:
	return state == State.APPROACH or state == State.PECK

func claimed(cell: Vector2i) -> bool:
	for bird in get_tree().get_nodes_in_group("crows"):
		if bird != self and bird.raiding() and bird.crop == cell:
			return true
	return false

func find_crop():
	wait = 0.6
	var best := INF
	for cell in soil.markers:
		var pos := crops.map_to_local(cell)
		var distance := global_position.distance_squared_to(pos)
		if pos.x <= 208 or distance >= best or claimed(cell):
			continue
		var path: PackedVector2Array = paths.route(global_position, pos)
		if path.is_empty() or path[-1].distance_to(pos) > 12:
			continue
		best = distance
		crop = cell
	if best < INF:
		state = State.APPROACH
		wait = 14
		Sound.play("caw")
		Game.message.emit("Karga büyük tarlaya indi! Yaklaşarak kovabilirsin.")

func retreat():
	state = State.FLEE
	wait = maxf(8, 16 - Game.day)
	patrol_time = 10
	target_index = 0
	for i in points.size():
		if global_position.distance_to(points[i]) > global_position.distance_to(points[target_index]):
			target_index = i
	sprite.play("fly")
	sprite.position.y = -8
	sprite.rotation = 0
	queue_redraw()

func _physics_process(delta):
	visible = Game.level >= 3 and Game.day >= first_day
	if not visible or not Game.playing or Game.resting or points.is_empty():
		return
	wait -= delta
	if raiding() and (not soil.markers.has(crop) or (state == State.APPROACH and wait <= 0)):
		retreat()
	if state != State.FLEE:
		if sees(player, 48):
			retreat()
		elif dog.guarding() and sees(dog, 38):
			if raiding():
				dog.rescue()
			retreat()
	match state:
		State.WANDER, State.FLEE:
			patrol_time -= delta
			var arrived := global_position.distance_to(points[target_index]) < 14
			if patrol_time <= 0 or (arrived and state == State.WANDER):
				target_index = (target_index + 1) % points.size()
				patrol_time = 10
			travel(points[target_index], speed * (2.5 if state == State.FLEE else 1.0), delta)
			if wait <= 0:
				state = State.WANDER
				find_crop()
		State.APPROACH:
			var pos := crops.map_to_local(crop)
			if global_position.distance_to(pos) < 10:
				state = State.PECK
				bite = 4
				sprite.pause()
				sprite.frame = 3
			else:
				travel(pos, speed * 1.6, delta)
		State.PECK:
			bite -= delta
			var dip := absf(sin(bite * 7))
			sprite.position.y = -9 + dip * 4
			sprite.rotation = dip * (-0.35 if sprite.flip_h else 0.35)
			queue_redraw()
			if bite <= 0:
				soil.clear_crop(crop)
				soil.burst(crop, Color.GOLD)
				Game.message.emit("Karga bir ürün yedi!")
				retreat()

func _draw():
	draw_ellipse_shadow()
	if state == State.PECK:
		draw_rect(Rect2(-10, -23, 20, 5), Color("392635"))
		draw_rect(Rect2(-9, -22, 18 * bite / 4, 3), Color("ffb342") if bite > 1 else Color("ff5656"))

func draw_ellipse_shadow():
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 7, Color(0, 0, 0, 0.24))
	draw_set_transform(Vector2.ZERO)
