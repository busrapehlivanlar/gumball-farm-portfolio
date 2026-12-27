@tool
extends Node2D

func board(x:int, y:int, w:int, h:int, tint:String):
	draw_rect(Rect2(x,y,w,h),Color(tint))

func _draw():
	board(-13,-20,26,20,"422736")
	for i in 4:
		board(-12,-17+i*4,24,3,"b5683d")
		board(-12,-17+i*4,24,1,"e89850")
	for x in [-12,10]:
		board(x,-18,2,16,"773739")
		board(x,-13,1,1,"ffe598")
		board(x,-4,1,1,"ffe598")
	for j in 13:
		board(-j-3,j-30,6+j*2,1,"472737")
		board(-j-1,j-30,2+j*2,1,"ce493a")
		if j%3 == 0:
			board(-j-1,j-30,2+j*2,1,"f78048")
	board(-15,-18,30,2,"643134")
	board(-14,-18,28,1,"ffb25e")
	board(-6,-11,12,10,"402435")
	board(-5,-13,10,12,"402435")
	board(-3,-14,6,1,"402435")
	board(-5,-3,10,2,"864034")
	board(-4,-3,8,1,"e26951")
	for x in [-5,2]:
		for y in [-24,-21]:
			board(x,y,3,3,"ffe0a2")
	board(-4,-22,8,2,"fff1be")
	board(-4,-21,8,1,"ffdb8e")
