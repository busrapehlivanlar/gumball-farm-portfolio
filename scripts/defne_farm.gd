extends Node2D

const SIGN = preload("res://assets/lake/sign.png")
const TREES = preload("res://assets/farming101/Farming 101 - free version/outdoor stuff/trees and plants.png")
const CROPS = preload("res://assets/farming101/Farming 101 - free version/outdoor stuff/farm.png")
const FARM_LIMITS := Rect2(-272, -224, 944, 448)
const VISIT_LIMITS := Rect2(-192, -908, 384, 216)
const EXIT := Vector2(0, 69)
@onready var player = $"../Player"
@onready var defne = $"../Defne"
var sign := Sprite2D.new()
var hint := Label.new()
var time := 0.0

func _ready():
	add_child(sign)
	sign.texture = SIGN
	sign.global_position = defne.WEST_SIGN
	sign.flip_h = true
	sign.z_index = 2
	for side in [-1, 1]:
		var blossom := Node2D.new()
		sign.add_child(blossom)
		blossom.position = Vector2(8 * side, 3)
		blossom.draw.connect(draw_blossom.bind(blossom))
	add_child(hint)
	hint.size = Vector2(200, 13)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 8)
	hint.add_theme_constant_override("outline_size", 2)
	hint.z_index = 6
	hint.hide()

func outside() -> bool:
	return player.position.distance_to(defne.WEST_SIGN) < 24

func at_exit() -> bool:
	return player.position.distance_to(to_global(EXIT)) < 20

func _process(delta):
	var visiting: bool = player.position.y < -600
	hint.visible = (outside() or at_exit()) and not Game.resting
	if hint.visible:
		hint.global_position = (to_global(EXIT) if visiting else defne.WEST_SIGN) - Vector2(100, 30)
		hint.text = "E • Çiftliğe dön" if visiting else "E • Defne’nin çiftliği"
	if visiting:
		time += delta
		queue_redraw()

func _unhandled_input(event):
	if Game.resting or not event.is_action_pressed("interact"):
		return
	if outside():
		if not Game.unlocked(2):
			Game.message.emit("Bahçenin kapısı kapalı. Defne 2. seviyede dönecek.")
		elif not Game.defne_home:
			Game.message.emit("Önce hasır şapkalı Defne ile G tuşuyla tanış.")
		elif defne.leaving:
			Game.message.emit("Defne eve doğru yürüyor. Birkaç saniye bekle.")
		else:
			player.velocity = Vector2.ZERO
			player.move_to(to_global(Vector2(0, 37)), VISIT_LIMITS)
			Game.message.emit("Defne’nin Bahçesi • Tezgâhın yanında G ile alışveriş yap.")
	elif at_exit():
		player.velocity = Vector2.ZERO
		player.move_to(defne.WEST_SIGN + Vector2(24, 8), FARM_LIMITS)
	else:
		return
	Sound.play("click")
	get_viewport().set_input_as_handled()

func draw_blossom(blossom: Node2D):
	blossom.draw_rect(Rect2(0, 0, 1, 6), Color("206348"))
	blossom.draw_circle(Vector2.ZERO, 3, Color("ffb1cb"))
	blossom.draw_circle(Vector2.ZERO, 1, Color("ffe87a"))

func flower(p: Vector2, shade: Color):
	draw_rect(Rect2(p, Vector2(1, 5)), Color("206348"))
	draw_rect(Rect2(p - Vector2(3, 1), Vector2(7, 3)), shade)
	draw_rect(Rect2(p - Vector2(1, 3), Vector2(3, 7)), shade)
	draw_rect(Rect2(p - Vector2.ONE, Vector2(3, 3)), Color("ffc44f"))

func _draw():
	draw_rect(Rect2(-230, -140, 460, 280), Color("489b4d"))
	draw_rect(Rect2(-15, -17, 30, 140), Color("d7a465"))
	draw_rect(Rect2(-51, -8, 130, 21), Color("d7a465"))
	for i in 120:
		var p := Vector2(i * 73 % 370 - 185, i * i * 13 % 207 - 103)
		if absf(p.x) > 20:
			draw_rect(Rect2(p, Vector2(3, 2)), Color("73b855"))
			if i % 4 == 0:
				flower(p, Color("ffafbb") if i % 8 == 0 else Color("fff9df"))
	for x in range(-180, 191, 30):
		draw_texture_rect_region(TREES, Rect2(x - 20, -117, 40, 54), Rect2(4, 12, 40, 54))
	for side in [-1, 1]:
		for y in range(-68, 113, 31):
			draw_texture_rect_region(TREES, Rect2(167 * side - 20, y - 44, 40, 54), Rect2(4, 12, 40, 54))
		var x: int = 82 * side
		draw_rect(Rect2(x - 52, 14, 104, 52), Color("683d36"))
		draw_rect(Rect2(x - 50, 16, 100, 48), Color("a86344"))
		for row in 3:
			for col in 6:
				draw_texture_rect_region(CROPS, Rect2(x - 48 + col * 16, 13 + row * 16, 16, 16), Rect2(304, 48 if side < 0 else 16, 16, 16))
		for dx in range(0, 124, 10):
			flower(Vector2(side * (24 + dx), 73), Color("ffbacb") if dx % 20 == 0 else Color("fff1ca"))
		for y in [-54, -28]:
			for dx in [94, 125]:
				var p := Vector2(side * dx, y)
				draw_texture_rect_region(TREES, Rect2(p - Vector2(20, 32), Vector2(40, 54)), Rect2(4, 12, 40, 54))
				for off in [Vector2(-7,-11), Vector2(4,-17), Vector2(9,-4)]:
					draw_circle(p + off, 2, Color("ec4735"))
	draw_texture(SIGN, EXIT - SIGN.get_size() / 2)
	for i in 6:
		var p := Vector2(79 * sin(i * 4 + time * 0.4), 31 + 25 * sin(time + i))
		draw_rect(Rect2(p.round(), Vector2(3, 2)), Color("492927"))
		draw_rect(Rect2(p.round() + Vector2(1,0), Vector2(1,2)), Color.GOLD)
		draw_rect(Rect2(p.round() - Vector2(0,2), Vector2(3,1)), Color.WHITE)
