extends Area2D

# Yerdeki ürün (süt, yumurta, mantar, deniz kabuğu, odun): oyuncu üstünden geçince çantaya girer.

@export var kind := 3

func _ready():
	add_to_group("pickups")   # kayıt sistemi yerdeki eşyaları bu grupla bulur
	if kind == Game.WOOD:
		var log := AtlasTexture.new()
		log.atlas = preload("res://assets/bloomseed/Bloomseed - Free Asset Pack/Environment/Props/Static/Wood.png")
		log.region = Rect2(16, 18, 16, 12)
		$Sprite2D.texture = log
	else:
		$Sprite2D.texture = Game.ITEMS[kind].icon   # resim ürünün .tres dosyasında
	body_entered.connect(_on_body_entered)
	# Hafifçe yukarı aşağı sallanır, toplanabilir olduğu belli olsun.
	var tween := create_tween().set_loops()
	tween.tween_property($Sprite2D, "position:y", -9.0, 0.5)
	tween.tween_property($Sprite2D, "position:y", -6.0, 0.5)

func _on_body_entered(body):
	if body.name == "Player":
		Game.collect(kind)
		body.shake(0.35, 0.10)
		Game.message.emit("Odun topladın!" if kind == Game.WOOD else "%s topladın!" % Game.ITEMS[kind].display_name)
		Sound.play("harvest")
		Game.popup(global_position, "+1 Odun" if kind == Game.WOOD else "+1 " + Game.ITEMS[kind].display_name)
		queue_free()
