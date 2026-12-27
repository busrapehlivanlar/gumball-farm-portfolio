extends Node2D

# Ağıl: çitini kendisi çizer, içine hayvanlarını yerleştirir, yemliği ve sabah ürünlerini yönetir.
# İnek, tavuk ve domuz ağılı aynı sahneyi kullanır; farkları Inspector'daki değerlerdir.
# Ağılın konumu çitin sol üst köşesidir.

const PICKUP = preload("res://scenes/pickup.tscn")
const TILE := 16
# Çit karoları (Fences katmanının atlasında)
const POST := Vector2i(0, 0)
const LEFT_END := Vector2i(1, 0)
const MIDDLE := Vector2i(2, 0)
const RIGHT_END := Vector2i(3, 0)

@export var animal := "cow"              # Game.ANIMALS içindeki anahtar
@export var animal_scene: PackedScene
@export var fences: TileMapLayer
@export var size := Vector2i(6, 5)       # çitin boyu (karo)
@export var spacing := Vector2(32, 20)   # hayvanlar arası mesafe (piksel)

var animals := []

func _ready():
	draw_fence()
	# Yemlik çitin alt kenarının ortasında, dışarıda durur.
	$Trough.position = Vector2(size.x * TILE / 2.0, size.y * TILE + 10)
	$Trough.set_full(Game.fed[animal])
	$Trough/Zone.used.connect(feed)
	Game.changed.connect(add_missing_animals)
	Game.day_started.connect(new_day)
	add_missing_animals()

func draw_fence():
	var origin := fences.local_to_map(fences.to_local(global_position))
	# İçeride eski çit parçası kalmasın (ağıl büyütülürse diye).
	for x in range(1, size.x - 1):
		for y in range(1, size.y - 1):
			fences.erase_cell(origin + Vector2i(x, y))
	for x in size.x:
		var tile := MIDDLE
		if x == 0:
			tile = LEFT_END
		elif x == size.x - 1:
			tile = RIGHT_END
		fences.set_cell(origin + Vector2i(x, 0), 0, tile)
		fences.set_cell(origin + Vector2i(x, size.y - 1), 0, tile)
	for y in range(1, size.y - 1):
		fences.set_cell(origin + Vector2i(0, y), 0, POST)
		fences.set_cell(origin + Vector2i(size.x - 1, y), 0, POST)

# i. hayvanın yeri: ağılın içini sıra sıra doldurur.
func slot(i: int) -> Vector2:
	var columns := maxi(1, int((size.x - 2) * TILE / spacing.x))
	var column := i % columns
	var row := i / columns
	return Vector2(TILE + spacing.x * (column + 0.5), TILE + spacing.y * (row + 1))

# Dükkândan alınan hayvanlar ağılda belirir.
func add_missing_animals():
	while animals.size() < Game.herd[animal]:
		var creature: Node2D = animal_scene.instantiate()
		creature.position = slot(animals.size())
		if randf() < 0.5:
			creature.scale.x = -1   # bazıları öbür yöne baksın
		add_child(creature)
		animals.append(creature)

func feed(_player):
	if Game.feed(animal):
		Sound.play("plant")
		$Trough.set_full(true)
		for creature in animals:
			show_heart(creature)

# Hayvanın üstünde yükselip kaybolan bir kalp
func show_heart(creature: Node2D):
	var heart := Label.new()
	heart.text = "♥"
	heart.modulate = Color(1, 0.35, 0.45)
	heart.add_theme_font_size_override("font_size", 10)
	heart.position = creature.position + Vector2(-3, -34)
	add_child(heart)
	var tween := heart.create_tween()
	tween.tween_property(heart, "position:y", heart.position.y - 12, 1.2)
	tween.parallel().tween_property(heart, "modulate:a", 0.0, 1.2)
	tween.tween_callback(heart.queue_free)

# Sabah: dün beslenen her hayvan bir ürün bırakır, yemliğin önünde sıralanır.
func new_day():
	$Trough.set_full(false)
	var count: int = Game.produce[animal]
	for i in count:
		var item := PICKUP.instantiate()
		item.kind = Game.ANIMALS[animal].product
		item.position = global_position + $Trough.position + Vector2((i - (count - 1) / 2.0) * 14, 16)
		get_parent().add_child.call_deferred(item)
	Game.produce[animal] = 0
