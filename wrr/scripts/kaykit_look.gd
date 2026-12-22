## KayKit Restaurant Bits (CC0, models/props/kaykit/) in the WRR look. The pack paints every model
## from one 8 x 4 grid of gradient swatches (restaurantbits_texture.png). Gradients fight the
## three-band toon light, so the kitchen uses a flat copy of that grid instead: one colour per
## swatch, the key swatches moved onto WRR's palette, built in memory (256 x 128) and cached. The
## pack files on disk stay byte-for-byte as shipped. Duff, Dec 21: recolour to WRR, same cel shade.

## Each swatch's own colour, averaged from the pack's atlas (row-major: row 0 is the top of the image).
const SWATCH := [
	Color("13191b"), Color("343434"), Color("4b5155"), Color("828c91"), Color("d5dcdf"), Color("be5e2f"), Color("995842"), Color("6b5d53"),
	Color("63a0d0"), Color("dc2a29"), Color("21a489"), Color("e09c6a"), Color("e8ceb4"), Color("daae7d"), Color("d19846"), Color("908781"),
	Color("acb027"), Color("008454"), Color("f9aa4f"), Color("ffda60"), Color("f37728"), Color("f56a6d"), Color("cf313a"), Color("d43b38"),
	Color("69c0dd"), Color("69bedc"), Color("8e8e8d"), Color("8e8e8d"), Color("be5e2f"), Color("d5dcdf"), Color("be5e2f"), Color("d5dcdf")]

## Swatches moved onto WRR's palette (Ui colours, written out so the rule tests can load this file).
const WRR := {
	Vector2i(3, 0): Color(.78, .80, .82),   # stainless (stove, hood, fridge body): lighter, cleaner
	Vector2i(4, 0): Color(.95, .95, .93),   # white
	Vector2i(6, 0): Color(.42, .22, .12),   # cooked meat: darker, so a cooked patty can't pass for raw
	Vector2i(1, 1): Color(0.91, 0.25, 0.17), # red -> Ui.RED
	Vector2i(2, 1): Color(0.13, 0.68, 0.66), # teal -> Ui.TEAL
	Vector2i(3, 2): Color(1.0, 0.8, 0.2),    # yellow -> Ui.YELLOW
	Vector2i(1, 2): Color(0.36, 0.74, 0.3),  # green -> Ui.GREEN
	Vector2i(5, 3): Color(.95, .95, .93),   # counter tops
	Vector2i(7, 3): Color(.95, .95, .93),
}

## The counter body (front and sides of kitchencounter_straight_*): recoloured per station, like the
## old cabinet doors, so FRYER, CHOP, PLATE and PASS keep their colours. The top stays white.
const BODY := Vector2i(5, 3)

static var _cache := {}

## The flat WRR atlas, with `over` (Vector2i swatch -> Color) on top. Cached per `over`.
static func atlas(over := {}) -> ImageTexture:
	var key := str(over)
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(256, 128, false, Image.FORMAT_RGB8)
	for i in SWATCH.size():
		var cell := Vector2i(i % 8, i / 8)
		var c: Color = over.get(cell, WRR.get(cell, SWATCH[i]))
		img.fill_rect(Rect2i(cell.x * 32, cell.y * 32, 32, 32), c)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
