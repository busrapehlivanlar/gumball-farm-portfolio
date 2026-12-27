@tool
extends Node2D

const INK := "39273a"
const TIMBER := "713b35"
const OAK := "b46038"
const SUN := "f2ae5c"
var dusk := false
var smoke := Node2D.new()
var elapsed := 0.0
var chimney_on := false

func _ready():
	add_child(smoke)
	smoke.hide()
	smoke.draw.connect(draw_smoke)
	set_process(not Engine.is_editor_hint())

func _process(delta):
	var late := Game.playing and Game.hour >= 18
	if late != dusk:
		dusk = late
		queue_redraw()
	var lit := not Game.playing or Game.fire_lit
	if lit != chimney_on:
		chimney_on = lit
		smoke.visible = lit
	if chimney_on:
		elapsed += delta
		smoke.queue_redraw()

func draw_smoke():
	for i in 5:
		var t := fposmod(elapsed*0.28 + i*0.2,1.0)
		var pos := Vector2(15 + t*12 + sin(7*t+elapsed)*2,-52 - t*22).round()
		var r := 1+roundi(t*3)
		smoke.draw_rect(Rect2(pos-Vector2(r,r),Vector2(2*r,2*r)),Color(1,0.94,0.84,0.55*(1-t)))

func px(x:int,y:int,w:int,h:int,tint:String):
	draw_rect(Rect2(x,y,w,h),Color(tint))

func window(x:int):
	px(x-7,-23,14,15,TIMBER)
	px(x-6,-22,12,13,"e19c58")
	px(x-5,-21,10,11,INK)
	for u in [x-4,x+1]:
		for y in [-20,-15]:
			px(u,y,3,4,"ffd076" if dusk else "528895")
			px(u,y,3,2,"fff0a5" if dusk else "86c6c1")
			px(u,y,1,2,"fff7d4")
	px(x-7,-10,14,4,INK)
	px(x-6,-9,12,2,OAK)
	for i in 5:
		var u := x-6+i*3
		var v := -11+i%2
		px(u-1,v,3,2,"295344")
		px(u,v-1,2,2,"84b542")
		if i%2 == 0:
			px(u-1,v-2,3,2,"ed5860")
			px(u,v-3,1,2,"ffe5a6")

func _draw():
	# Local origin stays at the original doorstep.
	px(-24,-32,48,32,INK)
	px(-23,-30,46,28,"e4b477")
	for y in range(-25,-5,4):
		px(-22,y,44,3,"ffe2a1")
		px(-22,y,44,1,"f7cc88")
	px(-23,-6,46,5,"61434a")
	for i in 8:
		px(-23+i*6,-5,5,3,"9c7970")
		px(-23+i*6,-5,4,1,"d0a587")
	for x in [-23,-9,7,21]:
		px(x,-27,3,22,TIMBER)
		px(x,-25,1,19,OAK)
	window(-15)
	window(15)
	px(-7,-22,14,22,INK)
	px(-6,-21,12,20,OAK)
	for i in 4:
		px(-6+i*3,-21,2,20,"894133")
		px(-6+i*3,-20,1,19,"db8246")
	px(-8,-24,16,3,TIMBER)
	px(-8,-24,16,1,SUN)
	px(3,-11,3,4,INK)
	px(3,-11,2,2,"ffd467")
	px(-9,-2,18,3,TIMBER)
	px(-8,-2,16,1,"edbd82")
	px(-10,1,20,2,"9b6950")
	px(-10,1,20,1,"e4a873")
	# Brick chimney and overlapping rows of slate.
	px(12,-51,8,22,INK)
	for j in 5:
		px(13,-50+j*4,6,3,"a8513e")
		px(13+j%2*3,-50+j*4,3,1,"f08c58")
	px(11,-53,10,4,INK)
	px(12,-52,8,2,"d98154")
	px(-27,-30,54,4,INK)
	px(-26,-29,52,2,TIMBER)
	for i in 6:
		var w := 17+i*2
		var y := -49+4*i
		px(-w,y,w*2,5,INK)
		px(-w+1,y+1,w*2-2,3,"304570")
		for x in range(-w+2,w-4,5):
			px(x,y+1,4,2,"4578a0" if (x+i)%3 else "376394")
			px(x,y+1,3,1,"62a0b4")
	px(-28,-29,56,2,OAK)
	px(-27,-29,54,1,SUN)
	for j in 19:
		var y := -47+j
		px(-j-1,y,2*j+2,1,INK)
		if j>2:
			px(-j+2,y,2*j-4,1,"ffdd9c")
		for x in [-j,j-2]:
			px(x,y,3,2,TIMBER)
			px(x,y,2,1,"de8548")
	px(-5,-38,10,10,TIMBER)
	px(-4,-37,8,8,"ffc269")
	px(-3,-36,6,6,"ffe687" if dusk else "387187")
	px(-1,-36,2,6,TIMBER)
	px(-3,-34,6,1,TIMBER)
	px(-18,-27,36,2,"874233")
	px(-17,-27,34,1,SUN)
