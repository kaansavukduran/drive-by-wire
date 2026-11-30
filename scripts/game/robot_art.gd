extends RefCounted
## Boss visual rendering: grounded shadow, telegraph barrel charge, firing recoil,
## open punish-window cooling vents, and Phase 2 reactor surge.
const Stacks := preload("res://scripts/game/world_stacks.gd")
const FRAMES := {"entering":0,"telegraph":2,"firing":3,"recover":4,"phase_shift":5,"defeated":6}
const ACCENTS: Array[Color]=[Color("ffce70"),Color("79d4ff"),Color("f4a8c5")]

static func _ellipse(canvas: CanvasItem, center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := i * TAU / 16.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	canvas.draw_colored_polygon(pts, color)

static func draw_encounter(canvas: CanvasItem, boss: RefCounted, motion: bool, clip_top: float, view: int = 0) -> void:
	var scale_factor: float = boss.visual_scale()
	var position: Vector2 = boss.position
	var offset := Vector2.ZERO
	if motion and boss.act_state != "telegraph":
		offset.y = sin(boss.clock*4.2)*1.6 + (1.0 if boss.rear else -1.0)*boss.fire_recoil*12.0
	var frame: int = FRAMES.get(boss.act_state,1)
	var shadow := Color(.02,.03,.05,.44)
	var box: Rect2 = boss.visual_rect()
	box.position += offset
	var shadow_origin := position+Vector2(0,24)*scale_factor
	if shadow_origin.y-9.0*scale_factor>=clip_top:
		_ellipse(canvas,shadow_origin,Vector2(43,9)*scale_factor,shadow)
	var tint := Color(1.3,1.3,1.3) if boss.flash>0 else Color.WHITE
	if box.end.y<=clip_top:
		return
	var source := Stacks.region("boss_rear" if boss.rear else "boss",boss.stage*7+frame,view)
	if box.position.y<clip_top:
		var hidden := clip_top-box.position.y
		source.position.y+=source.size.y*hidden/box.size.y
		source.size.y*=1.0-hidden/box.size.y
		box.position.y=clip_top
		box.size.y-=hidden
	canvas.draw_texture_rect_region(Stacks.texture(view),box,source,tint)
	if boss.vulnerable():
		canvas.draw_arc(position,12.0*scale_factor,0,TAU,16,Color("8cf0d3"),1.5)
	elif boss.warning_left>0:
		for i in 2:
			canvas.draw_circle(boss.aim_origins[i],3.0+boss.warning_progress()*4.0,ACCENTS[boss.stage])
	if boss.phase_burst>0:
		canvas.draw_arc(position,40.0+12.0*(1.0-boss.phase_burst/.75),0,TAU,24,
			Color(ACCENTS[boss.stage],boss.phase_burst),2)
