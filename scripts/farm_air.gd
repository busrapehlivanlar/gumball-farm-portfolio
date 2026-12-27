extends Node2D

# Local effects use the farm's world coordinates, independent of camera zoom.
@onready var farm := get_parent().get_parent()
@onready var ground: TileMapLayer = get_parent()
@onready var player: Node2D = farm.get_node("Player")
var elapsed := 0.0
var time := 0.0
var night := 0.0
var lights: Array[PointLight2D] = []
var motes := Node2D.new()
var last_step := Vector2.ZERO
var stride := 1
var prints: Array[Vector3] = []
var porch: Vector2
var market: Node2D
var porch_art := Node2D.new()

func _ready():
	var glow := GradientTexture2D.new()
	glow.width = 128
	glow.height = 128
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(1,0.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0,0.28,0.63,1])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.6), Color(1,1,1,0.17), Color.TRANSPARENT])
	porch = farm.get_node("House").position + Vector2(-8,-18)
	market = farm.get_node("Stall/Artwork")
	var points := [porch, market.global_position + Vector2(-22,-19), farm.get_node("SellBox").position + Vector2(0,-9),
		farm.get_node("DogHouse").position + Vector2(-10,-14), farm.get_node("Lake").position + Vector2(82,-39),
		farm.get_node("DefneFarm/Home").global_position + Vector2(-9,-18)]
	for p in points:
		var lamp := PointLight2D.new()
		lamp.position = p
		lamp.texture = glow
		lamp.texture_scale = [0.96,0.76,0.42,0.53,0.82,0.91][lights.size()]
		lamp.color = Color("ffb354")
		lamp.enabled = false
		lamp.energy = 0
		add_child(lamp)
		lights.append(lamp)
	for i in [3,4,5]:
		var housing := Node2D.new()
		housing.position = lights[i].position
		housing.z_index = 1
		add_child(housing)
		housing.draw.connect(draw_fixture.bind(housing, i == 4))
	porch_art.position = porch
	porch_art.z_index = 1
	add_child(porch_art)
	porch_art.draw.connect(draw_lantern)
	motes.z_index = 2
	var unlit := CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	motes.material = unlit
	add_child(motes)
	motes.draw.connect(draw_motes)
	last_step = player.position

func draw_lantern():
	porch_art.draw_rect(Rect2(-1,-7,2,6),Color("482939"))
	porch_art.draw_rect(Rect2(-3,-4,6,8),Color("492637"))
	porch_art.draw_rect(Rect2(-4,-4,8,1),Color("804535"))
	porch_art.draw_rect(Rect2(-2,-2,4,5),Color("eb9146"))
	porch_art.draw_rect(Rect2(-1,-2,2,4),Color("ffe299"))

# Kulübe ve Defne’nin evine duvar feneri, iskeleye direk çizer.
func draw_fixture(node: Node2D, dock: bool):
	if dock:
		node.draw_rect(Rect2(-2,3,4,16), Color("563337"))
		node.draw_rect(Rect2(-1,3,1,15), Color("c58851"))
	node.draw_rect(Rect2(-3,-4,6,8), Color("452938"))
	node.draw_rect(Rect2(-4,-4,8,1), Color("8c5639"))
	node.draw_rect(Rect2(-2,-2,4,5), Color("bb874a"))

func _process(delta):
	elapsed += delta
	if elapsed < 1.0/30.0:
		return
	time += elapsed
	elapsed = 0.0
	var here := player.position
	visible = absf(here.y) < 400 or absf(here.y-1600) < 220 or absf(here.y+800) < 160
	if not visible or Game.resting:
		prints.clear()
		last_step = here
		return
	night = smoothstep(17.5,20.0,6.0+20.0*Game.day_time/Game.DAY_LENGTH)
	var brightness := night
	for i in lights.size():
		lights[i].enabled = brightness > 0 and absf(lights[i].position.y - here.y) < 400
		lights[i].energy = brightness * (0.65 + 0.035*sin(time*4+i) + 0.02*sin(time*9))
	var travel := here - last_step
	if travel.length() >= 8:
		if travel.length() < 20 and ground.get_cell_atlas_coords(ground.local_to_map(here)) == ground.PATH:
			var pos := (last_step + travel.normalized().orthogonal()*stride*2).round()
			prints.append(Vector3(pos.x,pos.y,time))
			stride *= -1
		last_step = here
	while not prints.is_empty() and time - prints.front().z > 2:
		prints.pop_front()
	queue_redraw()
	motes.queue_redraw()

func _draw():
	for mark in prints:
		var alpha := 1.0 - (time-mark.z)/2.0
		draw_rect(Rect2(mark.x-1,mark.y,3,2), Color(0.32,0.15,0.09,alpha*0.42))
		if not Game.raining and alpha > 0.88:
			var lift := roundf((1.0-alpha)*31)
			draw_rect(Rect2(mark.x-1,mark.y-lift,2,1), Color(1,0.87,0.66,(alpha-0.88)*4))
		if Game.raining and alpha > 0.82:
			draw_ring(Vector2(mark.x,mark.y), (1-alpha)*5)
	if not Game.raining:
		return
	var origin := (player.position / 48).floor()
	for i in 90:
		var cell := origin + Vector2(i%12-6, floori(i/12.0)-3)
		var phase := time*1.35 + sin(cell.dot(Vector2(17,31)))*75
		var t := fposmod(phase,1.0)
		if t > 0.5:
			continue
		var pos := (cell*48 + Vector2(23,23) + Vector2(sin(floor(phase)*17),cos(floor(phase)*9))*21).round()
		if ground.get_cell_atlas_coords(ground.local_to_map(pos)) == ground.PATH:
			draw_ring(pos,t*2)

func draw_ring(p: Vector2, progress: float):
	draw_set_transform(p,0,Vector2(1,0.45))
	draw_circle(Vector2.ZERO,1+progress*5,Color(0.82,0.95,1,0.9*(1-progress)),false,1.4)
	draw_set_transform(Vector2.ZERO)

func draw_motes():
	if night > 0:
		var power := night
		for i in lights.size():
			if not lights[i].enabled:
				continue
			var p := lights[i].position
			if i == 1:
				p.y -= roundf(2*market.opening)
			motes.draw_circle(p,10,Color(1,0.61,0.14,0.08*power))
			motes.draw_circle(p,6,Color(1,0.64,0.15,0.16*power))
			motes.draw_rect(Rect2(p-Vector2(1,2),Vector2(2,4)),Color(1.65,1.18,0.57,power))
	if Game.raining or night <= 0 or absf(player.position.y) > 400:
		return
	for i in 128:
		var p := Vector2((i*139)%912-260,(i*83)%400-195)
		if ground.get_cell_atlas_coords(ground.local_to_map(p)) != ground.GRASS:
			continue
		p += Vector2(9*sin(time*0.7+i),5*cos(time+i*11))
		var intensity := night*smoothstep(-0.35,0.92,sin(time*2+i*7))
		motes.draw_circle(p.round(),4,Color(0.85,1,0.28,0.13*intensity))
		motes.draw_rect(Rect2(p.round(),Vector2(2,1)),Color(1,1,0.5,intensity))
