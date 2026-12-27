extends Node2D

# İki tür de aynı geçiş haritasını kullanır. Hareketli karakterler yolu kapatmaz.
@onready var ground: TileMapLayer = $"../Ground"
var grid := AStarGrid2D.new()
var rebuild_in := 3
var gate_open := false

func _ready():
	add_to_group("farm_paths")
	grid.region = ground.get_used_rect()
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	Game.day_started.connect(invalidate)

func invalidate():
	rebuild_in = 3

func _physics_process(_delta):
	# Kapı ve ağaç çarpışmaları fizik sunucusunda sonraki karelerde güncellenir.
	if gate_open != (Game.level >= 3):
		gate_open = Game.level >= 3
		invalidate()
	if rebuild_in == 0:
		return
	rebuild_in -= 1
	if rebuild_in > 0:
		return
	var query := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(13, 13)
	query.shape = shape
	query.collision_mask = 1
	query.exclude = [$"../Player".get_rid(), $"../Dog".get_rid()]
	var space := get_world_2d().direct_space_state
	grid.fill_solid_region(grid.region)
	for cell in ground.get_used_cells():
		query.transform = Transform2D(0, ground.map_to_local(cell))
		grid.set_point_solid(cell, not space.intersect_shape(query, 1).is_empty())

func nearest(pos: Vector2) -> Vector2i:
	var cell := ground.local_to_map(pos)
	var best := cell
	var distance := INF
	for x in range(cell.x - 2, cell.x + 3):
		for y in range(cell.y - 2, cell.y + 3):
			var candidate := Vector2i(x, y)
			if grid.is_in_boundsv(candidate) and not grid.is_point_solid(candidate):
				var d := pos.distance_squared_to(ground.map_to_local(candidate))
				if d < distance:
					distance = d
					best = candidate
	return best

func route(start: Vector2, end: Vector2) -> PackedVector2Array:
	if rebuild_in > 0:
		return PackedVector2Array()
	var a := nearest(start)
	var b := nearest(end)
	var result := PackedVector2Array()
	if not grid.is_in_boundsv(a) or not grid.is_in_boundsv(b):
		return result
	var cells := grid.get_id_path(a, b, true)
	for i in range(1 if cells.size() > 1 else 0, cells.size()):
		result.append(ground.map_to_local(cells[i]))
	return result
