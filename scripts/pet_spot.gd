extends "res://scripts/interact_zone.gd"

# Evcil hayvanı sevme alanı: köpeğin ve kedinin çocuk düğümü olarak durur, hayvanla birlikte hareket eder.
# E'ye basınca kalpler çıkar, hayvan sesini çıkarıp animasyonunu oynatır.
# Günün ilk sevişi XP verir. Davranış kodu (dog.gd / cat.gd) "petted" sinyalini dinleyip
# örneğin hayvanın mutluluğunu artırabilir.

signal petted

const XP_PET := 2

@export var animation := "bark"     # sevilince oynayacak animasyon (köpek: bark, kedi: meow)
@export var sound := "bark"         # Sound.EFFECTS içindeki ses adı
@export var pet_name := "Köpek"

var last_pet_day := 0

func _ready():
	super()
	used.connect(pet)

func pet(_player):
	var animal := get_parent() as Node2D
	var sprite: AnimatedSprite2D = animal.get_node("AnimatedSprite2D")
	Sound.play(sound)
	$Hint.visible = false
	sprite.play(animation)
	for i in 3:
		show_heart(animal, i)
	if last_pet_day < Game.day:
		last_pet_day = Game.day
		Game.add_xp(XP_PET)
		Game.popup(animal.global_position + Vector2(0, -14), "+%d XP" % XP_PET, Color(1, 0.85, 0.3))
		Game.message.emit("%s çok mutlu oldu!" % pet_name)
	petted.emit()
	await get_tree().create_timer(0.9).timeout
	if sprite.animation == animation:
		sprite.play("idle")
	$Hint.visible = player != null

# Hayvanın üstünde yükselip kaybolan küçük kalp; her biri biraz gecikmeli ve yana kaymış çıkar.
func show_heart(animal: Node2D, i: int):
	var heart := Label.new()
	heart.text = "♥"
	heart.modulate = Color(1, 0.35, 0.45)
	heart.add_theme_font_size_override("font_size", 10)
	heart.z_index = 50
	heart.position = animal.global_position + Vector2(-4 + (i - 1) * 7, -30)
	heart.modulate.a = 0.0
	get_tree().current_scene.add_child(heart)
	var tween := heart.create_tween()
	tween.tween_interval(i * 0.15)
	tween.tween_property(heart, "modulate:a", 1.0, 0.1)
	tween.tween_property(heart, "position:y", heart.position.y - 14, 0.7)
	tween.parallel().tween_property(heart, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tween.tween_callback(heart.queue_free)
