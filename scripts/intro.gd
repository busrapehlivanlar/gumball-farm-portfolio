extends Control

# Giriş hikâyesi: "Yeni oyun"dan sonra, çiftliğe girmeden önce gösterilir.
# Her sayfa harf harf yazılır. E / Boşluk / tık: sayfayı bitir ya da sonrakine geç.
# Esc: hepsini atla. Metinler Inspector'dan değiştirilebilir.
# "%d" yazan yere hedef seviye konur.

@export var pages: Array[String] = [
	"Şehirdeki son iş günümde bir paket geldi. Dedemin çiftliğinin anahtarı, bir avuç tohum ve yıpranmış bir fotoğraf.",
	"Fotoğrafta üç çocuk, bir köpek ve kıyıya çekilmiş mavi bir kayık vardı. Arkasına kendi yazımla bir söz vermişim.",
	"“Bir gün dönüp iskelede yine aynı sofrayı kuracağız.” Altında üç isim vardı. Defne, Deniz ve ben.",
	"Son otobüsten indiğimde Fındık çoktan kapıdaydı. Dedemin notunu o buldu. “Önce bir havuç yetiştir. Gerisi gelir.”",
]
@export var letters_per_second := 40.0

var page := 0
var shown := 0.0      # şu ana kadar yazılan harf sayısı
var leaving := false

@onready var text: Label = $Panel/Text
@onready var hint: Label = $Panel/Hint
@onready var fade: ColorRect = $Fade

func _ready():
	show_page()
	# Siyahtan açılarak başla.
	fade.color.a = 1.0
	create_tween().tween_property(fade, "color:a", 0.0, 0.6)

func show_page():
	var line := pages[page]
	$Panel/Text.add_theme_font_size_override("font_size", 24)
	if "%d" in line:
		line = line % Game.goal_level
	text.text = line
	var slide := create_tween()
	text.modulate.a = 0.25
	slide.tween_property(text, "modulate:a", 1.0, 0.26)
	text.visible_characters = 0
	shown = 0.0
	hint.text = "E • Başla" if page == pages.size() - 1 else "E • Devam    Esc • Atla"

# Sayfa hâlâ harf harf yazılıyor mu? (-1 = hepsi görünüyor demek)
func typing() -> bool:
	return text.visible_characters >= 0 and text.visible_characters < text.text.length()

func _process(delta):
	if typing():
		shown += letters_per_second * delta
		text.visible_characters = int(shown)

func _unhandled_input(event):
	if leaving:
		return
	if event.is_action_pressed("ui_cancel"):
		finish()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		Sound.play("click")
		if typing():
			text.visible_characters = -1   # sayfa yarım kaldıysa önce tamamını göster
		elif page < pages.size() - 1:
			page += 1
			show_page()
		else:
			finish()

# Ekranı karartıp oyunu başlatır (Game.start ana sahneye geçer).
func finish():
	leaving = true
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.6)
	tween.tween_callback(func(): Game.start(Game.goal_level))
