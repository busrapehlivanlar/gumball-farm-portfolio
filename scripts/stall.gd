extends StaticBody2D

# Tohum dükkânı tezgâhı: E ile dükkân paneli açılır.

@export var hud: CanvasLayer

func _ready():
	$Artwork.style_hint($Zone/Hint, -55)
	$Zone.used.connect(open)
	$Zone/Hint.visibility_changed.connect(func(): $Artwork.approach($Zone/Hint.visible))

func open(_player):
	Sound.play("click")
	hud.open_shop()
