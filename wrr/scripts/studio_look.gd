## Station colours for the studio-made kitchen set (tools/build_kitchen_set.py). Every model carries the
## same 8 x 4 swatch sheet; this makes a copy with the counter's "body" swatch in a station's colour.

const BODY := Vector2i(2, 1)  ## slot 10 of the sheet

## PR #42's station colours, brought under the point where the kitchen's light clips them to flat
## white or yellow, so the three light bands and the drawer lines show.
const STATION := {"plate": Color(.50, .54, .58), "board": Color(.56, .50, .30), "pass": Color(.72, .53, .10)}

static var _cache := {}

static func sheet(src: Texture2D, body: Color) -> ImageTexture:
	var key := "%s|%s" % [src.get_rid().get_id(), body]
	if not _cache.has(key):
		var img := src.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGB8)
		var c := Vector2i(img.get_width() / 8, img.get_height() / 4)
		img.clear_mipmaps()
		img.fill_rect(Rect2i(BODY * c, c), body)
		img.generate_mipmaps()
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]
