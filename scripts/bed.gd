extends StaticBody2D

# Yatak: E ile uyu. Karakter yatağa yatar, ekran geceye kararır, ay gökyüzünde yükselir,
# gün değişir; ay batarken güneş doğar, ekran şafakla aydınlanır ve karakter kalkar.
# Bayılınca da (enerji biter / 02.00) oyuncu burada uyanır.

const NIGHT := Color(0.02, 0.03, 0.12, 1.0)
const DAWN := Color(1.0, 0.55, 0.25, 0.45)
const CLEAR := Color(1.0, 0.55, 0.25, 0.0)

# Ay ve güneş, ekranın ortasındaki bir yay üzerinde hareket eder.
# Açı 180 = solda ufukta, 90 = tepede, 0 = sağda ufukta.
const ARC_CENTER := Vector2(576, 470)
const ARC_RADIUS := 380.0

@export var player: Node2D
@export var fade: ColorRect
@export var camera_limits := Rect2()
@export var hud: CanvasLayer   # gün sonu özeti burada gösterilir

var sleeping := false

func _ready():
	$Zone.used.connect(sleep)
	Game.day_started.connect(wake_up)
	Game.apply_colors($Sleeper/Head)
	Game.look_changed.connect(refresh_look)
	$Sleeper.visible = false

func refresh_look():
	Game.apply_colors($Sleeper/Head)

func sleep(_player):
	if sleeping:
		return
	sleeping = true
	Game.resting = true
	player.lie_down(true)
	$Sleeper.visible = true
	$Zone/Hint.visible = false
	var zzz := create_tween().set_loops()
	zzz.tween_property($Sleeper/Zzz, "position:y", -52.0, 1.2).from(-40.0)
	var moon := fade.get_node("Moon")
	var tween := create_tween()
	tween.tween_interval(0.4)
	tween.tween_property(fade, "color", NIGHT, 1.0)
	# Ay soldan doğar ve tepeye çıkar (gecenin karardığı sırada).
	tween.parallel().tween_property(moon, "modulate:a", 1.0, 0.6)
	tween.parallel().tween_method(move_on_arc.bind(moon), 170.0, 90.0, 1.3)
	tween.tween_interval(0.2)
	await tween.finished
	zzz.kill()
	Game.end_day(true)

func wake_up():
	player.move_to($WakePoint.global_position, camera_limits)
	var moon := fade.get_node("Moon")
	var sun := fade.get_node("Sun")
	if not sleeping:
		# Bayıldı: ekran karanlıktan, ay tepedeyken açılır.
		player.lie_down(true)
		$Sleeper.visible = true
		fade.color = NIGHT
		moon.modulate.a = 1.0
		sun.modulate.a = 0.0
		move_on_arc(90.0, moon)
	Game.resting = true
	# Gün sonu özeti açıksa oyuncu "Uyan" diyene kadar gece ekranında bekle.
	if hud.summary.visible:
		await hud.summary_closed
	var tween := create_tween()
	# Ay sağa doğru batar, güneş soldan doğar, gökyüzü şafak rengine döner.
	tween.tween_method(move_on_arc.bind(moon), 90.0, 10.0, 1.1)
	tween.parallel().tween_property(moon, "modulate:a", 0.0, 1.1)
	tween.parallel().tween_method(move_on_arc.bind(sun), 170.0, 110.0, 1.1)
	tween.parallel().tween_property(sun, "modulate:a", 1.0, 0.6)
	tween.parallel().tween_property(fade, "color", DAWN, 1.1)
	# Sonra güneş yükselmeye devam ederken her şey normale döner.
	tween.tween_method(move_on_arc.bind(sun), 110.0, 80.0, 0.9)
	tween.parallel().tween_property(sun, "modulate:a", 0.0, 0.9)
	tween.parallel().tween_property(fade, "color", CLEAR, 0.9)
	await tween.finished
	$Sleeper.visible = false
	player.lie_down(false)
	sleeping = false
	Game.resting = false

# Gök cismini yay üzerinde verilen açıya koyar (ortası o noktaya gelir).
func move_on_arc(angle: float, body: Control):
	var r := deg_to_rad(angle)
	var point := ARC_CENTER + Vector2(cos(r), -sin(r)) * ARC_RADIUS
	body.position = point - body.size / 2
