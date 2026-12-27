extends Node2D

# Kapı: oyuncuyu hedef noktaya taşır ve kameranın sınırlarını o bölgeye göre ayarlar.

@export var target: Marker2D
@export var camera_limits := Rect2()
@export var arrival_message := ""
@export var hint := "E: Gir"

func _ready():
	$Zone/Hint.text = hint
	$Zone.used.connect(enter)

func enter(player):
	Sound.play("click")
	player.move_to(target.global_position, camera_limits)
	if not arrival_message.is_empty():
		Game.message.emit(arrival_message)
