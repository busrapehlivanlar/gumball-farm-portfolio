extends Control

signal closed

const INK := Color("fff1c8")
const MINT := Color("8cf1d0")
const FISH := [Game.CARP, Game.TROUT, Game.MOONFISH]
const HINTS := ["Nilüferlerin önünde", "Derin suda", "Yağmurda ya da gece\naltın çizgide"]
const COLORS := [Color("f99952"), Color("68dac3"), Color("ffce4c")]

# Ay balığı yalnızca kusursuz avda çıkar, bu yüzden en az 50 cm gelir.
const TARGETS := [[25, 33, 40], [37, 45, 52], [54, 60, 65]]
const MEDALS := ["Bronz", "Gümüş", "Altın"]
const METALS := [Color("f2aa77"), Color("d7edff"), Color("ffda62")]

func medal_level(index: int, record: int) -> int:
	var level := 0
	for target in TARGETS[index]:
		if record >= target:
			level += 1
	return level

func draw_medals(x: int, index: int, record: int) -> int:
	var level := medal_level(index, record)
	for i in 3:
		var center := Vector2(x + 24 + i * 22, -94)
		var color: Color = METALS[i] if i < level else Color("427c8a")
		draw_rect(Rect2(center + Vector2(-6, 4), Vector2(12, 10)), Color("153849"))
		draw_rect(Rect2(center + Vector2(-4, 5), Vector2(8, 7)), Color("ce5652") if i < level else Color("326075"))
		draw_circle(center, 10, Color("153849"))
		draw_circle(center, 8, color)
		draw_circle(center, 5, color.darkened(0.28))
		if i < level:
			draw_circle(center + Vector2(-2, -2), 2, INK)
	if level > 0:
		text(MEDALS[level - 1], x + 84, -89, 15, METALS[level - 1])
	if record > 0:
		var goal := "Tüm madalyalar!"
		if level < 3:
			goal = "%s için %d cm" % [MEDALS[level], TARGETS[index][level]]
		text(goal, x + 17, 119, 15, METALS[mini(level, 2)])
	return level

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var close := Button.new()
	close.text = "Kapat   [B]"
	close.size = Vector2(132, 38)
	close.set_anchors_preset(Control.PRESET_CENTER)
	close.position = size / 2 + Vector2(208, 145)
	close.pressed.connect(func(): closed.emit())
	add_child(close)

func box(rect: Rect2, color: Color):
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(12)
	draw_style_box(style, rect)

func text(value: String, x: int, y: int, font_size: int, color := INK):
	draw_string(ThemeDB.fallback_font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func fish(x: int, index: int, found: bool):
	var tint: Color = COLORS[index] if found else Color("173850")
	var rows := ["      ++      ", "     ++++     ", "++  +++++++   ", "++++++++++o+  ", " ++++++++++++ ", "++++++---+++  ", "++  ------    ", "      ++      "]
	for y in rows.size():
		for i in rows[y].length():
			var pixel: String = rows[y][i]
			if pixel == " ":
				continue
			var shade := tint
			if found:
				if pixel == "-":
					shade = Color("ffebc7")
				elif pixel == "o":
					shade = Color("132737")
				elif y < 2 or i < 2 or (index == 1 and i % 3 == 1 and y == 3):
					shade = tint.darkened(0.32)
			draw_rect(Rect2(x + 44 + i * 8, -69 + y * 8, 8, 8), shade)

func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), Color("091425bb"))
	draw_set_transform((size / 2).round())
	box(Rect2(-376,-210,752,420), Color("deab6a"))
	box(Rect2(-371,-205,742,410), Color("142f41"))
	text("Ayışığı Koyu", -340,-153,32)
	text("BALIK ALBÜMÜ     %d / 3" % Game.fish_records.size(), 118,-158,17,MINT)
	var earned := 0
	for index in 3:
		var kind: int = FISH[index]
		var found := Game.fish_records.has(kind)
		var x := -340 + index * 232
		box(Rect2(x, -123, 216, 260), Color("1f495c"))
		box(Rect2(x+10, -113, 196, 116), Color("23657a"))
		for j in 8:
			draw_circle(Vector2(x + 24 + j * 73 % 166, -97 + j * 33 % 89), 2 + j%3, Color("82dada77"), false, 1.5)
		fish(x, index, found)
		earned += draw_medals(x, index, Game.fish_records.get(kind, 0))
		text(Game.ITEMS[kind].display_name if found else "???", x + 17, 34, 21)
		if found:
			var count: int = Game.fish_counts.get(kind, 0)
			text("Rekor   %d cm" % Game.fish_records[kind], x + 17, 64, 17, MINT)
			var total := "%d av" % count if count > 0 else "Eski rekor"
			text("%s  •  %d altın" % [total, Game.ITEMS[kind].price], x + 17, 95, 16)
		else:
			var y := 67
			for part in HINTS[index].split("\n"):
				text(part, x + 17, y, 16, MINT)
				y += 22
	text("MADALYA   %d / 9" % earned, 172, -134, 14, INK)
	if earned == 9:
		text("★ Koyun efsanesi   •   9 madalya senin!", -338, 171, 17, METALS[2])
		return
	var complete := Game.fish_records.size() == FISH.size()
	text("★ Koyun ustası   •   Koleksiyon tamamlandı!" if complete else "Yem  ×%d    •    İskelede Deniz’den al (G)." % Game.bait, -338,171,17,MINT)
