extends RefCounted
## The road's world coordinates are shared by the scene, the camera and combat.
const WIDTH := 640.0
const ROAD_WIDTH := 256.0
const PERIOD := 640.0
const DENSITY := 2.0
const ASSET_DIR := "res://assets/road/surface_%d.png"
const SHOULDER_STEP := 32.0
## The source tiles carry a dark three-unit border on their left column.
## The left shoulder overlaps it and meets the road on a clean column.
const EDGE_INSET := 4.0
const WIDE_LANE_EDGES := Vector2(128, 512)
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
		_draw_shoulder(canvas, tile, y, coverage.position.x, -extension + EDGE_INSET, EDGE_INSET)
		_draw_shoulder(canvas, tile, y, WIDTH + extension, coverage.end.x, WIDTH - 96.0)
		y += PERIOD
	if wide:
		_draw_wide_road_edges(canvas, scroll, coverage)


static func _draw_wide_road_edges(canvas: CanvasItem, scroll: float, coverage: Rect2) -> void:
	# Tactile ribs mark the edges of the six travel lanes. Their spacing repeats
	# with the asphalt period, so scrolling and camera turns never move a seam.
	var first := floorf((coverage.position.y - scroll) / SHOULDER_STEP) * SHOULDER_STEP + scroll
	var last := coverage.end.y + SHOULDER_STEP
	for side in [-1, 1]:
		var edge := WIDE_LANE_EDGES.x if side < 0 else WIDE_LANE_EDGES.y
		if edge + 7 < coverage.position.x or edge - 7 > coverage.end.x:
			continue
		var shoulder := edge + float(side) * 4.0
		canvas.draw_line(Vector2(edge, first), Vector2(edge, last), Color("202630"), 3)
		canvas.draw_line(Vector2(edge, first), Vector2(edge, last), Color("ad9b81"), 1)
		canvas.draw_dashed_line(Vector2(shoulder, first), Vector2(shoulder, last), Color("655f60"), 3, SHOULDER_STEP * .5, false)


static func _draw_strip(canvas: CanvasItem, tile: Texture2D, y: float, x: float, source: float, width: float) -> void:
	canvas.draw_texture_rect_region(tile, Rect2(x, y, width, PERIOD), Rect2(source * DENSITY, 0, width * DENSITY, PERIOD * DENSITY))


## Horizontally mirrored region. A negative rect size is not drawn by every renderer,
## so the flip lives in the UVs and composes with the caller's canvas transform.
static func _draw_mirrored(canvas: CanvasItem, tile: Texture2D, dest: Rect2, src: Rect2) -> void:
	var size := Vector2(tile.get_size())
	var u0 := src.end.x / size.x
	var u1 := src.position.x / size.x
	var v0 := src.position.y / size.y
	var v1 := src.end.y / size.y
	var points := PackedVector2Array([dest.position, Vector2(dest.end.x, dest.position.y), dest.end, Vector2(dest.position.x, dest.end.y)])
	var uvs := PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)])
	canvas.draw_polygon(points, PackedColorArray([Color.WHITE]), uvs, tile)


static func _draw_shoulder(canvas: CanvasItem, tile: Texture2D, y: float, left: float, right: float, source_x: float) -> void:
	# Swaths are laid outward from the road edge and every other one is mirrored, so
	# each swath meets its neighbour (and the road tile) on the same source column
	# instead of cutting scenery at a hard repeat seam.
	const SWATH := 96.0
	var outward_left := source_x < WIDTH * .5
	var inner := right if outward_left else left
	var k := 0
	while true:
		var a := inner - (k + 1) * SWATH if outward_left else inner + k * SWATH
		var b := a + SWATH
		if (outward_left and b <= left) or (not outward_left and a >= right):
			break
		var start := maxf(a, left)
		var end := minf(b, right)
		if end > start:
			var width := end - start
			if k % 2 == 0:
				var src := Rect2((source_x + b - end) * DENSITY, 0, width * DENSITY, PERIOD * DENSITY)
				_draw_mirrored(canvas, tile, Rect2(start, y, width, PERIOD), src)
			else:
				var src := Rect2((source_x + start - a) * DENSITY, 0, width * DENSITY, PERIOD * DENSITY)
				canvas.draw_texture_rect_region(tile, Rect2(start, y, width, PERIOD), src)
		k += 1
