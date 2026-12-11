extends Node2D
## Vital attack feedback sits above vehicles and below the existing CanvasLayer UI.
## It observes simulation state only; no timers, randomness or collision changes.
func _process(_delta: float) -> void:
	queue_redraw()
func _draw() -> void:
	var game: Node2D=get_parent()
	var thumb_line: float = game.joystick.position.y-40 if game.was_portrait and game.joystick.enabled else INF
	for warning in game._enemy_warnings():
		_draw_warning(warning,thumb_line)

func _draw_warning(warning: Dictionary,thumb_line: float) -> void:
	var amber := Color("ffd18a")
	var echo := Color("93edff")
	var ink := Color("101622")
	var target: Vector2 = warning["target"]
	var origin: Vector2 = warning["origin"]
	match warning["kind"]:
		"rear":
			var screen_target := to_global(target)
			screen_target.y=minf(screen_target.y,thumb_line)
			target=to_local(screen_target)
			draw_colored_polygon(PackedVector2Array([target+Vector2(-9,8),target+Vector2(9,8),target+Vector2(0,-6)]),ink)
			draw_colored_polygon(PackedVector2Array([target+Vector2(-6,6),target+Vector2(6,6),target+Vector2(0,-3)]),amber)
		"shot":
			_aim_line(origin,target,amber,ink,6.0)
			draw_arc(target,9,0,TAU,16,ink,3)
			draw_arc(target,9,0,TAU,16,amber,1)
		"boss_lane":
			_aim_line(origin,target,amber,ink,8.0)
			draw_rect(Rect2(target-Vector2(17,12),Vector2(34,24)),Color(ink,.86))
			draw_rect(Rect2(target-Vector2(17,12),Vector2(34,24)),amber,false,1.2)
			for x in [-10,0,10]:
				var stripe := target+Vector2(x,0)
				draw_line(stripe+Vector2(-4,5),stripe+Vector2(4,-5),amber,1.7)
		"boss_echo":
			_aim_line(origin,target,echo,ink,4.0)
			var diamond := PackedVector2Array([target+Vector2(0,-12),target+Vector2(12,0),target+Vector2(0,12),target+Vector2(-12,0),target+Vector2(0,-12)])
			draw_colored_polygon(PackedVector2Array([diamond[0],diamond[1],diamond[2],diamond[3]]),Color(ink,.82))
			draw_polyline(diamond,echo,1.4)
			draw_arc(target,5.0,0,TAU,16,echo,1.3)
		"drop":
			draw_rect(Rect2(target-Vector2(10,10),Vector2(20,20)),ink,false,3)
			draw_rect(Rect2(target-Vector2(10,10),Vector2(20,20)),amber,false,1)
			draw_rect(Rect2(target+Vector2(-1,-6),Vector2(2,7)),amber)
			draw_rect(Rect2(target+Vector2(-1,3),Vector2(2,2)),amber)
		"ram":
			_aim_line(origin,target,amber,ink,4.0)
			draw_rect(Rect2(target-Vector2(3,3),Vector2(6,6)),amber,false,1)
	if warning["kind"] in ["shot","drop","boss_lane","boss_echo"]:
		var bar := Rect2(origin+Vector2(-12,-14),Vector2(24,4))
		draw_rect(bar,ink)
		bar.size.x=roundf(24*float(warning["progress"]))
		draw_rect(bar,echo if warning["kind"]=="boss_echo" else amber)


func _aim_line(origin: Vector2,target: Vector2,highlight: Color,ink: Color,dash: float) -> void:
	draw_dashed_line(origin,target,ink,3.2,dash)
	draw_dashed_line(origin,target,highlight,1.55,dash)
