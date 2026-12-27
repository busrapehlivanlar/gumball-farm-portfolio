extends CharacterBody2D

@export var speed := 200.0
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
var facing := "down"
var busy := false
var shake_tween: Tween
# Oyun hissi: karakter birden durup kalkmaz, kısa sürede hızlanır / yavaşlar.
@export var acceleration := 900.0
@export var friction := 1200.0

func _ready():
	Game.apply_colors(sprite)
	Game.look_changed.connect(refresh_look)
	sprite.add_child(preload("res://scripts/hat.gd").new())
	update_zoom()

func refresh_look():
	Game.apply_colors(sprite)

func update_zoom():
	# Koydaki iskele ve olta göstergesi aynı karede kalmalı.
	var scale_factor := 3 if global_position.y > 2200 else Game.camera_zoom
	# Kamera bulunduğun alanın sınırlarından taşmasın: ev içi ve Defne'nin bahçesi
	# küçük olduğu için 2× orada sığmaz, en az 3× olur.
	var camera := $Camera2D
	var view := get_viewport_rect().size
	var area := Vector2(camera.limit_right - camera.limit_left, camera.limit_bottom - camera.limit_top)
	var needed := ceili(maxf(view.x / area.x, view.y / area.y))
	scale_factor = maxi(scale_factor, needed)
	if shake_tween:
		shake_tween.kill()
	camera.offset = Vector2.ZERO
	camera.zoom = Vector2.ONE * scale_factor
	camera.reset_smoothing()
	return scale_factor

func _unhandled_input(event):
	if Game.resting or not event is InputEventKey:
		return
	if event.pressed and not event.echo and event.keycode == KEY_Z:
		get_viewport().set_input_as_handled()
		if global_position.y > 2200:
			Game.message.emit("Olta göstergesi için koyda kamera sabit.")
			return
		# Z: 2× (geniş) → 3× (varsayılan) → 4× (yakın) → 2× ...
		Game.camera_zoom = 2 if Game.camera_zoom >= 4 else Game.camera_zoom + 1
		var used = update_zoom()
		if used != Game.camera_zoom:
			Game.message.emit("Kamera %d×  •  Burası küçük, en az %d×" % [Game.camera_zoom, used])
		else:
			Game.message.emit("Kamera %d×  •  Z ile değiştir" % Game.camera_zoom)


func _physics_process(delta):
	if busy:
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction != Vector2.ZERO:
		velocity = velocity.move_toward(direction * speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	move_and_slide()
	update_animation(direction)
func update_animation(direction: Vector2):
	if direction.x != 0:
		facing = "side"
		sprite.flip_h = direction.x > 0
	elif direction.y < 0:
		facing = "up"
	elif direction.y > 0:
		facing = "down"

	if direction == Vector2.ZERO:
		sprite.play("idle_" + facing)
	else:
		sprite.play("walk_" + facing)	
# Uyurken karakter gizlenir (yataktaki görüntü gösterilir) ve hareket edemez.
func lie_down(value: bool):
	busy = value
	visible = not value
	if value:
		facing = "down"
		sprite.play("idle_down")

# Kısa vuruşları üst üste bindirmeden tam ekran pikselleriyle uygular.
func shake(amount := 0.55, duration := 0.12):
	if shake_tween:
		shake_tween.kill()
	shake_tween = create_tween()
	for step in [Vector2.DOWN, Vector2.UP * 0.6, Vector2.RIGHT * 0.4, Vector2.ZERO]:
		shake_tween.tween_callback(apply_jolt.bind(step * amount))
		shake_tween.tween_interval(duration / 4.0)

# Sınıra yaklaşan eksende sarsıntıyı keserek harita dışını gizler.
func apply_jolt(step: Vector2):
	var camera: Camera2D = $Camera2D
	var center := camera.get_screen_center_position() - camera.offset
	var half_view := get_viewport_rect().size / (2.0 * camera.zoom)
	var low := Vector2(camera.limit_left, camera.limit_top) + half_view
	var high := Vector2(camera.limit_right, camera.limit_bottom) - half_view
	var shift := (step * camera.zoom).round() / camera.zoom
	var margin := speed * 0.06 + 2.0
	if center.x < low.x + margin or center.x > high.x - margin:
		shift.x = 0
	if center.y < low.y + margin or center.y > high.y - margin:
		shift.y = 0
	camera.offset = shift

func move_to(target: Vector2, limits: Rect2):
	global_position = target
	var camera := $Camera2D
	camera.limit_left = int(limits.position.x)
	camera.limit_top = int(limits.position.y)
	camera.limit_right = int(limits.end.x)
	camera.limit_bottom = int(limits.end.y)
	update_zoom()

func water(target: Vector2):
	await act("water_", target)

func dig(target: Vector2):
	await act("hoe_", target)

func chop(target: Vector2):
	await act("axe_", target)

# Hedefe döner ve alet animasyonunu (water_ / hoe_ + yön) sonuna kadar oynatır.
func act(prefix: String, target: Vector2):
	if busy:
		return
	var d := target - global_position
	if abs(d.x) > abs(d.y):
		facing = "side"
		sprite.flip_h = d.x > 0
	elif d.y < 0:
		facing = "up"
	else:
		facing = "down"
	busy = true
	velocity = Vector2.ZERO
	sprite.play(prefix + facing)
	await sprite.animation_finished
	busy = false

func _draw():
	draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 8, Color("251b343d"))
