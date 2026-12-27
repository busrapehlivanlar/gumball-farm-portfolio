extends RefCounted

# Each character is one native pixel. Row positions match the existing save format.
const COLORS := {
	"x":"482939", "g":"22543a", "l":"5da535", "h":"b8df54",
	"v":"773b89", "p":"cb62bf", "m":"ffade0", "w":"fff2c7", "s":"cea2b5",
	"b":"94452b", "r":"df6022", "o":"ff9f26", "y":"ffdb61", "a":"bd762d"
}
const ROOTS := [
	["...gg...gg...", ".gglhg.glhgg.", ".ghhllglhlhg.", "..ggllglggg..", "....gglgg....", "...xxxxx.....", "..xyooorx....", "..xooorrx....", "..xroorx.....", "...xoorx.....", "...xrrx......", "...xox.......", "...xx........"],
	["..gg..gg.....", ".ghlg.ghg.gg.", ".gllggglgglhg", "..ggllglhlgg.", "....gglggg...", "...xxxxxxx...", "..xmpppppvx..", ".xmwpppppvvx.", ".xpppmmppvvx.", ".xwwwwwwwssx.", "..xwwwwwssx..", "...xxwwsxx...", ".....xsx.....", "......xx....."],
	["......b......", "..b..byb.....", ".byb.byab.b..", ".byabwyb.byab", ".bwabyyb.bwb.", "..bybabbwyab.", "..baboybyyb..", "g..byababb..g", "glg.bybab.glg", ".ghgbabablhg.", "..glbyaabgg..", "...ggbabgg...", ".....bab.....", ".....bbb....."]
]
const SPROUTS := [
	[".b..", "bybb", ".a.b"],
	["gg..gg", "ghgglg", ".glgg.", "..g..."],
	["...gg....", "gg.ghg.gg", "ghgglgglg", ".gllglgg.", "...glg...", "....g...."],
	["....gg....", ".gg.glggg.", "ghhgglglhg", ".glglglgg.", "..gglgg...", "...xxx....", "..xoooox..", "...xxxx..."]
]

static func stamp(img: Image, origin: Vector2i, rows: Array, kind: int):
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var key := row[x]
			if key != ".":
				if key == "o" and rows == SPROUTS[3]:
					key = ["o","p","y"][kind]
				img.set_pixelv(origin + Vector2i(x,y),Color(COLORS[key]))

static func field_tiles() -> TileSet:
	var img := Image.create(320,64,false,Image.FORMAT_RGBA8)
	for kind in 3:
		for stage in 5:
			var origin := Vector2i(16*(15+stage),16*(3-kind))
			var art: Array = ROOTS[kind] if stage == 4 else SPROUTS[stage]
			var bottom := 15 if stage >= 3 else 12
			var width := 2+stage
			img.fill_rect(Rect2i(origin + Vector2i(8-width,bottom-2),Vector2i(width*2,2)),Color("40253766"))
			stamp(img, origin + Vector2i((16-art[0].length()) >> 1,bottom-art.size()),art,kind)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = ImageTexture.create_from_image(img)
	atlas.texture_region_size = Vector2i(16,16)
	for y in range(1,4):
		for x in range(15,20):
			atlas.create_tile(Vector2i(x,y))
	var tiles := TileSet.new()
	tiles.add_source(atlas,0)
	return tiles

static func icon(kind: int) -> Texture2D:
	var img := Image.create(16,16,false,Image.FORMAT_RGBA8)
	stamp(img,Vector2i(1,1),ROOTS[kind],kind)
	return ImageTexture.create_from_image(img)

static func packet(kind: int) -> Texture2D:
	var img := Image.create(16,16,false,Image.FORMAT_RGBA8)
	var tint := Color(["ef802b","c85eac","e8ae34"][kind])
	img.fill_rect(Rect2i(1,0,14,16),Color("502d37"))
	img.fill_rect(Rect2i(2,1,12,14),Color("ffe5ab"))
	img.fill_rect(Rect2i(2,1,12,2),tint)
	img.fill_rect(Rect2i(2,13,12,2),tint.darkened(0.18))
	img.fill_rect(Rect2i(3,3,10,1),Color("b77647"))
	var art: Array = [
		["gg.ggg.",".glglg.","..ggg..",".boorb.",".boorb.",".brorb.","..bob..","..bb..."],
		["gg.g.gg","glglglg","..ggg..",".xpppx.","xmpppvx","xwwwwsx",".xwwsx.","...xx.."],
		["...b...","..byb..",".byayb.",".bayab.",".byayb.","..bab..",".glblg.","...b..."]
	][kind]
	stamp(img,Vector2i(4,4),art,kind)
	return ImageTexture.create_from_image(img)

static func ready_icon() -> Texture2D:
	var img := Image.create(8,10,false,Image.FORMAT_RGBA8)
	stamp(img,Vector2i.ZERO,[".xxxxxx.","xywwwwyx","xyyxxwyx","xyyxxyyx","xyyyyyyx","xyyxxyyx",".xyyyyx.","..xyyx..","...xx..."],0)
	return ImageTexture.create_from_image(img)

static func soil_tiles(dry: Vector2i, wet: Vector2i) -> TileSet:
	var img := Image.create(16*(maxi(dry.x,wet.x)+1),16*(maxi(dry.y,wet.y)+1),false,Image.FORMAT_RGBA8)
	for cell: Vector2i in [dry, wet]:
		var p := cell*16
		var dark := Color("4a3434" if cell == wet else "824833")
		var mid := Color("63463c" if cell == wet else "a5603e")
		var light := Color("855d49" if cell == wet else "cd8652")
		img.fill_rect(Rect2i(p,Vector2i(16,16)),mid)
		img.fill_rect(Rect2i(p,Vector2i(16,1)),dark)
		img.fill_rect(Rect2i(p+Vector2i(1,1),Vector2i(13,1)),light)
		for u in [Vector2i(3,4),Vector2i(10,7),Vector2i(1,10),Vector2i(7,13)]:
			img.fill_rect(Rect2i(p+u,Vector2i(5,1)),dark)
			img.fill_rect(Rect2i(p+u+Vector2i.ONE,Vector2i(3,1)),light)
		if cell == wet:
			img.fill_rect(Rect2i(p+Vector2i(2,12),Vector2i(3,1)),Color("819498"))
			img.set_pixelv(p+Vector2i(12,4),Color("9eafad"))
	var atlas := TileSetAtlasSource.new()
	atlas.texture = ImageTexture.create_from_image(img)
	atlas.texture_region_size = Vector2i(16,16)
	atlas.create_tile(dry)
	atlas.create_tile(wet)
	var tiles := TileSet.new()
	tiles.add_source(atlas,0)
	return tiles
