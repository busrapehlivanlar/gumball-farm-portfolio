extends Control

signal closed

const INK := Color("48303a")
const SAGE := Color("28745d")
const DOG = preload("res://assets/dog/dog.png")
const POND = preload("res://assets/farm_extra/pond_a.png")
const BOAT = preload("res://assets/lake/boat.png")
const FARM = preload("res://assets/farming101/Farming 101 - free version/outdoor stuff/farm.png")

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var close := Button.new()
	close.text = "Kapat   [J]"
	close.size = Vector2(132, 38)
	close.set_anchors_preset(Control.PRESET_CENTER)
	close.position = size / 2 + Vector2(218, 149)
	close.pressed.connect(func(): closed.emit())
	add_child(close)

func line(text: String, x: int, y: int, font_size := 17, color := INK):
	draw_string(ThemeDB.fallback_font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func panel(rect: Rect2, color: Color, radius := 8):
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	draw_style_box(box, rect)

func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), Color("201729a8"))
	draw_set_transform((size / 2).round())
	panel(Rect2(-394, -219, 788, 456), Color("26172888"), 19)
	panel(Rect2(-394, -230, 788, 456), Color("512f35"), 19)
	panel(Rect2(-389, -225, 778, 446), Color("a24f38"), 16)
	for x in [-378, 1]:
		panel(Rect2(x, -214, 377, 424), Color("b99863"))
		panel(Rect2(x, -219, 377, 421), Color("f9edcf"))
		draw_line(Vector2(x + 25, -140), Vector2(x + 352, -140), Color("cda97a"), 2)
	for x in 12:
		draw_rect(Rect2(-x, -216, 2 * x, 417), Color(0.35, 0.16, 0.12, 0.018))
	line("ÇİFTLİK DEFTERİ    /    %d. GÜN" % Game.day, -350, -186, 14, SAGE)
	line("Dilek Göleti", -350, -152, 28)
	line("%d / 3" % Game.seals.size(), -86, -155, 21, SAGE)
	var names := ["Dostluk", "Bereket", "Akıntı"]
	var tips := ["Fındık’ın yanına gidip E ile sev.", "Bir ekin yetiştir, 6 ile hasat et.", "3. seviyede kayıkla koya git."]
	for i in 3:
		var y := -94 + i * 91
		var done := Game.seals.has(i)
		panel(Rect2(-355, y - 28, 58, 58), Color("c4dfb0") if done else Color("ebd7ab"))
		if i == 0:
			draw_texture_rect_region(DOG, Rect2(-352, y - 22, 52, 44), Rect2(0, 0, 26, 22))
		elif i == 1:
			draw_texture_rect_region(FARM, Rect2(-346, y - 20, 40, 40), Rect2(320, 48, 16, 16))
		else:
			draw_texture_rect(BOAT, Rect2(-352, y - 12, 52, 24), false)
		line(names[i], -284, y - 3, 21, SAGE if done else INK)
		line(tips[i], -284, y + 21, 15)
		draw_circle(Vector2(-49, y - 9), 11, SAGE if done else Color("d5ba89"))
		if done:
			draw_polyline(PackedVector2Array([Vector2(-55, y - 9), Vector2(-51, y - 5), Vector2(-43, y - 14)]), Color.WHITE, 3)
	line("Mühürleri istediğin sırayla topla.", -350, 171, 16, SAGE)
	line("GÜNEY KIYISI    /    GÖL YOLU", 28, -186, 14, SAGE)
	line("Göletin dileği", 28, -152, 28)
	panel(Rect2(27, -122, 324, 137), Color("224960"))
	for i in 30:
		var p := Vector2(39 + i * 89 % 300, -110 + i * 47 % 111)
		draw_circle(p, 2 if i % 4 == 0 else 1, Color("ffd880"))
	draw_circle(Vector2(291, -85), 20, Color("ffe49e"))
	draw_circle(Vector2(282, -91), 17, Color("224960"))
	draw_texture_rect(POND, Rect2(109, -114, 154, 121), false)
	for i in Game.seals:
		var p := Vector2(151 + i * 35, -50 - (i % 2) * 24)
		draw_circle(p, 12, Color("fff9ad44"))
		draw_circle(p, 5, Color("ffec81"))
	line("Güneydeki küçük gölete git.", 28, 46, 19)
	line("Kıyıda R ile tüm tarlayı sula ve", 28, 73)
	line("20 enerjiye kadar geri kazan.", 28, 96)
	var status := "Üç mühür gerekli"
	if Game.pond_ready():
		status = "Dileğin hazır!" if Game.wish_day < Game.day else "Sabah yenilenir"
	line(status, 28, 175, 18, SAGE)
