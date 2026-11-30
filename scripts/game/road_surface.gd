extends RefCounted
## The road's world coordinates are shared by the scene, the camera and combat.
const WIDTH := 640.0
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


static func draw(canvas: CanvasItem, kind: int, scroll: float, coverage: Rect2) -> void:
	var tile := texture(clampi(kind, 0, 5))
	var y := floorf((coverage.position.y - scroll) / PERIOD) * PERIOD + scroll
	while y < coverage.end.y:
		canvas.draw_texture_rect(tile, Rect2(0, y, WIDTH, PERIOD), false)
		_draw_shoulder(canvas, tile, y, coverage.position.x, 0.0, 0.0)
		_draw_shoulder(canvas, tile, y, WIDTH, coverage.end.x, WIDTH - 96.0)
		y += PERIOD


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
