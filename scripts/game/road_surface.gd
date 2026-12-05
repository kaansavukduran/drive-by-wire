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


## Scenery bands of the source tile (units). Both sit between the tile edge and
## the kerb, so a shoulder built from them never repeats asphalt or stonework.
const BANDS := [Vector2(EDGE_INSET, 140.0), Vector2(504.0, 640.0)]
const FEATHER := 16.0
const SWATH := 120.0


## One textured quad whose alpha ramps across x; src is in tile units.
static func _quad(canvas: CanvasItem, tile: Texture2D, dest: Rect2, src: Rect2, alpha_a: float, alpha_b: float) -> void:
	if dest.size.x <= 0.0 or dest.size.y <= 0.0:
		return
	var size := Vector2(tile.get_size()) / DENSITY
	var u0 := src.position.x / size.x
	var u1 := src.end.x / size.x
	var v0 := src.position.y / size.y
	var v1 := src.end.y / size.y
	var points := PackedVector2Array([dest.position, Vector2(dest.end.x, dest.position.y), dest.end, Vector2(dest.position.x, dest.end.y)])
	var uvs := PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)])
	var a := Color(1, 1, 1, alpha_a)
	var b := Color(1, 1, 1, alpha_b)
	canvas.draw_polygon(points, PackedColorArray([a, b, b, a]), uvs, tile)


## A band drawn with a vertical phase; the tile repeats every PERIOD, so the
## phase splits into two pieces without a seam.
static func _band(canvas: CanvasItem, tile: Texture2D, y: float, x0: float, x1: float, band_x0: float, band_x1: float, phase: float, alpha_a: float, alpha_b: float) -> void:
	var first := PERIOD - phase
	_quad(canvas, tile, Rect2(x0, y, x1 - x0, first), Rect2(band_x0, phase, band_x1 - band_x0, first), alpha_a, alpha_b)
	_quad(canvas, tile, Rect2(x0, y + first, x1 - x0, phase), Rect2(band_x0, 0.0, band_x1 - band_x0, phase), alpha_a, alpha_b)


static func _draw_shoulder(canvas: CanvasItem, tile: Texture2D, y: float, left: float, right: float, source_x: float) -> void:
	# Swaths alternate the two scenery bands and shift each one vertically, so the
	# forest never shows a mirror axis or a side-by-side copy. Every swath fades
	# over FEATHER units into its inner neighbour (or the road tile's own scenery)
	# instead of meeting it on a hard cut.
	var outward_left := source_x < WIDTH * .5
	var inner := right if outward_left else left
	var own := 0 if outward_left else 1
	var k := 0
	while true:
		var a := inner - (k + 1) * SWATH if outward_left else inner + k * SWATH
		var b := a + SWATH
		if (outward_left and b <= left) or (not outward_left and a >= right):
			break
		var band: Vector2 = BANDS[(own + k) % 2]
		var phase := fposmod((k + 1) * 0.382 + own * 0.5, 1.0) * PERIOD
		if outward_left:
			# Core [a, b] reads band[x0, x1 - FEATHER]; the feather [b, b + FEATHER] fades out inward.
			_band(canvas, tile, y, a, b, band.x, band.y - FEATHER, phase, 1.0, 1.0)
			_band(canvas, tile, y, b, b + FEATHER, band.y - FEATHER, band.y, phase, 1.0, 0.0)
		else:
			_band(canvas, tile, y, a - FEATHER, a, band.x, band.x + FEATHER, phase, 0.0, 1.0)
			_band(canvas, tile, y, a, b, band.x + FEATHER, band.y, phase, 1.0, 1.0)
		k += 1
