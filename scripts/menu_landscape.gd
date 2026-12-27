extends Node2D

const TREE = preload("res://assets/farming101/Farming 101 - free version/outdoor stuff/trees and plants.png")
const DOG = preload("res://assets/dog/dog.png")
var t := 0.0
var meadow := PackedVector2Array()

func _ready():
	var home := preload("res://scripts/farmhouse.gd").new()
	home.position = Vector2(135,149)
	home.scale = Vector2(2,2)
	add_child(home)
	var rng := RandomNumberGenerator.new()
	rng.seed = 154
	for i in 230:
		var p := Vector2(rng.randi_range(0,383),rng.randi_range(152,215))
		if absf(p.x - 135) > 46:
			meadow.append(p)

func _process(delta):
	t += delta
	queue_redraw()

func ridge(base: float, height: float, phase: float, color: Color):
	for x in range(0,384,2):
		var y := floorf(base + height * (sin(x*0.032+phase)+0.35*sin(x*0.071+phase)))
		draw_rect(Rect2(x,y,2,216-y),color)

func _draw():
	var sky := Color("6bc2cd")
	for y in range(0,120,4):
		draw_rect(Rect2(0,y,384,4),sky.lerp(Color("ffe6af"),y/110.0))
	for r in [31,25,21]:
		draw_circle(Vector2(77,57),r,Color("fff6bc55"))
	draw_circle(Vector2(77,57),18,Color("fff6ce"))
	for i in 7:
		var x := fmod(53*i + t*(1+i%3),450)-45
		var y := 12 + (i*29)%48
		for j in 3:
			draw_rect(Rect2(roundf(x+j*6),y-j*3,39-j*13,4),Color("fff7dbce"))
	ridge(84,13,1.2,Color("779fab"))
	ridge(97,9,0.4,Color("49888b"))
	ridge(114,7,4,Color("46805e"))
	for x in range(0,385,16):
		draw_texture_rect_region(TREE,Rect2(x-12,86+roundf(sin(x)*5),28,39),Rect2(4,12,40,54),Color("86b789"))
	ridge(124,7,3,Color("b5cc65"))
	ridge(140,9,0,Color("86b650"))
	for i in 20:
		draw_rect(Rect2(i*17,128,3,19),Color("815239"))
	draw_rect(Rect2(0,132,384,4),Color("c68b4a"))
	draw_rect(Rect2(0,140,384,3),Color("a16b41"))
	for i in [8,39,204,234]:
		draw_texture_rect_region(TREE,Rect2(i-27,70+i%15,64,87),Rect2(4,12,40,54))
	for y in range(151,216):
		var w := (y-151)*0.65
		draw_rect(Rect2(142-w*1.6,y,35+w*1.4,1),Color("e3af6f"))
	for i in meadow.size():
		var p := meadow[i]
		draw_rect(Rect2(p,Vector2(3,1)),Color("549646"))
		draw_rect(Rect2(p+Vector2(2,-1),Vector2(1,2)),Color("bcd35b"))
		if i % 3 == 0:
			var petal := Color("fff3ad") if i%2 else Color("ffa186")
			draw_rect(Rect2(p-Vector2(0,3),Vector2(3,1)),petal)
			draw_rect(Rect2(p-Vector2(-1,4),Vector2(1,3)),petal)
	draw_set_transform(Vector2(111,189),0,Vector2(1,0.24))
	draw_circle(Vector2.ZERO,21,Color("45352e44"))
	draw_circle(Vector2(50,-17),14,Color("45352e44"))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(DOG,Rect2(142,154,39,33),Rect2(int(t*4)%4 *26,0,26,22))
