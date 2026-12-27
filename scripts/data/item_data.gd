class_name ItemData
extends Resource

# Bir ürünün ayarları. Her ürün data/items/ altında bir .tres dosyasıdır;
# fiyatı, tazelik süresini vb. kodu açmadan Inspector'dan değiştirebilirsin.

@export var display_name := ""
@export var price := 10          # taze satış fiyatı (bayatsa yarısı)
@export var fresh_days := 1      # hasattan sonra kaç gün taze kalır
@export var seed_price := 0      # ekilebiliyorsa 5'li tohum paketinin fiyatı, değilse 0
@export var icon: Texture2D      # yerde dururken görünen resim (süt, yumurta...)
