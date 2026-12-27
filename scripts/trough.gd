extends StaticBody2D

# Yemlik: sadece görünüşü değiştirir (boş / dolu). Yem koyma mantığı ağılda (pen.gd).

const EMPTY = preload("res://assets/farm_extra/trough_empty.png")
const FULL = preload("res://assets/farm_extra/trough_full.png")

func set_full(full):
	$Sprite2D.texture = FULL if full else EMPTY
	$Zone/Hint.text = "Dolu" if full else "E: Yem koy (1 buğday)"
