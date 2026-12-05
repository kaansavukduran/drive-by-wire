extends RefCounted
## Camera direction transforms the visible playfield. Simulation positions always
## use the original lane system, including projectile and hazard coordinates.
const STEP := PI / 2.0
const AUTO := -1
const DIRECTION_LABELS := ["↑", "→", "↓", "←"]
const ARCADE_TURNS := [[80, 1], [145, 3], [210, 2], [270, 0]]

var mode := AUTO
var heading := 0
var angle := 0.0
var blend := 0.0
var story_turns: Array = []
## Automatic framing keeps a tall phone screen upright: sideways driving there leaves
## only a short strip of road ahead. Manual directions are never overridden.
var portrait := false


func advance_mode() -> void:
	mode = AUTO if mode == 3 else mode + 1


func update(distance: float, motion: bool, delta: float) -> void:
	if mode == AUTO:
		heading = auto_heading(distance)
	else:
		heading = mode
	var target := float(heading) * STEP
	var mix_target := 0.0 if heading == 0 else 1.0
	if motion:
		angle = rotate_toward(angle, target, 4.5 * delta)
		blend = move_toward(blend, mix_target, 2.8 * delta)
	else:
		angle = target
		blend = mix_target


func projection(view: Vector2, origin: Vector2, base_scale: float, rear: float, shake: Vector2) -> Transform2D:
	var pivot := Vector2(320, 224)
	var start := origin + (pivot + Vector2(0, rear)) * base_scale
	var portrait := view.y > view.x
	var center := Vector2(view.x / 2.0, (194.0 + view.y - 150.0) / 2.0 if portrait else view.y / 2.0)
	var zoom := _turned_zoom(view)
	var eased := smoothstep(0.0, 1.0, blend)
	var transform := Transform2D(angle, Vector2.ONE * lerpf(base_scale, zoom, eased), 0.0, Vector2.ZERO)
	transform.origin = start.lerp(center, eased) - transform * pivot + shake
	return transform


static func _turned_zoom(view: Vector2) -> float:
	return minf(1.0, minf((view.x - 14.0) / 396.0, (view.y - 20.0) / 316.0))


func _turns() -> Array:
	return ARCADE_TURNS if story_turns.is_empty() else story_turns


func _progress(distance: float) -> float:
	return fposmod(distance, 400.0) if story_turns.is_empty() else distance


## Automatic heading after the authored turns up to `distance`. A half turn would flip
## steering mid-fight, so any 180° step (including an authored "down") resolves upright.
func auto_heading(distance: float) -> int:
	if portrait:
		return 0
	var progress := _progress(distance)
	var current := 0
	for turn in _turns():
		if progress < float(turn[0]):
			break
		current = _settle(current, int(turn[1]))
	return current


static func _settle(current: int, wanted: int) -> int:
	if wanted == 2 or posmod(wanted - current, 4) == 2:
		return 0
	return wanted


## The next automatic change within `lookahead` metres as [metres_left, new_heading], or [].
func upcoming_turn(distance: float, lookahead: float) -> Array:
	if mode != AUTO or portrait:
		return []
	var progress := _progress(distance)
	var current := auto_heading(distance)
	for turn in _turns():
		var at := float(turn[0])
		if at <= progress:
			continue
		if at - progress > lookahead:
			return []
		var next := _settle(current, int(turn[1]))
		if next != current:
			return [at - progress, next]
		current = next
	return []


func turn_imminent(distance: float) -> bool:
	if absf(angle_difference(angle, float(heading)*STEP)) > .04:
		return true
	if mode != AUTO:
		return false
	var progress := _progress(distance)
	for turn in _turns():
		if absf(progress - float(turn[0])) < 10.0:
			return true
	return false

func turn_reach(view: Vector2, origin: Vector2, base_scale: float, rear: float) -> float:
	var upright := origin + Vector2(320,224+rear)*base_scale
	var sideways := Vector2(view.x/2.0, (194.0 + view.y - 150.0)/2.0 if view.y>view.x else view.y/2.0)
	var center := view * 0.5
	var pivot_offset := maxf(upright.distance_to(center),sideways.distance_to(center))
	return (center.length() + pivot_offset) / minf(base_scale,_turned_zoom(view))


static func bounds(projection: Transform2D, view: Vector2) -> Rect2:
	var inverse := projection.affine_inverse()
	var out := Rect2(inverse * Vector2.ZERO, Vector2.ZERO)
	for corner in [Vector2(view.x, 0), view, Vector2(0, view.y)]:
		out = out.expand(inverse * corner)
	return out


func view_index() -> int:
	return posmod(roundi(angle / STEP), 4)


func label() -> String:
	return "Açı Oto" if mode == AUTO else "Açı " + DIRECTION_LABELS[mode]
