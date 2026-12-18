extends RefCounted
## 전장 가장자리와 칸 사이의 잔디. 240×510 원본에서 한 번만 합성한다.
const COLORS := {
	"x":"102625", "b":"173b32", "d":"185035", "g":"287047", "l":"498a50", "y":"8ea85d",
	"w":"d5d998", "a":"d98946", "r":"94452e", "t":"563932", "h":"986043",
	"1":"273238", "2":"39444c", "3":"546367", "4":"768481", "5":"9d9e83",
	"f":"e79b36", "o":"ffe383", "k":"773b26", "s":"13292599",
	"u":"886245", "v":"956d4b", "z":"583921", "p":"233351", "n":"305880", "e":"497996",
}
const PINE := [
	".......x.......",
	"......xgx......",
	"......xlx......",
	".....xglgx.....",
	".....xlggx.....",
	"....xgggddx....",
	"...xlgdddbbx...",
	"...xxdbbbxx....",
	"....xggddbx....",
	"...xglggdgdx...",
	"...xlgddgdbx...",
	"..xggdddbbbbx..",
	".xgddbbxxdbbxx.",
	"..xbxggdddbx...",
	"...xglggdgdbx..",
	"..xlggdddgdbx..",
	".xgggddbbdbdbx.",
	"xggddbbxdbbbbx.",
	"xxdbbbxxxxbbxxx",
	".sxxx.xhtxxxss.",
	"...sssxhtxssss.",
	"....ssxxxxss...",
]
const BEACON := [
	".....f.....",
	"....ff.....",
	"...kof.f...",
	"...fooff...",
	"..kfoook...",
	"..kkkkkkk..",
	".x4333332x.",
	".x3222221x.",
	"..x11111x..",
	"..x43232x..",
	"..x43232x..",
	"..x33222x..",
	"..x33222x..",
	".x4433321x.",
	"xg32222211x",
	"xlgg1111dgx",
	".ssbsssbss.",
]
const STONES := [
	".......xxxx....",
	"......x4432x...",
	".xxxx.x3312x...",
	"x5543xx3221x...",
	"x4332xx1111xxx.",
	"x3221x44433gldx",
	"x1111x3322ddbxx",
	"xg433x2211dbxx.",
	"xdgg2111xxxxss.",
	".xxbbxxxsssss..",
]
const STANDARD := [
	"..y...........",
	".yoy..........",
	"..h...........",
	".thhhhhhhhht..",
	"..hpnennnnnp..",
	"..hpnennnnnp..",
	"..hpnnyoynnp..",
	"..hpnyoooynp..",
	"..hpnnyoynnp..",
	"..hpnnnynnnp..",
	"..hpnennnnnp..",
	"..hpnennnnnp..",
	"..hpnnnpnnnp..",
	"..hpnnpppnnp..",
	"..hpnp...pnp..",
	"..hpp.....pp..",
	".thx..........",
	".thx..........",
	".thx..........",
	"xdghx.........",
	".bbsss........",
]
const SETTS := [
	"...vvvvv..uuu...",
	"..vuuuuu.uuuuu..",
	"..uuuuuz.uuuzz..",
	"...zzzz..zz.....",
	"......vvvv......",
	".uuu.uuuuuz.....",
	".uzz.uuuuz......",
	"......zzz.......",
]
const BLOOM := ["..w....",".y...a.","..g.ylg","gldbgg.","..bbs.."]
const CAP := [".aaa...", "rraar..", "rkkkr.a", "..w..rr", ".gwb.gy","..bbbs."]
const LEAF := ["g....l.", ".gl.g..", ".dgg.g.", "..ddb.."]
const PEBBLE := [".33...", "3221.3", ".ss..s"]

static func _stamp(img: Image, rows: Array, x: int, y: int, flip := false) -> void:
	for j in rows.size():
		var line: String = rows[j]
		for i in line.length():
			var ch := line[i]
			if ch == ".":
				continue
			var px := x + (line.length() - 1 - i if flip else i)
			var py := y + j
			var col := Color(COLORS[ch])
			img.set_pixel(px, py, img.get_pixel(px, py).blend(col))

static func edge_stones(road: Image) -> void:
	# 길을 휘기 전 흙 부분에만 마모된 포석을 드문드문 넣는다.
	for pos in [Vector2i(15, 9), Vector2i(29, 47), Vector2i(23, 119), Vector2i(15, 175),
			Vector2i(27, 204), Vector2i(19, 260), Vector2i(28, 343), Vector2i(17, 389), Vector2i(26, 452)]:
		_stamp(road, SETTS, pos.x, pos.y, pos.x > 22)


static func bake(source: Texture2D) -> Texture2D:
	var img := source.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for side in 2:
		var right := side == 1
		var trees := [7, 30, 99, 178, 224, 275, 324, 420, 483] if right else [10, 77, 98, 152, 227, 297, 373, 395, 484]
		for y in trees:
			_stamp(img, PINE, 225 if right else 0, y, right)
		for y in [71, 220, 365, 480]:
			_stamp(img, BEACON, 227 if right else 2, y - 17, right)
		for y in ([85, 157, 238, 315, 394, 447] if right else [40, 137, 186, 268, 330, 437]):
			_stamp(img, STONES, 225 if right else 0, y, right)
		_stamp(img, STANDARD, 226 if right else 0, 0, right)
	# 중앙의 배치 지점은 비우고 행 경계에 작은 군락을 놓는다.
	var clusters := [
		Vector2i(21, 29), Vector2i(57, 59), Vector2i(32, 89), Vector2i(88, 119),
		Vector2i(22, 152), Vector2i(80, 178), Vector2i(48, 208), Vector2i(28, 242),
		Vector2i(58, 269), Vector2i(19, 304), Vector2i(42, 358), Vector2i(21, 412),
		Vector2i(35, 451), Vector2i(24, 477), Vector2i(197, 28), Vector2i(216, 78),
		Vector2i(200, 119), Vector2i(215, 146), Vector2i(201, 182), Vector2i(215, 213),
		Vector2i(190, 261), Vector2i(221, 293), Vector2i(155, 327), Vector2i(203, 358),
		Vector2i(215, 394), Vector2i(175, 418), Vector2i(116, 447), Vector2i(213, 464),
	]
	for i in clusters.size():
		var pos: Vector2i = clusters[i]
		var motif: Array = [BLOOM, LEAF, CAP, PEBBLE, LEAF, BLOOM, PEBBLE][i % 7]
		_stamp(img, motif, pos.x, pos.y, pos.x > 120)
		if i % 3 != 0:
			_stamp(img, LEAF, pos.x - 5, pos.y + 3, true)
	return ImageTexture.create_from_image(img)


## 칩 가장자리에 닿는 풀·자갈과 접지 그림자. 첫 두 줄은 칩의 아래쪽과 겹친다.
static func wall_edge() -> ImageTexture:
	var img := Image.create(240, 10, false, Image.FORMAT_RGBA8)
	var depth := [3, 4, 4, 5, 5, 5, 5, 5, 5, 4, 4, 3]
	for x in 240:
		var length: int = depth[x % 12] + [0, 1, 0, 0, -1, 0, 1][floori(x / 5.0) % 7]
		for y in length:
			var opacity := 0.72 * pow(1.0 - float(y) / length, 1.35)
			img.set_pixel(x, y + 2, Color("100f19", opacity))
	# 중앙 흙길에는 낮은 흙덩이만 두고 양쪽 초원은 풀잎이 칩 앞까지 올라오게 한다.
	for x in [15, 24, 43, 56, 68, 76, 151, 159, 181, 205, 218]:
		var grass: Array = [
			[".l...g..", ".gg.g.g.", "ldggdg.b", ".bddbdb.", "..xbbs.."],
			["....g..", "g..ld.g", ".gdgdgb", ".bbdbb.", "...ss.."],
			["..g....", ".gd..l.", "bbdggd.", ".bbdbbx"],
		][x % 3]
		_stamp(img, grass, x, x % 2, x > 120)
	for x in [32, 51, 72, 155, 171, 197, 212]:
		_stamp(img, PEBBLE, x, 3 + x % 3, x > 120)
	for x in [88, 102, 113, 132, 145]:
		_stamp(img, [".uv..", "uzzu.", ".ss.."], x, 2 + x % 4, x > 120)
	return ImageTexture.create_from_image(img)


## 칩이 사라지면 지면이 벽 뒤편의 그늘로 이어진다.
static func wall_back(grass: Texture2D, road: Texture2D, road_x: int) -> ImageTexture:
	var strip := Image.create(240, 20, false, Image.FORMAT_RGBA8)
	strip.blit_rect(grass.get_image(), Rect2i(0, 0, 240, 20), Vector2i.ZERO)
	strip.blend_rect(road.get_image(), Rect2i(0, 0, road.get_width(), 20), Vector2i(road_x, 0))
	strip.flip_y()
	var source := strip.duplicate() as Image
	for y in 20:
		var shade := pow(1.0 - y / 20.0, 1.3)
		for x in 240:
			strip.set_pixel(x, y, source.get_pixel(clampi(x, 15, 224), y).lerp(Color("0f131c"), shade))
	return ImageTexture.create_from_image(strip)
