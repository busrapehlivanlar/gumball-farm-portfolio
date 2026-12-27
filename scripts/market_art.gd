@tool
extends Node2D

# Coordinates are native pixels, anchored at ground level.
enum Kind { STALL, CHEST, CRATES }
@export var kind := Kind.STALL:
	set(value):
		kind = value
		queue_redraw()

const INK := "432937"
const DARK := "663637"
const WOOD := "aa5a39"
const EDGE := "eb9e55"
const GOLD := "ffc458"
const LIGHT := "fff0ac"

var opening := 0.0
var motion: Tween

func approach(near: bool):
	if motion:
		motion.kill()
	motion = create_tween().set_trans(Tween.TRANS_SINE)
	motion.tween_method(set_opening, opening, 1.0 if near else 0.0, 0.24)

func set_opening(value: float):
	opening = value
	queue_redraw()

func px(x: int, y: int, w: int, h: int, color: String):
	draw_rect(Rect2(x,y,w,h), Color(color))

func _draw():
	match kind:
		Kind.CHEST: draw_chest()
		Kind.CRATES: draw_crates()
		Kind.STALL: draw_market()

func leaf(x: int, y: int, side: int):
	for i in 3:
		px(x + i * side - 1, y-i, 3, 2, "245043")
		px(x + i * side, y-i, 2, 1, "78b349")
	px(x + side * 2, y-3, 2, 1, "b8d655")

func flower(x: int, y: int):
	px(x-2,y-1,5,3,"bc4650")
	px(x-1,y-2,3,4,"ff8c7a")
	px(x-2,y-1,2,1,"ffcf9f")
	px(x,y,1,1,LIGHT)

func rivet(x: int, y: int):
	px(x,y,2,2,DARK)
	px(x,y,1,1,LIGHT)

func draw_market():
	# Frame, slatted back and deep shade underneath the canvas.
	px(-19,-33,38,24,INK)
	px(-17,-29,34,17,"51323b")
	for i in 7:
		px(-17+5*i,-24,4,12,"71413b")
	px(-17,-21,34,2,DARK)
	for x in [-20,16]:
		px(x,-33,5,31,INK)
		px(x+1,-28,3,24,WOOD)
		px(x+1,-24,1,12,EDGE)
		px(x,-25,5,2,DARK)
		rivet(x+2,-24)
	# Boarded counter with a painted green inset and brass corner nails.
	px(-22,-13,44,13,INK)
	px(-21,-12,42,10,DARK)
	for i in 8:
		var x := -20 + i*5
		px(x,-9,4,7,WOOD if i%2 else "bf6e40")
		px(x,-9,1,6,"dc8851")
		px(x+2,-6-i%3,1,2,"904336")
	px(-21,-3,42,2,"784035")
	px(-22,-13,44,3,INK)
	px(-21,-13,42,2,EDGE)
	px(-20,-13,39,1,"ffd685")
	for x in [-20,18]:
		rivet(x,-8)
		rivet(x,-4)
	px(-8,-10,16,8,INK)
	px(-7,-10,14,7,"eca951")
	px(-6,-9,12,5,"23605a")
	px(-1,-7,2,3,"ffe098")
	for i in 3:
		px(-4+i,-8+i,3,1,"b6df65")
		px(1+i,-6-i,3,1,"ffe098")
	# Three produce baskets, each with its own silhouette.
	for i in 3:
		var x := -11 + 11*i
		px(x-5,-17,11,4,INK)
		px(x-4,-16,9,3,"cd8142")
		for j in 3:
			var u := x-3+j*3
			var v := -18-j%2
			if i == 0:
				leaf(u,v,-1)
				px(u-1,v,3,4,"ca492a")
				px(u-1,v,2,3,"ff982b")
				px(u-1,v,1,1,LIGHT)
			elif i == 1:
				px(u,v-2,2,2,"91ce57")
				px(u-1,v,4,4,"aa3243")
				px(u-1,v,3,3,"fa5753")
				px(u,v,1,1,"ffbf84")
			else:
				leaf(u,v+1,1)
				leaf(u,v+2,-1)
				px(u,v,1,3,"dbe76e")
			px(u,-15,1,2,"935135")
		px(x-4,-16,9,1,"ffd283")
	# Striped pitched canopy, with stepped eaves and hanging scallops.
	px(-21,-41,42,3,INK)
	px(-19,-40,38,1,EDGE)
	for j in 10:
		var w := 19 + int(j/2.0)
		px(-w-1,-39+j,2*w+2,1,INK)
		for stripe in 7:
			var x := ceili(2.0*w*stripe/7) - w
			var end := ceili(2.0*w*(stripe+1)/7) - w
			var red := stripe%2 == 0
			var shade := ("f47350" if red else "ffedbf") if j < 7 else ("d84239" if red else "f1c482")
			if j == 0 or j == 6:
				shade = "ff9b64" if red else "fff6ce"
			px(x,-39+j,end-x,1,shade)
	for i in 7:
		var x := -24+7*i
		var y := -29 - roundi(opening) * (i%2)
		px(x-1,y,8,4,INK)
		px(x,y+4,6,1,INK)
		px(x,y,6,3,"b83138" if i%2==0 else "dc9a62")
		px(x+1,y+3,4,1,"a42e38" if i%2==0 else "c38a52")
		px(x,y,6,2,"e5533c" if i%2==0 else "ffe4ab")
	# A hanging light and flowers at the corner.
	var lamp := -22 - roundi(2*opening)
	px(-23,-25,1,5,INK)
	px(-25,lamp,5,7,INK)
	px(-24,lamp+1,3,4,GOLD)
	px(-23,lamp+2,1,3,LIGHT)
	px(19,-6,7,6,INK)
	px(20,-5,5,4,"c05838")
	px(19,-6,7,2,EDGE)
	leaf(21,-7,-1)
	leaf(23,-7,1)
	flower(23,-10)

func draw_chest():
	# Teal enamel lid, walnut boards, curved brass straps and a keyhole.
	px(-11,-4,5,4,INK)
	px(6,-4,5,4,INK)
	px(-12,-13,24,12,INK)
	px(-11,-12,22,10,DARK)
	for y in [-10,-7,-4]:
		px(-10,y,20,2,WOOD)
		px(-9,y,16,1,"d68145")
		px(3,y,4,1,EDGE)
	px(-11,-12,22,2,"312635")
	var lift := roundi(5*opening)
	if lift > 0:
		px(-11,-12-lift,22,lift+2,INK)
		px(-9,-11-lift,18,lift,"2a2131")
		px(-6,-11-lift,12,lift,"a55730")
		px(-5,-10-lift,10,1,GOLD)
		px(-3,-11-lift,4,2,LIGHT)
	var y := -20-lift
	px(-10,y,20,10,INK)
	px(-12,y+2,24,8,INK)
	px(-11,y+1,22,8,INK)
	px(-9,y+1,18,7,"49b6a3")
	px(-10,y+2,20,6,"308e81")
	px(-11,y+4,22,5,"215965")
	px(-10,y+3,20,1,"6bd2ab")
	px(-9,y+5,18,1,"298279")
	px(-11,y+8,22,1,EDGE)
	for x in [-9,6]:
		px(x-1,-10,5,8,DARK)
		px(x,-10,3,8,"bc742f")
		px(x,-10,1,7,GOLD)
		rivet(x+1,-5)
		px(x-1,y+1,5,8,DARK)
		px(x,y+1,3,8,"d48d3e")
		px(x,y+1,1,7,GOLD)
		px(x,y+3,3,1,LIGHT)
		rivet(x+1,y+6)
	px(-4,y+7,8,6,INK)
	px(-3,y+8,6,5,"df8535")
	px(-3,y+8,6,3,GOLD)
	px(-2,y+8,4,1,LIGHT)
	px(-1,y+9,2,3,DARK)
	if opening > 0.55:
		var tip := -21 - lift
		px(1,tip-2,1,5,LIGHT)
		px(-1,tip,5,1,LIGHT)
		px(5,tip+2,1,1,LIGHT)

func draw_crates():
	for x in [-6,0,5]:
		leaf(x,-20,-1)
		leaf(x,-21,1)
		px(x-2,-20,5,5,"bc492e")
		px(x-1,-20,3,4,"ff9033")
		px(x,-20,1,2,LIGHT)
	for base in [-10,0]:
		px(-10,base-10,20,10,INK)
		for i in 2:
			var y: int = base-9+4*i
			px(-9,y,18,3,WOOD)
			px(-9,y,17,1,EDGE)
			px(-7+6*i,y+2,5,1,"884033")
		for x in [-9,7]:
			px(x,base-9,2,8,"cf7947")
			rivet(x,base-8)
			rivet(x,base-3)
		px(-3,base-8,6,2,DARK)
	leaf(-8,-3,1)
	leaf(-8,-4,-1)
	flower(-8,-6)

func style_hint(label: Label, y: int):
	var tag := StyleBoxFlat.new()
	tag.bg_color = Color("162e34f5")
	tag.border_color = Color("edbf76")
	tag.set_border_width_all(2)
	tag.set_corner_radius_all(9)
	tag.set_content_margin_all(7)
	tag.content_margin_left = 13
	tag.content_margin_right = 13
	label.add_theme_stylebox_override("normal", tag)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_constant_override("outline_size", 0)
	label.scale = Vector2.ONE / 3
	label.reset_size()
	label.position = Vector2(-roundf(label.size.x / 6),y)
	label.z_index = 6
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
