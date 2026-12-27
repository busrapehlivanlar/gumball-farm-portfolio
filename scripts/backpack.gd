extends Control

signal closed

const BODY = preload("res://assets/farming101/Farming 101 - free version/character/male idle and walk.png")
const LOGS = preload("res://assets/bloomseed/Bloomseed - Free Asset Pack/Environment/Props/Static/Wood.png")
const INK := Color("374237")
const PAPER := Color("fff0cd")
const JADE := Color("22534e")
const OPTIONS := ["hat", "outfit", "hair", "eyes", "shirt", "pants"]
const TITLES := ["Şapka", "Kıyafet", "Saç", "Göz", "Üst", "Pantolon"]
var choices := [Game.HATS, Game.OUTFITS, Game.HAIR_COLORS, Game.EYE_COLORS, Game.SHIRT_COLORS, Game.PANTS_COLORS]

var wardrobe := false
var menu_mode := false
var portrait: AnimatedSprite2D
var controls := Control.new()
var items := Control.new()
var selected := 0
var turn := 0
var tabs: Array[Button] = []
var option_labels: Array[Label] = []
var swatches: Array[Button] = []
var detail: Label
var crop_icons := []

func load_crop_icons():
	for kind in 3:
		crop_icons.append(preload("res://scripts/crop_art.gd").icon(kind))

func make_button(parent: Control, caption: String, at: Vector2, extent: Vector2, action: Callable) -> Button:
	var b := Button.new()
	b.position = at
	b.size = extent
	b.text = caption
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func label(parent: Control, at: Vector2, extent: Vector2, value: String, color: Color, font_size: int) -> Label:
	var l := Label.new()
	l.position = at
	l.size = extent
	l.text = value
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	parent.add_child(l)
	return l

# Menü ve oyun aynı çizimleri ve animasyon karelerini kullanır.
static func make_portrait() -> AnimatedSprite2D:
	var body := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	for row in 3:
		var anim: String = ["idle_down","idle_side","idle_up"][row]
		frames.add_animation(anim)
		frames.set_animation_speed(anim, 3)
		for col in 3:
			var tile := AtlasTexture.new()
			tile.atlas = BODY
			tile.region = Rect2(col * 48, row * 48, 48, 48)
			frames.add_frame(anim, tile)
	body.sprite_frames = frames
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.play("idle_down")
	body.add_child(preload("res://scripts/hat.gd").new())
	Game.apply_colors(body)
	return body

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	portrait = make_portrait()
	portrait.scale = Vector2(8, 8)
	portrait.position = Vector2(307, 350)
	add_child(portrait)
	for step in [-1, 1]:
		make_button(self, "‹" if step < 0 else "›", Vector2(284 + 79 * step, 444), Vector2(46, 38), rotate_view.bind(step))
	label(self, Vector2(260,444), Vector2(94,38), "Döndür", PAPER, 16).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	make_button(self, "Tamam", Vector2(204,508), Vector2(206,42), closed.emit)
	add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(items)
	items.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var tab := make_button(self, ["Çanta", "Gardırop"][i], Vector2(471 + 246 * i,105), Vector2(236,44), switch.bind(i == 1))
		tabs.append(tab)
	build_look()
	if not menu_mode:
		build_items()
	visibility_changed.connect(refresh)
	switch(menu_mode)

func build_look():
	for row in OPTIONS.size():
		var y := 173 + 62 * row
		label(controls, Vector2(483,y), Vector2(110,42), TITLES[row], INK, 18)
		if row < 2:
			for step in [-1,1]:
				make_button(controls, "‹" if step < 0 else "›", Vector2(749 + 147 * step,y), Vector2(43,42), cycle.bind(row,step))
			var title := label(controls,Vector2(646,y),Vector2(250,42),"",JADE,20)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			option_labels.append(title)
		else:
			for i in choices[row].size():
				var chip := make_button(controls, "", Vector2(603 + i * 67,y), Vector2(54,42), choose.bind(row,i))
				chip.tooltip_text = choices[row][i][0]
				chip.set_meta("row",row)
				chip.set_meta("index",i)
				swatches.append(chip)
	label(controls,Vector2(483,535),Vector2(460,25),"Değişiklikler karakterine anında uygulanır.",JADE,15)

func rotate_view(step: int):
	turn = posmod(turn + step, 4)
	portrait.flip_h = turn == 3
	portrait.play(["idle_down","idle_side","idle_up","idle_side"][turn])

func cycle(row: int, step: int):
	choose(row, posmod(Game.get(OPTIONS[row]) + step, choices[row].size()))

func choose(row: int, index: int):
	Game.set(OPTIONS[row], index)
	Game.look_changed.emit()
	Sound.play("click")
	refresh()

func switch(show_look: bool):
	wardrobe = show_look
	controls.visible = wardrobe
	items.visible = not wardrobe
	tabs[0].visible = not menu_mode
	tabs[1].visible = not menu_mode
	for i in 2:
		tabs[i].add_theme_color_override("font_color", Color("ffdf83") if i == int(wardrobe) else Color("e7e3ce"))
		tabs[i].modulate = Color.WHITE if i == int(wardrobe) else Color("c3c4b6")
	refresh()

func refresh():
	if not visible:
		return
	Game.apply_colors(portrait)
	for i in 2:
		option_labels[i].text = choices[i][Game.get(OPTIONS[i])]
	for chip in swatches:
		var row: int = chip.get_meta("row")
		var i: int = chip.get_meta("index")
		var active: bool = i == Game.get(OPTIONS[row])
		var style := StyleBoxFlat.new()
		style.bg_color = choices[row][i][1]
		style.border_color = INK if active else Color("d5b782")
		style.set_border_width_all(4 if active else 2)
		style.set_corner_radius_all(7)
		for mode in ["normal","hover","pressed"]:
			chip.add_theme_stylebox_override(mode,style)
		chip.text = "✓" if active else ""
	if not menu_mode:
		inspect_item(selected)
	queue_redraw()

func build_items():
	load_crop_icons()
	for i in 15:
		var b := Button.new()
		b.flat = true
		b.position = cell(i)
		b.size = Vector2(89,92)
		b.mouse_entered.connect(inspect_item.bind(i))
		b.focus_entered.connect(inspect_item.bind(i))
		b.pressed.connect(inspect_item.bind(i))
		items.add_child(b)
	detail = label(items,Vector2(477,484),Vector2(470,64),"",INK,16)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func cell(i: int) -> Vector2:
	return Vector2(471 + (i % 5) * 98, 172 + floori(i / 5.0) * 100)

# İlk sıra tohumlar, odun ve yem. Kalan iki sıra ürünler.
func count_of(i: int) -> int:
	if i < 3:
		return Game.seeds[i]
	if i == 3:
		return Game.wood
	if i == 4:
		return Game.bait
	return Game.crops[i - 5].size()

func item_name(i: int) -> String:
	if i < 3:
		return Game.ITEMS[i].display_name + " tohumu"
	if i <= 4:
		return "Odun" if i == 3 else "Olta yemi"
	return Game.ITEMS[i - 5].display_name

func inspect_item(i: int):
	selected = i
	var info := ""
	if i < 3:
		info = "Ekmek için %d tuşuyla seç ve kazılmış toprağa tıkla." % (i + 2)
		if i == Game.TURNIP:
			info = "3 ile ek, 5 ile sula, 6 ile topla. 1 şalgam ve 2 tohum verir."
		if Game.seed_lock(i) != "":
			info = "2. seviyede Defne sana iki şalgam tohumu getirir."
	elif i == 3:
		info = "Evde şömineyi yakmak için 1 odun kullanılır."
	elif i == 4:
		info = "Her atışta 1 yem harcanır. Koyda Deniz’den alabilirsin."
	else:
		var kind := i - 5
		var stale: int = Game.stale_count(kind)
		var price: int = Game.ITEMS[kind].price
		var total: int = (count_of(i) - stale) * price + stale * floori(price / 2.0)
		info = "Tanesi %d altın   •   Satış değeri %d altın" % [price, total]
		if kind == Game.TURNIP:
			info = "2 gün taze  •  Satış %d altın  •  Defne 2 adet ister" % total
		if stale:
			info += "   •   %d bayat" % stale
	detail.text = "%s   × %d\n%s" % [item_name(i), count_of(i), info]
	queue_redraw()

func box(r: Rect2, color: Color, radius := 8):
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)

func lettering(at: Vector2, value: String, font_size: int, color: Color, span: int):
	draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_CENTER, span, font_size, color)

func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), Color("112628bb"))
	box(Rect2(151,64,850,526),Color("382935"),20)
	box(Rect2(156,69,840,514),Color("d8a459"),16)
	box(Rect2(161,74,830,504),JADE,13)
	box(Rect2(443,82,540,488),PAPER,10)
	lettering(Vector2(165,130),"Çiftçim",28,PAPER,278)
	box(Rect2(191,160,232,260),Color("84cbbd"),10)
	draw_circle(Vector2(369,207),27,Color("ffedac"))
	for x in [211,230,347,368]:
		draw_rect(Rect2(x,231 + x % 37,31,7),Color("e2f4d6"))
	draw_rect(Rect2(191,324,232,84),Color("78a45a"))
	box(Rect2(191,361,232,59),Color("b2c86b"))
	box(Rect2(239,396,137,12),Color("688b4c"))
	if menu_mode:
		lettering(Vector2(448,139),"Gardırop",30,INK,530)
	if wardrobe:
		for i in 6:
			draw_line(Vector2(480,225 + i*62),Vector2(939,225+i*62),Color("e6d0a7"),1)
		return
	for i in 15:
		var pos := cell(i)
		var count := count_of(i)
		box(Rect2(pos,Vector2(89,92)),JADE if selected == i else Color("cbac76"))
		box(Rect2(pos + Vector2(3,3),Vector2(83,85)),Color("fff9e5") if count else Color("ebd8b8"))
		draw_set_transform(pos + Vector2(22,9),0,Vector2(3,3))
		draw_icon(i)
		draw_set_transform(Vector2.ZERO)
		var title := item_name(i)
		lettering(pos+Vector2(0,80),title,11 if title.length() > 10 else 13,INK,89)
		if count:
			box(Rect2(pos+Vector2(54,3),Vector2(33,21)),JADE)
			lettering(pos+Vector2(54,19),str(count),13,PAPER,33)
		else:
			box(Rect2(pos+Vector2(4,4),Vector2(80,82)),Color("eee1c581"))
	draw_line(Vector2(475,478),Vector2(952,478),Color("c4a46e"),2)

func draw_icon(i: int):
	if i < 3:
		draw_texture(get_parent().slots.get_child(i+1).icon, Vector2.ZERO)
	elif i == 3:
		draw_texture_rect_region(LOGS,Rect2(0,2,16,12),Rect2(16,18,16,12))
	elif i == 4:
		draw_arc(Vector2(8,9),5,0,PI,12,INK,1.4)
		draw_rect(Rect2(12,2,1,8),INK)
		draw_rect(Rect2(2,7,7,3),Color("de6b51"))
		draw_rect(Rect2(6,5,4,3),Color("fd956d"))
	elif i < 8:
		draw_texture(crop_icons[i-5],Vector2.ZERO)
	elif i < 12:
		draw_texture_rect(Game.ITEMS[i-5].icon,Rect2(0,0,16,16),false)
	else:
		var color: Color = [Color("d7733b"),Color("318d8d"),Color("f3b024")][i-12]
		draw_rect(Rect2(2,6,3,6),color)
		draw_rect(Rect2(4,6,10,5),color)
		draw_rect(Rect2(6,5,6,7),color)
		draw_rect(Rect2(6,10,5,2),color.lightened(0.5))
		draw_rect(Rect2(11,7,1,1),INK)
