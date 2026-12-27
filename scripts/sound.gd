extends Node

# Ses yöneticisi (autoload): müzik döngüsü ve kısa efektler.
# Kullanım: Sound.play("coin")

const EFFECTS := {
	"till": preload("res://assets/audio/till.wav"),
	"plant": preload("res://assets/audio/plant.wav"),
	"water": preload("res://assets/audio/water.wav"),
	"harvest": preload("res://assets/audio/harvest.wav"),
	"coin": preload("res://assets/audio/coin.wav"),
	"click": preload("res://assets/audio/click.wav"),
	"locked": preload("res://assets/audio/locked.wav"),
	"caw": preload("res://assets/audio/caw.wav"),
	"day": preload("res://assets/audio/day.wav"),
	"win": preload("res://assets/audio/win.wav"),
	"lose": preload("res://assets/audio/lose.wav"),
	"chop": preload("res://assets/audio/chop.wav"),
	"fall": preload("res://assets/audio/fall.wav"),
	"bark": preload("res://assets/audio/bark.wav"),
	"meow": preload("res://assets/audio/meow.wav")
}

var music := AudioStreamPlayer.new()

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	music.stream = preload("res://assets/audio/music.wav")
	music.bus = "Music"
	music.finished.connect(music.play)
	add_child(music)
	music.play()

func play(effect):
	var player := AudioStreamPlayer.new()
	player.stream = EFFECTS[effect]
	player.bus = "SFX"
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()
