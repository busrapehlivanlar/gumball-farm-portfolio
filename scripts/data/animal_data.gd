class_name AnimalData
extends Resource

# Bir hayvan türünün ayarları (data/animals/*.tres).

@export var display_name := ""
@export var product := 3         # verdiği ürünün türü (Game.ITEMS sırası)
@export var price := 50          # dükkândaki fiyatı
@export var max_count := 3       # ağıla kaç tane sığar (seviye 4'te +1)
@export var unlock_level := 1    # dükkânda hangi seviyede açılır
