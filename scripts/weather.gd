extends CanvasLayer

# Hava: yağmurlu günlerde ekranda yağmur damlaları ve yağmur sesi.
# Evin içindeyken yağmur görünmez (çatı var), ses kısılır. Hangi günün yağmurlu olduğuna Game karar verir.

@export var player: Node2D

var rain := CPUParticles2D.new()
var sound := AudioStreamPlayer.new()

func _ready():
	# Damla resmi: 1x6 piksellik açık mavi bir çizgi (kodla oluşturuluyor).
	var drop := Image.create(1, 6, false, Image.FORMAT_RGBA8)
	drop.fill(Color(0.75, 0.85, 1.0, 0.6))
	rain.texture = ImageTexture.create_from_image(drop)
	rain.amount = 260
	# Damlalar alt kenara kadar ulaşsın. Sağdaki pay, rüzgârın sola
	# taşıdığı damlaların yerini doldurur. Boyutlar oyun alanına aittir.
	var size := get_viewport().get_visible_rect().size
	var drift := (size.y + 30) * 0.32
	rain.lifetime = (size.y + 30) / 610.0
	rain.preprocess = rain.lifetime   # ekran açılınca damlalar zaten havada olsun
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	var half_width := (size.x + drift) / 2.0
	rain.emission_rect_extents = Vector2(half_width, 10)
	rain.position = Vector2(half_width, -20)
	rain.direction = Vector2(-0.25, 1)
	rain.spread = 3.0
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 650.0
	rain.initial_velocity_max = 800.0
	rain.particle_flag_align_y = true   # damla düştüğü yöne doğru eğik dursun
	rain.scale_amount_min = 2.0
	rain.scale_amount_max = 3.0
	add_child(rain)
	sound.stream = preload("res://assets/audio/rain.wav")
	sound.bus = "SFX"
	sound.finished.connect(sound.play)
	add_child(sound)
	Game.day_started.connect(update)
	update()

func update():
	rain.emitting = Game.raining
	if Game.raining and not sound.playing:
		sound.play()
	elif not Game.raining:
		sound.stop()

func _process(_delta):
	var inside := player.global_position.x > 800   # evin içi haritada x > 800'de
	rain.visible = Game.raining and not inside
	sound.volume_db = -28.0 if inside else -12.0
