extends Area2D

# Oyuncu alanın içindeyken üstte ipucu gösterir; E'ye basınca "used" sinyali verir.
# Ev kapısı, iç kapı ve yatak bunu kullanır.

signal used(player)

@export var hint := "E"

var player: Node2D

func _ready():
	$Hint.text = hint
	$Hint.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	if body.name == "Player":
		player = body
		$Hint.visible = true

func _on_body_exited(body):
	if body == player:
		player = null
		$Hint.visible = false

func _unhandled_input(event):
	if player and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		used.emit(player)
