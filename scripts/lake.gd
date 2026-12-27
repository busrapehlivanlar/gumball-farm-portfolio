extends Node2D

# Göl kıyısı: her sabah kumsala dalgalar birkaç deniz kabuğu ve odun bırakır.
# Toplanmayanları ertesi sabah dalgalar geri alır (birikmezler).

const PICKUP = preload("res://scenes/pickup.tscn")

@export var shells_min := 3
@export var shells_max := 5
@export var wood_max := 2

var washed_up := []   # kumsalda duran eşyalar

func _ready():
	Game.day_started.connect(wash_up)
	wash_up()
	# Kayık suda hafifçe sallanır.
	var tween := create_tween().set_loops()
	tween.tween_property($Boat, "position:y", $Boat.position.y + 1.5, 1.2).set_trans(Tween.TRANS_SINE)
	tween.tween_property($Boat, "position:y", $Boat.position.y, 1.2).set_trans(Tween.TRANS_SINE)

func wash_up():
	for item in washed_up:
		if is_instance_valid(item):
			item.queue_free()
	washed_up.clear()
	var spots := $BeachSpots.get_children()
	spots.shuffle()
	var shells := randi_range(shells_min, shells_max)
	var wood := randi_range(1, wood_max)
	for i in mini(shells + wood, spots.size()):
		var item := PICKUP.instantiate()
		item.kind = Game.SHELL if i < shells else Game.WOOD
		item.position = spots[i].position
		add_child.call_deferred(item)
		washed_up.append(item)
