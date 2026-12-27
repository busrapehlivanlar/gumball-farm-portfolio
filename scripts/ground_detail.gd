extends TileMapLayer

# Karo koordinatları ekim ve kayıt için sabit kalır. Arazi dokusu yüklenirken bir defa çizilir.
const PATH := Vector2i(1, 4)
const GRASS := Vector2i(2, 1)
const BLOOMS := [Color("fff6cf"), Color("ffbc95"), Color("ffe16b")]
const GREENS := [Color("40835a"),Color("539951"),Color("6fad50"),Color("8bbc55"),Color("a4ca62")]
const SOILS := [Color("c08a58"),Color("cd9560"),Color("d59f68"),Color("dfa96e"),Color("e6b477")]

var sky := ShaderMaterial.new()
var drift := 0.0

func _process(delta):
	drift = fposmod(drift + delta * 0.017, 100.0)
	sky.set_shader_parameter("drift", drift)

func _ready():
	var rng := RandomNumberGenerator.new()
	rng.seed = 841
	var noise := FastNoiseLite.new()
	noise.frequency = 0.023
	noise.fractal_octaves = 3
	var area := get_used_rect()
	var size := area.size * 16
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for cell in get_used_cells():
		var origin := (cell - area.position) * 16
		var path := get_cell_atlas_coords(cell) == PATH
		var palette := SOILS if path else GREENS
		for y in range(0,16,2):
			for x in range(0,16,2):
				var p := origin + Vector2i(x,y)
				var n := noise.get_noise_2d(p.x,p.y)
				var tone := clampi(roundi(2 + n * 2.8),0,4)
				image.fill_rect(Rect2i(p,Vector2i(2,2)),palette[tone])
		if path:
			draw_path(image,rng,origin,cell)
		else:
			draw_grass(image,rng,origin)
	var detail := Sprite2D.new()
	detail.centered = false
	detail.position = area.position * 16
	detail.texture = ImageTexture.create_from_image(image)
	var clouds := NoiseTexture2D.new()
	clouds.width = 256
	clouds.height = 256
	clouds.seamless = true
	clouds.noise = noise
	sky.shader = preload("res://shaders/meadow.gdshader")
	sky.set_shader_parameter("clouds", clouds)
	detail.material = sky
	add_child(detail)
	var shadows := Node2D.new()
	shadows.draw.connect(draw_shadows.bind(shadows))
	add_child(shadows)
	add_child(preload("res://scripts/farm_air.gd").new())

func draw_path(img: Image, rng: RandomNumberGenerator, origin: Vector2i, cell: Vector2i):
	for j in rng.randi_range(1,3):
		var p := origin + Vector2i(rng.randi_range(1,11), rng.randi_range(1,13))
		var width := rng.randi_range(1,4)
		img.fill_rect(Rect2i(p, Vector2i(width, 2)), Color("bc8054"))
		img.fill_rect(Rect2i(p, Vector2i(width, 1)), Color("eebb85"))
	for side in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		if get_cell_atlas_coords(cell + side) != GRASS:
			continue
		var depth := 2
		for i in 16:
			var edge := origin + Vector2i(i,0) if side.y else origin + Vector2i(0,i)
			if side.x + side.y > 0:
				edge += side * 15
			depth = clampi(depth + rng.randi_range(-1,1),1,4)
			for j in depth:
				img.set_pixelv(edge - side*j, GREENS[2])
			img.set_pixelv(edge - side*depth, Color("8e783e"))
			img.set_pixelv(edge - side*(depth+1), Color("b17c4e"))

func draw_grass(img: Image, rng: RandomNumberGenerator, origin: Vector2i):
	for j in rng.randi_range(1,4):
		var p := origin + Vector2i(rng.randi_range(2,12),rng.randi_range(4,14))
		img.fill_rect(Rect2i(p,Vector2i(3,1)),Color("538f47"))
		img.set_pixelv(p + Vector2i(1,-1),Color("a1cd51"))
		img.set_pixelv(p + Vector2i(-1,-1),Color("b0d55e"))
		if rng.randf() < 0.06:
			var bloom: Color = BLOOMS[rng.randi_range(0,2)]
			img.fill_rect(Rect2i(p + Vector2i(0,-3),Vector2i(3,1)),bloom)
			img.fill_rect(Rect2i(p + Vector2i(1,-4),Vector2i(1,3)),bloom)
			img.set_pixelv(p + Vector2i(1,-3),Color("ef963a"))

func draw_shadows(layer: Node2D):
	var widths := {"House":32, "Stall":27, "OrderBoard":14, "SellBox":14, "Mailbox":8, "DogHouse":17, "StallCrate":11}
	for key in widths:
		var p: Vector2 = get_parent().get_node(key).position
		layer.draw_set_transform(p + Vector2(4,0),0,Vector2(1,0.32))
		layer.draw_circle(Vector2.ZERO,widths[key],Color("243c473a"))
		layer.draw_circle(Vector2(-4,0),widths[key]*0.75,Color("2d304322"))
