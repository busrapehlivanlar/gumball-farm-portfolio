extends StaticBody2D

# Posta kutusu: her sabah yeni bir çiftlik notu gelir (bayrak kalkar, üstünde "!" zıplar). E ile okunur.
# Notlar data/letters/*.tres dosyalarında; ilk hafta oyunu adım adım anlatır, sonra ipuçları sırayla gelir.
# Her notun sonuna yarının hava tahmini eklenir; bazı notlarla birlikte hediye (altın / tohum) gelir.

const EMPTY = preload("res://assets/mail/mailbox.png")
const NEW = preload("res://assets/mail/mailbox_new.png")

@export var hud: CanvasLayer
@export var letters: Array[Resource] = []   # LetterData, day > 0
@export var tips: Array[Resource] = []      # LetterData, ilk haftadan sonra sırayla

func _ready():
	$Zone.used.connect(open)
	Game.day_started.connect(update_flag)
	update_flag()
	var tween := create_tween().set_loops()
	tween.tween_property($Ready, "position:y", $Ready.position.y - 3, 0.4)
	tween.tween_property($Ready, "position:y", $Ready.position.y, 0.4)

func has_new_mail():
	return Game.mail_read_day < Game.day

func update_flag():
	$Sprite2D.texture = NEW if has_new_mail() else EMPTY
	$Ready.visible = has_new_mail()

func letter_for(day) -> LetterData:
	for letter in letters:
		if letter.day == day:
			return letter
	return tips[day % tips.size()]

func open(_player):
	Sound.play("click")
	var letter := letter_for(Game.day)
	var gift := ""
	if has_new_mail():
		Game.mail_read_day = Game.day
		gift = give_gift(letter)
		update_flag()
	hud.open_letter(letter.title, letter.text + "\n\n" + forecast() + gift)

func forecast():
	if Game.rain_tomorrow:
		return "Hava tahmini: yarın yağmur bekleniyor, ekinlerin kendiliğinden sulanacak."
	return "Hava tahmini: yarın hava güneşli."

# Notla gelen hediyeyi verir, notun altına yazılacak satırı döndürür.
func give_gift(letter: LetterData):
	var parts := []
	if letter.gift_gold > 0:
		Game.gold += letter.gift_gold
		parts.append("%d altın" % letter.gift_gold)
	if letter.gift_seed >= 0:
		Game.seeds[letter.gift_seed] += letter.gift_seed_count
		parts.append("%d %s tohumu" % [letter.gift_seed_count, Game.ITEMS[letter.gift_seed].display_name.to_lower()])
	if parts.is_empty():
		return ""
	Sound.play("coin")
	Game.changed.emit()
	return "\n\nPosta kutusunda bir de hediye vardı: " + ", ".join(parts) + "!"
