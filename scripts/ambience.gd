extends Node

# Ortam sesi: gündüz kuş cıvıltısı, akşam 19:00'dan sonra cırcır böcekleri.
# Evin içindeyken (Interior bölgesinde) ses kısılır.

@export var player: Node2D

var birds := AudioStreamPlayer.new()
var crickets := AudioStreamPlayer.new()

func _ready():
	for sound in [birds, crickets]:
		sound.bus = "SFX"
		sound.finished.connect(sound.play)
		add_child(sound)
	birds.stream = preload("res://assets/audio/birds.wav")
	crickets.stream = preload("res://assets/audio/crickets.wav")
	birds.play()
	crickets.play()

func _process(_delta):
	var night := Game.hour >= 19
	var inside := player.global_position.x > 800
	var volume := -30.0 if inside else -8.0
	birds.volume_db = -80.0 if night or Game.raining else volume   # yağmurda kuşlar susar
	crickets.volume_db = volume if night else -80.0
