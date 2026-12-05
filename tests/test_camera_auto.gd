extends SceneTree
## Automatic camera policy (0.24.0): upright on tall screens, no half turns, warned turns.
const H := preload("res://tests/harness.gd")
const RoadCamera := preload("res://scripts/game/road_camera.gd")
const Book := preload("res://scripts/core/story_book.gd")
var h := H.new("camera_auto")

func _initialize() -> void:
	for stage in [0, 1]:
		var state := Book.choose(Book.defaults(), "depart")
		state["stage"] = stage
		var road: Dictionary = Book.road(state)
		var camera := RoadCamera.new()
		camera.story_turns = road["camera_turns"]
		var headings := {}
		var half_turn := false
		var previous := 0
		var d := 0.0
		while d <= float(road["finish"]):
			var heading := camera.auto_heading(d)
			headings[heading] = true
			if posmod(heading - previous, 4) == 2: half_turn = true
			previous = heading
			d += 1.0
		h.check("stage %d auto never drives screen-down" % (stage + 1), not headings.has(2), str(headings.keys()))
		h.check("stage %d auto has no 180 degree step" % (stage + 1), not half_turn)
		h.check("stage %d auto still turns both ways in landscape" % (stage + 1), headings.has(1) and headings.has(3))
		# Every automatic change is announced before it starts.
		var warned_all := true
		var last := camera.auto_heading(0.0)
		d = 0.0
		while d <= float(road["finish"]):
			var now := camera.auto_heading(d)
			if now != last:
				var ahead: Array = camera.upcoming_turn(d - 20.0, 24.0)
				if ahead.is_empty() or int(ahead[1]) != now: warned_all = false
				last = now
			d += 1.0
		h.check("stage %d every automatic turn is announced 20 m ahead" % (stage + 1), warned_all)
		camera.portrait = true
		var upright := true
		d = 0.0
		while d <= float(road["finish"]):
			if camera.auto_heading(d) != 0: upright = false
			d += 5.0
		h.check("stage %d portrait auto stays upright" % (stage + 1), upright)
		h.check("stage %d portrait auto announces nothing" % (stage + 1), camera.upcoming_turn(90.0, 50.0).is_empty())
		camera.mode = 1
		camera.update(500.0, false, 0.0)
		h.eq("stage %d manual direction is kept in portrait" % (stage + 1), camera.heading, 1)
	var arcade := RoadCamera.new()
	var arcade_headings := {}
	for d in range(0, 800):
		arcade_headings[arcade.auto_heading(float(d))] = true
	h.check("arcade auto never drives screen-down", not arcade_headings.has(2))
	quit(h.finish())
