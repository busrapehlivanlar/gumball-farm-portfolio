extends Control

const BACKPACK = preload("res://scripts/backpack.gd")
var dressing := BACKPACK.new()
var farmer := BACKPACK.make_portrait()
var edited := false

func _ready():
	$Box/Hint.text = "Bir avuç tohum, eski bir fotoğraf.\nKıyıdaki çiftliğine geri dön."
	$Box/Hint.add_theme_font_size_override("font_size", 17)
	$Box/Hint.add_theme_color_override("font_color", Color("bde2d4"))
	$Box/Easy.text = "Kısa öykü   ·   4. seviye"
	$Box/Normal.text = "Tam öykü   ·   5. seviye"
	$Box/Look.text = "Çiftçini tasarla"
	$Box.move_child($Box/Continue, 2)
	$Box.move_child($Box/Normal, 3)
	$Box.move_child($Box/Look, 5)
	$Box.add_theme_constant_override("separation", 10)
	for button in [$Box/Normal, $Box/Easy, $Box/Look, $Box/Quit, $Box/Continue]:
		button.add_theme_font_size_override("font_size", 18)
		button.custom_minimum_size.y = 40
		var style: StyleBoxFlat = button.get_theme_stylebox("normal").duplicate()
		if button == $Box/Continue or (button == $Box/Normal and not SaveGame.has_save()):
			style.bg_color = Color("f4c47d")
			style.border_color = Color("ca894d")
			button.add_theme_color_override("font_color", Color("35263a"))
			button.add_theme_color_override("font_focus_color", Color("35263a"))
			button.add_theme_color_override("font_hover_color", Color("fff8df"))
			button.add_theme_constant_override("outline_size", 0)
		elif button == $Box/Quit:
			style.bg_color = Color("213c40")
		button.add_theme_stylebox_override("normal", style)
	var frame: StyleBoxFlat = $Panel.get_theme_stylebox("panel").duplicate()
	frame.bg_color = Color("18353bf9")
	frame.set_corner_radius_all(12)
	$Panel.add_theme_stylebox_override("panel", frame)
	$Box.modulate.a = 0
	create_tween().tween_property($Box, "modulate:a", 1.0, 0.45)
	farmer.position = Vector2(333,512)
	farmer.scale = Vector2(8,8)
	add_child(farmer)
	dressing.menu_mode = true
	dressing.hide()
	add_child(dressing)
	dressing.closed.connect(toggle_look)
	Game.look_changed.connect(refresh_look)
	# Kayıt varsa "Devam et" görünür ve seçili gelir.
	$Box/Continue.visible = SaveGame.has_save()
	$Box/Continue.text = "Devam et (Gün %d)" % SaveGame.saved_day()
	if SaveGame.has_save():
		$Box/Continue.grab_focus()
	else:
		$Box/Normal.grab_focus()
	$Box/Music/Slider.value = db_to_linear(AudioServer.get_bus_volume_db(1))
	$Box/Effects/Slider.value = db_to_linear(AudioServer.get_bus_volume_db(2))

func refresh_look():
	edited = true
	Game.apply_colors(farmer)

func toggle_look():
	dressing.visible = not dressing.visible
	$Box.visible = not dressing.visible
	$Panel.visible = not dressing.visible
	farmer.visible = not dressing.visible
	if not dressing.visible:
		$Box/Look.grab_focus()

func _unhandled_input(event):
	if dressing.visible and event.is_action_pressed("ui_cancel"):
		toggle_look()
		get_viewport().set_input_as_handled()

func _on_continue_pressed():
	Sound.play("click")
	SaveGame.load_game(edited)

func _on_easy_pressed():
	Sound.play("click")
	start_intro(4)

func _on_normal_pressed():
	Sound.play("click")
	start_intro(5)

# Yeni oyun önce giriş hikâyesini açar; hikâye bitince intro.gd Game.start'ı çağırır.
func start_intro(goal):
	if SaveGame.has_save():
		var confirm := ConfirmationDialog.new()
		confirm.title = "Yeni bir çiftlik"
		confirm.dialog_text = "İlk sabah kaydında eski çiftliğinin üzerine yazılacak.\nYeni bir öyküye başlamak istiyor musun?"
		confirm.ok_button_text = "Yeni oyuna başla"
		confirm.cancel_button_text = "Vazgeç"
		add_child(confirm)
		confirm.confirmed.connect(begin.bind(goal))
		confirm.canceled.connect(confirm.queue_free)
		confirm.popup_centered()
		return
	begin(goal)

func begin(goal):
	Game.goal_level = goal
	get_tree().change_scene_to_file("res://scenes/intro.tscn")

func _on_quit_pressed():
	get_tree().quit()

func _on_music_changed(value):
	AudioServer.set_bus_volume_db(1, linear_to_db(value))

func _on_effects_changed(value):
	AudioServer.set_bus_volume_db(2, linear_to_db(value))
	Sound.play("click")
