class_name LetterData
extends Resource

# Posta kutusuna gelen bir çiftlik notu (data/letters/*.tres).
# day > 0 ise o günün notu; day = 0 ise ilk haftadan sonra sırayla gelen ipucu.

@export var day := 0
@export var title := ""
@export_multiline var text := ""
@export var gift_gold := 0
@export var gift_seed := -1        # hediye tohum türü (0 havuç, 2 buğday...); -1 = yok
@export var gift_seed_count := 0
