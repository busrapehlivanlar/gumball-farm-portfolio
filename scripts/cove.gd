extends Node2D

const TREES = preload("res://assets/farming101/Farming 101 - free version/outdoor stuff/trees and plants.png")
const ROCKS = preload("res://assets/bloomseed/Bloomseed - Free Asset Pack/Environment/Props/Static/Rocks.png")
const BUSHES = preload("res://assets/bloomseed/Bloomseed - Free Asset Pack/Environment/Props/Static/Bushes.png")
const SPOTS := [-42, 82]
var time := 0.0

func _process(delta):
	if absf($"../Player".global_position.y - global_position.y) > 150:
		return
	time += delta
	$Boat.position.y = 32 + sin(time * 2)
	queue_redraw()

# Basamaklı kenarlar suyun ve adaların piksel görünümünü korur.
func oval(center: Vector2, w: float, h: int, color: Color):
	for y in range(-h, h, 2):
		var half := roundf(w * sqrt(1.0 - pow((y + 1.0) / h, 2)))
		draw_rect(Rect2(center.round() + Vector2(-half, y), Vector2(half * 2, 2)), color)

func island(p: Vector2, w: int):
	oval(p + Vector2(0, 5), w + 12, 22, Color("399fa2"))
	oval(p + Vector2(0, 4), w + 4, 19, Color("92d7bb"))
	oval(p + Vector2(0, 3), w, 18, Color("a96749"))
	oval(p, w, 18, Color("eeb877"))
	oval(p - Vector2(0, 4), w - 2, 17, Color("8ec455"))
	oval(p - Vector2(0, 6), w - 5, 15, Color("439545"))
	for dx in [-20, 5, 24]:
		draw_texture_rect_region(TREES, Rect2(p + Vector2(dx - 20, -53 + dx % 9), Vector2(40, 54)), Rect2(4, 12, 40, 54))
	draw_texture_rect_region(BUSHES, Rect2(p + Vector2(-26, -21), Vector2(30, 26)), Rect2(17, 19, 30, 26))
	draw_texture_rect_region(ROCKS, Rect2(p + Vector2(8, -10), Vector2(24, 20)), Rect2(84, 39, 24, 20))

func lantern(x: int):
	draw_rect(Rect2(x - 2, -4, 4, 22), Color("593444"))
	draw_rect(Rect2(x - 1, -4, 1, 20), Color("d79760"))
	var dusk := smoothstep(17.5,20.0,6.0+20.0*Game.day_time/Game.DAY_LENGTH)
	if dusk > 0:
		for r in [16, 11, 7]:
			draw_circle(Vector2(x, -5), r + sin(time * 3), Color(1, 0.78, 0.23, 0.13*dusk))
	draw_rect(Rect2(x - 4, -11, 8, 12), Color("692d37"))
	draw_rect(Rect2(x - 3, -9, 6, 8), Color("ff913b"))
	draw_rect(Rect2(x - 2, -8, 4, 6), Color("c89657").lerp(Color(1.5,1.1,0.6),dusk))
	draw_rect(Rect2(x - 5, -12, 10, 2), Color("412b40"))

func _draw():
	draw_rect(Rect2(-400, -240, 800, 480), Color("197792"))
	oval(Vector2(5, -16), 183, 100, Color("136384"))
	oval(Vector2(72, -37), 79, 47, Color("164b71"))
	for i in 100:
		var x := roundf((i * 71) % 396 - 198 + sin(time + i) * 4)
		var y := (i * i * 13 + i * 17) % 216 - 108
		var shine := sin(time * 2 + i * 13)
		draw_rect(Rect2(x, y, 5 + 3 * shine, 1), Color(0.6, 1, 1, 0.24 + 0.2 * shine))
		if shine > 0.96:
			draw_rect(Rect2(x + 3, y - 2, 1, 5), Color("baf7eb"))
	island(Vector2(-164, -44), 52)
	island(Vector2(159, -77), 51)
	island(Vector2(180, 103), 53)
	island(Vector2(-180, 113), 60)
	for i in 13:
		var p := Vector2(-107 + (i * 13) % 40, -50 + (i * 17) % 30) + Vector2(0, sin(time + i))
		oval(p, 6, 3, Color("134d55"))
		oval(p - Vector2(0, 1), 5, 3, Color("6fbe67"))
		if i % 3 == 0:
			oval(p - Vector2(0, 4), 3, 2, Color("ff9db6"))
			draw_rect(Rect2(p.round() - Vector2(1, 6), Vector2(2, 2)), Color("fff8ab"))
	for x in SPOTS:
		for i in 3:
			var phase := time * (0.7 + i * 0.13) + i * 2
			var p := Vector2(x + 23 * sin(phase), -31 + 9 * cos(phase))
			oval(p, 6, 3, Color("103858"))
			oval(p - Vector2(signf(cos(phase)) * 7, sin(time * 8)), 2, 3, Color("103858"))
		draw_set_transform(Vector2(x, -31), 0, Vector2(1, 0.42))
		draw_arc(Vector2.ZERO, 10 + fmod(time * 5, 11), 0, TAU, 28, Color(0.8, 1, 1, 0.48))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-128, 14, 256, 39), Color("133c55"))
	draw_rect(Rect2(-128, 11, 256, 38), Color("5e3440"))
	for i in 32:
		var x := -127 + 8 * i
		draw_rect(Rect2(x, 12, 7, 34), Color("bb7148") if i % 3 else Color("cf8750"))
		draw_rect(Rect2(x, 12, 7, 2), Color("f6b86a"))
		draw_rect(Rect2(x + 2, 21 + i % 8, 1, 9), Color("a46040"))
		for y in [16, 43]:
			draw_rect(Rect2(x + 3, y, 1, 1), Color("552e38"))
	for x in [-122, -7, 121]:
		lantern(x)
	bait_bucket()
	for i in 19:
		var p := Vector2((i * 71) % 360 - 180 + sin(time + i) * 9, (i * 37) % 126 - 88 + cos(time * 1.3 + i) * 6)
		draw_circle(p, 4, Color(1, 0.95, 0.3, 0.09))
		draw_rect(Rect2(p.round(), Vector2(2, 2)), Color(1, 1, 0.6, 0.6 + sin(time * 2 + i) * 0.4))

# Deniz'in yem kovası ve iskeleye yasladığı kamış.
func bait_bucket():
	draw_line(Vector2(-105, 16), Vector2(-93, -13), Color("57323b"), 2)
	draw_line(Vector2(-93, -13), Vector2(-92, 2), Color("fff0c9"), 0.6)
	draw_circle(Vector2(-92, 2), 1.5, Color("ff6e48"))
	oval(Vector2(-106, 20), 10, 3, Color("442b3d77"))
	draw_rect(Rect2(-112, 10, 12, 10), Color("503140"))
	draw_rect(Rect2(-111, 11, 10, 8), Color("6d929b"))
	draw_rect(Rect2(-109, 11, 2, 8), Color("abdad2"))
	oval(Vector2(-106, 10), 7, 3, Color("c7e2db"))
	oval(Vector2(-106, 10), 5, 2, Color("37506a"))
	for x in [-109, -106, -103]:
		draw_rect(Rect2(x, 9, 2, 2), Color("ff966c"))
