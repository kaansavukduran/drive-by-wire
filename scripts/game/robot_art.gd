extends RefCounted
## Boss visual rendering: grounded shadow, telegraph barrel charge, firing recoil,
## open punish-window cooling vents, and Phase 2 reactor surge.
const Stacks := preload("res://scripts/game/world_stacks.gd")
const FRAMES := {"entering":0,"telegraph":2,"firing":3,"recover":4,"phase_shift":5,"defeated":6}
const ACCENTS: Array[Color]=[Color("ffce70"),Color("79d4ff"),Color("f4a8c5")]
const STACK_POSES := {"telegraph":2,"firing":3,"recover":4,"defeated":5}
const FACINGS := 16
const TURN_STEP := TAU/FACINGS
const SOURCE_SCALE := .5
static var _stack_atlases: Array[Texture2D]=[null,null]
static var _stack_frames: Array=[]

static func prepare(stage: int) -> void:
	if stage>=_stack_atlases.size():
		return
	if _stack_frames.is_empty():
		_stack_frames=JSON.parse_string(FileAccess.get_file_as_string("res://data/boss_stacks.json"))["stages"]
	if _stack_atlases[stage]==null:
		_stack_atlases[stage]=load("res://assets/art/boss_stacks_%d.png" % stage)

static func direction(facing: float,camera_angle: float) -> int:
	return posmod(roundi((facing+camera_angle)/TURN_STEP),FACINGS)

static func draw_portrait(canvas: CanvasItem,stage: int,extent: Vector2) -> void:
	prepare(stage)
	var frame: Array=_stack_frames[stage][2]
	var source:=Rect2(frame[0],frame[1],frame[2],frame[3])
	var scale:=minf(extent.x/source.size.x,extent.y/source.size.y)*.85
	canvas.draw_texture_rect_region(_stack_atlases[stage],Rect2((extent-source.size*scale)*.5,source.size*scale),source)

static func _ellipse(canvas: CanvasItem, center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := i * TAU / 16.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	canvas.draw_colored_polygon(pts, color)

static func draw_encounter(canvas: CanvasItem, boss: RefCounted, motion: bool, clip_top: float, view: int = 0, fall_left: float = .6, camera_angle := 0.0) -> void:
	if boss.stage<_stack_atlases.size():
		_draw_stack(canvas,boss,motion,fall_left,camera_angle)
		return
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

static func _draw_stack(canvas: CanvasItem,boss: RefCounted,motion: bool,fall_left: float,camera_angle: float) -> void:
	prepare(boss.stage)
	var heading:=direction(boss.facing,camera_angle)
	var pose: int=STACK_POSES.get(boss.act_state,0)
	if motion and boss.act_state in ["entering","phase_shift"]:
		pose=posmod(floori(boss.clock*14.0),2)
	var frame: Array=_stack_frames[boss.stage][pose*FACINGS+heading]
	var source:=Rect2(frame[0],frame[1],frame[2],frame[3])
	var offset:=Vector2(frame[4],frame[5])*SOURCE_SCALE
	var fall:=1.0-clampf(fall_left/.6,0.0,1.0) if boss.defeated else 0.0
	var tint:=Color(1.20,1.20,1.20) if boss.flash>0.0 and not boss.defeated else Color.WHITE
	tint.a=1.0-fall*.72

	# Rotate the ground supports, then draw the preprojected depth in screen axes.
	# The atlas is registered to the physics pivot even when its crop changes.
	var turn:=heading*TURN_STEP
	var ground: Vector2=boss.position+Vector2(3,13).rotated(-camera_angle)
	canvas.draw_set_transform(ground,turn-camera_angle)
	var shadow:=Color(.015,.02,.045,.58*tint.a)
	if boss.stage==0:
		for x in [-47,47]:
			canvas.draw_rect(Rect2(x-13,-40,26,86),shadow)
		_ellipse(canvas,Vector2.ZERO,Vector2(48,43),shadow)
	else:
		for side in [-1,1]:
			_ellipse(canvas,Vector2(side*46,-35),Vector2(12,19),shadow)
			_ellipse(canvas,Vector2(side*43,32),Vector2(12,19),shadow)
		_ellipse(canvas,Vector2.ZERO,Vector2(40,55),shadow)
	canvas.draw_set_transform(boss.position,-camera_angle)
	if motion:
		offset+=Vector2(2,6)*fall
	canvas.draw_texture_rect_region(_stack_atlases[boss.stage],Rect2(offset,source.size*SOURCE_SCALE),source,tint)
	# A broken seal persists after the phase change, including the bypass.
	# Keep the fractures outside the timed core and on the same atlas heading.
	if boss.phase==2 and not boss.defeated:
		canvas.draw_set_transform(boss.position,turn-camera_angle)
		for side in [-1,1]:
			var crack:=PackedVector2Array([Vector2(side*16,-16),Vector2(side*20,-19),
				Vector2(side*18,-22),Vector2(side*25,-27)])
			canvas.draw_polyline(crack,Color("230f21"),3.5)
			canvas.draw_polyline(crack,Color("ff9552"),1.45)
	canvas.draw_set_transform(Vector2.ZERO)
	if boss.defeated:
		return
	var accent: Color=ACCENTS[boss.stage]
	if boss.vulnerable():
		_draw_open_core(canvas,boss.position,1.12,boss.recover_ratio(),boss.rear,0,-INF)
	elif boss.warning_left>0.0:
		_draw_emitters(canvas,boss,accent,boss.warning_progress(),false,-INF)
	elif boss.act_state=="firing" and boss.fire_recoil>.09:
		_draw_emitters(canvas,boss,accent,clampf(boss.fire_recoil*4.0,0.0,1.0),true,-INF)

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
	var radius := 14.0*scale_factor
	if position.y-radius-6.0<clip_top:return
	var accent := Color("8cf0d3")
	canvas.draw_arc(position,radius,0,TAU,24,Color(.025,.04,.05,.94),4.6)
	canvas.draw_arc(position,radius,0,TAU,24,accent,2.2)
	if remaining>0.0:
		canvas.draw_arc(position,radius+4.0,-PI*.5,-PI*.5+TAU*remaining,24,accent,2.0)
	if rear:
		# Paired chevrons distinguish the mine opportunity even without color.
		for side in [-1.0,1.0]:
			var rim:=Vector2(side*(radius+5.0),0).rotated(-view*PI*.5)
			var corner_up:=Vector2(side*5.0,-4.0).rotated(-view*PI*.5)
			var corner_down:=Vector2(side*5.0,4.0).rotated(-view*PI*.5)
			canvas.draw_polyline(PackedVector2Array([position+rim+corner_up,position+rim,position+rim+corner_down]),Color(.025,.04,.05,.94),3.6)
			canvas.draw_polyline(PackedVector2Array([position+rim+corner_up,position+rim,position+rim+corner_down]),accent,1.5)
