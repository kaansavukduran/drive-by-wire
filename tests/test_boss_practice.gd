extends SceneTree

const Book := preload("res://scripts/core/story_book.gd")
const Store := preload("res://scripts/core/save_store.gd")
const Session := preload("res://scripts/game/session.gd")
const Pilot := preload("res://tests/autopilot.gd")
const H := preload("res://tests/harness.gd")

var h := H.new("boss_practice")
var store := Store.new()


func _initialize() -> void:
	call_deferred("run")


func frames(count := 4) -> void:
	for i in count:
		await process_frame


func tap(index: int) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames(1)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames()


func run() -> void:
	store.clear()
	Session.end_standalone()
	Session.story_mode = false
	Session.campaign_state = {}
	var save := store.defaults()
	save.erase("boss_practice")
	var old_save := save.duplicate(true)
	old_save["campaign"]["stage"] = 1
	h.eq("existing second-stage saves open only the previously reached boss", store.sanitize(old_save)["boss_practice"], [0])
	old_save["campaign"]["phase"] = "interlude"
	h.eq("existing cliff scene saves open both practices", store.sanitize(old_save)["boss_practice"], [0, 1])
	h.eq("invalid and duplicate practice ids are ignored", store.sanitize({"boss_practice":[-80,99,"0",1.5,1,1.0]})["boss_practice"], [1])

	var active := Book.choose(Book.defaults(), "depart")
	save["campaign"] = active
	save["trust"] = 63.0
	save["best_score"] = 5500
	save["vehicle"] = "comet"
	save["upgrades"] = {"armor":1}
	h.check("story fixture written", store.save_data(save))
	var before_unlock := store.load_data()

	change_scene_to_file("res://scenes/title.tscn")
	await frames()
	current_scene.menu_buttons[2].pressed.emit()
	await frames()
	var overview := current_scene
	h.check("normal title menu reaches the two locked practice choices", overview.practice_buttons.size() == 2 and overview.practice_buttons.all(func(b: Button): return b.disabled))

	h.check("unfinished scenes stay locked", overview.scene_buttons.all(func(b: Button):return not b.visible))
	Session.story_mode = true
	Session.campaign_state = active.duplicate(true)
	change_scene_to_file("res://scenes/main.tscn")
	await frames()
	var story := current_scene
	story.set_physics_process(false)
	story.distance = float(story.story_road["boss_at"])
	story._update_encounter(0.0)
	var after_unlock := store.load_data()
	h.check("arriving at a boss in the real story immediately unlocks only that fight", story.boss.started and after_unlock["boss_practice"] == [0])
	before_unlock["boss_practice"] = [0]
	h.eq("unlock writes no other story or player changes", after_unlock, before_unlock)
	var unlocked_bytes := FileAccess.get_file_as_bytes(store.path)
	h.check("reaching the same fight again is idempotent", store.unlock_boss_practice(after_unlock,0) and FileAccess.get_file_as_bytes(store.path) == unlocked_bytes)

	var garage_modifiers := [{"path":"run.player.max_hp","op":"add","value":10}]
	Session.next_run_modifiers = garage_modifiers.duplicate(true)
	change_scene_to_file(Session.PRACTICE_MENU)
	await frames()
	overview = current_scene
	h.check("available boss visible without starting a new campaign", not overview.practice_buttons[0].disabled and overview.practice_buttons[1].disabled)
	await tap(JOY_BUTTON_DPAD_DOWN)
	h.eq("D-pad finds enabled practice button", root.gui_get_focus_owner(), overview.practice_buttons[0])
	await tap(JOY_BUTTON_A)
	var combat := current_scene
	if not h.check("gamepad opens the actual boss encounter", combat.scene_file_path == "res://scenes/main.tscn" and combat.boss.started and combat.boss.stage == 0):
		quit(h.finish())
		return
	combat.set_physics_process(false)
	h.eq("practice does not enter story mode", [Session.practice_boss, Session.story_mode], [0,false])
	var saved_bytes := FileAccess.get_file_as_bytes(store.path)
	var campaign_before: Dictionary = Session.campaign_state.duplicate(true)
	combat.arcade.award(99999)
	combat._damage_player(9999)
	h.check("practice defeat offers a direct rematch", combat.over and combat.result_buttons[0].text.to_lower().contains("antrenman"))
	h.eq("defeat does not write save", FileAccess.get_file_as_bytes(store.path), saved_bytes)
	combat.result_buttons[0].pressed.emit()
	await frames()
	var retry := current_scene
	if not h.check("rematch restores fresh boss and player", retry.scene_file_path == "res://scenes/main.tscn" and retry.boss.active and retry.hp == retry.max_hp):
		quit(h.finish())
		return
	retry.set_physics_process(false)
	Pilot.open_core(retry.boss)
	retry._hurt_boss(99999)
	Pilot.open_core(retry.boss)
	retry._hurt_boss(99999)
	for step in 60:
		if retry.over:
			break
		retry._simulate(1.0/60.0)
	if not h.check("boss victory wraps up practice without an interlude", retry.boss.defeated and retry.over and retry.result_buttons.size() == 2):
		quit(h.finish())
		return
	h.eq("victory does not write save", FileAccess.get_file_as_bytes(store.path), saved_bytes)
	h.eq("campaign stays intact in memory", Session.campaign_state, campaign_before)
	h.eq("practice keeps the queued modifier for the next story run", Session.next_run_modifiers, garage_modifiers)
	retry.result_buttons[1].pressed.emit()
	await frames()
	h.check("return opens the chapter menu and clears training mode", current_scene.scene_file_path == Session.PRACTICE_MENU and Session.practice_boss == -1)
	h.check("reopened menu remembers the original unlock", not current_scene.practice_buttons[0].disabled and current_scene.practice_buttons[1].disabled)
	h.eq("saved progress, trust, records and rewards are preserved", store.load_data(), after_unlock)
	var finished:=Book.defaults()
	finished["stage"]=2
	finished["phase"]="continued"
	finished["score"]=12345
	finished["chapter2"]={"step":"complete","skip_dialogue":true,"pace":"race","vow":"rescue"}
	Session.campaign_state=finished.duplicate(true)
	change_scene_to_file(Session.PRACTICE_MENU)
	await frames()
	for i in 2:
		current_scene.scene_buttons[i].pressed.emit()
		await frames()
		var movie:=current_scene
		movie.set_process(false)
		h.check("watch starts fresh without cached skip",movie.watching and not movie.chapter["skip_dialogue"] and movie.cliff_scene==(i==1))
		movie._skip_remaining()
		if i==0:
			movie._process(8.1)
			movie._process(2.9)
			h.eq("replay retains the roadside cast",movie.chapter["step"],"roadside")
			movie._process(3.7)
		else:
			movie._pause(true)
			movie.leave_button.pressed.emit()
		await frames()
		h.check("completion and exit return safely to chapters",current_scene.scene_file_path==Session.PRACTICE_MENU and Session.replay_interlude==-1)
		h.eq("watch preserves memory",Session.campaign_state,finished)
		h.eq("watch preserves exact file",FileAccess.get_file_as_bytes(store.path),saved_bytes)
	store.clear()
	Session.campaign_state = {}
	Session.next_run_modifiers = []
	quit(h.finish())
