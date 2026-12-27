extends Node

# Kayıt / yükleme (autoload "SaveGame").
# Oyun her sabah, yeni gün başlayınca otomatik kaydedilir; ana menüdeki "Devam et" son kaydı yükler.
# Dosya: user://save.dat (Windows'ta %APPDATA%/Godot/app_userdata/Gumball Farm/).
# store_var / get_var sözlük, dizi, Vector2 gibi tipleri olduğu gibi saklar, dönüştürme gerekmez.

const PATH := "user://save.dat"
# Game autoload'undaki kaydedilen değişkenler
const LOOK_FIELDS := ["hair", "eyes", "shirt", "hat", "pants", "outfit"]
const GAME_FIELDS := ["pantry", "first_trade", "chapter", "legacy_access", "bait", "fish_counts", "defne_home", "neighbors", "camera_zoom", "dog_seat", "seals", "wish_day", "fish_records", "goal_level", "gold", "xp", "level", "won", "faints", "day", "energy", "wood", "seeds", "crops",
	"herd", "fed", "produce", "orders", "raining", "rain_tomorrow", "mail_read_day"] + LOOK_FIELDS

func has_save():
	return FileAccess.file_exists(PATH)

# Oyun kaybedilince kayıt silinir: menüde "Devam et" görünmez.
func delete():
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))

func read():
	if not has_save():
		return null
	var file := FileAccess.open(PATH, FileAccess.READ)
	return file.get_var()

# Menüdeki düğme için: kayıttaki gün
func saved_day():
	var data = read()
	return data.game.day if data else 0

func save():
	var scene := get_tree().current_scene
	if scene == null or scene.name != "Main" or not Game.playing:
		return
	var data := {"game": {}, "world": world_state(scene)}
	for field in GAME_FIELDS:
		data.game[field] = Game.get(field)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_var(data)

# Sahnedeki değişen şeyler: tarla karoları, ekinler, kesilmiş ağaçlar, yerdeki eşyalar.
func world_state(scene: Node):
	var state := {
		"soil": tiles(scene.get_node("Soil")),
		"crops": tiles(scene.get_node("Crops")),
		"trees": {},
		"pickups": [],
	}
	for tree in get_tree().get_nodes_in_group("trees"):
		state.trees[str(scene.get_path_to(tree))] = [tree.felled, tree.days_left]
	for item in get_tree().get_nodes_in_group("pickups"):
		if not item.is_queued_for_deletion():
			state.pickups.append([str(scene.get_path_to(item.get_parent())), item.kind, item.position])
	return state

# Bir karo katmanındaki dolu karolar: [[hücre, atlas koordinatı], ...]
func tiles(layer: TileMapLayer):
	var list := []
	for cell in layer.get_used_cells():
		list.append([cell, layer.get_cell_atlas_coords(cell)])
	return list

func load_game(keep_look := false):
	var data = read()
	if data == null:
		return
	# Önce yeni oyun gibi başla, sonra kayıttaki değerleri üstüne yaz (sahne bir sonraki karede yüklenir).
	Game.start(data.game.goal_level)
	# Önceki sürümlerde bu giysi seçimleri yoktu.
	if not keep_look:
		Game.hat = 0
		Game.pants = 0
		Game.outfit = 0
	for field in data.game:
		if keep_look and field in LOOK_FIELDS:
			continue
		Game.set(field, data.game[field])
	if not data.game.has("chapter"):
		Game.legacy_access = true
		Game.first_trade = true
		Game.chapter = Game.level
	Game.ensure_item_slots()
	# Eski bir kayıtta önceden yakalanmış balıkları da say.
	if not Game.fish_records.is_empty():
		Game.seals[Game.Seal.FISH] = true
	await get_tree().scene_changed
	await get_tree().process_frame   # ilk karede eklenen eşyalar (kumsal vb.) yerleşsin
	apply_world(get_tree().current_scene, data.world)
	Game.message.emit("Kayıt yüklendi. Gün %d, günaydın!" % Game.day)
	Game.changed.emit()

func apply_world(scene: Node, world: Dictionary):
	var soil: TileMapLayer = scene.get_node("Soil")
	var crops: TileMapLayer = scene.get_node("Crops")
	for pair in world.soil:
		soil.set_cell(pair[0], 0, pair[1])
	for pair in world.crops:
		crops.set_cell(pair[0], 0, pair[1])
		if pair[1].x == 19:   # olgun ekin: "!" işareti
			soil.add_marker(pair[0])
	for path in world.trees:
		var tree := scene.get_node_or_null(path)
		if tree and world.trees[path][0]:
			tree.restore_felled(world.trees[path][1])
	# Sahnenin kendi koyduğu eşyaları (ör. kumsalın yeni kabukları) kaldır, kayıttakileri geri koy.
	for item in get_tree().get_nodes_in_group("pickups"):
		item.queue_free()
	for entry in world.pickups:
		var parent := scene.get_node_or_null(entry[0])
		if parent == null:
			continue
		var item: Node2D = preload("res://scenes/pickup.tscn").instantiate()
		item.kind = entry[1]
		item.position = entry[2]
		parent.add_child(item)
		if parent.has_method("wash_up"):
			parent.washed_up.append(item)   # göldeki eşyalar ertesi sabah yine dalgayla gider
