extends Node2D

# Aynı başlık hem karakterde hem gardırop önizlemesinde kullanılır.
const STYLES := [
	[],
	["      ooooooooo      ",
	 "     ohhhhhhhhho     ",
	 "    ohyyyyyyyyyyo    ",
	 "    oyyyyyyyyyyyo    ",
	 "    obbbbbbbbbbbo    ",
	 "  ooobbbbbbbbbbbooo  ",
	 " ohhhhhhhhhhhhhhhhho ",
	 "oyyyyyyyyyyyyyyyyyyyo",
	 " ooooooooooooooooooo "],
	["       ooooo       ",
	 "      ohhhhho      ",
	 "      ohhhhho      ",
	 "    ooodddddooo    ",
	 "   odsssssssssdo   ",
	 "  odsshhsssssssdo  ",
	 "  odsssssssssssdo  ",
	 " odddddddddddddddo ",
	 " ossssssssssssssso ",
	 " ooooooooooooooooo "],
	["     ooooooooo     ",
	 "    ohsssssssdo    ",
	 "   ohssssssssddo   ",
	 "   ossshhhsssddo   ",
	 "   ossshyhsssddo   ",
	 "  oddddhhhddddddo  ",
	 "  ooooooooooooooo  ",
	 "   odddddddddddo   ",
	 "    ooooooooooo    "]
]
@onready var sprite: AnimatedSprite2D = get_parent()

func _ready():
	sprite.frame_changed.connect(align_hat)
	sprite.animation_changed.connect(align_hat)
	Game.look_changed.connect(align_hat)
	align_hat()

func align_hat():
	visible = Game.hat != 0
	if not visible or sprite.sprite_frames == null:
		return
	var frame := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame) as AtlasTexture
	if not frame:
		return
	var row := int(frame.region.position.y / 48)
	var col := int(frame.region.position.x / 48)
	var bob := 0
	if sprite.animation.begins_with("walk"):
		bob = [1, 2, 1, 0][col % 4]
	elif sprite.animation.begins_with("idle"):
		bob = int(col == 1)
	elif sprite.animation.begins_with("water"):
		bob = [0, 0, 0, 0, -2, -2, -1, 0][col]
	else:
		bob = [0, 0, -2, -1, 0][col]
	position = Vector2(0, -10 + bob - int(row % 3 == 1))
	queue_redraw()

func _draw():
	var cloth: Color = Game.SHIRT_COLORS[Game.shirt][1]
	var palette := {"o": Color("392535"), "h": Color("fff0b5"), "y": Color("efb451"),
		"b": Color("bc4e3c"), "s": cloth.lightened(0.18), "d": cloth.darkened(0.35)}
	var pattern: Array = STYLES[Game.hat]
	for y in pattern.size():
		var line: String = pattern[y]
		for x in line.length():
			if line[x] != " ":
				draw_rect(Rect2(x - floori(line.length() / 2.0), y - pattern.size(), 1, 1), palette[line[x]])
