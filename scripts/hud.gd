extends CanvasLayer

signal summary_closed   # gün sonu özeti kapandı (yatak sabaha geçmek için bunu bekler)

const ITEMS = preload("res://assets/farming101/Farming 101 - free version/items icons/items.png")
const CHEST = preload("res://assets/farming101/Farming 101 - free version/outdoor stuff/house stuff + chest/chest.png")
const HELP := "Çapa ile kaz  •  Boş toprağı düzeltmek için tekrar çapala"

# Bu yazılar _ready'de panellere taşınır; yolları değişeceği için baştan değişkende tutulur.
@onready var gold_label: Label = $Gold
@onready var level_label: Label = $Quest
@onready var clock_label: Label = $Clock
@onready var energy_bar: ProgressBar = $Energy
@onready var message_label: Label = $Message
@onready var slots: HBoxContainer = $Slots
var clock := PanelContainer.new()
var market := VBoxContainer.new()
var album := preload("res://scripts/fish_album.gd").new()
var collection_button := Button.new()
var bag := Button.new()
var backpack := preload("res://scripts/backpack.gd").new()
var dog_status := Label.new()
var quest := Button.new()
var journal := preload("res://scripts/journal.gd").new()
var pantry := preload("res://scripts/pantry.gd").new()
const SCENERY = preload("res://scripts/vignette.gd")
var picture := SCENERY.new()
var shade := ColorRect.new()
var story := preload("res://scripts/story.gd").new()
var shop_balance := Label.new()
var livestock := false
var shop_tabs := []
var shop := PanelContainer.new()
var shop_buttons := []
var animal_buttons := {}      # hayvan türü -> dükkândaki düğmesi
var xp_bar := ProgressBar.new()
var win := PanelContainer.new()
var win_info := Label.new()
var lose := PanelContainer.new()   # bayılma hakları bitince açılan kaybetme paneli
var lose_info := Label.new()
var faint_label := Label.new()      # enerjinin altında: kalan bayılma hakkı
var letter := PanelContainer.new()
var letter_title := Label.new()
var letter_text := Label.new()
var summary := PanelContainer.new()
var summary_title := Label.new()
var summary_text := Label.new()
var paper := StyleBoxFlat.new()   # kâğıt görünümü (mesaj şeridi ve mektup)
var orders := PanelContainer.new()
var order_rows := []          # her satır: [yazı, teslim düğmesi]
var message_box := PanelContainer.new()
var message_tween: Tween
var slot_normal: StyleBoxFlat     # alet kutusunun normal görünüşü
var slot_selected: StyleBoxFlat   # seçili alet: altın çerçeve

func _ready():
	build_panels()
	add_slot("Çapa", ITEMS, Vector2(48, 16))
	add_slot("Havuç tohumu", CROP_ART.packet(0), Vector2.ZERO)
	add_slot("Şalgam", CROP_ART.packet(1), Vector2.ZERO)
	add_slot("Buğday", CROP_ART.packet(2), Vector2.ZERO)
	add_slot("Sula", ITEMS, Vector2(16, 16))
	add_slot("Topla", CHEST, Vector2(0, 0))
	add_slot("Balta", ITEMS, Vector2(80, 16))
	show_tool(0)
	shade.color = Color("0d1a32a3")
	shade.hide()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build_shop()
	build_orders()
	build_win()
	build_lose()
	build_letter()
	build_summary()
	for book in [journal, album, backpack]:
		add_child(book)
		book.hide()
		book.closed.connect(toggle_book.bind(book))
	add_child(pantry)
	pantry.closed.connect(close_pantry)
	for popup in [pantry, shop, orders, letter, win, lose]:
		popup.visibility_changed.connect(sync_shade.bind(popup))
	message_box.hide()
	clock.reset_size()
	add_child(story)
	story.setup(self)
	Game.game_lost.connect(show_lose)
	Game.day_ended.connect(show_summary)
	Game.changed.connect(refresh)
	Game.level_up.connect(celebrate_level)
	Game.message.connect(show_message)
	refresh()
	if Game.first_trade:
		show_message("Günaydın!  •  Evdeki yatakta E ile günü bitir.", 3.0)

# Sahnedeki düz yazıları ahşap panellerin içine taşır (tema: ui/wood_theme.tres).
func sync_shade(popup):
	if popup.visible:
		shade.show()
		shade.move_to_front()
		popup.move_to_front()
		shade.modulate.a = 0
		shade.create_tween().tween_property(shade, "modulate:a", 1.0, 0.16)
	else:
		shade.hide()

func build_panels():
	# Sol üst: altın, görev, enerji, çanta
	var stats := PanelContainer.new()
	stats.position = Vector2(10, 10)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	stats.add_child(column)
	add_child(stats)
	for node in [gold_label, level_label]:
		node.reparent(column)
	# Seviye yazısının altında ince bir XP çubuğu (altın rengi)
	xp_bar.custom_minimum_size = Vector2(200, 8)
	xp_bar.max_value = 1.0
	xp_bar.show_percentage = false
	var gold_fill: StyleBoxFlat = ThemeDB.get_project_theme().get_stylebox("fill", "ProgressBar").duplicate()
	gold_fill.bg_color = Color(1, 0.8, 0.25)
	xp_bar.add_theme_stylebox_override("fill", gold_fill)
	column.add_child(xp_bar)
	energy_bar.reparent(column)
	faint_label.add_theme_font_size_override("font_size", 14)
	faint_label.add_theme_color_override("font_color", Color(1, 0.7, 0.6))
	column.add_child(faint_label)
	gold_label.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	gold_label.add_theme_font_size_override("font_size", 22)
	energy_bar.custom_minimum_size = Vector2(200, 20)
	energy_bar.get_node("EnergyLabel").position = Vector2(8, -1)
	bag.add_theme_font_size_override("font_size", 15)
	bag.focus_mode = Control.FOCUS_NONE
	bag.pressed.connect(toggle_book.bind(backpack))
	column.add_child(bag)
	dog_status.add_theme_font_size_override("font_size", 14)
	column.add_child(dog_status)
	collection_button.focus_mode = Control.FOCUS_NONE
	collection_button.add_theme_font_size_override("font_size", 15)
	collection_button.pressed.connect(toggle_book.bind(album))
	quest.add_theme_font_size_override("font_size", 15)
	quest.focus_mode = Control.FOCUS_NONE
	quest.pressed.connect(toggle_book.bind(journal))

	# Sağ üst: saat
	add_child(clock)
	var side := VBoxContainer.new()
	clock.add_child(side)
	clock_label.reparent(side)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(quest)
	side.add_child(collection_button)
	clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	clock.resized.connect(place_clock)
	place_clock()

	# Üst orta: mesajlar kâğıt bir şeritte görünür, birkaç saniye sonra kaybolur.
	paper.bg_color = Color(0.96, 0.91, 0.78, 0.95)
	paper.border_color = Color(0.6, 0.45, 0.28)
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(4)
	paper.set_content_margin_all(6)
	paper.content_margin_left = 14
	paper.content_margin_right = 14
	message_box.add_theme_stylebox_override("panel", paper)
	message_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(message_box)
	message_label.reparent(message_box)
	message_label.add_theme_color_override("font_color", Color(0.3, 0.18, 0.08))
	message_label.add_theme_constant_override("outline_size", 0)
	message_label.add_theme_font_size_override("font_size", 16)

	# Alt orta: alet çubuğu
	var hotbar := PanelContainer.new()
	add_child(hotbar)
	slots.reparent(hotbar)
	slots.add_theme_constant_override("separation", 6)
	hotbar.resized.connect(func(): hotbar.position = Vector2((get_viewport().get_visible_rect().size.x - hotbar.size.x) / 2, get_viewport().get_visible_rect().size.y - hotbar.size.y - 6))

	# Duraklatma menüsünü de bir panelin içine al
	var pause_panel := PanelContainer.new()
	pause_panel.name = "Panel"
	$Pause.add_child(pause_panel)
	$Pause/Box.reparent(pause_panel)
	pause_panel.custom_minimum_size = Vector2(300, 0)
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pause_panel.grow_vertical = Control.GROW_DIRECTION_BOTH

	move_child($Pause, -1)   # duraklatma ekranı yeni panellerin de üstünde dursun

	var base: StyleBoxFlat = get_theme_default_stylebox("normal")
	slot_normal = base
	slot_selected = base.duplicate()
	slot_selected.border_color = Color(1, 0.85, 0.3)
	slot_selected.bg_color = Color(0.75, 0.52, 0.3)
	slot_selected.set_border_width_all(4)

func get_theme_default_stylebox(name):
	return ThemeDB.get_project_theme().get_stylebox(name, "Button")

# Üç tohum paketi aynı piksel desenini, farklı ürün renklerini kullanır.
const CROP_ART = preload("res://scripts/crop_art.gd")

func add_slot(title: String, image: Texture2D, corner: Vector2):
	var picture := AtlasTexture.new()
	picture.atlas = image
	picture.region = Rect2(corner, Vector2(16, 16))

	var slot := Button.new()
	slot.text = title
	slot.icon = picture
	slot.expand_icon = true
	slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	var index := slots.get_child_count()
	slot.custom_minimum_size = Vector2(116 if index in [1, 2, 3] else 76, 72)
	var key := Label.new()
	key.text = str(index + 1)
	key.position = Vector2(7, 4)
	key.add_theme_font_size_override("font_size", 14)
	key.add_theme_color_override("font_color", Color("ffe1a0"))
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(key)
	if index in [1, 2, 3]:
		var count := Label.new()
		count.name = "Count"
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count.add_theme_font_size_override("font_size", 14)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		slot.add_child(count)
		count.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		count.position += Vector2(-7, 4)
	slot.pressed.connect($"../Soil".select_tool.bind(index))
	if index == 0:
		slot.tooltip_text = "Boş toprağı tekrar çapalayarak düzeltebilirsin."
	slot.add_theme_font_size_override("font_size", 13)
	slot.focus_mode = Control.FOCUS_NONE
	slots.add_child(slot)

func show_tool(index):
	for i in slots.get_child_count():
		var slot: Button = slots.get_child(i)
		slot.add_theme_stylebox_override("normal", slot_selected if i == index else slot_normal)
		if i == index:
			slot.add_theme_stylebox_override("hover", slot_selected)
		else:
			slot.remove_theme_stylebox_override("hover")
		# Seçili alet hafifçe büyür.
		slot.pivot_offset = slot.size / 2
		create_tween().tween_property(slot, "scale", Vector2(1.06, 1.06) if i == index else Vector2.ONE, 0.1)

func place_clock():
	clock.position = Vector2(get_viewport().get_visible_rect().size.x - clock.size.x - 10, 10)

func set_fishing(active: bool):
	if dog_status.visible != active:
		return
	slots.get_parent().visible = not active
	dog_status.visible = not active
	quest.visible = not active and (Game.first_trade or Game.level > 1)
	collection_button.visible = not active and Game.unlocked(3)
	clock.reset_size()

func show_message(text, duration := 4.0):
	message_box.show()
	# İlk bildirimi dar etiketin eski genişliğiyle ölçme.
	message_label.size.x = 480
	message_label.text = text
	message_label.custom_minimum_size.x = 480
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_box.reset_size()
	message_box.reset_size.call_deferred()
	message_box.position = Vector2((get_viewport().get_visible_rect().size.x - message_box.size.x) / 2, 10)
	if message_tween:
		message_tween.kill()
	message_box.modulate.a = 1.0
	message_tween = create_tween()
	message_tween.tween_interval(duration)
	message_tween.tween_property(message_box, "modulate:a", 0.0, 0.6)

# Seviye yükseldiğinde XP yazısının yanında kısa bir kutlama gösterir.
func celebrate_level(_level):
	preload("res://scripts/soil.gd").burst_at(level_label, Vector2(75, 12), Color("ffda70"), 10, true)

func refresh():
	for kind in 3:
		var slot: Button = slots.get_child(kind + 1)
		var name: String = Game.ITEMS[kind].display_name
		var lock: String = Game.seed_lock(kind)
		slot.text = "%s tohumu" % name
		slot.get_node("Count").text = "×%d" % Game.seeds[kind] if lock.is_empty() else "Kilitli"
		slot.modulate = Color.WHITE if lock.is_empty() else Color(0.74, 0.74, 0.74)
		slot.tooltip_text = "%s tohumu • Çantada %d ürün" % [name, Game.crops[kind].size()] if lock.is_empty() else lock
	gold_label.text = "Altın: %d" % Game.gold
	level_label.text = Game.level_text()
	create_tween().tween_property(xp_bar, "value", Game.level_progress(), 0.3)
	clock_label.text = Game.clock_text()
	energy_bar.value = Game.energy
	energy_bar.get_node("EnergyLabel").text = "Enerji %d" % Game.energy
	faint_label.text = "Bayılma hakkı: %d / %d" % [Game.MAX_FAINTS - Game.faints, Game.MAX_FAINTS]
	faint_label.visible = Game.faints > 0 and not Game.won   # hedefe ulaşınca artık kaybedilmez
	bag.text = "C    Çanta"
	collection_button.visible = Game.unlocked(3) and dog_status.visible
	quest.visible = dog_status.visible and (Game.first_trade or Game.level > 1)
	slots.get_child(2).visible = Game.level >= 2
	collection_button.text = "B   Balıklar %d/3    •    Yem %d" % [Game.fish_records.size(), Game.bait]
	dog_status.text = "T • Fındık’ı oturt" if Game.dog_seat == null else "T • Fındık’ı çağır"
	quest.text = "J    Defter    •    %d / 3" % Game.seals.size()
	if Game.pond_ready():
		quest.text = "J   Dilek hakkın var!" if Game.wish_day < Game.day else "J   Çiftlik defteri"
	clock.reset_size()
	place_clock()
	refresh_shop()
	refresh_orders()

# Ortaya açılan panellerin ortak başlığı ve Kapat düğmesi.
func make_window(panel: PanelContainer, title_text: String, close_action: Callable):
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	panel.add_child(box)
	panel.visible = false
	add_child(panel)
	var close := Button.new()
	close.text = "Kapat (ESC)"
	close.pressed.connect(close_action)
	panel.set_meta("close_button", close)
	return box

func center(panel: PanelContainer):
	panel.reset_size()
	panel.position = (get_viewport().get_visible_rect().size - panel.size) / 2

# Tohum dükkânı: kodla kurulan küçük bir panel. Açıkken oyun durur.
func build_shop():
	var box: VBoxContainer = make_window(shop, "Köy pazarı", close_shop)
	var awning := SCENERY.new()
	awning.custom_minimum_size = Vector2(412, 16)
	box.add_child(awning)
	box.move_child(awning, 0)
	shop_balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_balance.add_theme_color_override("font_color", Color("ffdc91"))
	box.add_child(shop_balance)
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	for title in ["Tohumlar", "Hayvanlar"]:
		var tab := Button.new()
		tab.text = title
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(select_shop.bind(title == "Hayvanlar"))
		tabs.add_child(tab)
		shop_tabs.append(tab)
	for kind in 3:
		var button := Button.new()
		button.custom_minimum_size = Vector2(410, 48)
		button.icon = CROP_ART.packet(kind)
		button.add_theme_constant_override("h_separation", 14)
		button.pressed.connect(buy.bind(kind))
		box.add_child(button)
		shop_buttons.append(button)
	for animal in Game.ANIMALS:
		var button := Button.new()
		button.custom_minimum_size = Vector2(340, 40)
		button.pressed.connect(buy_animal.bind(animal))
		box.add_child(button)
		animal_buttons[animal] = button
	box.add_child(shop.get_meta("close_button"))

func select_shop(animals: bool):
	livestock = animals
	refresh_shop()
	center(shop)

func refresh_shop():
	shop_balance.text = "%d altın    •    " % Game.gold + ("Her sabah yem için buğday ayır" if livestock else "Bir pakette 5 tohum")
	shop_tabs[0].set_pressed_no_signal(not livestock)
	shop_tabs[1].set_pressed_no_signal(livestock)
	shop_tabs[1].disabled = not Game.unlocked(2)
	shop_tabs[1].text = "Hayvanlar" if Game.unlocked(2) else "Hayvanlar  •  Sv. 2"
	for kind in shop_buttons.size():
		var button: Button = shop_buttons[kind]
		button.visible = not livestock
		button.text = "%s    •    Çantada %d    •    %d altın" % [Game.ITEMS[kind].display_name, Game.seeds[kind], Game.ITEMS[kind].seed_price]
		button.disabled = false
		if kind == Game.TURNIP:
			button.text += "\n2 gün taze    •    Defne’ye 2 adet  →  45 altın"
			button.add_theme_font_size_override("font_size", 16)
		if Game.seed_lock(kind) != "":
			button.text = "Şalgam     •     Defne ile açılır (Sv. 2)"
			button.disabled = true
		elif Game.gold < Game.ITEMS[kind].seed_price:
			button.disabled = true
	for animal in animal_buttons:
		var button: Button = animal_buttons[animal]
		button.visible = livestock
		var info: AnimalData = Game.ANIMALS[animal]
		var lock: String = Game.animal_lock(animal)
		button.text = "%s  -  %d altın   (%d/%d)" % [info.display_name, info.price, Game.herd[animal], Game.animal_limit(animal)]
		if lock != "":
			button.text = "%s (%s)" % [info.display_name, lock]
		button.disabled = lock != "" or Game.gold < info.price

func open_pantry():
	if get_tree().paused or Game.resting:
		return
	get_tree().paused = true
	pantry.open()

func close_pantry():
	pantry.hide()
	get_tree().paused = false

func reveal(panel: Control):
	panel.move_to_front()
	panel.modulate.a = 0
	var rise := panel.create_tween().set_parallel()
	rise.tween_property(panel, "modulate:a", 1.0, 0.2)
	rise.tween_property(panel, "position:y", panel.position.y, 0.23).from(panel.position.y + 10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func open_shop():
	select_shop(false)
	center(shop)
	shop.visible = true
	get_tree().paused = true
	reveal(shop)
	shop_tabs[0].grab_focus()

func close_shop():
	Sound.play("click")
	shop.visible = false
	get_tree().paused = false

func buy_animal(animal):
	if Game.buy_animal(animal):
		Sound.play("coin")

func buy(kind):
	if Game.buy_seeds(kind):
		Sound.play("coin")

# Sipariş paneli: her satırda bir sipariş ve "Teslim et" düğmesi.
func build_orders():
	var box: VBoxContainer = make_window(orders, "Sipariş Panosu", close_orders)
	var note := Label.new()
	note.text = "Siparişler %50 daha çok kazandırır. Her sabah yenilenir.\nDeğiştir ile 20 saniye sonra yeni bir teklif al."
	note.add_theme_font_size_override("font_size", 14)
	box.add_child(note)
	for i in Game.ORDER_COUNT:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var text := Label.new()
		text.custom_minimum_size = Vector2(300, 0)
		var button := Button.new()
		button.custom_minimum_size = Vector2(130, 40)
		button.pressed.connect(deliver.bind(i))
		var trash := Button.new()
		trash.text = "Değiştir"
		trash.custom_minimum_size = Vector2(100, 40)
		trash.pressed.connect(discard.bind(i))
		row.add_child(text)
		row.add_child(button)
		row.add_child(trash)
		box.add_child(row)
		order_rows.append([text, button, trash])
	box.add_child(orders.get_meta("close_button"))

func refresh_orders():
	for i in order_rows.size():
		var text: Label = order_rows[i][0]
		var button: Button = order_rows[i][1]
		if i >= Game.orders.size():
			continue
		var trash: Button = order_rows[i][2]
		var order: Dictionary = Game.orders[i]
		if Game.is_waiting(i):
			text.text = "Yeni sipariş yolda... (%d sn)" % ceili(order.wait)
			text.modulate = Color(1, 1, 1, 0.5)
			button.text = "Teslim et"
			button.disabled = true
			trash.disabled = true
		else:
			text.text = "%s  →  %d altın" % [Game.order_text(order), order.reward]
			text.modulate = Color.WHITE
			if order.get("defne", false):
				text.modulate = Color("ffda9a")
				text.text = "Defne   •   Şalgam %d/2   →   %d altın" % [mini(2, Game.crops[Game.TURNIP].size()),order.reward]
			button.text = "Teslim et"
			button.disabled = not Game.can_deliver(i)
			trash.disabled = false

func open_orders():
	refresh_orders()
	center(orders)
	orders.visible = true
	get_tree().paused = true
	orders.get_meta("close_button").grab_focus()

func close_orders():
	Sound.play("click")
	orders.visible = false
	get_tree().paused = false

func deliver(index):
	Game.deliver(index)
	Sound.play("coin")

func discard(index):
	Game.discard(index)
	Sound.play("click")

# Hedef seviyeye ulaşınca: tebrik paneli; istersen oynamaya devam edersin.
func build_win():
	var box: VBoxContainer = make_window(win, "Tebrikler!", close_win)
	win_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(win_info)
	var menu := Button.new()
	menu.text = "Ana Menü"
	menu.pressed.connect(_on_menu_pressed)
	var close: Button = win.get_meta("close_button")
	close.text = "Oynamaya devam et"
	box.add_child(close)
	box.add_child(menu)

func show_win():
	win_info.text = "Çiftliğin %d. seviyeye ulaştı!\n%d günde, %d altınla." % [Game.level, Game.day, Game.gold]
	center(win)
	win.visible = true
	get_tree().paused = true
	win.get_meta("close_button").grab_focus()

# Mektup: kâğıt görünümlü panel. Açıkken oyun durur.
func build_letter():
	var box: VBoxContainer = make_window(letter, "", close_letter)
	var note := paper.duplicate()
	note.bg_color = Color("fff2d6")
	note.set_corner_radius_all(14)
	note.set_content_margin_all(20)
	letter.add_theme_stylebox_override("panel", note)
	box.get_child(0).free()   # ortak başlık yerine kendi başlığımız
	letter_title.add_theme_font_size_override("font_size", 22)
	letter_text.custom_minimum_size = Vector2(480, 0)
	letter_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	letter_text.add_theme_font_size_override("font_size", 18)
	letter_text.add_theme_constant_override("line_spacing", 4)
	for label in [letter_title, letter_text]:
		label.add_theme_color_override("font_color", Color(0.3, 0.18, 0.08))
		label.add_theme_constant_override("outline_size", 0)
		box.add_child(label)
	picture.custom_minimum_size = Vector2(480, 80)
	box.add_child(picture)
	box.move_child(picture, 0)
	box.add_child(market)
	box.add_child(letter.get_meta("close_button"))

func open_letter(title, text, prefix := "Çiftlik notu: "):
	market.hide()
	picture.visible = prefix.begins_with("Bölüm") or prefix in ["Bahçıvan ", "Balıkçı "]
	picture.scene = clampi(Game.chapter - 1, 1, 4) if prefix.begins_with("Bölüm") else (2 if prefix == "Balıkçı " else 1)
	picture.queue_redraw()
	letter.get_meta("close_button").text = "Devam et    E" if prefix.begins_with("Bölüm") else "Kapat    Esc"
	letter_title.text = prefix + title
	letter_text.text = text
	center(letter)
	letter.visible = true
	letter.modulate.a = 0
	letter.create_tween().tween_property(letter, "modulate:a", 1.0, 0.23)
	get_tree().paused = true
	letter.get_meta("close_button").grab_focus()

func close_letter():
	Sound.play("click")
	letter.visible = false
	get_tree().paused = false

# Bayılma hakları bitince: kaybetme paneli; baştan dene ya da ana menüye dön.
func build_lose():
	var box: VBoxContainer = make_window(lose, "Çiftlik elden gitti", _on_menu_pressed)
	lose_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(lose_info)
	var retry := Button.new()
	retry.text = "Baştan dene"
	retry.pressed.connect(_on_retry_pressed)
	box.add_child(retry)
	var menu: Button = lose.get_meta("close_button")
	menu.text = "Ana Menü"
	box.add_child(menu)
	lose.set_meta("retry_button", retry)

func show_lose():
	lose_info.text = "%d kez bayıldın, çiftlik bakımsız kaldı.\nSeviye %d'de kaldın (hedef %d), %d. gün." % [Game.MAX_FAINTS, Game.level, Game.goal_level, Game.day]
	center(lose)
	lose.visible = true
	get_tree().paused = true
	lose.get_meta("retry_button").grab_focus()

func _on_retry_pressed():
	Sound.play("click")
	lose.visible = false
	Game.start(Game.goal_level)   # aynı zorlukta yeni oyun (giriş hikâyesi atlanır)

# Gün sonu özeti: uyurken (ya da bayılınca) karanlık ekranda görünür.
func build_summary():
	var box: VBoxContainer = make_window(summary, "", close_summary)
	box.get_child(0).free()
	summary_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_title.add_theme_font_size_override("font_size", 26)
	summary_text.custom_minimum_size = Vector2(440, 0)
	summary_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(summary_title)
	box.add_child(summary_text)
	var wake: Button = summary.get_meta("close_button")
	wake.text = "Uyan (E)"
	box.add_child(wake)

func show_summary(text):
	summary_title.text = "Gün %d bitti" % (Game.day - 1)
	summary_text.text = text
	center(summary)
	summary.visible = true
	summary.get_meta("close_button").grab_focus()

func close_summary():
	if not summary.visible:
		return
	Sound.play("click")
	summary.visible = false
	summary_closed.emit()

func close_win():
	Sound.play("click")
	win.visible = false
	get_tree().paused = false

func toggle_book(book: Control):
	if not book.visible and (get_tree().paused or Game.resting or not Game.playing):
		return
	Sound.play("click")
	if book == backpack and not book.visible:
		backpack.switch(false)
	book.visible = not book.visible
	get_tree().paused = book.visible
	if book.visible:
		book.move_to_front()
		book.queue_redraw()

func _unhandled_input(event):
	if pantry.visible:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			close_pantry()
		return
	if letter.visible and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		close_letter()
		return
	if not Game.unlocked(3) and event is InputEventKey and event.pressed and event.keycode == KEY_B and not get_tree().paused:
		show_message("Balık albümünü Deniz 3. seviyede getirecek.")
		return
	var key: int = event.keycode if event is InputEventKey and event.pressed and not event.echo else KEY_NONE
	for book in [journal, album, backpack]:
		var shortcut := KEY_J if book == journal else (KEY_B if book == album else KEY_C)
		if book.visible or (key == shortcut and not get_tree().paused):
			if key == shortcut or event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				toggle_book(book)
			return
	if summary.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			close_summary()
		return
	for panel in [shop, orders, win, lose, letter]:
		if panel.visible:
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				panel.get_meta("close_button").pressed.emit()
			return
	if event.is_action_pressed("ui_cancel"):
		set_paused(not get_tree().paused)

func set_paused(value):
	get_tree().paused = value
	$Pause.visible = value
	if value:
		$Pause/Panel/Box/Continue.grab_focus()

func _on_continue_pressed():
	Sound.play("click")
	set_paused(false)

func _on_menu_pressed():
	Sound.play("click")
	win.visible = false
	lose.visible = false
	Game.playing = false
	set_paused(false)
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

const BAIT_OFFERS := [
	["Olta yemi", "bait", 1, 3],
	["Yem paketi", "bait", 5, 12],
	["Balıkçı kutusu", "bait", 10, 20]
]
const GARDEN_OFFERS := [
	["Havuç tohumu", "carrot", 2, 7],
	["Buğday tohumu", "wheat", 3, 13],
	["Ballı elma  (+15 enerji)", "apple", 1, 8]
]

func open_market(fisher: bool):
	for child in market.get_children():
		market.remove_child(child)
		child.queue_free()
	var status := Label.new()
	status.add_theme_color_override("font_color", Color("246449"))
	status.add_theme_constant_override("outline_size", 0)
	status.text = "Altın %d   •   Olta yemi %d" % [Game.gold, Game.bait] if fisher else "Altın %d   •   Enerji %d" % [Game.gold, Game.energy]
	market.add_child(status)
	for offer in (BAIT_OFFERS if fisher else GARDEN_OFFERS):
		if offer[1] == "apple" and Game.close_friend("Defne"):
			offer = ["Defne’nin ballı elması  (+25 enerji)", "apple", 1, 8]
		var button := Button.new()
		button.text = "%s  ×%d    •    %d altın" % [offer[0], offer[2], offer[3]]
		button.pressed.connect(buy_offer.bind(offer, status))
		market.add_child(button)
	market.show()
	center(letter)
	market.get_child(1).grab_focus()

func buy_offer(offer: Array, status: Label):
	var amount: int = offer[2]
	var cost: int = offer[3]
	if Game.gold < cost:
		status.text = "Altın yetersiz. Kalan altın %d" % Game.gold
		Sound.play("locked")
		return
	if offer[1] == "apple" and Game.energy >= Game.MAX_ENERGY:
		status.text = "Enerjin zaten dolu."
		Sound.play("locked")
		return
	Game.gold -= cost
	var stock := ""
	match offer[1]:
		"bait":
			Game.bait += amount
			stock = "Olta yemi %d" % Game.bait
		"apple":
			Game.energy = mini(Game.MAX_ENERGY, Game.energy + (25 if Game.close_friend("Defne") else 15))
			stock = "Enerji %d" % Game.energy
		"carrot", "wheat":
			var kind := Game.CARROT if offer[1] == "carrot" else Game.WHEAT
			Game.seeds[kind] += amount
			stock = "%s %d" % [offer[0], Game.seeds[kind]]
	status.text = "Satın aldın!   •   %s   •   Altın %d" % [stock, Game.gold]
	Game.changed.emit()
	Sound.play("coin")
