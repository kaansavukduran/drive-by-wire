extends RefCounted
## The road's world coordinates are shared by the scene, the camera and combat.
const WIDTH := 640.0
const ROAD_WIDTH := 256.0
const PERIOD := 640.0
const DENSITY := 2.0
const ASSET_DIR := "res://assets/road/surface_%d.png"
static var _biome := -1
static var _texture: Texture2D


static func texture(kind: int) -> Texture2D:
	if _biome != kind:
		_texture = load(ASSET_DIR % kind)
		_biome = kind
	return _texture


static func draw(canvas: CanvasItem, kind: int, scroll: float, coverage: Rect2, wide := false) -> void:
	var tile := texture(clampi(kind, 0, 5))
	var extension := ROAD_WIDTH * .5 if wide else 0.0
	var y := floorf((coverage.position.y - scroll) / PERIOD) * PERIOD + scroll
	while y < coverage.end.y:
		if wide:
			_draw_strip(canvas, tile, y, -extension, 0, 256)
			_draw_strip(canvas, tile, y, 128, 224, 32)
			for divider in 5:
				_draw_strip(canvas, tile, y, 160 + divider * 64, 256 + (divider % 2) * 64, 64)
			_draw_strip(canvas, tile, y, 480, 384, 32)
			_draw_strip(canvas, tile, y, 384 + extension, 384, 256)
		else:
			canvas.draw_texture_rect(tile, Rect2(0, y, WIDTH, PERIOD), false)
		_draw_shoulder(canvas, tile, y, coverage.position.x, -extension, 0.0)
		_draw_shoulder(canvas, tile, y, WIDTH + extension, coverage.end.x, WIDTH - 96.0)
		y += PERIOD


static func _draw_strip(canvas: CanvasItem, tile: Texture2D, y: float, x: float, source: float, width: float) -> void:
	canvas.draw_texture_rect_region(tile, Rect2(x, y, width, PERIOD), Rect2(source * DENSITY, 0, width * DENSITY, PERIOD * DENSITY))


static func _draw_shoulder(canvas: CanvasItem, tile: Texture2D, y: float, left: float, right: float, source_x: float) -> void:
	const SWATH := 96.0
	var x := floorf(left / SWATH) * SWATH
	while x < right:
		var start := maxf(x, left)
		var end := minf(x + SWATH, right)
		if end > start:
			var src := Rect2((source_x + start - x) * DENSITY, 0, (end - start) * DENSITY, PERIOD * DENSITY)
			canvas.draw_texture_rect_region(tile, Rect2(start, y, end - start, PERIOD), src)
		x += SWATH
