extends TileMapLayer

signal tool_changed(index)
signal message(text)
const TILLED := Vector2i(11, 3)
const WATERED := Vector2i(2, 6)
const SEEDS := [Vector2i(15, 3), Vector2i(15, 2), Vector2i(15, 1)]   # havuç, şalgam, buğday

@export var player: Node2D
@export var crops: TileMapLayer
@export var ground: TileMapLayer

var tool := 0
var markers := {}
var ready_icon := preload("res://scripts/crop_art.gd").ready_icon()
# Giriş tamponu: karakter meşgulken (sulama animasyonu) basılan tık kısa süre saklanır,
# animasyon bitince uygulanır. Böylece tık "yutulmaz".
const BUFFER_TIME := 0.3
var buffered_at := -1.0
var buffered_cell: Vector2i

# Fare vurgusu: imlecin altındaki toprak karesini çerçeveler (yakınsa beyaz, uzaksa kırmızı).
# Balta seçiliyse çerçeve yerine imlecin altındaki ağaç parlar.
var cursor := Line2D.new()
var hovered_tree: Node2D = null

func _ready():
	crops.tile_set = preload("res://scripts/crop_art.gd").field_tiles()
	Game.day_started.connect(rain_water)
	tile_set = preload("res://scripts/crop_art.gd").soil_tiles(TILLED, WATERED)
	cursor.points = [Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]
	cursor.closed = true
	cursor.width = 1.0
	cursor.z_index = 3
	add_child(cursor)

func update_cursor():
	var cell := local_to_map(get_local_mouse_position())
	var tree: Node2D = tree_under_mouse() if tool == 6 else null
	if tree != hovered_tree:
		if hovered_tree:
			hovered_tree.set_highlight(false)
		if tree:
			tree.set_highlight(true)
		hovered_tree = tree
	cursor.visible = tool != 6 and ground.get_cell_source_id(cell) != -1
	cursor.position = map_to_local(cell)
	cursor.default_color = Color("fff5c4")
	if not is_near(cell):
		cursor.default_color = Color("f4777088")
	elif tool == 0 and get_cell_source_id(cell) != -1:
		cursor.default_color = Color("81ffc0") if crops.get_cell_source_id(cell) == -1 else Color("ff9666")

func is_near(cell):
	var player_cell := local_to_map(to_local(player.global_position))
	return abs(cell.x - player_cell.x) <= 1 and abs(cell.y - player_cell.y) <= 1

func _process(_delta):
	update_cursor()
	if buffered_at >= 0 and not player.busy:
		if Time.get_ticks_msec() / 1000.0 - buffered_at <= BUFFER_TIME:
			use_tool(buffered_cell)
		buffered_at = -1.0
func _unhandled_input(event):
	if event.is_action_pressed("use_tool"):
		use_tool()
	for i in 7:
		if event.is_action_pressed("seed_" + str(i + 1)):
			select_tool(i)

func select_tool(index: int):
	if get_tree().paused or Game.resting:
		return
	if index >= 1 and index <= 3 and Game.seed_lock(index - 1) != "":
		message.emit("%s kilitli (%s)." % [Game.ITEMS[index - 1].display_name, Game.seed_lock(index - 1)])
		Sound.play("locked")
		return
	buffered_at = -1.0
	tool = index
	tool_changed.emit(index)
	if tool == Game.TURNIP + 1:
		message.emit("Şalgam  •  3 ile ek, 5 ile sula, 6 ile topla. İki tanesini Defne’nin siparişi için ayır.")

func use_tool(cell: Vector2i = local_to_map(get_local_mouse_position())):
	if player.busy:
		# Aynı çapa vuruşundan kalan ikinci tık yeni kazılan yeri kapatmasın.
		if player.visible and tool != 0:
			buffered_cell = cell
			buffered_at = Time.get_ticks_msec() / 1000.0
		return
	if tool == 6:
		await chop()
		return
	# Sadece çiftliğin zemininde çalışır (evin içinde toprak sürülmez).
	if ground.get_cell_source_id(cell) == -1:
		return
	if not is_near(cell):
		message.emit("Çok uzak! Biraz yaklaş.")
		return
	var soil_empty := get_cell_source_id(cell) == -1
	var has_crop := crops.get_cell_source_id(cell) != -1
	var seed_kind := tool - 1   # 1-3. aletler tohum: 0 havuç, 1 şalgam, 2 buğday

	if tool == 0:
		if has_crop:
			show_growth(cell)
			return
		var day := Game.day
		await player.dig(to_global(map_to_local(cell)))
		if Game.day != day or Game.resting:
			return
		Sound.play("till")
		if soil_empty:
			set_cell(cell, 0, TILLED)
			burst(cell, Color(0.55, 0.38, 0.22))
			Game.use_energy(Game.TOOL_ENERGY)
		else:
			# Alttaki özgün zemin ve otlar aynen geri görünür.
			erase_cell(cell)
			burst(cell, Color("98c365"), 6)
			Game.popup(to_global(map_to_local(cell)), "Düzeltildi", Color("b9ffbb"))
	elif tool <= 3:
		if soil_empty:
			message.emit("Önce çapayla toprağı kaz (1).")
			return
		if has_crop:
			show_growth(cell)
			return
		if Game.seeds[seed_kind] <= 0:
			message.emit("Tohumun kalmadı! Evin solundaki dükkândan al.")
			Sound.play("locked")
			return
		Game.seeds[seed_kind] -= 1
		Game.changed.emit()
		crops.set_cell(cell, 0, SEEDS[seed_kind])
		Sound.play("plant")
		if Game.raining or get_cell_atlas_coords(cell) == WATERED:
			set_cell(cell, 0, WATERED)   # yağmurda ekilen tohum kendiliğinden ıslanır
			message.emit("Ekildi! Toprak ıslak, ekin büyüyor.")
		else:
			message.emit("Ekildi! Şimdi sula (5), sulanmayan ekin büyümez.")
		burst(cell, Color(0.45, 0.32, 0.2), 6)
	elif tool == 4 and has_crop:
		if get_cell_atlas_coords(cell) == WATERED:
			show_growth(cell)
			return
		set_cell(cell, 0, WATERED)
		message.emit("Sulandı! Yaklaşık 20 saniyede olgunlaşır.")
		player.water(to_global(map_to_local(cell)))
		Sound.play("water")
		burst(cell, Color(0.45, 0.7, 1.0))
		Game.use_energy(Game.TOOL_ENERGY)
	elif tool == 5 and has_crop:
		if crops.get_cell_atlas_coords(cell).x != 19:
			show_growth(cell)
			return
		var kind = SEEDS.find(Vector2i(15, crops.get_cell_atlas_coords(cell).y))
		var reward := Game.harvest(kind)
		clear_crop(cell)
		message.emit("Hasat • " + reward)
		Game.popup(to_global(map_to_local(cell)), reward, Color(0.7, 1.0, 0.5))
		Sound.play("harvest")
		burst(cell, Color("f7cc55") if kind == Game.WHEAT else Color("97d44e"), 8)
		player.shake()

func show_growth(cell: Vector2i):
	var stage := crops.get_cell_atlas_coords(cell).x - 15
	if stage == 4:
		message.emit("Olgunlaştı! 6’yı seçip ekine tıkla.")
	elif get_cell_atlas_coords(cell) != WATERED:
		message.emit("Toprak kuru. 5’i seçip ekine tıkla.")
	else:
		message.emit("Ekin büyüyor (%d/4). Ünlem çıkınca 6 ile topla." % stage)

# Yağmurlu sabah: kazılmış bütün karolar ıslanır.
func rain_water():
	if Game.raining:
		water_all()

# Sulanmayı bekleyen ekin sayısı (ekili, kuru ve henüz olgunlaşmamış kareler).
func dry_crops() -> int:
	var count := 0
	for cell in crops.get_used_cells():
		if crops.get_cell_atlas_coords(cell).x != 19 and get_cell_atlas_coords(cell) != WATERED:
			count += 1
	return count

func water_all():
	for cell in get_used_cells():
		set_cell(cell, 0, WATERED)

# Balta: farenin üstünde olduğu ağaca vurur (ağaç yakındaysa).
func chop():
	var tree: Node2D = tree_under_mouse()
	if tree == null:
		message.emit("Baltayı kullanmak için bir ağaca tıkla.")
		return
	var base: Vector2 = tree.global_position
	if player.global_position.distance_to(base) > 30:
		message.emit("Ağaca biraz yaklaş.")
		return
	await player.chop(base)
	tree.hit()
	player.shake(0.65, 0.12)
	burst_at(self, to_local(base) + Vector2(0,-7), Color("ecad62"), 5)
	Game.use_energy(Game.TOOL_ENERGY)

# Farenin üstünde olduğu (devrilmemiş) ağaç; yoksa null.
func tree_under_mouse():
	var mouse := get_global_mouse_position()
	for tree in get_tree().get_nodes_in_group("trees"):
		if not tree.felled and Rect2(tree.global_position + Vector2(-22, -56), Vector2(44, 62)).has_point(mouse):
			return tree
	return null

# Zamanlayıcı her 5 saniyede çağırır: sulanmış ekinler bir aşama büyür (4 aşamada olgunlaşır).
func grow():
	for cell in crops.get_used_cells():
		var tile := crops.get_cell_atlas_coords(cell)
		var is_wet := get_cell_atlas_coords(cell) == WATERED
		if is_wet and tile.x < 19:
			crops.set_cell(cell, 0, tile + Vector2i(1, 0))
			if tile.x == 18:
				add_marker(cell)
				message.emit("Bir ürün olgunlaştı! 6'ya bas ve topla")

# Karoda küçük bir parçacık patlaması (toprak, su damlası, yaprak).
func burst(cell, color: Color, amount := 10):
	burst_at(self, map_to_local(cell), color, amount)

# Aynı kısa efekti dünya veya arayüz üzerinde belirtilen noktada oynatır.
static func burst_at(layer: CanvasItem, point: Vector2, color: Color, amount: int, ui := false):
	var particles := CPUParticles2D.new()
	particles.position = point
	if ui:
		particles.process_mode = Node.PROCESS_MODE_ALWAYS
		particles.scale = Vector2(2,2)
		particles.local_coords = true
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.lifetime = 0.45
	particles.direction = Vector2.UP
	particles.spread = 70.0
	particles.initial_velocity_min = 25.0
	particles.initial_velocity_max = 50.0
	particles.gravity = Vector2(0, 160)
	particles.scale_amount_min = 1.0
	particles.scale_amount_max = 2.0
	particles.color = color
	particles.z_index = 2
	particles.finished.connect(particles.queue_free)
	layer.add_child(particles)
	particles.emitting = true

func add_marker(cell):
	var pin := Sprite2D.new()
	pin.texture = ready_icon
	pin.scale = Vector2(0.75,0.8)
	pin.position = crops.map_to_local(cell) + Vector2(6, -5)
	crops.add_child(pin)
	markers[cell] = pin
	var pop := pin.create_tween()
	pop.tween_property(pin, "position:y", pin.position.y, 0.32).from(pin.position.y - 5).set_trans(Tween.TRANS_BOUNCE)

func clear_crop(cell: Vector2i):
	crops.erase_cell(cell)
	set_cell(cell, 0, TILLED)
	if markers.has(cell):
		markers[cell].queue_free()
		markers.erase(cell)
