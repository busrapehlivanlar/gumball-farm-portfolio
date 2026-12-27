extends StaticBody2D

# Kesilebilir ağaç: baltayla birkaç vuruşta devrilir, odun düşürür ve tamamen kaybolur.
# Birkaç gün sonra aynı yerde yeniden büyür. Değerler Inspector'dan ayarlanır.

const PICKUP = preload("res://scenes/pickup.tscn")

@export var hits_to_fell := 3
@export var wood_drop := 2
@export var regrow_days := 2

var hits := 0
var felled := false
var days_left := 0

func _ready():
	add_to_group("trees")
	Game.day_started.connect(new_day)

# Fare üstündeyken (balta seçiliyken) ağaç hafifçe parlar.
func set_highlight(on):
	$Sprite2D.self_modulate = Color(1.3, 1.3, 1.15) if on else Color.WHITE

func hit():
	if felled:
		return
	hits += 1
	Sound.play("chop")
	# Vuruşta ağaç hafifçe sallanır.
	var tween := create_tween()
	tween.tween_property($Sprite2D, "rotation", 0.06, 0.05)
	tween.tween_property($Sprite2D, "rotation", -0.06, 0.08)
	tween.tween_property($Sprite2D, "rotation", 0.0, 0.05)
	if hits >= hits_to_fell:
		fell()

func fell():
	felled = true
	hits = 0
	days_left = regrow_days
	Sound.play("fall")
	var tween := create_tween()
	tween.tween_interval(0.2)
	tween.tween_property($Sprite2D, "rotation", PI / 2, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property($Sprite2D, "modulate:a", 0.0, 0.5)
	tween.tween_callback(disappear)
	for i in wood_drop:
		var log := PICKUP.instantiate()
		log.kind = Game.WOOD
		log.position = global_position + Vector2(14 + i * 10, 8 - i * 6)
		get_parent().add_child.call_deferred(log)
	Game.message.emit("Ağaç devrildi! Odunları topla.")

func disappear():
	queue_redraw()
	# Ağaç yok olur; gövdesi de artık yolu kapatmaz.
	$Sprite2D.visible = false
	$Sprite2D.rotation = 0.0
	$Sprite2D.modulate.a = 1.0
	$CollisionShape2D.set_deferred("disabled", true)
	get_tree().call_group("farm_paths", "invalidate")

# Kayıttan yüklerken: ağaç kesilmiş olarak başlar.
func restore_felled(days):
	felled = true
	days_left = days
	disappear()

func new_day():
	if not felled:
		return
	days_left -= 1
	if days_left <= 0:
		felled = false
		queue_redraw()
		$CollisionShape2D.set_deferred("disabled", false)
		# Fidan gibi küçükten büyüyerek geri gelir.
		$Sprite2D.visible = true
		$Sprite2D.scale = Vector2(0.2, 0.2)
		create_tween().tween_property($Sprite2D, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _draw():
	if not felled:
		draw_set_transform(Vector2(6,0),0,Vector2(1,0.42))
		draw_circle(Vector2.ZERO,19,Color("16363d44"))
		draw_circle(Vector2(-4,0),11,Color("1b364032"))
