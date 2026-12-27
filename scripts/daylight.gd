extends CanvasModulate

# Gün ışığı: saat ilerledikçe dünyanın rengi değişir (sabah sıcak, öğlen beyaz,
# akşam turuncu, gece mavi-karanlık). Arayüz (CanvasLayer) bundan etkilenmez.

@export var colors: Gradient

func _process(_delta):
	var progress := Game.day_time / Game.DAY_LENGTH
	color = colors.sample(progress)
	# The sky turns blue after sunset, while the last hours stay readable.
	color = color.lerp(Color("616b9f"), smoothstep(0.65, 0.77, progress) * 0.78)
	if Game.raining:
		color *= Color(0.72, 0.76, 0.86)   # yağmurlu gün: daha gri ve soğuk
