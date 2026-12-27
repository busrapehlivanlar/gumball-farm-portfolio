extends Node2D

enum State { IDLE, WAIT, BITE, LANDED }
const LAKE_DOCK := Vector2(92, 1602)
const LAKE_BOUNDS := Rect2(-320, 1410, 640, 380)
const FISH_COLORS := [Color("ff9752"), Color("75e8bb"), Color("ffdc56")]
@onready var player = $"../../Player"
@onready var hint: Label = $UI/Panel/Lines/Hint
@onready var hud = $"../../HUD"
var state := State.IDLE
var elapsed := 0.0
var delay := 0.0
var spot := 0
var center := 0.5
var caught := 0
var result := ""

func _ready():
	Game.day_started.connect(reset)

func reset():
	state = State.IDLE
	elapsed = 0
	hint.hide()
	queue_redraw()

func in_cove() -> bool:
	return absf(player.global_position.y - global_position.y) < 100

func near_boat() -> bool:
	return player.global_position.distance_to(LAKE_DOCK) <= 27

func local_player() -> Vector2:
	return to_local(player.global_position)

func nearest_spot() -> int:
	return 0 if local_player().x < 20 else 1

func can_cast() -> bool:
	return absf(local_player().x - get_parent().SPOTS[nearest_spot()]) < 24

func moon_tide() -> bool:
	return Game.hour >= 19 or Game.raining

func marker() -> float:
	return pingpong(elapsed * (0.85 if spot == 0 else 1.1), 1.0)

func _unhandled_input(event):
	if Game.resting or not Game.playing or player.busy or not event.is_action_pressed("interact"):
		return
	if near_boat():
		if not Game.unlocked(3):
			Game.message.emit("Deniz kayığı onarıyor. 3. seviyede iskeleye dön.")
			get_viewport().set_input_as_handled()
			return
		player.velocity = Vector2.ZERO
		player.move_to(global_position + Vector2(-96, 37), Rect2(-192, 2292, 384, 216))
		Sound.play("water")
		Game.message.emit("Ayışığı Koyu")
	elif in_cove():
		match state:
			State.IDLE:
				if local_player().x < -100:
					player.velocity = Vector2.ZERO
					player.move_to(LAKE_DOCK, LAKE_BOUNDS)
					Sound.play("water")
					reset()
				elif can_cast():
					cast()
			State.WAIT:
				miss("Çok erken! Şamandıranın batmasını bekle.")
			State.BITE:
				reel()
			State.LANDED:
				reset()
	else:
		return
	get_viewport().set_input_as_handled()

func cast():
	if Game.bait <= 0:
		Sound.play("locked")
		Game.message.emit("Yemin bitti. İskelenin solunda Deniz ile G tuşuyla konuş.")
		return
	if Game.energy <= 2:
		Game.message.emit("Olta atmak için dinlenmen gerek.")
		return
	Game.bait -= 1
	spot = nearest_spot()
	state = State.WAIT
	elapsed = 0
	delay = randf_range(1.25, 2.6)
	center = randf_range(0.3, 0.7)
	player.velocity = Vector2.ZERO
	player.facing = "up"
	player.sprite.play("idle_up")
	Game.use_energy(2)
	Sound.play("water")

func miss(text: String):
	if Game.close_friend("Deniz") and Game.neighbors.Deniz.get("refund_day", 0) != Game.day:
		Game.neighbors.Deniz.refund_day = Game.day
		Game.bait += 1
		Game.changed.emit()
		text += " Deniz ilk kaçan balığın yemini yeniledi."
	reset()
	Sound.play("locked")
	Game.message.emit(text)

func reel():
	var error := absf(marker() - center)
	if error > (0.17 if spot == 0 else 0.13):
		miss("Balık kaçtı! İbre yeşildeyken E'ye bas.")
		return
	var perfect := error <= 0.045
	caught = Game.CARP if spot == 0 else Game.TROUT
	if perfect and moon_tide():
		caught = Game.MOONFISH
	var length := randi_range(16, 35) + (caught - Game.CARP) * 12 + (10 if perfect else 0)
	var record: bool = length > Game.fish_records.get(caught, 0)
	Game.fish_counts[caught] = Game.fish_counts.get(caught, 0) + 1
	Game.fish_records[caught] = maxi(length, Game.fish_records.get(caught, 0))
	var item: ItemData = Game.ITEMS[caught]
	result = "%s  •  %d cm  •  %d altın" % [item.display_name, length, item.price]
	if record:
		result += "  ★ Rekor"
	state = State.LANDED
	var hook := Vector2(get_parent().SPOTS[spot], -31)
	preload("res://scripts/soil.gd").burst_at(self, hook, Color("b5f6ff"), 7)
	elapsed = 0
	Sound.play("coin")
	player.shake(0.7)
	Game.earn_seal(Game.Seal.FISH)
	Game.collect(caught)
	if perfect:
		Game.add_xp(2)
		Game.popup(player.global_position, "Kusursuz! +4 XP", Color.GOLD)

func _process(delta):
	$LakeHint.visible = near_boat()
	$LakeHint.text = "E • Ayışığı Koyu" if Game.unlocked(3) else "Kayık onarımda  •  Seviye 3"
	$UI.visible = in_cove() and not Game.resting
	hud.set_fishing($UI.visible)
	if not in_cove() or Game.resting:
		if state != State.IDLE or hint.visible:
			reset()
		return
	elapsed += delta
	hint.visible = true
	$UI/Panel/Lines/Tip.text = "Ay balığı zamanı! Altın çizgiyi tuttur." if moon_tide() else "Yağmurda veya 19.00’dan sonra altın çizgiyi tuttur."
	$UI/Panel/Lines/Records.text = "Yem  ×%d      •      B  Balık albümü     %d/3" % [Game.bait, Game.fish_records.size()]
	if state in [State.WAIT, State.BITE] and (not can_cast() or nearest_spot() != spot):
		reset()
		return
	match state:
		State.IDLE:
			if local_player().x < -100:
				hint.text = "E • Göle dön"
			elif can_cast():
				var kind := Game.CARP if nearest_spot() == 0 else Game.TROUT
				hint.text = "E • Olta at   |   %s" % ("Nilüferler" if kind == Game.CARP else "Derin su")
				hint.text += "   |   1 yem + 2 enerji"
				if Game.bait == 0:
					hint.text = "Yem bitti  •  Solda Deniz’den al (G)"
			elif $"../../Deniz".nearby():
				hint.text = "G • Deniz’den yem al     |     Olta at →"
			else:
				hint.text = "← Nilüferler     •     Derin su →"
		State.WAIT:
			hint.text = "Bekle… Balık vurunca çubuk açılacak."
			if elapsed >= delay:
				state = State.BITE
				elapsed = 0
				Sound.play("click")
				player.shake(0.5)
		State.BITE:
			hint.text = "Yeşilde E ile çek!   •   Altın çizgi +2 XP"
			if elapsed >= 3.3:
				miss("Balık yemi kapıp kaçtı!")
		State.LANDED:
			hint.text = result
			if elapsed > 2.2:
				reset()
	queue_redraw()

func _draw():
	if not in_cove() or Game.resting:
		return
	if state == State.IDLE:
		return
	var hook := Vector2(get_parent().SPOTS[spot], -31)
	var hand := local_player() + Vector2(6, -12)
	var end := hand + Vector2(9, -25)
	if state == State.LANDED:
		var t := minf(1, elapsed * 1.8)
		var pos := hook.lerp(hand + Vector2(-6, -20), t) - Vector2(0, 36 * sin(t * PI))
		draw_fish(pos.round(), FISH_COLORS[caught - Game.CARP])
		return
	draw_line(hand, end, Color("592c2c"), 3)
	draw_line(hand, end, Color("ffa353"), 1)
	if state == State.WAIT:
		var t := minf(1, elapsed * 3)
		hook = end.lerp(hook, t) - Vector2(0, 24 * sin(t * PI) + sin(elapsed * 5))
	else:
		hook.y += sin(elapsed * 22) * 2 + 3
	draw_line(end, hook, Color(1, 1, 1, 0.8), 0.7)
	draw_circle(hook, 3, Color.WHITE)
	draw_rect(Rect2(hook.round() - Vector2(2, 3), Vector2(4, 3)), Color("ff4444"))
	if state == State.BITE:
		var width := 17 if spot == 0 else 13
		draw_rect(Rect2(-53, -68, 106, 13), Color("422139"))
		draw_rect(Rect2(-51, -66, 102, 9), Color("ac5444"))
		draw_rect(Rect2(-50 + center * 100 - width, -66, width * 2, 9), Color("4dd794"))
		draw_rect(Rect2(-54.5 + center * 100, -66, 9, 9), Color("ffcd42"))
		draw_rect(Rect2(-51 + marker() * 100, -70, 2, 17), Color.WHITE)
		draw_rect(Rect2(-50, -54, 100 * (1 - elapsed / 3.3), 1), Color.WHITE)

func draw_fish(p: Vector2, color: Color):
	draw_rect(Rect2(p + Vector2(-10, -4), Vector2(4, 8)), color)
	draw_rect(Rect2(p + Vector2(-6, -3), Vector2(14, 6)), color.darkened(0.25))
	draw_rect(Rect2(p + Vector2(-4, -4), Vector2(10, 8)), color)
	draw_rect(Rect2(p + Vector2(-3, 2), Vector2(8, 2)), Color("fff2ce"))
	draw_rect(Rect2(p + Vector2(3, -2), Vector2(2, 2)), Color("201e34"))
	for i in 4:
		var a := elapsed * 2 + i * PI / 2
		var star := p + Vector2.from_angle(a) * 14
		draw_line(star - Vector2(2, 0), star + Vector2(2, 0), Color.GOLD)
		draw_line(star - Vector2(0, 2), star + Vector2(0, 2), Color.WHITE)
