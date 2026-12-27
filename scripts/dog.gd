extends "res://scripts/farm_animal.gd"

enum State { FOLLOW, CHASE, EAT, SLEEP, BEG, SIT }
const DOG = preload("res://assets/dog/dog.png")
const FULL = preload("res://assets/dog/bowl_full.png")
const EMPTY = preload("res://assets/dog/bowl_empty.png")
@onready var bowl: Sprite2D = $"../DogHouse/Bowl"
@onready var home: Vector2 = global_position
@onready var hint: Label = $"../DogHouse/Bowl/Hint"
var state := State.FOLLOW
var energy := 100.0
var fullness := 100.0
var joy := 50.0
var bark_time := 0.0
var reminder := 0.0
var rewarded := false
var chase_left := 0.0
var cooldown := 0.0
var quarry: Node2D

func _ready():
	$PetSpot.petted.connect(pet)
	sight.add_exception(player)
	Game.day_started.connect(morning)
	morning()

func morning():
	bowl.texture = FULL
	fullness = 100
	energy = 100
	joy = 50
	rewarded = false
	state = State.FOLLOW
	if Game.dog_seat != null:
		global_position = Game.dog_seat
		state = State.SIT
	quarry = null
	cooldown = 0
	reminder = 0

func pet():
	Game.earn_seal(Game.Seal.FRIEND)
	joy = 100
	Game.message.emit("Fındık artık kargaları daha uzaktan fark ediyor!")
	bark_time = 0.9

func _unhandled_input(event):
	if Game.resting or not Game.playing or not event is InputEventKey:
		return
	if event.pressed and not event.echo and event.keycode == KEY_T:
		get_viewport().set_input_as_handled()
		toggle_sit()
		return
	if not hint.visible:
		return
	if event.pressed and not event.echo and event.keycode == KEY_F:
		get_viewport().set_input_as_handled()
		if Game.crops[Game.WHEAT].is_empty():
			Game.message.emit("Mama için 1 buğday gerekiyor.")
			return
		Game.crops[Game.WHEAT].pop_front()
		Game.changed.emit()
		bowl.texture = FULL
		hint.hide()
		Sound.play("plant")

func toggle_sit():
	quarry = null
	route.clear()
	refresh = 0
	bark_time = 0
	if Game.dog_seat == null:
		Game.dog_seat = global_position
		state = State.SIT
		Game.message.emit("Fındık oturdu. T ile yeniden çağırabilirsin.")
	else:
		Game.dog_seat = null
		state = State.FOLLOW
		Game.message.emit("Fındık yeniden seni takip edecek.")
	sprite.visible = state != State.SIT
	queue_redraw()
	Sound.play("bark")
	Game.changed.emit()

# Otururken arka ayakları gövdenin altında, ön patileri yerde tut.
func _draw():
	if state != State.SIT or bark_time > 0:
		return
	draw_set_transform(Vector2(0, -21), 0, Vector2(-1 if sprite.flip_h else 1, 1))
	draw_texture_rect_region(DOG, Rect2(-9, 10, 10, 11), Rect2(4, 6, 10, 11))
	draw_texture_rect_region(DOG, Rect2(1, 0, 12, 21), Rect2(14, 0, 12, 21))
	draw_rect(Rect2(-2, 15, 5, 5), Color("fff8ed"))
	draw_rect(Rect2(-2, 20, 5, 1), Color("472f38"))

func guarding() -> bool:
	return state == State.CHASE or state == State.FOLLOW

func rescue():
	Sound.play("bark")
	bark_time = 0.55
	if not rewarded:
		rewarded = true
		Game.seeds[Game.WHEAT] += 1
		Game.changed.emit()
		Game.popup(global_position, "+1 tohum", Color.GOLD)
		Game.message.emit("Fındık karganın düşürdüğü buğday tohumunu buldu!")

func choose_state(delta: float):
	cooldown -= delta
	chase_left -= delta
	if energy <= 0 or (state == State.SLEEP and energy < 100):
		state = State.SLEEP
		return
	if fullness <= 0:
		state = State.EAT if bowl.texture == FULL else State.BEG
		return
	if state == State.CHASE:
		if chase_left > 0 and quarry.raiding() and sees(quarry, 210):
			return
		cooldown = 1.5
	state = State.FOLLOW
	if cooldown <= 0:
		for bird in get_tree().get_nodes_in_group("crows"):
			if bird.raiding() and sees(bird, 105 + joy):
				quarry = bird
				state = State.CHASE
				chase_left = 5
				return

func _physics_process(delta: float):
	if not Game.playing or Game.resting:
		return
	hint.visible = bowl.texture == EMPTY and player.global_position.distance_to(bowl.global_position) < 24
	bark_time -= delta
	reminder -= delta
	if state == State.SIT:
		sprite.visible = bark_time > 0
		if sprite.visible:
			sprite.play("bark")
		energy = minf(100, energy + delta * 3)
		queue_redraw()
		return
	# Daha uzun günlerde de öğün ve dinlenme sayısı aynı kalsın.
	var needs_delta := delta * 120.0 / Game.DAY_LENGTH
	fullness = maxf(0, fullness - needs_delta * 2.2)
	joy = maxf(0, joy - needs_delta * 0.7)
	choose_state(delta)
	var target := player.global_position if absf(player.global_position.y) < 230 else home
	var stop := 13.0
	var speed := 105.0
	match state:
		State.FOLLOW:
			stop = 28
		State.CHASE:
			target = quarry.global_position
			speed = 155
		State.SLEEP:
			target = home
		State.EAT:
			target = bowl.global_position
			stop = 18
		State.BEG:
			stop = 22
			if reminder <= 0 and global_position.distance_to(player.global_position) < 45:
				reminder = 14
				Sound.play("bark")
				Game.message.emit("Fındık acıktı! Kulübenin yanındaki kaba F ile buğday koy.")
	var far := global_position.distance_to(target) > stop
	var walking := far and bark_time <= 0 and travel(target, speed, delta)
	var animation := "walk" if walking else "idle"
	if state == State.SLEEP and not far:
		animation = "sleep"
		energy = minf(100, energy + 16 * delta)
		if reminder <= 0:
			Game.popup(global_position, "Zzz", Color("bdeeff"))
			reminder = 2
	else:
		energy = maxf(0, energy - needs_delta * (3.0 if state == State.CHASE else 1.35))
	if state == State.EAT and not far:
		fullness = 100
		bowl.texture = EMPTY
		Game.popup(global_position, "Mmm!", Color.GOLD)
	if bark_time <= 0:
		sprite.play(animation)
	else:
		sprite.play("bark")
