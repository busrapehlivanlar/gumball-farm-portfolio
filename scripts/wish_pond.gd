extends StaticBody2D

const ENERGY := 20
@onready var player: Node2D = $"../Player"
var time := 0.0
var celebration := 0.0
var hint := Label.new()
var lights := Node2D.new()

func _ready():
	add_child(hint)
	hint.position = Vector2(-80, -55)
	hint.size = Vector2(160, 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 8)
	hint.add_theme_constant_override("outline_size", 3)
	hint.z_index = 6
	hint.hide()
	# Karanlıkta parıltıların rengini koru.
	add_child(lights)
	lights.z_index = 4
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	lights.material = mat
	lights.draw.connect(draw_lights)

func near() -> bool:
	return global_position.distance_to(player.global_position) <= 58

func _unhandled_input(event):
	if not near() or Game.resting or not Game.playing or not Game.pond_ready():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		get_viewport().set_input_as_handled()
		if Game.wish_day == Game.day:
			Game.message.emit("Gölet sabah yeniden güç kazanacak.")
			return
		# Sulanacak ekin yoksa dilek harcanmaz; oyuncu ektikten sonra tutabilir.
		var dry: int = $"../Soil".dry_crops()
		if dry == 0:
			Game.message.emit("Tarlada sulanacak ekin yok. Önce tohum ek, sonra dilek tut.")
			Sound.play("locked")
			return
		Game.wish_day = Game.day
		var gain := clampi(Game.MAX_ENERGY - Game.energy, 0, ENERGY)
		Game.energy += gain
		$"../Soil".water_all()
		Game.changed.emit()
		Game.message.emit("Dileğin kabul oldu! %d ekin sulandı.  +%d enerji" % [dry, gain])
		Game.popup(player.global_position, "+%d enerji" % gain, Color("95ffe1"))
		Sound.play("win")
		celebration = 4.0

func _process(delta):
	time += delta
	celebration = maxf(0, celebration - delta)
	hint.visible = near() and not Game.resting and Game.wish_day < Game.day
	if not Game.pond_ready():
		hint.text = "J • Dilek Göleti  %d/3" % Game.seals.size()
	else:
		hint.text = "R • Dilek tut"
	if global_position.distance_to(player.global_position) < 360:
		lights.queue_redraw()

func draw_pond():
	# Her mühür için kıyıda bir çiçek açar.
	for i in 3:
		var p := [Vector2(-30, -22), Vector2(0, -33), Vector2(30, -22)][i] as Vector2
		lights.draw_circle(p, 5, Color("225746"))
		if not Game.seals.has(i):
			lights.draw_circle(p, 2, Color("8cd468"))
			continue
		for petal in 5:
			lights.draw_circle(p + Vector2.from_angle(petal * TAU / 5) * 3, 2, [Color("ffa6c4"), Color("fff0af"), Color("94efff")][i])
		lights.draw_circle(p, 2, Color("ffac2e"))
	if not Game.pond_ready():
		return
	for i in 2:
		var a := time * 0.85 + PI * i
		var pos := Vector2(20 * cos(a), 15 * sin(a))
		var angle := Vector2(-20 * sin(a), 15 * cos(a)).angle()
		lights.draw_set_transform(pos, angle)
		lights.draw_rect(Rect2(-5, -2, 9, 4), Color("fff4ce"))
		lights.draw_rect(Rect2(-2, -3, 5, 6), Color("ff743e") if i == 0 else Color("ffc03a"))
		lights.draw_rect(Rect2(3, -1, 2, 2), Color("fff4ce"))
		lights.draw_rect(Rect2(-7, sin(time * 7) - 2, 3, 4), Color("ffa154"))
	lights.draw_set_transform(Vector2.ZERO)

func draw_lights():
	draw_pond()
	if not Game.pond_ready():
		return
	for i in 16:
		var a := i * 2.4 + time * 0.34
		var p := Vector2(42 * cos(a), 30 * sin(a) - 9 + sin(time * 2 + i) * 5)
		var glow := 0.55 + 0.4 * sin(time * 3 + i)
		lights.draw_circle(p, 5, Color(1, 0.84, 0.28, glow * 0.2))
		lights.draw_circle(p, 1, Color(1, 1, 0.66, glow))
	if celebration <= 0:
		return
	for i in 32:
		var life := clampf((4 - celebration - i * 0.035) / 2.85, 0, 1)
		var p := Vector2.from_angle(i * 2.4) * (20 + 140 * life)
		p.y = p.y * 0.55 - life * 65
		var color := Color("ffdf7c") if i % 2 else Color("8bfff0")
		color.a = sin(PI * life)
		lights.draw_line(p - Vector2(0, 3), p + Vector2(0, 3), color)
		lights.draw_line(p - Vector2(2, 0), p + Vector2(2, 0), color)
