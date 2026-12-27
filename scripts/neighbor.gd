extends Node2D

@export var fisher := false
@export var stops: PackedVector2Array
@onready var player: Node2D = $"../Player"
@onready var paths = $"../FarmPaths"
var sprite := AnimatedSprite2D.new()
var caption := Label.new()
var route := PackedVector2Array()
var destination := -1
var facing := "down"
var hat := Node2D.new()
var leaving := false
var walk_time := 0.0
const WEST_SIGN := Vector2(-120, 8)
const COUNTER := Vector2(30, -800)

func _ready():
	Game.level_up.connect(update_arrival)
	update_arrival(Game.level)
	if not fisher and Game.defne_home:
		position = COUNTER
	sprite.sprite_frames = player.get_node("AnimatedSprite2D").sprite_frames
	sprite.position = Vector2(0, -7)
	var colors := ShaderMaterial.new()
	colors.shader = preload("res://shaders/player_colors.gdshader")
	colors.set_shader_parameter("hair_color", Color("494565") if fisher else Color("a74432"))
	colors.set_shader_parameter("eye_color", Color("342740"))
	colors.set_shader_parameter("shirt_color", Color("1d998f") if fisher else Color("ee5970"))
	sprite.material = colors
	add_child(sprite)
	add_child(hat)
	hat.draw.connect(draw_hat)
	add_child(caption)
	caption.size = Vector2(124, 24)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.z_index = 5
	caption.add_theme_font_size_override("font_size", 17)
	caption.add_theme_constant_override("outline_size", 2)

func draw_hat():
	if fisher:
		hat.draw_rect(Rect2(-6, -24, 12, 5), Color("26425c"))
		hat.draw_rect(Rect2(-5, -25, 10, 4), Color("48c0bb"))
		hat.draw_rect(Rect2(-7, -21, 14, 2), Color("176479"))
		hat.draw_rect(Rect2(-1, -27, 3, 3), Color("ffb656"))
	else:
		hat.draw_rect(Rect2(-6, -25, 12, 6), Color("874335"))
		hat.draw_rect(Rect2(-5, -25, 10, 4), Color("ffd170"))
		hat.draw_rect(Rect2(-6, -22, 12, 2), Color("c74750"))
		hat.draw_rect(Rect2(-10, -20, 20, 2), Color("955734"))
		hat.draw_rect(Rect2(-9, -20, 18, 1), Color("ffda76"))
		hat.draw_rect(Rect2(4, -23, 3, 3), Color("fff7da"))

func update_arrival(_level):
	var arrived := Game.unlocked(3 if fisher else 2)
	visible = arrived
	set_physics_process(arrived)
	set_process_unhandled_input(arrived)
	if arrived and modulate.a < 1.0:
		create_tween().tween_property(self, "modulate:a", 1.0, 0.7)
	elif not arrived:
		modulate.a = 0.0

func nearby() -> bool:
	return visible and position.distance_to(player.position) < 29

func _physics_process(delta):
	if not Game.playing or Game.resting:
		return
	var before := position
	var close := nearby()
	if not fisher:
		walk_defne(delta, close)
	var direction := player.position - position if close and not leaving else position - before
	if absf(direction.x) > absf(direction.y):
		facing = "side"
		sprite.flip_h = direction.x > 0
	elif direction.y != 0:
		facing = "up" if direction.y < 0 else "down"
	elif route.is_empty():
		facing = "down"
	sprite.play(("idle_" if before == position else "walk_") + facing)
	hat.position.y = 1 if sprite.frame == 1 else 0
	var zoom := get_viewport().get_camera_2d().zoom.x
	caption.scale = Vector2.ONE / zoom
	caption.position = Vector2(-62, -26) / zoom + Vector2(0, -27)
	caption.text = str(name) + (" • G" if close else "")
	caption.visible = fisher or position.distance_to(player.position) < 110

func walk_defne(delta: float, close: bool):
	if leaving:
		walk_time += delta
		if route.is_empty() or walk_time > 8:
			position = COUNTER
			route.clear()
			leaving = false
			Game.message.emit("Defne evine döndü. Batıdaki çiçekli tabelada E ile çiftliğine git.")
			return
	elif Game.defne_home or close:
		return
	else:
		var stop := int(Game.hour >= 9) + int(Game.hour >= 13) + int(Game.hour >= 18)
		if stop != destination and paths.rebuild_in == 0:
			route = paths.route(position, stops[stop])
			destination = stop
	if not route.is_empty():
		position = position.move_toward(route[0], 31 * delta)
		if position == route[0]:
			route.remove_at(0)

func _unhandled_input(event):
	if leaving or Game.resting or not nearby() or not event is InputEventKey:
		return
	if event.pressed and not event.echo and event.keycode == KEY_G:
		get_viewport().set_input_as_handled()
		talk()

# Günlük ilerleme yalnız ilk konuşmada sayılır. Eski kayıtların kalpleri korunur.
func greet(friend: Dictionary) -> String:
	if friend.day == Game.day or friend.hearts >= 3:
		return ""
	friend.day = Game.day
	if not fisher:
		friend.half = not friend.get("half", false)
		if friend.half:
			return ""
	friend.hearts += 1
	if friend.hearts == 3:
		if fisher:
			Game.bait += 6
		else:
			Game.seeds[1] += 5
		Game.changed.emit()
		return "Deniz sana 6 yem verdi. Artık her gün kaçırdığın ilk balığın yemini yenileyecek." if fisher else "Defne sana 5 şalgam tohumu verdi. Artık ballı elmalarını sana özel hazırlıyor (+25 enerji)."
	if friend.hearts == 1:
		if fisher:
			Game.add_crop(Game.SHELL)
			return "Deniz sana kıyıda bulduğu bir deniz kabuğunu verdi."
		Game.seeds[Game.CARROT] += 2
		Game.changed.emit()
		return "Defne sana iki havuç tohumu verdi."
	return ""

func talk():
	var key := str(name)
	var friend: Dictionary = Game.neighbors.get_or_add(key, {"day": 0, "hearts": 0})
	var gift := greet(friend)
	var visiting := not fisher and not Game.defne_home
	var text := dialogue(friend.hearts)
	if fisher and not friend.get("introduced", false):
		friend.introduced = true
		text = "Kayığın altındaki üç ismi hatırladın mı? Fırtınadan sonra onu yıllarca tersanede sakladım. Bu sabah suya indirdim. Ben Deniz. İlk atışı sen yap. Nilüferlerde E, ibre yeşile gelince tekrar E."
	if visiting:
		Game.defne_home = true
		leaving = true
		route = paths.route(position, WEST_SIGN)
	if gift != "":
		text += "\n\n" + gift
	Sound.play("coin" if gift != "" else "click")
	var hearts := "♥".repeat(friend.hearts) + "♡".repeat(3 - friend.hearts)
	$"../HUD".open_letter(key + "   " + hearts, text, "Balıkçı " if fisher else "Bahçıvan ")
	if not visiting:
		$"../HUD".open_market(fisher)

func dialogue(hearts: int) -> String:
	if fisher:
		if Game.raining or Game.hour >= 19:
			return "Suya bak, gümüş gibi parlıyor. Şimdi koya gidersen ibreyi altın çizgide durdur. Belki bir ay balığı yakalarsın!"
		if hearts == 1:
			return "Ben Deniz. İlk avın için sağımda, nilüferlerin önünde dur. E ile oltanı at, ibre yeşile gelince tekrar E’ye bas."
		return "Derin suda alabalık var. Benim rekorum 47 santim. Seninki kaç?"
	if not Game.defne_home:
		return "Ben Defne. Yıllar önce dedenin verdiği son tohumları sakladım. Şimdi batıdaki bahçemde her bahar yeniden açıyorlar. Sana da biraz ayırırım. Çiçekli tabelada E ile uğra."
	if hearts == 0:
		return "Bugün tanıştık. Yarın da uğrarsan sana ayırdığım tohumları verebilirim."
	if hearts == 1:
		return "Bahçeye hoş geldin. Annemin elma ağacını o eski kayığın küreğine bağlayıp kurtarmıştık. İlk meyvesini bu yıl verdi."
	if hearts == 2:
		return "Yolunu gözler oldum. Yorulduysan ballı elma sana 15 enerji verir."
	return "Hoş geldin dostum! Bugün bahçenden ne haber?"

func _draw():
	draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 8, Color("251b343d"))
