extends StaticBody2D

# Şömine: E ile yak / söndür. Yanarken alev animasyonu, titreyen ışık ve çıtırtı sesi.

var lit := false

func _ready():
	$Zone.used.connect(toggle)
	Game.day_started.connect(burn_out)
	$Crackle.finished.connect($Crackle.play)
	show_fire()

func toggle(_player):
	if not lit:
		# Yakmak için 1 odun gerekir.
		if Game.wood < 1:
			Game.message.emit("Odun lazım! Baltayla (7) bir ağaç kes.")
			Sound.play("locked")
			return
		Game.wood -= 1
		Game.changed.emit()
		Game.message.emit("Şömine yandı. Yanarken uyursan sabah +%d enerji!" % Game.WARM_BONUS)
	lit = not lit
	Game.fire_lit = lit
	show_fire()

# Sabah olunca odun bitmiş, ateş sönmüştür.
func burn_out():
	lit = false
	Game.fire_lit = false
	show_fire()

func show_fire():
	$Fire.visible = lit
	$Light.visible = lit
	$Zone/Hint.text = "E: Söndür" if lit else "E: Yak"
	if lit:
		$Crackle.play()
	else:
		$Crackle.stop()

func _process(_delta):
	if lit:
		# Işık parlaklığı yavaşça dalgalanır, ateş titriyor gibi görünür.
		var t := Time.get_ticks_msec() / 1000.0
		$Light.energy = 0.55 + 0.1 * sin(t * 7.0) + 0.05 * sin(t * 13.0)
