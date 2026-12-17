extends RefCounted
## WRR station palette: the gritty kitchen look in one place, for the dish pit now and later stations.
## Colours are the approved kitchen materials (kitchen_preview.gd @ 24499b58: steel, dark, ivory, red,
## wood, green, chrome, rubber, brass, amber, toast, patty, towel) plus the preview HUD colours.
## Textures follow the kitchen's weather() recipe (noise stains + brushed streaks), tiny and cached.
## High contrast: hc() swaps any colour for black/white/gold so stations read with the pause toggle.

# Approved kitchen materials.
const STEEL := Color("#b1a9a2")
const STEEL_DARK := Color("#25292c")
const CHROME := Color("#c5c7bd")
const RUBBER := Color("#252b2a")
const BRASS := Color("#b58b47")
const IVORY := Color("#e9dfc6")
const RED := Color("#943b2e")
const WOOD := Color("#94643c")
const GREEN := Color("#71933d")
const AMBER := Color("#d28a37")
const TOAST := Color("#b6793d")
const PATTY := Color("#593929")
const TOWEL := Color("#a65945")
# Preview HUD (apartment_preview.gd / day_scene.gd).
const PANEL := Color("#1b1715")
const BORDER := Color("#b08a4f")
const GOLD := Color("#e1b66b")
const MUTED := Color("#b4a69c")
# Derived station tones (darkened or mixed from the above, never new hues).
const STEEL_WORN := Color("#6d7270")
const BOWL := Color("#3b4144")
const CERAMIC_RIM := Color("#d8ccb0")
const CERAMIC_SHADE := Color("#c2b597")
const DISHWATER := Color("#56625d")
const WATER := Color("#a9cfdc")
const FOAM := Color("#ece7d8")
const RUST := Color("#7a4a2a")
const SPONGE := Color("#c8b04a")
const SCOUR := Color("#3f5a2e")
# Food grime, one look per plate: ketchup smear, grease ring, baked-on cheese with char.
const KETCHUP := Color("#9a2f1c")
const GREASE := Color("#8a6a2a")
const CHEESE := Color("#d08a2a")
const CHAR := Color("#3a2416")
# Grill: raw meat (towel/red, lightened) and the fire bed glow (red/amber mix).
const RAW_MEAT := Color("#b86a5c")
const EMBER := Color("#b4502c")
# Fryer: cut potato (ivory/amber mix), fryer oil (amber darkened) and old oil (grease darkened).
const POTATO := Color("#e4cea9")
const OIL := Color("#5e3e19")
const OIL_DEEP := Color("#3a2a10")

static func hc(c: Color, contrast: bool, role := "line") -> Color:
	if not contrast: return c
	match role:
		"bg": return Color.BLACK
		"accent": return Color("#ffd75e")
		"dark": return Color("#111111")
	return Color.WHITE

static var _textures := {}

## Brushed, weathered steel: horizontal streaks, cloudy stains, a few bright scratches.
static func brushed_steel() -> Texture2D:
	if _textures.has("steel"): return _textures.steel
	var noise := FastNoiseLite.new(); noise.seed = 63; noise.frequency = .035
	var rng := RandomNumberGenerator.new(); rng.seed = 63
	var img := Image.create(128, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 128:
			var cloud := noise.get_noise_2d(x * .8, y * .8)
			var streak := noise.get_noise_2d(x * .14, y * 16.0)
			var stain := smoothstep(.03, .48, cloud)
			var v := clampf(.91 + streak * .06 + rng.randf_range(-.02, .02) - stain * .1, .45, 1.0)
			img.set_pixel(x, y, Color(v, v * (1.0 - stain * .035), v * (1.0 - stain * .075)))
	for i in 18:
		var y := rng.randi_range(1, 62); var x := rng.randi_range(0, 100)
		for dx in rng.randi_range(6, 26): img.set_pixel((x + dx) % 128, y, Color(.97, .97, .96) if i % 3 else Color(.72, .73, .73))
	_textures.steel = ImageTexture.create_from_image(img)
	return _textures.steel

## Kitchen sponge: porous yellow foam with a worn green scour pad on top.
static func sponge() -> Texture2D:
	if _textures.has("sponge"): return _textures.sponge
	var rng := RandomNumberGenerator.new(); rng.seed = 41
	var img := Image.create(64, 40, false, Image.FORMAT_RGBA8)
	for y in 40:
		for x in 64:
			var pad := y < 13
			var base := SCOUR if pad else SPONGE
			var v := rng.randf_range(-.08, .06)
			var c := Color(base.r + v, base.g + v, base.b + v * .5)
			if not pad and y > 14 and rng.randf() < .16: c = c.darkened(.35) # pores
			if pad and rng.randf() < .2: c = c.lightened(.18) # scour fibres
			if y < 26 and x > 38 and not pad: c = c.lerp(GREASE, .25) # the used corner
			img.set_pixel(x, y, c)
	_textures.sponge = ImageTexture.create_from_image(img)
	return _textures.sponge

## Ground beef: a neutral luminance map (lean ~0.6, pale fat strands ~1.0, dark pits), meant to be
## multiplied by a doneness colour, so one tiny texture covers raw, browned and seared meat.
static func ground_beef() -> Texture2D:
	if _textures.has("beef"): return _textures.beef
	var rng := RandomNumberGenerator.new(); rng.seed = 88
	var noise := FastNoiseLite.new(); noise.seed = 88; noise.frequency = .09
	var img := Image.create(96, 96, false, Image.FORMAT_RGB8)
	for y in 96:
		for x in 96:
			var n := noise.get_noise_2d(x, y)
			var v := .66 + n * .12 + rng.randf_range(-.05, .05)
			img.set_pixel(x, y, Color(v, v, v))
	# Mince: short curly strands of pale fat, then a scatter of dark pits between them.
	for i in 220:
		var p := Vector2(rng.randf() * 96, rng.randf() * 96); var a := rng.randf() * TAU
		for k in rng.randi_range(3, 7):
			var fat := rng.randf_range(.9, 1.0)
			img.set_pixel(int(p.x) % 96, int(p.y) % 96, Color(fat, fat * .97, fat * .95))
			a += rng.randf_range(-.9, .9); p += Vector2(cos(a), sin(a)) * 1.1
			p = Vector2(fposmod(p.x, 96), fposmod(p.y, 96))
	for i in 520:
		var x := rng.randi_range(0, 95); var y := rng.randi_range(0, 95)
		var c := img.get_pixel(x, y); img.set_pixel(x, y, c.darkened(rng.randf_range(.3, .5)))
	_textures.beef = ImageTexture.create_from_image(img)
	return _textures.beef

## Worn cast iron: dark, pitted and grainy, with rust freckles and a seasoned sheen in the middle.
static func cast_iron() -> Texture2D:
	if _textures.has("iron"): return _textures.iron
	var rng := RandomNumberGenerator.new(); rng.seed = 19
	var noise := FastNoiseLite.new(); noise.seed = 19; noise.frequency = .06
	var img := Image.create(128, 16, false, Image.FORMAT_RGB8)
	for y in 16:
		for x in 128:
			var n := noise.get_noise_2d(x, y * 3.0)
			var v := clampf(.78 + n * .16 + rng.randf_range(-.08, .08), .4, 1.0)
			var c := Color(v, v * .98, v * .96)
			if rng.randf() < .05: c = c.darkened(.45) # casting pits
			if n > .32 and rng.randf() < .35: c = c.lerp(Color(.95, .62, .42), .35) # rust freckles
			img.set_pixel(x, y, c)
	_textures.iron = ImageTexture.create_from_image(img)
	return _textures.iron

## Fried potato: a neutral luminance map for one fry, long axis along v. Starchy speckle, faint
## lengthwise ridges from the cutter and a few darker blisters, multiplied by a doneness colour so one
## tiny texture covers raw, blanched, golden and overdone fries.
static func fry_grain() -> Texture2D:
	if _textures.has("fry"): return _textures.fry
	var rng := RandomNumberGenerator.new(); rng.seed = 23
	var noise := FastNoiseLite.new(); noise.seed = 23; noise.frequency = .12
	var img := Image.create(24, 96, false, Image.FORMAT_RGB8)
	for y in 96:
		for x in 24:
			var ridge := .04 * sin(x * 1.3)
			var v := clampf(.82 + noise.get_noise_2d(x * 2.0, y * .5) * .1 + ridge + rng.randf_range(-.04, .04), .4, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	for i in 40:
		# Blisters: small darker bubbles in the crust.
		var bx := rng.randi_range(1, 22); var by := rng.randi_range(1, 94)
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			var c := img.get_pixel(bx + d.x, by + d.y); img.set_pixel(bx + d.x, by + d.y, c.darkened(rng.randf_range(.18, .32)))
	_textures.fry = ImageTexture.create_from_image(img)
	return _textures.fry
