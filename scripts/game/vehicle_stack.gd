extends RefCounted
## A bank pose is an offline composition of 15 registered horizontal pixel slices.
const Art := preload("res://scripts/game/visual_art.gd")
const CELL := Vector2(128, 192)
const WORLD_SCALE := Vector2(0.5, 0.5)
const NEUTRAL := 6
const PREVIEW := 13
const MAX_BANK := 0.10

static func configure(sprite: Sprite2D, index: int, zoom: float = 1.0, preview: bool = false) -> void:
	sprite.set_meta("camera_view", 0)
	sprite.texture = Art.texture("vehicle_stack")
	sprite.region_enabled = true
	sprite.region_filter_clip_enabled = true
	sprite.centered = false
	sprite.offset = -CELL * 0.5
	sprite.scale = WORLD_SCALE * zoom
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.material = Art.material()
	sprite.region_rect = Rect2(Vector2(PREVIEW if preview else NEUTRAL, index) * CELL, CELL)

static func set_bank(sprite: Sprite2D, bank: float) -> void:
	var column := NEUTRAL + roundi(clampf(bank / MAX_BANK, -1.0, 1.0) * NEUTRAL)
	var frame := sprite.region_rect
	if frame.position.x != column * CELL.x:
		frame.position.x = column * CELL.x
		sprite.region_rect = frame


static func set_view(sprite: Sprite2D, view: int) -> void:
	if int(sprite.get_meta("camera_view", 0)) == view:
		return
	sprite.set_meta("camera_view", view)
	sprite.texture = Art.texture("vehicle_stack") if view == 0 else load("res://assets/art/vehicle_stack_poses_%d.png" % view)
