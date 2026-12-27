extends Node

signal look_changed
signal changed
signal message(text)
signal day_started
signal level_up(level)
signal goal_reached
signal game_lost   # bayılma hakları bitti (kaybetme paneli açılır)
signal day_ended(summary)   # gün bitti; summary = gün sonu özeti yazısı (uyku ekranında gösterilir)

# Ürünler: 0 havuç, 1 şalgam, 2 buğday (bunlar ekilir), 3 süt, 4 yumurta, 5 mantar (domuz bulur),
# 6 deniz kabuğu (göl kıyısında toplanır, bozulmaz, siparişlerde istenmez).
# Fiyat, tazelik ve tohum fiyatı data/items/*.tres dosyalarında (Inspector'dan düzenlenir).
const ITEMS: Array[ItemData] = [
	preload("res://data/items/carrot.tres"),
	preload("res://data/items/turnip.tres"),
	preload("res://data/items/wheat.tres"),
	preload("res://data/items/milk.tres"),
	preload("res://data/items/egg.tres"),
	preload("res://data/items/mushroom.tres"),
	preload("res://data/items/shell.tres"),
	preload("res://data/items/carp.tres"),
	preload("res://data/items/trout.tres"),
	preload("res://data/items/moonfish.tres"),
]
const CARP := 7
const TROUT := 8
const MOONFISH := 9
const SHELL := 6
const WHEAT := 2   # hayvan yemi buğdaydır
# Tohumlar dükkândan alınır (5'li paket fiyatı)
const SEED_PACK := 5
const START_GOLD := 20
const CLOCK_STEP := 4.0
const DAY_LENGTH := CLOCK_STEP * 120 # 06.00 – 02.00
var minutes := 0
var pantry := []
var first_trade := false
var chapter := 1
var legacy_access := false

func unlocked(required: int) -> bool:
	return legacy_access or level >= required
const CARROT := 0
const TURNIP := 1
const MAX_ENERGY := 100
const TOOL_ENERGY := 2
const MAX_FAINTS := 3    # bu kadar bayılan oyuncu kaybeder
const WARM_BONUS := 20   # şömine yanarken uyuyunca sabah fazladan enerji
const WOOD := 10         # yerdeki odun eşyasının türü (ürün değil, satılmaz)
const RAIN_CHANCE := 0.3 # bir günün yağmurlu başlama ihtimali
# Sipariş panosu: her sipariş 1-2 çeşit ürün ister, pazar fiyatının 1,5 katını öder.
const ORDER_COUNT := 3
const ORDER_BONUS := 1.5
const ORDER_WAIT := 20.0   # teslim edilen ya da çöpe atılan siparişin yerine yenisi kaç saniyede gelir

# Hayvanlar: her ağıl bir türü barındırır. Dükkândan alınır; seviye 4'te her ağıla +1 yer açılır.
# Ayarları data/animals/*.tres dosyalarında.
const ANIMALS := {
	"cow": preload("res://data/animals/cow.tres"),
	"chicken": preload("res://data/animals/chicken.tres"),
	"pig": preload("res://data/animals/pig.tres"),
}

# Seviye: XP_NEEDED[n] = n+1. seviyeye geçmek için gereken toplam XP.
const XP_NEEDED := [0, 18, 56, 120, 210]
const MAX_LEVEL := 5
const XP_HARVEST := 3
const XP_PRODUCT := 2
const XP_FEED := 2
const UNLOCKS := {
	2: "Şalgam tohumu açıldı!",
	3: "Doğudaki büyük tarlanın kapısı açıldı, domuz ağılı orada! Dükkânda domuz var.",
	4: "Ağıllar büyüdü: her ağıla bir hayvan daha alabilirsin.",
	5: "Çiftliğin en yüksek seviyede!",
}

var gold := 0
enum Seal { FRIEND, HARVEST, FISH }
var seals := {}
var wish_day := 0
var dog_seat = null   # null: takip ediyor, Vector2: oturduğu konum
var neighbors := {}
var camera_zoom := 3
var bait := 3
var fish_counts := {}
var defne_home := false
var fish_records := {}
var crops := []   # her ürün için hasat edildiği günlerin listesi
var seeds := [SEED_PACK, 0, 3]      # elimizdeki tohum sayısı (havuç, şalgam, buğday)
var herd := {}       # her türden kaç hayvan var: {"cow": 1, ...}
var fed := {}        # bugün o ağılın yemliğine buğday kondu mu
var produce := {}    # bu sabah o ağılda kaç ürün çıkacak (dün beslenen hayvan sayısı)
var xp := 0
var level := 1
var goal_level := 5
var day := 1
var day_time := 0.0
var hour := 6
var playing := false
var resting := false   # uyurken saat durur
var won := false   # hedef seviyeye ulaşıldı mı (sonra oynamaya devam edilebilir)
var faints := 0    # şimdiye kadar kaç kez bayıldı (MAX_FAINTS olunca oyun kaybedilir)
var energy := MAX_ENERGY
var wood := 0
var fire_lit := false
# Her sipariş ya {"items": {tür: adet}, "reward": altın} ya da bekleyen boş yer: {"wait": saniye}
var orders := []
var raining := false        # bugün yağmur var mı (ekinler kendiliğinden sulanır)
var rain_tomorrow := false  # yarının hava tahmini (mektupta yazar)
var mail_read_day := 0      # en son hangi günün mektubu okundu
# Bugün yapılanlar; gün sonu özetinde gösterilir, her sabah sıfırlanır.
var today := {}

# Menüde seçilen karakter renkleri: [isim, renk]
const HAIR_COLORS := [["Sarı", Color("ffd541")], ["Kahve", Color("8a5a32")], ["Siyah", Color("3a3440")], ["Kızıl", Color("e0602c")], ["Pembe", Color("f08ac8")]]
const EYE_COLORS := [["Mavi", Color("285cc4")], ["Yeşil", Color("3aa04a")], ["Kahve", Color("7a4a2a")], ["Mor", Color("8a4ad0")]]
const SHIRT_COLORS := [["Mavi", Color("285cc4")], ["Kırmızı", Color("c43a3a")], ["Yeşil", Color("3a9a4a")], ["Mor", Color("8040b0")], ["Turuncu", Color("e08a2a")]]
const PANTS_COLORS := [["Bal", Color("ffd541")], ["Kot", Color("45618e")], ["Ceviz", Color("754734")], ["Adaçayı", Color("57846b")], ["Kömür", Color("433c51")]]
const HATS := ["Şapkasız", "Hasır şapka", "Ponponlu bere", "Kasket"]
const OUTFITS := ["Klasik", "Çizgili", "Bahçıvan tulumu"]
var hat := 0
var outfit := 0
var pants := 0
var hair := 0
var eyes := 0
var shirt := 0

# Seçilen renkleri karakter shader'ına verir (oyuncu ve menüdeki önizleme kullanır).
func apply_colors(node: CanvasItem):
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/player_colors.gdshader")
	mat.set_shader_parameter("hair_color", HAIR_COLORS[hair][1])
	mat.set_shader_parameter("eye_color", EYE_COLORS[eyes][1])
	mat.set_shader_parameter("shirt_color", SHIRT_COLORS[shirt][1])
	mat.set_shader_parameter("pants_color", PANTS_COLORS[pants][1])
	mat.set_shader_parameter("outfit", outfit)
	node.material = mat

func close_friend(who: String) -> bool:
	return neighbors.get(who, {}).get("hearts", 0) >= 3

func start(goal):
	goal_level = goal
	minutes = 0
	pantry = []
	chapter = 1
	first_trade = false
	legacy_access = false
	neighbors = {}
	camera_zoom = 3
	dog_seat = null
	gold = START_GOLD
	seals = {}
	wish_day = 0
	bait = 3
	fish_counts = {}
	defne_home = false
	fish_records = {}
	crops = []
	ensure_item_slots()
	seeds = [SEED_PACK, 0, 3]
	herd = {"cow": 1, "chicken": 2, "pig": 0}
	fed = {"cow": false, "chicken": false, "pig": false}
	produce = {"cow": 0, "chicken": 0, "pig": 0}
	xp = 0
	level = 1
	won = false
	faints = 0
	wood = 0
	fire_lit = false
	orders = []
	new_orders()
	day = 1
	day_time = 0.0
	hour = 6
	energy = MAX_ENERGY
	raining = false
	rain_tomorrow = false
	mail_read_day = 0
	reset_today()
	resting = false
	playing = true
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")

# Önceki kayıtlarda balıklar için çanta yuvası yok.
func ensure_item_slots():
	while pantry.size() < ITEMS.size():
		pantry.append([])
	while crops.size() < ITEMS.size():
		crops.append([])

func earn_seal(seal: Seal):
	if seals.has(seal):
		return
	seals[seal] = true
	changed.emit()
	if pond_ready():
		announce_pond.call_deferred()
		Sound.play("day")

func announce_pond():
	if wish_day < day:
		message.emit("Üç mühür tamam! Güneydeki göletin kıyısında R ile dilek tut.")

func pond_ready() -> bool:
	return seals.size() == Seal.size()

func reset_today():
	today = {"harvested": 0, "collected": 0, "orders": 0, "gold": 0, "xp": 0}

func _process(delta):
	if not playing or resting:
		return
	tick_orders(delta)
	day_time += delta
	if day_time >= DAY_LENGTH:
		end_day(false)
		return
	var ticks := int(day_time / CLOCK_STEP)
	var next_minutes := (ticks % 6) * 10
	var next_hour := 6 + int(ticks / 6.0)
	if next_hour != hour:
		hour = next_hour
		minutes = next_minutes
		use_energy(1)
		if playing and hour in [23, 25]:
			message.emit("Saat %02d.00  •  02.00’den önce evde uyu." % (hour % 24))
	elif next_minutes != minutes:
		minutes = next_minutes
		changed.emit()

# Uyuyarak (slept = true) ya da bayılarak (02.00 / enerji bitti) gün biter.
func end_day(slept):
	if not playing:
		return
	var text := "Güzel bir uyku!"
	if not slept:
		faints += 1
		# Kaybetme: bayılma hakları bitti (hedefe ulaştıktan sonra artık kaybedilmez).
		if faints >= MAX_FAINTS and not won:
			playing = false
			SaveGame.delete()   # "Devam et" kaybedilmiş oyunu açmasın
			Sound.play("lose")
			game_lost.emit()
			return
		var lost := gold / 10
		gold -= lost
		text = "Bayıldın! Evde uyandın, %d altın kaybettin." % lost
		if not won:
			text += " Kalan bayılma hakkın: %d." % (MAX_FAINTS - faints)
	day += 1
	minutes = 0
	day_time = 0.0
	hour = 6
	energy = MAX_ENERGY
	if slept and fire_lit:
		energy += WARM_BONUS
		text += " Şömine sıcacıktı: +%d enerji!" % WARM_BONUS
	# Dün beslenen ağıllar bu sabah ürün verir (her hayvan bir tane).
	var any := false
	for animal in herd:
		produce[animal] = herd[animal] if fed[animal] else 0
		fed[animal] = false
		if produce[animal] > 0:
			any = true
	if any:
		text += " Hayvanlar ürün verdi, ağıllara bak!"
	new_orders()
	# Serin sandıkta her gece ürünün yaşı sabit kalır.
	for stack in pantry:
		for i in stack.size():
			stack[i] += 1
	var spoiled: int = remove_spoiled()
	if spoiled > 0:
		text += " %d ürün bozuldu, atıldı." % spoiled
	# Hava: dünkü tahmin bugün gerçekleşir, yarın için yeni tahmin yapılır.
	raining = rain_tomorrow
	rain_tomorrow = randf() < RAIN_CHANCE
	if raining:
		text += " Yağmur yağıyor, ekinler kendiliğinden sulandı."
	day_ended.emit(summary_text(text))
	reset_today()
	message.emit("%s Gün %d başladı." % [text, day])
	Sound.play("day")
	day_started.emit()
	changed.emit()
	# Yeni günün sabahı otomatik kayıt. call_deferred: sabah ürünleri sahneye eklendikten sonra kaydedilsin.
	SaveGame.save.call_deferred()

# Gün sonu özeti: bugün yapılanlar + gece olanlar.
func summary_text(night_text):
	var lines := [
		"Hasat edilen ürün: %d" % today.harvested,
		"Toplanan eşya (süt, yumurta, kabuk, odun...): %d" % today.collected,
		"Teslim edilen sipariş: %d" % today.orders,
		"Kazanılan altın: +%d" % today.gold,
		"Kazanılan XP: +%d" % today.xp,
		"",
		night_text,
		"Oyun kaydedildi.",
	]
	return "\n".join(lines)

func use_energy(amount):
	energy = max(energy - amount, 0)
	changed.emit()
	if energy == 0:
		end_day(false)

# Yerden toplanan eşya: odun ayrı sayılır, diğerleri çantaya ürün olarak girer.
func collect(kind):
	today.collected += 1
	if kind == WOOD:
		wood += 1
		changed.emit()
	else:
		add_crop(kind)
		add_xp(XP_PRODUCT)

# Tohumlar çantadaki ürünlerden ayrıdır. Yalnız tarla hasadı tohum verir:
# her hasat hem ürünü hem de aynı ekinden 2 tohum verir (havuç 2 ürün, diğerleri 1).
const HARVEST_SEEDS := 2
func harvest(kind: int) -> String:
	var amount := 2 if kind == CARROT else 1
	seeds[kind] += HARVEST_SEEDS
	add_crop(kind, amount)
	add_xp(XP_HARVEST)
	return "+%d %s  •  +%d tohum" % [amount, ITEMS[kind].display_name.to_lower(), HARVEST_SEEDS]

func add_crop(kind, amount := 1):
	if kind <= WHEAT:
		today.harvested += amount
		earn_seal(Seal.HARVEST)
	for i in amount:
		crops[kind].append(day)
	changed.emit()

# 0 = taze, 1 = bayat, 2 = bozuk. Taze süresi bitince bir gün bayat kalır, sonra bozulur.
func freshness(kind, harvest_day):
	var age: int = day - harvest_day
	var fresh_days: int = ITEMS[kind].fresh_days
	if age < fresh_days:
		return 0
	elif age == fresh_days:
		return 1
	return 2

func stale_count(kind):
	var count := 0
	for harvest_day in crops[kind]:
		if freshness(kind, harvest_day) == 1:
			count += 1
	return count

func remove_spoiled():
	var removed := 0
	for kind in crops.size():
		var kept := []
		for harvest_day in crops[kind]:
			if freshness(kind, harvest_day) == 2:
				removed += 1
			else:
				kept.append(harvest_day)
		crops[kind] = kept
	return removed

func sale_price(kind: int) -> int:
	if crops[kind].is_empty():
		return 0
	var price: int = ITEMS[kind].price
	return price if freshness(kind, crops[kind][0]) == 0 else floori(price * 0.5)

func transfer(kind: int, withdraw: bool) -> bool:
	var source: Array = pantry[kind] if withdraw else crops[kind]
	var dest: Array = crops[kind] if withdraw else pantry[kind]
	if source.is_empty():
		return false
	dest.append(source.pop_front())
	dest.sort()
	first_trade = true
	changed.emit()
	return true

func sell_one(kind: int) -> int:
	var price := sale_price(kind)
	if price <= 0:
		return 0
	crops[kind].pop_front()
	gold += price
	today.gold += price
	first_trade = true
	changed.emit()
	return price

# Tohum kilidi: şalgam 2. seviyede açılır. Kilitliyse sebebi döner.
func seed_lock(kind):
	if kind == 1 and level < 2:
		return "seviye 2 gerekli"
	return ""

# Dükkândan 5'li tohum paketi al. Para yetmezse false döner.
func buy_seeds(kind):
	if not seed_lock(kind).is_empty():
		message.emit(seed_lock(kind))
		return false
	if gold < ITEMS[kind].seed_price:
		message.emit("Yeterli altının yok!")
		return false
	gold -= ITEMS[kind].seed_price
	seeds[kind] += SEED_PACK
	message.emit("%d %s tohumu aldın." % [SEED_PACK, ITEMS[kind].display_name.to_lower()])
	changed.emit()
	return true

# Yemliğe 1 buğday koyar. Olmazsa sebebini mesajla söyler ve false döner.
func feed(animal):
	if herd[animal] == 0:
		message.emit("Bu ağılda hiç %s yok. Dükkândan alabilirsin." % ANIMALS[animal].display_name.to_lower())
		return false
	if fed[animal]:
		message.emit("Bugün zaten yem koydun.")
		return false
	if crops[WHEAT].is_empty():
		message.emit("Yem için buğday lazım! Buğday ek (4) ve hasat et.")
		Sound.play("locked")
		return false
	crops[WHEAT].pop_front()   # en eski buğday yem olur
	fed[animal] = true
	use_energy(TOOL_ENERGY)
	add_xp(XP_FEED)
	message.emit("%s beslendi! Yarın sabah ürün verecekler." % ANIMALS[animal].display_name)
	changed.emit()
	return true

func animal_limit(animal):
	return ANIMALS[animal].max_count + (1 if level >= 4 else 0)

# Hayvan satın alma kilidi; boşsa alınabilir.
func animal_lock(animal):
	if not unlocked(2):
		return "seviye 2 gerekli"
	if level < ANIMALS[animal].unlock_level:
		return "seviye %d gerekli" % ANIMALS[animal].unlock_level
	if herd[animal] >= animal_limit(animal):
		return "ağıl dolu"
	return ""

func buy_animal(animal):
	if animal_lock(animal) != "":
		return false
	if gold < ANIMALS[animal].price:
		message.emit("Yeterli altının yok!")
		return false
	gold -= ANIMALS[animal].price
	herd[animal] += 1
	message.emit("Yeni bir %s aldın! Ağılında seni bekliyor." % ANIMALS[animal].display_name.to_lower())
	changed.emit()
	return true

# --- Seviye ---

func add_xp(amount):
	xp += amount
	today.xp += amount
	while level < MAX_LEVEL and xp >= XP_NEEDED[level]:
		level += 1
		if level == 2 and not legacy_access:
			seeds[TURNIP] += 2
			orders[0] = defne_order()
		message.emit("Seviye %d! %s" % [level, UNLOCKS[level]])
		Sound.play("win")
		level_up.emit(level)
		if level == goal_level and not won:
			won = true
			goal_reached.emit()
	changed.emit()

# --- Sipariş panosu ---

# Şu an elde edilebilen ürünler: havuç ve buğday hep; şalgam seviye 2'den,
# hayvan ürünleri o hayvandan en az bir tane varsa.
func order_kinds():
	var kinds := [0, 2]
	if level >= 2:
		kinds.append(1)
	for animal in herd:
		if herd[animal] > 0:
			kinds.append(ANIMALS[animal].product)
	return kinds

func make_order():
	var kinds: Array = order_kinds()
	kinds.shuffle()
	var items := {}
	var value := 0
	for kind in kinds.slice(0, randi_range(1, 2)):
		var count := randi_range(1, 3)
		items[kind] = count
		value += ITEMS[kind].price * count
	return {"items": items, "reward": int(value * ORDER_BONUS)}

# Her sabah bütün siparişler yenilenir.
func defne_order() -> Dictionary:
	return {"items": {TURNIP: 2}, "reward": int(2 * ITEMS[TURNIP].price * ORDER_BONUS), "defne": true}

func new_orders():
	orders = []
	for i in ORDER_COUNT:
		orders.append(defne_order() if i == 0 and level >= 2 else make_order())

# Boş bekleyen yerlerin süresi dolunca yeni sipariş gelir.
func tick_orders(delta):
	for i in orders.size():
		if orders[i].has("wait"):
			orders[i].wait -= delta
			if orders[i].wait <= 0:
				orders[i] = make_order()
				changed.emit()

func is_waiting(index):
	return orders[index].has("wait")

# Beğenilmeyen siparişi çöpe atar; yerine biraz sonra yenisi gelir.
func discard(index):
	if not is_waiting(index):
		orders[index] = {"wait": ORDER_WAIT}
		changed.emit()

func can_deliver(index):
	if is_waiting(index):
		return false
	var order: Dictionary = orders[index]
	for kind in order.items:
		if crops[kind].size() < order.items[kind]:
			return false
	return true

func deliver(index):
	if not can_deliver(index):
		return
	var order: Dictionary = orders[index]
	for kind in order.items:
		for i in order.items[kind]:
			crops[kind].pop_front()   # en eski ürünü ver, taze olanlar çantada kalsın
	gold += order.reward
	today.gold += order.reward
	today.orders += 1
	orders[index] = {"wait": ORDER_WAIT}
	message.emit("Sipariş teslim edildi: +%d altın!" % order.reward)
	add_xp(order.reward / 4)
	changed.emit()

func order_text(order):
	var parts := []
	for kind in order.items:
		parts.append("%d %s" % [order.items[kind], ITEMS[kind].display_name])
	return ("Defne   •   " if order.get("defne", false) else "") + " + ".join(parts)

# Dünyada bir noktanın üstünden süzülerek yükselen kısa yazı ("+1 Havuç", "+25 altın").
func popup(pos: Vector2, text: String, color := Color.WHITE):
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_constant_override("outline_size", 3)
	label.modulate = color
	label.z_index = 50
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(80, 12)
	label.position = pos + Vector2(-40, -30)
	get_tree().current_scene.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 16, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.5)
	tween.tween_callback(label.queue_free)

func level_text():
	if level == MAX_LEVEL:
		return "Seviye %d (en yüksek)" % level
	return "Seviye %d   XP %d/%d" % [level, xp, XP_NEEDED[level]]

# XP çubuğu için: bu seviyede ne kadar ilerledik (0-1)
func level_progress():
	if level == MAX_LEVEL:
		return 1.0
	return float(xp - XP_NEEDED[level - 1]) / (XP_NEEDED[level] - XP_NEEDED[level - 1])

func clock_text():
	return "Gün %d   %02d:%02d%s" % [day, hour % 24, minutes, "   Yağmurlu" if raining else ""]
