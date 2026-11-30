extends RefCounted
## Packed slice composites share a single texture. Source texels stay independent
## of world coordinates, contact anchors, combat pivots and collision shapes.
const ATLAS := "res://assets/art/world_stacks.png"
const MANIFEST := "res://data/world_stacks.json"
static var _regions: Dictionary = {}
static var _texture: Texture2D


static func texture() -> Texture2D:
	if _texture == null:
		_texture = load(ATLAS)
	return _texture


static func region(group: String, index: int) -> Rect2:
	if _regions.is_empty():
		var groups: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
		for key in groups:
			var frames: Dictionary = {}
			for frame in groups[key]:
				var bounds: Array = groups[key][frame]
				frames[int(frame)] = Rect2(bounds[0], bounds[1], bounds[2], bounds[3])
			_regions[key] = frames
	return _regions[group][index]


static func draw(canvas: CanvasItem, group: String, index: int, box: Rect2, tint := Color.WHITE) -> void:
	canvas.draw_texture_rect_region(texture(), box, region(group, index), tint)


static func at(canvas: CanvasItem, group: String, index: int, pivot: Vector2, size: Vector2, tint := Color.WHITE) -> void:
	draw(canvas, group, index, Rect2(pivot - size * 0.5, size), tint)


static func configure(sprite: Sprite2D) -> void:
	sprite.texture = texture()
	sprite.region_enabled = true
	sprite.region_filter_clip_enabled = true
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func place(sprite: Sprite2D, frame: Rect2, anchor: Vector2, source_size: Vector2, scale_factor: float) -> void:
	var ratio := frame.size / source_size
	sprite.region_rect = frame
	sprite.offset = -anchor * ratio
	sprite.scale = Vector2.ONE * scale_factor / ratio
