extends Node

const CHAPTERS := {
	2: ["Batıdan gelen koku", "Defne’nin bisiklet sepetinden bir avuç tohum döküldü. Şehirdeki serası kapanınca, dedemin sakladığı yerli tohumları çoğaltmak için geri dönmüş. Panoya ilk siparişi birlikte astık.\n\nDefne iki şalgam tohumu bıraktı. 3 ile ek, 5 ile sula, 6 ile topla. İki şalgamı pazarın altındaki panoya götür. E ile teslim edip 45 altın kazan."],
	3: ["Mavi kayık", "Gölün öbür ucundan üç kısa düdük sesi geldi. Çocukken Deniz’in şifresi buydu. Yıllardır tamir ettiği kayığı sonunda yüzdürmüş. Koydaki eski iskelenin ışıklarını bu gece o yakacak.\n\nGüneydeki göle git. İskelede E ile kayığa bin. Deniz’den G ile yem alabilirsin. Doğu tarlası da açıldı."],
	4: ["Bir kişilik daha", "Bir zamanlar iskelede üçümüz bir elmayı paylaşırdık. Bugün Defne bir sepet dolusu getirdi. Deniz, kayığından söktüğü tahtalarla sofraya bir sıra daha ekledi. Fındık en başa kuruldu.\n\nHer ağılda bir hayvanlık daha yer var. Yem için buğday ayırmayı unutma."],
	5: ["Fotoğrafın arkası", "Kayığı eski fotoğraftaki açıya çektik. Bu kez makineyi zamanlayıp ben de kareye girdim. Defne fotoğrafın arkasına tek satır yazdı.\n\n“Yarın da burada kahvaltı ederiz.”\n\nO anahtarı artık cebimde taşımıyorum. Kapının yanındaki çivide duruyor."]
}

var hud
var guide := Label.new()
var soil
var timer := 0.0
var win_pending := false
var reminder_time := 0.0

func setup(layer):
	hud = layer
	soil = hud.get_node("../Soil")
	hud.add_child(guide)
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide.add_theme_font_size_override("font_size", 16)
	guide.add_theme_color_override("font_color", Color("fff2cd"))
	guide.add_theme_constant_override("outline_size", 0)
	var card := StyleBoxFlat.new()
	card.bg_color = Color("193638ee")
	card.set_corner_radius_all(10)
	card.set_content_margin_all(10)
	card.content_margin_left = 18
	card.content_margin_right = 18
	guide.add_theme_stylebox_override("normal", card)
	Game.goal_reached.connect(func(): win_pending = true)
	update_guide()

func step() -> String:
	if Game.level >= 2 and Game.orders[0].get("defne", false) and Game.crops[Game.TURNIP].size() >= 2:
		return "Defne’nin siparişi hazır   •   Pazarın altındaki panoda E ile teslim et."
	if Game.legacy_access:
		return ""
	if Game.first_trade and Game.level == 1:
		return "Hasatla deneyim kazan. Defne 2. seviyede gelecek.    J   Defter"
	if Game.level == 2 and not Game.defne_home:
		return "Hasır şapkalı Defne’yi bul. Yakınındayken G ile konuş."
	if Game.first_trade:
		return ""
	if Game.seals.has(Game.Seal.HARVEST):
		return "5 / 5     Evin sağındaki sandıkta E ile ürün sakla veya sat."
	var planted: Array = soil.crops.get_used_cells()
	if not planted.is_empty():
		var dry := false
		for cell in planted:
			if soil.crops.get_cell_atlas_coords(cell).x == 19:
				return "4 / 5     6 ile sepeti seç. Ünlemli ekine tıkla."
			if soil.get_cell_atlas_coords(cell) != soil.WATERED:
				dry = true
		if dry:
			return "3 / 5     5 ile sulama kabını seç. Filize tıkla."
		return "4 / 5     Ekin büyüyor. Bu sırada E ile Fındık’ı sevebilirsin."
	if soil.get_used_cells().is_empty():
		return "1 / 5     WASD ile yürü. 1 ile çapayı seç, yanındaki toprağa tıkla."
	if Game.seeds[0] == 0:
		return "2 / 5     Sol tezgâhtan tohum al veya 4 ile buğday ek."
	return "2 / 5     2 ile havuç tohumunu seç. Koyu renkli toprağa tıkla."

func update_guide():
	var tip := step()
	if tip != guide.text:
		reminder_time = 0
	guide.visible = not tip.is_empty() and not get_tree().paused and not Game.resting and absf(soil.player.position.y) < 240 and (not Game.first_trade or reminder_time < 18 or (Game.level == 2 and not Game.defne_home))
	if tip != guide.text:
		guide.text = tip
		guide.reset_size()
		guide.position = Vector2((1152 - guide.size.x) / 2, 496)
		guide.modulate.a = 0
		guide.create_tween().tween_property(guide, "modulate:a", 1.0, 0.24)

func _process(delta):
	if not get_tree().paused and Game.first_trade and not Game.resting:
		reminder_time += delta
	timer -= delta
	if timer > 0:
		return
	timer = 0.15
	update_guide()
	if get_tree().paused or Game.resting or not Game.playing or soil.player.busy:
		return
	if Game.chapter < Game.level:
		Game.chapter += 1
		var page: Array = CHAPTERS[Game.chapter]
		hud.open_letter(page[0], page[1], "Bölüm %d   /   " % Game.chapter)
		guide.hide()
	elif win_pending:
		win_pending = false
		hud.show_win()
