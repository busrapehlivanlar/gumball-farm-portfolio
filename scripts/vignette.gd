extends Control

# Küçük sahneler, sayfa açıkken oyun saati durmuş olsa da hareket eder.
enum Scene { MARKET, GARDEN, PIER, SUPPER, PHOTO }
var scene := Scene.MARKET
var time := 0.0
const BOAT = preload("res://assets/lake/boat.png")

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)

func _process(delta):
	if not is_visible_in_tree() or scene == Scene.MARKET:
		return
	time += delta
	queue_redraw()

func block(x: float, y: float, w: float, h: float, tint: String):
	draw_rect(Rect2(roundf(x), roundf(y), w, h), Color(tint))

func _draw():
	var w := size.x
	if scene == Scene.MARKET:
		for i in 12:
			var x := i * w / 12.0
			var span := ceilf(w / 12.0)
			var tint := "e18459" if i % 2 == 0 else "ffe2a4"
			block(x, 0, span, 9, tint)
			block(x + 2, 9, span - 4, 3, tint)
			block(x + 5, 12, span - 10, 2, tint)
		return
	var night := scene >= Scene.SUPPER
	block(0, 0, w, 80, "263755" if night else "8fc9cd")
	draw_circle(Vector2(w * 0.76, 25), 14, Color("ffe5a3"))
	if night:
		for i in 21:
			block(10 + i * 67 % int(w - 20), 6 + i * 17 % 34, 2, 2, "fff5ca")
	else:
		for i in 3:
			var x := 42 + i * 120 + sin(time * 0.3 + i) * 10
			block(x, 16 + i * 5, 45, 4, "fff0d4")
			block(x+10, 10 + i * 5, 20, 7, "fff0d4")
	for x in range(0, int(w), 4):
		var hill := 41 + 6 * sin(x * 0.04) + 4 * cos(x * 0.02)
		block(x, hill, 4, 56 - roundf(hill), "345463" if night else "568675")
	block(0, 54, w, 26, "17627a" if night else "308fa1")
	for i in 36:
		block(6 + i * 47 % int(w - 26) + sin(time + i) * 4, 56 + i * 11 % 22, 9, 2, "76bbc0")
	if scene == Scene.GARDEN:
		block(0, 54, w, 26, "68934e")
		for i in 25:
			var x := 8 + i * 67 % int(w - 18)
			var y := 44 + i * 9 % 22
			block(x, y, 3, 13, "2e6746")
			x += roundf(sin(i + time * 1.5))
			block(x - 5, y - 2, 13, 5, "ffafaa")
			block(x - 1, y - 6, 5, 13, "ffafaa")
			block(x, y - 1, 3, 3, "fff3ad")
	else:
		draw_texture_rect(BOAT, Rect2(w * 0.44 + roundf(sin(time * 0.5) * 12), 32 + roundf(sin(time * 2) * 2), 78, 36), false)
		block(0, 62, 146, 7, "ac7046")
		for x in [16, 56, 96, 136]:
			block(x, 59, 6, 21, "684140")
		if night:
			for x in [22, 70, 118]:
				block(x, 28, 3, 34, "543748")
				draw_circle(Vector2(x+1, 24), 16 + sin(time * 2 + x), Color("ffc34133"))
				block(x-4, 17, 11, 14, "ed8840")
				block(x-2, 20, 7, 8, "ffeb94")
	if scene == Scene.PHOTO:
		draw_rect(Rect2(2, 2, w-4, 76), Color("fff3da"), false, 4)
