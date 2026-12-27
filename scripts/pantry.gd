extends PanelContainer

signal closed
var rows := []
var balance: Label
var receipt: Label
var empty: Label
var close: Button

func label(parent: Control, title: String, width: int, tint := Color("fff2d5")) -> Label:
	var item := Label.new()
	item.text = title
	item.custom_minimum_size.x = width
	item.add_theme_color_override("font_color", tint)
	item.add_theme_font_size_override("font_size", 16)
	parent.add_child(item)
	return item

func action(row: Control, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(94, 34)
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(callback)
	row.add_child(button)
	return button

func _ready():
	hide()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	label(header, "Serin sandık", 390).add_theme_font_size_override("font_size", 26)
	balance = label(header, "", 180, Color("ffda88"))
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label(box, "Depoda tazelik korunur. Satışta önce en eski ürün gider.", 0, Color("b9e2cd"))
	box.add_child(HSeparator.new())
	var headings := HBoxContainer.new()
	box.add_child(headings)
	for col in [["Ürün", 126], ["Çanta", 60], ["Depo", 56], ["Her tık bir adet", 200]]:
		label(headings, col[0], col[1], Color("ffda88"))
	for kind in Game.ITEMS.size():
		var line := HBoxContainer.new()
		box.add_child(line)
		label(line, Game.ITEMS[kind].display_name, 126)
		var carried := label(line, "", 60)
		var stored := label(line, "", 56)
		var put := action(line, "Sakla", move.bind(kind, false))
		var take := action(line, "Geri al", move.bind(kind, true))
		var sale := action(line, "", sell.bind(kind))
		var sale_style: StyleBoxFlat = sale.get_theme_stylebox("normal").duplicate()
		sale_style.bg_color = Color("855036")
		sale.add_theme_stylebox_override("normal", sale_style)
		sale.custom_minimum_size.x = 146
		rows.append([line, carried, stored, put, take, sale])
	empty = label(box, "Sandık boş. İlk hasadını getirdiğinde burada saklayabilir veya satabilirsin.", 0)
	receipt = label(box, "", 0, Color("a5ecca"))
	close = action(box, "Çiftliğe dön    Esc", func(): closed.emit())

func open():
	receipt.text = "Satış fiyatları altın cinsinden. Tohumların çantanda kalır."
	show()
	move_to_front()
	refresh()
	close.grab_focus()
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.16)

func refresh():
	balance.text = "%d altın" % Game.gold
	empty.show()
	for kind in rows.size():
		var row: Array = rows[kind]
		var amount: int = Game.crops[kind].size()
		var stock: int = Game.pantry[kind].size()
		row[0].visible = amount + stock > 0
		if not row[0].visible:
			continue
		empty.hide()
		row[1].text = str(amount)
		row[2].text = str(stock)
		row[3].disabled = amount == 0
		row[4].disabled = stock == 0
		row[5].disabled = amount == 0
		row[5].text = "Sat   +%d" % Game.sale_price(kind) if amount else "Depoda"
		if amount and Game.stale_count(kind) > 0:
			row[5].text += "  (bayat)"
	reset_size()
	position = ((get_viewport_rect().size - size) / 2).round()

func move(kind: int, withdraw: bool):
	if Game.transfer(kind, withdraw):
		receipt.text = Game.ITEMS[kind].display_name + (" çantaya alındı." if withdraw else " depoya kondu.")
		Sound.play("click")
		refresh()

func sell(kind: int):
	var earned := Game.sell_one(kind)
	if earned > 0:
		preload("res://scripts/soil.gd").burst_at(balance, Vector2(12, 10), Color("ffdf76"), 6, true)
		receipt.text = "%s satıldı.  +%d altın" % [Game.ITEMS[kind].display_name, earned]
		Sound.play("coin")
		refresh()
