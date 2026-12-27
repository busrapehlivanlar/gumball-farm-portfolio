extends CharacterBody2D

@onready var paths = $"../FarmPaths"
@onready var player: Node2D = $"../Player"
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sight: RayCast2D = $Sight
var route := PackedVector2Array()
var refresh := 0.0
var destination := Vector2.INF

func sees(body: Node2D, radius: float) -> bool:
	if global_position.distance_to(body.global_position) > radius:
		return false
	sight.target_position = to_local(body.global_position)
	sight.force_raycast_update()
	return not sight.is_colliding() or sight.get_collider() == body

func travel(target: Vector2, speed: float, delta: float) -> bool:
	refresh -= delta
	if refresh <= 0 or destination.distance_to(target) > 20:
		destination = target
		route = paths.route(global_position, target)
		refresh = 0.35
	if route.is_empty():
		return false
	var step := global_position.move_toward(route[0], speed * delta)
	if step.x != global_position.x:
		sprite.flip_h = step.x < global_position.x
	global_position = step
	if step == route[0]:
		route.remove_at(0)
	return true
