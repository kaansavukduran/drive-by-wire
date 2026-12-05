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

static func draw_encounter(canvas: CanvasItem, boss: RefCounted, motion: bool, clip_top: float, view: int = 0, fall_left: float = .6) -> void:
	var scale_factor: float = boss.visual_scale()
	var position: Vector2 = boss.position
	var offset := Vector2.ZERO
	var fall := 1.0-clampf(fall_left/.6,0.0,1.0) if boss.defeated else 0.0
	if motion and boss.defeated:
		offset = Vector2(fall*2.0,fall*9.0).rotated(-view*PI*.5)
	elif motion and boss.act_state in ["entering", "phase_shift"]:
		offset = Vector2(0, sin(boss.clock * 4.2) * 1.3).rotated(-view * PI * .5)
	var frame: int = FRAMES.get(boss.act_state,1)
	var box: Rect2 = boss.visual_rect()
	box.position += offset
	var sun_offset := Vector2(3, 9).rotated(-view * PI * .5)
	var shadow_origin := position + sun_offset * scale_factor
	if shadow_origin.y - 17 * scale_factor >= clip_top:
		_ellipse(canvas, shadow_origin, Vector2(43, 17) * scale_factor, Color(.025, .03, .05, .52))
		for side in [-1, 1]:
			var foot := position + Vector2(side * 22.0, -16.0 if boss.rear else 16.0) * scale_factor
			_ellipse(canvas, foot, Vector2(11, 7) * scale_factor, Color(.02, .025, .04, .72))
	var tint := Color(1.3,1.3,1.3) if boss.flash>0 and not boss.defeated else Color.WHITE
	if boss.defeated:
		tint = Color(.87,.80,.75,1.0-fall*.65)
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
	var accent: Color = ACCENTS[boss.stage]
	if boss.vulnerable():
		_draw_open_core(canvas,position,scale_factor,boss.recover_ratio(),boss.rear,view,clip_top)
	elif boss.warning_left>0:
		_draw_emitters(canvas,boss,accent,boss.warning_progress(),false,clip_top)
	elif boss.act_state=="firing" and boss.fire_recoil>.09:
		_draw_emitters(canvas,boss,accent,clampf(boss.fire_recoil*4.0,0.0,1.0),true,clip_top)
	if boss.phase_burst>0:
		var radius: float = 38.0+12.0*(1.0-float(boss.phase_burst)/.75) if motion else 42.0
		if position.y-radius>=clip_top:
			canvas.draw_arc(position,radius,0,TAU,24,Color(accent,boss.phase_burst),2)

static func _draw_emitters(canvas: CanvasItem,boss: RefCounted,accent: Color,charge: float,firing: bool,clip_top: float) -> void:
	var radius := 3.0+charge*(5.0 if firing else 4.0)
	var echo: bool = boss.warning_kind()=="boss_echo"
	for point in boss.aim_origins:
		var socket: Vector2 = point
		if socket.y-radius-2.0<clip_top:continue
		canvas.draw_circle(socket,radius+1.5,Color(.02,.03,.05,.9))
		canvas.draw_circle(socket,radius,Color(accent,.20+charge*.58),firing)
		if echo:
			canvas.draw_arc(socket,radius+2.4,0,TAU,14,Color(accent,.80),1.15)
		if firing:
			canvas.draw_circle(socket,maxf(2.0,radius*.46),Color(1,.96,.84,.98))

static func _draw_open_core(canvas: CanvasItem,position: Vector2,scale_factor: float,remaining: float,rear: bool,view: int,clip_top: float) -> void:
	var radius := 12.0*scale_factor
	if position.y-radius-6.0<clip_top:return
	var accent := Color("8cf0d3")
	canvas.draw_arc(position,radius,0,TAU,24,Color(.025,.04,.05,.94),3.4)
	canvas.draw_arc(position,radius,0,TAU,24,Color(accent,.86),1.5)
	if remaining>0.0:
		canvas.draw_arc(position,radius+4.0,-PI*.5,-PI*.5+TAU*remaining,24,accent,1.6)
	if rear:
		# Paired chevrons distinguish the mine opportunity even without color.
		for side in [-1.0,1.0]:
			var rim:=Vector2(side*(radius+5.0),0).rotated(-view*PI*.5)
			var corner_up:=Vector2(side*5.0,-4.0).rotated(-view*PI*.5)
			var corner_down:=Vector2(side*5.0,4.0).rotated(-view*PI*.5)
			canvas.draw_polyline(PackedVector2Array([position+rim+corner_up,position+rim,position+rim+corner_down]),Color(.025,.04,.05,.94),3.6)
			canvas.draw_polyline(PackedVector2Array([position+rim+corner_up,position+rim,position+rim+corner_down]),accent,1.5)
