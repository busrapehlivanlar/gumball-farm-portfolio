extends StaticBody2D

# Sipariş panosu: E ile sipariş paneli açılır.
# Teslim edilebilecek bir sipariş varsa panonun üstünde "!" zıplar.

@export var hud: CanvasLayer

func _ready():
	$Zone.used.connect(open)
	Game.changed.connect(update_sign)
	update_sign()
	var tween := create_tween().set_loops()
	tween.tween_property($Ready, "position:y", $Ready.position.y - 3, 0.4)
	tween.tween_property($Ready, "position:y", $Ready.position.y, 0.4)

func update_sign():
	var any := false
	for i in Game.orders.size():
		if Game.can_deliver(i):
			any = true
	$Ready.visible = any and Game.unlocked(2)
	$Zone/Hint.text = "E • Siparişler" if Game.unlocked(2) else "Pano • Sv. 2"

func open(_player):
	if not Game.unlocked(2):
		Game.message.emit("İlk siparişler Defne ile birlikte 2. seviyede gelir.")
		return
	Sound.play("click")
	hud.open_orders()
