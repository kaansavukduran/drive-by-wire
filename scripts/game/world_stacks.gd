extends RefCounted
## Packed slice composites share a single texture. Source texels stay independent
## of world coordinates, contact anchors, combat pivots and collision shapes.
const ATLAS := "res://assets/art/world_stacks.png"
const MANIFEST := "res://data/world_stacks.json"
const ORIENTED := ["traffic", "cliff_cars", "enemies", "wrecks", "boss", "boss_rear"]
static var _regions: Dictionary = {}
static var _texture: Texture2D
static var _direction := 0
static var _direction_texture: Texture2D


static func texture(view: int = 0) -> Texture2D:
	if view != 0:
		if _direction != view:
			_direction_texture = load("res://assets/art/world_stacks_%d.png" % view)
			_direction = view
		return _direction_texture
	if _texture == null:
		_texture = load(ATLAS)
	return _texture


static func region(group: String, index: int, view: int = 0) -> Rect2:
	if not _regions.has(view):
		var path := MANIFEST if view == 0 else "res://data/world_stacks_%d.json" % view
		var groups: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var parsed := {}
		for key in groups:
			var frames: Dictionary = {}
			for frame in groups[key]:
				var bounds: Array = groups[key][frame]
				frames[int(frame)] = Rect2(bounds[0], bounds[1], bounds[2], bounds[3])
			parsed[key] = frames
		_regions[view] = parsed
	return _regions[view][group][index]


static func draw(canvas: CanvasItem, group: String, index: int, box: Rect2, tint := Color.WHITE, view: int = 0) -> void:
	var active_view := view if group in ORIENTED else 0
	canvas.draw_texture_rect_region(texture(active_view), box, region(group, index, active_view), tint)


static func at(canvas: CanvasItem, group: String, index: int, pivot: Vector2, size: Vector2, tint := Color.WHITE, view: int = 0) -> void:
	draw(canvas, group, index, Rect2(pivot - size * 0.5, size), tint, view)


static func configure(sprite: Sprite2D, atlas: Texture2D = null) -> void:
	sprite.texture = texture() if atlas == null else atlas
	sprite.region_enabled = true
	sprite.region_filter_clip_enabled = true
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func place(sprite: Sprite2D, frame: Rect2, anchor: Vector2, source_size: Vector2, scale_factor: float) -> void:
	var ratio := frame.size / source_size
	sprite.region_rect = frame
	sprite.offset = -anchor * ratio
	sprite.scale = Vector2.ONE * scale_factor / ratio
