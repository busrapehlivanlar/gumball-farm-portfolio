extends StaticBody2D

var player_near := false

func _on_zone_body_entered(body):
	if body.name == "Player":
		player_near = true
		$Hint.visible = true
		$Artwork.approach(true)

func _on_zone_body_exited(body):
	if body.name == "Player":
		player_near = false
		$Hint.visible = false
		$Artwork.approach(false)

func _unhandled_input(event):
	if player_near and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		$"../HUD".open_pantry()

func _ready():
	$Artwork.style_hint($Hint, -43)
