extends StaticBody2D

# Büyük tarlanın kapısı: 3. seviyede (Game.level >= 3) açılır.

func _ready():
	Game.changed.connect(check_open)
	check_open()

func check_open():
	if Game.level >= 3:
		queue_free()
