extends Node2D
const Surface := preload("res://scripts/game/road_surface.gd")
const RoadCamera := preload("res://scripts/game/road_camera.gd")
const RoadSchedule := preload("res://scripts/core/road_schedule.gd")
const Stacks=preload("res://scripts/game/world_stacks.gd")
const Art=preload("res://scripts/game/visual_art.gd")
const Reader := preload("res://scripts/game/text_reader.gd")
const Boss := preload("res://scripts/core/boss_encounter.gd")
const BossArt := preload("res://scripts/game/robot_art.gd")
const Biomes := preload("res://scripts/game/road_biomes.gd")
const TextFit := preload("res://scripts/game/text_fit.gd")
const QA := preload("res://scripts/game/qa_snapshot.gd")
## Sefer sahnesi: doğrudan dört yönlü sürüş, sabit yol koordinatları, isteğe bağlı sohbet,
## üç düşman tipi, kapsüller, turbo, görevler, puan serisi ve Omega-3 ilişkisi
## ve sefer sonu ekranı. Oyun kuralları scripts/core/ altında, sayılar data/balance.json'da.

const DataLoader := preload("res://scripts/core/data_loader.gd")
const CommandParser := preload("res://scripts/core/command_parser.gd")
const Momo := preload("res://scripts/core/momo.gd")
const SaveStore := preload("res://scripts/core/save_store.gd")
const Garage := preload("res://scripts/core/garage.gd")
const Session := preload("res://scripts/game/session.gd")
const MomoFace := preload("res://scripts/game/companion_face.gd")
const Sheets := preload("res://scripts/game/sheets.gd")
const UiSkin := preload("res://scripts/game/ui_skin.gd")
const DriveLesson := preload("res://scripts/core/drive_lesson.gd")
const Controls := preload("res://scripts/game/controls.gd")
const Arcade := preload("res://scripts/core/arcade.gd")
const Sounds := preload("res://scripts/game/sounds.gd")
const SettingsPanel := preload("res://scripts/game/settings_panel.gd")
const Book := preload("res://scripts/core/story_book.gd")
const Journey := preload("res://scripts/core/journey.gd")
const Joystick := preload("res://scripts/game/touch_joystick.gd")
const WarningView := preload("res://scripts/game/enemy_warning_view.gd")
const TouchControl := preload("res://scripts/game/touch_control.gd")
const Cast := preload("res://scripts/game/cast_portrait.gd")
const FONT_SYMBOLS := preload("res://assets/fonts/ControlSymbols.ttf")
const Vehicles := preload("res://scripts/core/vehicles.gd")
const VehicleStack := preload("res://scripts/game/vehicle_stack.gd")
const VehicleMotion := preload("res://scripts/game/vehicle_motion.gd")
const VehicleOverlay := preload("res://scripts/game/vehicle_overlay.gd")
const CAR_SHEET := preload("res://assets/sprites/aion_roadster.png")
const FONT_FALLBACK := preload("res://assets/fonts/Lexend.ttf")
const FONT_TERM := preload("res://assets/fonts/VT323.ttf")

const W := 640.0
const HUD_FONT_MIN := 12
const CONTROL_HINT_SECONDS := 12.0
const STAGE_CAPTION_SECONDS := 5.0
const H := 360.0
const FW := 64
const FH := 96
const PLAYER_Y := 290.0
const PLAYER_HALF := Vector2(11, 26)
const MINE_BLAST_RADIUS := 60.0
# Match the live enemy band: shots can hit pursuers, then leave bounded memory.
const COMBAT_BOUNDS := Rect2(-64,-120,W+128,H+240)
# sheet rows: animation -> [row, frames, fps, loop]
const ANIMS := {
	"drive": [0, 4, 12.0, true], "shift_left": [2, 3, 14.0, false], "shift_right": [3, 3, 14.0, false],
	"boost": [4, 4, 14.0, false], "brake": [5, 2, 8.0, false], "fire": [6, 4, 16.0, false],
	"hit": [7, 3, 14.0, false], "damaged": [8, 4, 10.0, true], "critical": [9, 4, 10.0, true],
	"destroyed": [10, 10, 12.0, false],
}
const TruckHatch=preload("res://scripts/game/truck_hatch.gd")
const ENEMY_HALF := {"rammer": Vector2(11, 22), "pickup": Vector2(12, 24), "truck": Vector2(14, 40)}
const TYPE_NAMES := {"rammer": "çarpan araba", "pickup": "kamyonet", "truck": "kamyon"}

var balance: Dictionary
var run_cfg: Dictionary
var story_road: Dictionary = {}
var story_schedule: RoadSchedule
var practice_stage := -1
var replay_stage := -1
var scripted_route := false
var lesson: DriveLesson
var wide_road := false
var npc_scale := 1.0
var drive_bounds := Rect2(235,86,170,232)
var parser: RefCounted
var momo: RefCounted
var store: RefCounted
var save: Dictionary
var rng := RandomNumberGenerator.new()
# Cosmetic choices and companion replies never advance traffic randomness.
var visual_rng := RandomNumberGenerator.new()
var companion_rng := RandomNumberGenerator.new()

var lane_count := 3
var lane_width := 64.0
var lane := 1
var prev_lane := 1
var lane_changed_at := -10.0
var car_x := 0.0
var car_y := PLAYER_Y
var drive_velocity := Vector2.ZERO
var lane_target := NAN
var last_drive := Vector2.UP
var speed := 220.0
var target_speed := 220.0
var hp := 100.0
var max_hp := 100.0
var invulnerable := 0.0
var dodge_left := 0.0
var dodge_cooldown := 0.0
var scroll := 0.0
var distance := 0.0
var game_time := 0.0
var slow_scale := 0.1
var pending: Array = []      # {t, command}
var bullets: Array = []      # {pos, vel}
var enemy_bullets: Array = []  # {pos, vel, dmg, near}
var mines: Array = []        # {pos, arm, life}
var obstacles: Array = []    # {pos, kind, hp, dmg, near, passed}
var enemies: Array = []      # {type, pos, lane, hp, max_hp, cd, state, t, near, passed, flash}
var effects: Array = []      # {pos, t, kind}
var mines_left := 3 # Legacy supply/upgrade level; never consumed.
var mine_cooldown := 0.0
var mine_drops := 0
var fire_cooldown := 0.0
var spawn_timer := 2.0
var next_enemy_id:=0
var kills := 0
var shake := 0.0
var shake_power := 0.0
var over := false
var end_result: Dictionary = {}

var anim := "drive"
var anim_t := 0.0
var car: Sprite2D
var vehicle_motion := VehicleMotion.new()
var car_visual_id := ""
var car_overlay: Node2D
var box: LineEdit
var bubble: Label
var hud: Label
var hint: Label
var end_panel: Label
var bubble_left := 0.0
var radio_text := ""
var radio_is_story := false
var radio_speaker := "omega"
var radio_pages: Array[String]=[]
var radio_page := 0
var radio_offset := 0
var radio_page_caption: Label
var face: Control
var radio_portrait: Control
var sheets := Sheets.new()
var road_scroll := 0.0
var decals: Array = []  # {pos, frame}
var props: Array = []   # {pos, anim, side}
var arcade: RefCounted
var pickups: Array = []
var pickup_timer := 2.5
var energy := 100.0
var shield_left := 0.0
var comfort_cooldown := 0.0
var boosting := false
var paused := false
var touch_held: Dictionary = {}
var pause_panel: PanelContainer
var pause_grid: GridContainer
var mission: Label
var score_label: Label
var status_label: Label
var toast: Label
var toast_left := 0.0
var hp_bar: ProgressBar
var energy_bar: ProgressBar
var route_bar: ProgressBar
var ui_theme: Theme
var effects_enabled := true
var touch_controls: Array[Control] = []
var touch_enabled := false
var sounds: Node
var settings_panel: Control
var motion_enabled := true
var energy_caption: Label
var distance_caption: Label
var metrics_clock := 0.0
var pad_lane_latch := 0
var hud_clock := 0.0
var qa_clock := 0.0
var web_help_callback: JavaScriptObject
var abandon_dialog: ConfirmationDialog
var pending_exit: Callable
var journey: RefCounted
var comfort_count := 0
var joystick: Control
var road_touch_rect := Rect2()
var mouse_fire := false
var mouse_mine := false
var world_origin := Vector2.ZERO
var world_zoom := 1.0
var road_camera := RoadCamera.new()
var camera_turn_warned_at := -1
const CAMERA_TURN_NOTICE_METRES := 24.0
var camera_button: Button
var ui_layer: CanvasLayer
var ui_panels: Array[Panel] = []
var base_rects: Dictionary = {}
var brand_label: Label
var momo_title: Label
var pause_button: Button
var story_caption: Label
var touch_by_action: Dictionary = {}
var journal_panel: PanelContainer
var journal_text: Label
var journal_scroll: Control
var journal_reader: Control
var boss := Boss.new()
var boss_fall_left := 0.0
var rear_framing_y := 0.0
var biome_index := -1
var result_buttons: Array[Button] = []
var layout_initialized := false
var was_portrait := false
var campaign: Dictionary = {}


func _ready() -> void:
	material=Art.material()
	rng.randomize()
	visual_rng.randomize()
	companion_rng.randomize()
	var base_balance := DataLoader.load_json(DataLoader.BALANCE_PATH)
	store = SaveStore.new()
	save = store.load_data()
	practice_stage = Session.practice_boss
	replay_stage = Session.replay_stage
	scripted_route = Session.story_mode or replay_stage >= 0
	road_camera.mode = 0 if practice_stage>=0 else int(save["settings"]["camera_mode"])
	journey = Journey.new(Session.next_route)
	if practice_stage>=0 or replay_stage>=0:
		campaign=Book.defaults()
		campaign["stage"]=maxi(practice_stage,replay_stage)
		campaign=Book.choose(campaign,"depart")
		journey.configure_book(campaign)
	elif Session.story_mode:
		campaign=Book.sanitize(Session.campaign_state if not Session.campaign_state.is_empty() else save["campaign"])
		if not campaign["active"]:
			get_tree().call_deferred("change_scene_to_file","res://scenes/journey.tscn")
			return
		journey.configure_book(campaign)
	Controls.install(save["settings"]["bindings"], save["settings"]["pad_bindings"], save["settings"]["deadzone"])
	var garage := Garage.new(DataLoader.load_json(DataLoader.GARAGE_PATH), base_balance)
	var live_run := practice_stage < 0 and replay_stage < 0 and not Session.lesson
	balance = garage.effective_balance(base_balance, save.get("upgrades", {}), Session.next_run_modifiers if live_run else [])
	if live_run:Session.next_run_modifiers = []
	run_cfg = balance.get("run", {}).duplicate(true)
	if scripted_route or practice_stage>=0:
		story_road = Book.road(campaign)
		story_schedule = RoadSchedule.new(story_road)
		road_camera.story_turns = story_road["camera_turns"]
		wide_road = true
		npc_scale = .8
		drive_bounds = drive_bounds.grow_individual(85,0,85,0)
		run_cfg["lane_count"] = 6
		run_cfg["arcade"]["finish_distance"] = story_road["finish"]
		run_cfg["arcade"]["pickup_interval"] = Book.current(campaign)["pickup_interval"]
		run_cfg["arcade"]["chain_seconds"] = 7.0
		run_cfg["arcade"]["repair_amount"] = 24
	arcade = Arcade.new(run_cfg.get("arcade", {}))
	energy = _cfg("arcade.boost_capacity", 100)
	pickup_timer = _cfg("arcade.pickup_initial", 2.5)
	effects_enabled = bool(save.get("settings", {}).get("effects", true))
	sounds = Sounds.new()
	sounds.enabled = bool(save.get("settings", {}).get("sound", true))
	sounds.volume = float(save["settings"]["volume"])
	motion_enabled = bool(save["settings"]["motion"])
	add_child(sounds)
	sounds.set_bed(_drive_bed())
	if wide_road:
		sounds.prepare_track.call_deferred("boss")
		BossArt.prepare.call_deferred(int(campaign["stage"]))
	Input.joy_connection_changed.connect(func(_device: int, connected: bool):
		if not connected:
			Controls.last_device = "keyboard"
			_set_paused(true))
	parser = CommandParser.new(DataLoader.load_json(DataLoader.INTENTS_PATH), balance)
	momo = Momo.new(balance, DataLoader.load_json(DataLoader.MOMO_LINES_PATH), float(save.get("trust", 50.0)))
	momo.start_run()
	lane_count = int(run_cfg.get("lane_count", 3))
	lane_width = float(run_cfg.get("lane_width", 64))
	speed = _cfg("player.base_speed", 220)
	target_speed = speed
	max_hp = _cfg("player.max_hp", 100)
	max_hp += float(journey.spec()["max_hp"])
	hp = max_hp
	mines_left = int(_cfg("mine.count", 3)) + int(journey.spec()["mines"])
	spawn_timer = _cfg("spawn.initial_delay", 2.0)
	slow_scale = float(DataLoader.dig(balance, "time.command_box_time_scale", 0.1))
	car_x = W / 2
	if Session.lesson:lesson=DriveLesson.new(Vector2(car_x,car_y))
	lane = _lane_of(car_x)
	prev_lane = lane
	_build_ui()
	face.decorative_motion = motion_enabled
	if practice_stage<0 and lesson==null:
		_say("Kayıt yazılamadı; bu oturumda devam edebilirsin." if Session.story_mode and Session.campaign_save_failed else str(journey.spec()["opening"]))
		bubble_left = 7.0
	for child in ui_layer.get_children():
		if child is Control and child != settings_panel:
			base_rects[child] = Rect2(child.position,child.size)
	get_viewport().size_changed.connect(_layout)
	_layout()
	if practice_stage>=0:_start_boss(practice_stage)
	if OS.has_feature("web"):
		web_help_callback = JavaScriptBridge.create_callback(_on_web_help)
		JavaScriptBridge.get_interface("window").addEventListener("hashchange", web_help_callback)
		_on_web_help([])


func _on_web_help(_args: Array) -> void:
	if JavaScriptBridge.eval("location.hash === '#accessible-help'"):
		_set_paused(true)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(sounds):
		sounds.stop_all()
	for device in Input.get_connected_joypads():
		Input.stop_joy_vibration(device)
	touch_held.clear()
	pending.clear()
	if OS.has_feature("web") and web_help_callback != null:
		JavaScriptBridge.get_interface("window").removeEventListener("hashchange", web_help_callback)


func _cfg(path: String, fallback: float) -> float:
	return float(DataLoader.dig(run_cfg, path, fallback))


func _configure_car_visual() -> void:
	var vehicle_id := Vehicles.sanitize(save.get("vehicle"))
	if car_visual_id != vehicle_id:
		Vehicles.configure(car,vehicle_id)
		car_visual_id = vehicle_id


func _build_ui() -> void:
	car = Sprite2D.new()
	_configure_car_visual()
	car.position = Vector2(car_x, car_y)
	add_child(car)
	car_overlay = VehicleOverlay.new()
	car_overlay.name = "VehicleOverlay"
	car_overlay.z_index = 0
	add_child(car_overlay)
	var warning_view := WarningView.new()
	warning_view.name="EnemyWarnings"
	warning_view.z_index=1
	add_child(warning_view)
	var ui := CanvasLayer.new()
	ui_layer = ui
	add_child(ui)
	var theme := UiSkin.theme()
	ui_theme = theme
	_panel(ui, Rect2(8, 8, 176, 166))
	_panel(ui, Rect2(456, 8, 176, 150))
	_panel(ui, Rect2(8, 186, 176, 110))
	var brand := _label(ui, theme, Vector2(18, 14), Vector2(156, 16))
	brand_label = brand
	brand.text = "FRAGARIA INTERACTIVE"
	brand.add_theme_font_size_override("font_size", 9)
	brand.theme_type_variation="BrandLabel"
	score_label = _label(ui, theme, Vector2(18, 32), Vector2(158, 30))
	score_label.add_theme_font_size_override("font_size", 20)
	hud = _label(ui, theme, Vector2(18, 75), Vector2(155, 64))
	hp_bar = _bar(ui, Rect2(18, 65, 154, 6), Color("7cddb5"))
	energy_bar = _bar(ui, Rect2(18, 162, 154, 5), Color("79d4ff"))
	energy_caption = _label(ui, theme, Vector2(18, 140), Vector2(154, 16))
	energy_caption.add_theme_font_size_override("font_size", 9)
	distance_caption = _label(ui, theme, Vector2.ZERO, Vector2(90, 12))
	distance_caption.add_theme_font_size_override("font_size", 9)
	distance_caption.visible = false
	face = MomoFace.new()
	face.position = Vector2(466, 18)
	ui.add_child(face)
	radio_portrait=Cast.new()
	ui.add_child(radio_portrait)
	radio_portrait.custom_minimum_size=Vector2(44,44)
	radio_portrait.size=Vector2(44,44)
	radio_portrait.position=face.position
	radio_portrait.visible=false
	momo_title = _label(ui, theme, Vector2(523, 20), Vector2(98, 38))
	momo_title.text = "Omega-3\nYol arkadaşın"
	momo_title.add_theme_font_size_override("font_size", 10)
	bubble = _label(ui, theme, Vector2(466, 62), Vector2(156, 40))
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	radio_page_caption = _label(ui, theme, Vector2(466, 104), Vector2(156, 12))
	radio_page_caption.add_theme_font_size_override("font_size",8)
	radio_page_caption.theme_type_variation="MutedLabel"
	status_label = _label(ui, theme, Vector2(466, 120), Vector2(156, 36))
	status_label.add_theme_font_size_override("font_size", 10)
	mission = _label(ui, theme, Vector2(18, 195), Vector2(156, 96))
	mission.add_theme_font_size_override("font_size", 11)
	mission.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	route_bar = _bar(ui, Rect2(224, 8, 192, 4), Color("ffce70"))
	hint = _label(ui, theme, Vector2(456, 184), Vector2(176, 104))
	hint.text = Controls.run_hint()
	hint.add_theme_font_size_override("font_size", 9)
	hint.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	toast = _label(ui, theme, Vector2(202, 58), Vector2(236, 60))
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.add_theme_font_size_override("font_size", 12)
	toast.theme_type_variation="WarningLabel"
	toast.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	pause_button = _control_button(ui, Rect2(466, 292, 156, 42), "Mola · Esc", func(): _set_paused(true))
	pause_button.focus_mode = Control.FOCUS_NONE
	_build_pause(ui)
	_build_touch(ui)
	_build_journal(ui)
	story_caption = _label(ui,theme,Vector2(202,16),Vector2(236,36))
	story_caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	story_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	story_caption.add_theme_font_size_override("font_size",9)
	story_caption.theme_type_variation="AccentLabel"
	story_caption.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	toast.position.y=58
	end_panel = _label(ui, theme, Vector2(W / 2 - 190, 44), Vector2(380, 250))
	end_panel.z_index=40
	end_panel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_panel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	end_panel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_panel.add_theme_font_size_override("font_size", 12)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.07, 0.11, 0.92)
	bg.border_color = Color("e0b84a")
	bg.set_border_width_all(2)
	bg.set_content_margin_all(12)
	end_panel.add_theme_stylebox_override("normal", UiSkin.box("assets/ui/panel.png", 6, 12) if ResourceLoader.exists("res://assets/ui/panel.png") else bg)
	end_panel.visible = false
	box = LineEdit.new()
	box.theme = theme
	box.position = Vector2(W / 2 - 160, H - 48)
	box.size = Vector2(320, 24)
	box.add_theme_font_size_override("font_size", 16)
	box.placeholder_text = "Omega-3’e yaz · Enter / Esc"
	box.visible = false
	box.add_theme_stylebox_override("normal", UiSkin.box("assets/ui/command_box.png", 6))
	box.add_theme_stylebox_override("focus", UiSkin.box("assets/ui/command_box.png", 6))
	box.text_submitted.connect(_on_submit)
	ui.add_child(box)


func _label(parent: Node, theme: Theme, pos: Vector2, size: Vector2) -> Label:
	var l := Label.new()
	l.theme = theme
	l.clip_text=true
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.position = pos
	l.size = size
	parent.add_child(l)
	return l


func _panel_style() -> StyleBoxFlat:
	return UiSkin.panel()

func _panel(parent: Node, rect: Rect2) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style())
	parent.add_child(panel)
	ui_panels.append(panel)


func _bar(parent: Node, rect: Rect2, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = rect.position
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("28354a")
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	parent.add_child(bar)
	bar.size = rect.size
	return bar


func _control_button(parent: Node, rect: Rect2, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.theme = ui_theme
	button.position = rect.position
	button.size = rect.size
	button.text = text
	UiSkin.style_button(button)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _build_pause(parent: Node) -> void:
	pause_panel = PanelContainer.new()
	pause_panel.z_index=20
	pause_panel.position = Vector2(200, 20)
	pause_panel.size = Vector2(240, 320)
	pause_panel.theme = ui_theme
	pause_panel.add_theme_stylebox_override("panel", _panel_style())
	parent.add_child(pause_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	pause_panel.add_child(column)
	var title := Label.new()
	title.text = "Mola"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	pause_grid = GridContainer.new()
	pause_grid.add_theme_constant_override("h_separation", 8)
	pause_grid.add_theme_constant_override("v_separation", 4)
	column.add_child(pause_grid)
	var items := [
		["Devam et · Esc", func(): _set_paused(false)],
		["Ayarlar", func():
			pause_panel.hide()
			settings_panel.open()],
		["Tekrar antrenman" if practice_stage>=0 else "Yeniden sür", func(): _confirm_abandon(_restart_run)], ["Bölümlere dön" if practice_stage>=0 or replay_stage>=0 else "Ana menü", func(): _confirm_abandon(_to_garage if practice_stage>=0 or replay_stage>=0 else _to_title)],
		[road_camera.label(), _cycle_camera],
		["Yol günlüğü", _open_journal],
	]
	for item in items:
		var button := Button.new()
		button.text = item[0]
		button.custom_minimum_size.y = 36
		UiSkin.style_button(button)
		button.pressed.connect(item[1])
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		pause_grid.add_child(button)
		if item[1] == _cycle_camera:
			camera_button = button
			button.tooltip_text = "Kuş bakışı yönü · V / sağ çubuğa bas"
	var touch_toggle := CheckButton.new()
	touch_toggle.text = "Dokunmatik kontroller"
	touch_toggle.button_pressed = UiSkin.has_touch_input()
	touch_toggle.toggled.connect(func(value: bool):
		touch_enabled = value
		_layout())
	touch_toggle.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pause_grid.add_child(touch_toggle)
	pause_panel.hide()
	settings_panel = SettingsPanel.new()
	settings_panel.z_index=30
	settings_panel.changed.connect(_apply_settings)
	settings_panel.closed.connect(func():
		settings_panel.hide()
		pause_panel.show()
		(pause_grid.get_child(0) as Button).grab_focus())
	settings_panel.data_reset.connect(func():
		Session.next_run_modifiers = []
		_to_title())
	parent.add_child(settings_panel)
	abandon_dialog = ConfirmationDialog.new()
	UiSkin.prepare_confirmation(abandon_dialog)
	abandon_dialog.title = "Bu sürüşten ayrıl?"
	abandon_dialog.dialog_text = "Antrenman oturumu kapanacak." if practice_stage>=0 else "Bu sürüşün tamamlanmamış puanı kaybolacak. Önceki rekor ve kayıtlar korunur."
	abandon_dialog.ok_button_text = "Sürüşten ayrıl"
	abandon_dialog.cancel_button_text = "Sürüşe dön"
	abandon_dialog.confirmed.connect(func(): pending_exit.call())
	abandon_dialog.canceled.connect(func():
		pause_panel.show()
		(pause_grid.get_child(0) as Button).grab_focus())
	add_child(abandon_dialog)


func _confirm_abandon(callback: Callable) -> void:
	pending_exit = callback
	pause_panel.hide()
	abandon_dialog.popup_centered(Vector2i(400, 150))
	abandon_dialog.get_cancel_button().grab_focus()


func _apply_settings(value: Dictionary) -> void:
	save["settings"] = value.duplicate()
	effects_enabled = bool(value["effects"])
	motion_enabled = bool(value["motion"])
	sounds.apply_settings(bool(value["sound"]), float(value["volume"]))
	if not effects_enabled:
		shake = 0.0
	face.decorative_motion = motion_enabled
	face.set_process(not paused)
	if not radio_text.is_empty(): _reflow_radio()


func _to_title() -> void:
	Engine.time_scale = 1.0
	Session.end_standalone()
	get_tree().call_deferred("change_scene_to_file", "res://scenes/title.tscn")


func _build_touch(parent: Node) -> void:
	touch_enabled = UiSkin.has_touch_input()
	var specs := [
		[Rect2(456, 316, 80, 42), "ATEŞ", "drive_fire"], [Rect2(544, 316, 80, 42), "MAYIN", "drive_mine"],
	]
	for spec in specs:
		var action: String = spec[2]
		var button := TouchControl.new()
		parent.add_child(button)
		var down := func():
			if not paused and not over and not box.visible:
				touch_held[action] = true
				_direct_action(action)
		button.setup(spec[0], spec[1], ui_theme, down, func(): touch_held.erase(action))
		button.visible = touch_enabled
		touch_controls.append(button)
		touch_by_action[action]=button
	joystick=Joystick.new()
	parent.add_child(joystick)


func _notice(text: String) -> void:
	toast.text = text
	toast_left = 2.0


func _repair(amount: float) -> int:
	var before := ceili(hp)
	hp = minf(max_hp, hp + amount)
	return ceili(hp) - before


func _lane_x(index: int) -> float:
	return W / 2 + (index - (lane_count - 1) / 2.0) * lane_width


func _lane_of(x: float) -> int:
	return clampi(roundi((x - W / 2) / lane_width + (lane_count - 1) / 2.0), 0, lane_count - 1)


# ---------------------------------------------------------------------------
# Direct driving never passes through Omega-3's probabilistic interpretation.
# Typing is an optional conversation mode, opened explicitly with T.
# ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	Controls.observe(event)
	if is_instance_valid(journal_panel) and journal_panel.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("drive_pause"):
			_close_journal()
			get_viewport().set_input_as_handled()

		return
	if is_instance_valid(abandon_dialog) and abandon_dialog.visible:
		return
	if is_instance_valid(settings_panel) and settings_panel.visible:
		if settings_panel.capture_action != "":
			return
		if event.is_action_pressed("drive_pause"):
			settings_panel.close()
			get_viewport().set_input_as_handled()
		return
	if box.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_box()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("drive_pause") and not over:
		_set_paused(not paused)
		get_viewport().set_input_as_handled()
		return
	if paused and event.is_action_pressed("ui_cancel"):
		_set_paused(false)
		get_viewport().set_input_as_handled()
		return
	if over:
		# Recover focus after pointer/focus loss; native GUI handles A/Enter exactly once.
		if event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventKey:
			if not result_buttons.is_empty() and not get_viewport().gui_get_focus_owner() in result_buttons:
				result_buttons[0].grab_focus()
		return
	if paused:
		return
	if event is InputEventMouseButton and event.device != -1:
		if not event.pressed:
			if event.button_index==MOUSE_BUTTON_LEFT: mouse_fire=false
			elif event.button_index==MOUSE_BUTTON_RIGHT: mouse_mine=false
		elif event.pressed and road_touch_rect.has_point(event.position) and not pause_button.get_global_rect().has_point(event.position):
			if event.button_index==MOUSE_BUTTON_LEFT:
				mouse_fire=true
				_fire({})
			elif event.button_index==MOUSE_BUTTON_RIGHT:
				mouse_mine=true
				_direct_action("drive_mine")
			get_viewport().set_input_as_handled()
		return
	for action in Controls.KEYS:
		if event.is_action_pressed(action):
			_direct_action(action)
			get_viewport().set_input_as_handled()
			return
	if event.is_pressed() and not event.is_echo() and ((event is InputEventKey and event.physical_keycode == KEY_V) or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_RIGHT_STICK)):
		_cycle_camera()
		get_viewport().set_input_as_handled()


func _cycle_camera() -> void:
	road_camera.advance_mode()
	if practice_stage<0 and replay_stage<0 and lesson==null:
		var latest: Dictionary=store.load_data()
		latest["settings"]["camera_mode"] = road_camera.mode
		save["settings"]["camera_mode"] = road_camera.mode
		store.save_data(latest)
	camera_button.text = road_camera.label()
	queue_redraw()


func _update_camera(delta: float) -> void:
	road_camera.portrait = was_portrait
	road_camera.update(distance, motion_enabled, delta)
	_warn_camera_turn()
	var view := get_viewport_rect().size
	var camera := road_camera.projection(view, world_origin, world_zoom, rear_framing_y, _camera_offset())
	if wide_road:
		var projected := camera * Vector2(car_x,car_y)
		var safe_top := 196.0 if was_portrait else 54.0
		var safe_bottom := view.y - (156.0 if was_portrait else 42.0)
		var safe := Rect2(40,safe_top,view.x-80,maxf(0.0,safe_bottom-safe_top))
		camera.origin += projected.clamp(safe.position,safe.end) - projected
	if was_portrait and boss.stage>0 and boss.act_state=="phase_shift":
		camera=_frame_yanki_bypass(camera,view)
	transform = camera
	if road_camera.blend > 0.0 or wide_road:
		var road_width := Surface.ROAD_WIDTH * (2.0 if wide_road else 1.0)
		var projected := transform * Rect2((W-road_width)*.5, 12, road_width, 414)
		road_touch_rect = projected.intersection(get_viewport_rect())
	elif was_portrait:
		road_touch_rect = Rect2(12, 80, view.x-24, maxf(220.0,view.y-230))
	else:
		road_touch_rect = Rect2(world_origin+Vector2(192,12),Vector2(256,336))


## Announce an automatic quarter turn about two seconds ahead, once per turn.
func _warn_camera_turn() -> void:
	if paused or over:
		return
	var next: Array = road_camera.upcoming_turn(distance, CAMERA_TURN_NOTICE_METRES)
	if next.is_empty():
		return
	var turn_at := roundi(distance + float(next[0]))
	if turn_at == camera_turn_warned_at:
		return
	camera_turn_warned_at = turn_at
	_notice("YOL DÖNÜYOR · " + RoadCamera.DIRECTION_LABELS[int(next[1])])


func _frame_yanki_bypass(camera: Transform2D,view: Vector2) -> Transform2D:
	var transition:=smoothstep(320.0,405.0,boss.position.x)
	var scale_factor:=camera.get_scale().x
	var boss_extent:=Vector2(79,87)*scale_factor
	var car_extent:=Vector2(26,36)*scale_factor
	var boss_bounds:=Rect2(camera*boss.position-boss_extent,boss_extent*2)
	var car_bounds:=Rect2(camera*Vector2(car_x,car_y)-car_extent,car_extent*2)
	var actors:=boss_bounds.merge(car_bounds)
	var safe:=Rect2(12,140,view.x-24,view.y-292)
	var fit:=minf(1.0,minf(safe.size.x/actors.size.x,safe.size.y/actors.size.y))
	var half:=actors.size*fit*.5
	var center:=actors.get_center()
	var fitted_center:=center.clamp(safe.position+half,safe.end-half)
	var zoom:=lerpf(1.0,fit,transition)
	var offset:=center.lerp(fitted_center,transition)-center*zoom
	return Transform2D(0.0,Vector2.ONE*zoom,0.0,offset)*camera

func _unhandled_input(event: InputEvent) -> void:
	if over and event.is_action_pressed("ui_cancel"):
		_to_garage()
		get_viewport().set_input_as_handled()
		return
	if over and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			_restart_run()
		elif event.keycode == KEY_G:
			_to_garage()


func _direct_action(action: String) -> void:
	if over or paused or box.visible:
		return
	match action:
		"drive_left", "drive_right", "drive_up", "drive_down": pass
		"drive_fire": _fire({})
		"drive_mine": _execute({"intent": "drop_mine"})
		"drive_chat": _open_box("")

func _held(action: String) -> bool:
	return not action in Controls.RETIRED and (Input.is_action_pressed(action) or bool(touch_held.get(action, false)) or (action=="drive_fire" and mouse_fire) or (action=="drive_mine" and mouse_mine))


func _set_paused(value: bool) -> void:
	if over:
		return
	_close_box()
	if value and paused:
		return
	paused = value
	if is_instance_valid(sounds):
		sounds.set_paused(value)
	pad_lane_latch = 0
	for device in Input.get_connected_joypads():
		Input.stop_joy_vibration(device)
	for action in Controls.KEYS:
		Input.action_release(action)
	face.set_process(not value)
	face.queue_redraw()
	_clear_pointers()
	queue_redraw()
	boosting = false
	drive_velocity=Vector2.ZERO
	pause_panel.visible = value
	_sync_touch()
	if value:
		(pause_grid.get_child(0) as Button).grab_focus()
	else:
		var focus := get_viewport().gui_get_focus_owner()
		if focus:
			focus.release_focus()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(pause_panel) and not over:
		_set_paused(true)


func _restart_run() -> void:
	Engine.time_scale = 1.0
	if practice_stage>=0 or replay_stage>=0 or lesson!=null:
		get_tree().call_deferred("reload_current_scene")
		return
	Session.next_route = journey.route
	get_tree().call_deferred("change_scene_to_file",Session.play_scene() if Session.story_mode and campaign.get("phase")=="interlude" else "res://scenes/journey.tscn")


func _open_box(first: String) -> void:
	if paused or over:
		return
	_clear_pointers()
	box.visible = true
	box.text = first
	box.grab_focus()
	box.caret_column = first.length()
	Engine.time_scale = slow_scale


func _close_box() -> void:
	box.visible = false
	box.release_focus()
	Engine.time_scale = 1.0


func _on_submit(text: String) -> void:
	_close_box()
	if over:
		return
	for command in parser.parse(text):
		if str(command.get("intent","")) in ["speed_up","slow_down","dodge","ram"]:
			_say("Hızımız sabit. Direksiyon, öne ateş ve arka mayın sende.");continue
		var res: Dictionary = momo.interpret(command, companion_rng, game_time)
		if str(res.get("line", "")) != "":
			_say(str(res["line"]))
		if str(command.get("intent", "")) == "unknown":
			face.confused = 1.5
		var action := str(res.get("action", "none"))
		if action == "execute" or action == "delay":
			var wait := float(res.get("delay", 0.0)) if action == "delay" else 0.0
			# Mood speed: >1 means Omega-3 reacts faster (escapes when scared, everything when excited).
			wait += 0.08 / maxf(float(res.get("speed", 1.0)), 0.25)
			pending.append({"t": wait, "command": command})
			for extra in res.get("extra", []):
				pending.append({"t": wait + 0.3, "command": extra})


func _say(line: String,story: bool=false) -> void:
	if line == "": return
	radio_is_story=story
	var parts:=line.split(": ",true,1)
	var who: String=parts[0].to_lower() if parts.size()>1 else "omega"
	who={"omega-3":"omega","baykuş ömer":"omer","baykus omer":"omer","tavşan emre":"emre","tavsan emre":"emre"}.get(who,who)
	radio_speaker=who if Cast.NAMES.has(who) else "omega"
	radio_text=parts[1] if parts.size()>1 and Cast.NAMES.has(who) else line
	var full_line: String=str(Cast.NAMES.get(radio_speaker,"Omega-3"))+": "+radio_text
	if journey!=null and not line in journey.log_lines and not full_line in journey.log_lines: journey.log_lines.append(full_line)
	if is_instance_valid(radio_portrait):
		radio_portrait.speaker=radio_speaker
		radio_portrait.visible=radio_speaker in Cast.IDS or radio_speaker in Boss.IDS
		face.visible=not radio_portrait.visible
	radio_page=0;radio_offset=0
	_reflow_radio()
	if face: face.talking=1.2

func _reflow_radio() -> void:
	var display_text:=radio_text
	radio_pages=TextFit.pages(display_text,bubble)
	radio_page=TextFit.page_at(radio_pages,radio_offset)
	_show_radio_page(false)

func _show_radio_page(remember: bool=true) -> void:
	if remember:radio_offset=TextFit.offset_at(radio_pages,radio_page)
	bubble.text=radio_pages[radio_page] if not radio_pages.is_empty() else ""
	momo_title.text=str(Cast.NAMES.get(radio_speaker,"Omega-3"))
	radio_page_caption.text="%d/%d" % [radio_page+1,radio_pages.size()] if radio_pages.size()>1 else ""
	bubble_left=maxf(3.5,bubble.text.length()*0.055)

func _advance_radio(delta: float) -> void:
	bubble_left-=delta
	if bubble_left>0: return
	if radio_page+1<radio_pages.size():
		radio_page+=1
		_show_radio_page()
	else:
		bubble.text=""
		radio_page_caption.text=""
		radio_is_story=false
		radio_text=""
		radio_pages.clear()
		radio_page=0;radio_offset=0


func _event(ev: Variant) -> void:
	if practice_stage>=0:return
	var res: Dictionary = momo.apply_event(ev, companion_rng)
	if str(res.get("line", "")) != "" and not (radio_is_story and bubble_left>0):
		_say(str(res["line"]))


func _play(name: String) -> void:
	if anim == "destroyed":
		return
	if anim == "hit" and name not in ["hit", "destroyed"]:
		return
	if anim.begins_with("shift_") and name == "fire":
		return
	anim = name
	anim_t = 0.0


# ---------------------------------------------------------------------------
# Executing commands
# ---------------------------------------------------------------------------

func _change_lane(to: int) -> void:
	to = clampi(to, 0, lane_count - 1)
	if to == lane:
		return
	prev_lane = lane
	lane_changed_at = game_time
	_play("shift_left" if to < lane else "shift_right")
	lane = to
	lane_target = _lane_x(to)


func _execute(command: Dictionary) -> void:
	if str(command.get("intent","")) in ["speed_up","slow_down","dodge","ram"]:return
	match str(command.get("intent", "")):
		"lane_left":
			_change_lane(lane - 1)
		"lane_right":
			_change_lane(lane + 1)
		"fire":
			_fire(command.get("target", {}))
		"drop_mine":
			if mine_cooldown <= 0.0:
				mine_cooldown = _mine_reload()
				mine_drops += 1
				if lesson!=null:lesson.laid_mine()
				sounds.cue("mine")
				vehicle_motion.trigger_mine()
				mines.append({"pos": Vector2(car_x, car_y + 30), "arm": _cfg("mine.arm_seconds", 0.12), "life": _cfg("mine.lifetime", 8.0), "age": 0.0, "detonated": false})

func _mine_reload() -> float:
	# Existing saved upgrades and route support now improve reload instead of ammo.
	return maxf(0.3,_cfg("mine.cooldown",0.7)-0.05*maxi(0,mines_left-3))


## Score for how dangerous a lane is right now (for dodge).
func _lane_threat(index: int) -> float:
	var t := 0.0
	for e in enemies:
		if int(e["lane"]) == index:
			t += 1.0
	for o in obstacles:
		if _lane_of(o["pos"].x) == index and o["pos"].y < car_y:
			t += 1.0
	return t


func _find_target(target: Variant) -> Dictionary:
	var want: Dictionary = target if target is Dictionary else {}
	var kind := str(want.get("type", ""))
	var position := str(want.get("position", ""))
	var side := str(want.get("side", ""))
	var best: Dictionary = {}
	var best_score := INF
	for e in enemies:
		if kind != "" and str(e["type"]) != kind:
			continue
		var p: Vector2 = e["pos"]
		if position in ["front", "ahead", "öndeki", "ondeki"] and p.y > car_y:
			continue
		if position in ["behind", "back", "arkadaki"] and p.y < car_y:
			continue
		if side == "left" and p.x >= car_x - 4:
			continue
		if side == "right" and p.x <= car_x + 4:
			continue
		var score := p.distance_to(Vector2(car_x, car_y))
		if score < best_score:
			best_score = score
			best = e
	return best


func _fire(target: Variant) -> void:
	if fire_cooldown > 0.0:
		return
	fire_cooldown = _cfg("weapon.cooldown", 0.45)
	if lesson!=null:lesson.fired()
	sounds.cue("fire")
	vehicle_motion.trigger_fire()
	var origin := Vector2(car_x, car_y - 30)
	var dir := Vector2.UP
	var want: Dictionary = (target if target is Dictionary else {}).duplicate()
	want["position"]="front"
	var aim := _find_target(want)
	if boss.active and boss.position.y<car_y-35 and absf(boss.position.x-car_x)<110:
		dir=(boss.position-origin).normalized()
	elif not aim.is_empty() and aim["pos"].y<car_y-35 and absf(aim["pos"].x-car_x)<90:
		dir = (aim["pos"] - origin).normalized()
	elif not want.is_empty() and str(want.get("type", "")) != "":
		_say("Orada %s yok ki." % TYPE_NAMES.get(str(want["type"]), "öyle bir şey"))
	bullets.append({"pos": origin, "vel": dir * _cfg("weapon.bullet_speed", 420)})
	effects.append({"pos":origin,"offset":origin-Vector2(car_x,car_y),"t":0.0,"kind":"muzzle","still":true})
	_play("fire")


# ---------------------------------------------------------------------------
# Simulation
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not paused:
		_update_camera(delta)
	qa_clock+=delta
	if qa_clock>=0.2 and QA.active():
		qa_clock=0
		var targets := {}
		for action in touch_by_action: targets[action]=QA.rect(touch_by_action[action])
		QA.publish("run",{"lesson":lesson.step if lesson!=null else -1,"practice":practice_stage,"view":[get_viewport_rect().size.x,get_viewport_rect().size.y],"chapter":campaign.get("stage",-1),"hp":hp,"kills":kills,"collected":arcade.collected,"finish":_cfg("arcade.finish_distance",1200),"warnings":_enemy_warnings().map(func(w): return {"kind":w["kind"],"lane":w["lane"],"progress":w["progress"],"origin":[w["origin"].x,w["origin"].y],"target":[w["target"].x,w["target"].y]}),"traffic":enemies.map(func(e): return {"id":e["id"],"spawn_y":e["spawn_y"],"spawn_view_edge":e["spawn_view_edge"],"visible":_traffic_is_visible(e),"type":e["type"],"state":e["state"],"t":e["t"],"hatch":e.get("hatch_open",0),"x":e["pos"].x,"y":e["pos"].y,"lane":e["lane"]}),"hazards":obstacles.map(func(o): return {"x":o["pos"].x,"y":o["pos"].y,"kind":o["kind"],"source_id":o.get("source_id",-1)}),"shield":shield_left,"bonds":campaign.get("bonds",{}),"pickup_targets":pickups.map(func(p): return {"lane":_lane_of(p["pos"].x),"y":p["pos"].y}),"radio_ui":_radio_snapshot(),"result_focus":result_buttons.find(get_viewport().gui_get_focus_owner()),"support":comfort_cooldown,"pulse_count":comfort_count,"mine_held":_held("drive_mine"),"result":result_buttons.map(func(b): return QA.rect(b)),"ending_text":end_panel.text if over else "","lane":lane,"lane_centers":range(lane_count).map(_lane_x),"drive_bounds":[drive_bounds.position.x,drive_bounds.end.x],"road_width":Surface.ROAD_WIDTH*(2.0 if wide_road else 1.0),"npc_scale":npc_scale,"chain_multiplier":arcade.multiplier(),"player":[car_x,car_y],"sprite":[car.position.x,car.position.y],"hitbox":[_player_rect().position.x,_player_rect().position.y,_player_rect().size.x,_player_rect().size.y],"vehicle_anim":vehicle_motion.snapshot(),"vehicle_stack":{"frame":int(car.region_rect.position.x/car.region_rect.size.x),"row":int(car.region_rect.position.y/car.region_rect.size.y)},"joystick":QA.rect(joystick),"stick":[joystick.value.x,joystick.value.y],"paused":paused,"over":over,"fire":_held("drive_fire"),"boost":boosting,"distance":distance,"speed":speed,"energy":energy,"road":[road_touch_rect.position.x,road_touch_rect.position.y,road_touch_rect.size.x,road_touch_rect.size.y],"actions":targets,"pause":QA.rect(pause_button),"journal":journal_panel.visible,"touch":touch_enabled,"portrait_hud":({"health":QA.rect(hud),"meters":QA.rect(distance_caption),"hp_bar":QA.rect(hp_bar),"score":QA.rect(score_label)} if was_portrait else {}),"route":journey.route,"mines":-1,"mine_cooldown":mine_cooldown,"mine_reload":_mine_reload(),"mine_drops":mine_drops,"active_mines":mines.map(func(m): return [m["pos"].x,m["pos"].y]),"dodge":dodge_cooldown,"settings":settings_panel.visible,"settings_ui":QA.settings(settings_panel),"settings_rect":QA.rect(settings_panel),"settings_back":QA.rect(settings_panel.back),"pause_menu":pause_grid.get_children().map(func(child): return QA.rect(child)),"journal_rect":QA.rect(journal_panel),"journal_reader":journal_reader.snapshot(),"biome":Biomes.NAMES[maxi(0,biome_index)],"hp_rect":QA.rect(hp_bar),"health_panel_visible":ui_panels[0].visible,"toast_box":toast.get_theme_stylebox("normal") is not StyleBoxEmpty,"camera_bottom":_camera_bounds().end.y,"camera":{"mode":road_camera.mode,"direction":road_camera.heading,"angle":road_camera.angle,"button":QA.rect(camera_button)},"boss":boss.snapshot(),"boss_at":story_road.get("boss_at",0),"music":sounds.music_snapshot(),"journal_back":QA.rect(journal_panel.get_child(0).get_child(2))})
	metrics_clock += delta
	if OS.has_feature("web") and metrics_clock > 5.0:
		metrics_clock = 0.0
		# Local QA snapshot only. No network, analytics, player data or telemetry.
		JavaScriptBridge.eval("document.documentElement.dataset.gameFps='%d';document.documentElement.dataset.godotMemoryBytes='%d';" % [Engine.get_frames_per_second(), OS.get_static_memory_usage()])
	if not paused:
		_animate(delta)
		_advance_radio(delta / maxf(Engine.time_scale, 0.01))
		toast_left -= delta
	toast.visible = toast_left > 0.0 and not paused and not over
	hud_clock += delta
	if hud_clock >= 0.1:
		hud_clock = 0.0
		_update_hud()
	if not paused:
		queue_redraw()


func _update_hud() -> void:
	pause_button.visible=not over
	score_label.text = "%06d" % arcade.score
	if wide_road and arcade.multiplier()>1:
		score_label.text += " ×%d" % arcade.multiplier()
	hud.text = "CAN %d / %d" % [maxi(0,ceili(hp)),int(max_hp)]
	hp_bar.value = hp / max_hp * 100.0
	route_bar.value = distance / _cfg("arcade.finish_distance", 1200) * 100.0
	var progress: Vector2 = arcade.contract_progress(distance, kills)
	mission.text = "GÖREV %02d\n%s\n%d / %d\nSeri %d · En iyi %d" % [arcade.contract + 1, arcade.contract_title(), mini(int(progress.x), int(progress.y)), int(progress.y), arcade.chain, arcade.best_chain]
	status_label.text="KALKAN %.1f sn" % shield_left if shield_left>0 else ""
	if touch_by_action.has("drive_mine"):
		var mine_button: Button=touch_by_action["drive_mine"].visual
		var compact: bool=touch_enabled and not was_portrait
		var font_size: int=11 if compact else 12
		# Overriding a theme value re-resolves the whole theme; skip it when unchanged.
		if not mine_button.has_theme_font_size_override("font_size") or mine_button.get_theme_font_size("font_size")!=font_size:
			mine_button.add_theme_font_size_override("font_size",font_size)
		# Assign only the final label: an intermediate long label grows Button's
		# minimum size immediately, and shortening it does not shrink the rect.
		mine_button.text="MAYIN" if compact else (("MAYIN %.1f" % mine_cooldown) if mine_cooldown>0 else "MAYIN · ∞")
		mine_button.size=touch_by_action["drive_mine"].size
		mine_button.tooltip_text="Sınırsız arka mayın · basılı tut"

	face.mood = momo.mood
	face.queue_redraw()
	hint.text = Controls.run_hint()
	# The binding reminder is for the opening seconds; afterwards it only covers the road edge.
	hint.visible = not box.visible and not over and not was_portrait and not touch_enabled and game_time < CONTROL_HINT_SECONDS
	story_caption.visible=not paused and not over and (boss.active or game_time < STAGE_CAPTION_SECONDS)
	var chapter: int=int(campaign.get("stage",0))
	var biome_name: String=Biomes.NAMES[Biomes.index(chapter,distance)]
	story_caption.text=biome_name+" · "+("ETAP TEKRARI" if replay_stage>=0 else "ETAP %d / %d" % [chapter+1,Book.AVAILABLE] if Session.story_mode else "YOL")
	if boss.active:
		story_caption.text="%s · %d / %d CAN\n%s" % [Boss.NAMES[boss.stage],ceili(boss.hp),int(boss.max_hp),boss.hint()]
		route_bar.value=boss.hp/boss.max_hp*100
	route_bar.visible=boss.active and not paused and not over

	distance_caption.text="Antrenman" if practice_stage>=0 else "%d / %d m" % [int(distance),int(_cfg("arcade.finish_distance",1200))]
	if lesson!=null:
		hint.hide()
		distance_caption.text="Deneme"
		story_caption.visible=not paused and not over
		story_caption.text=_lesson_caption()
	var speaking:=not radio_text.is_empty() and bubble_left>0 and not paused and not over and not (was_portrait and boss.active)
	ui_panels[1].visible=speaking
	bubble.visible=speaking;radio_page_caption.visible=speaking;momo_title.visible=speaking
	face.visible=speaking and radio_speaker=="omega"
	radio_portrait.visible=speaking and radio_speaker!="omega"


func _lesson_caption() -> String:
	var touch:=Controls.last_device=="touch" or (touch_enabled and Controls.last_device!="pad")
	var pad:=Controls.last_device=="pad"
	match lesson.step:
		DriveLesson.Step.STEER:
			var steer:="Joystick" if touch else ("Sol çubuk" if pad else Controls.binding_name("drive_left")+"/"+Controls.binding_name("drive_right"))
			return "Şerit değiştir\n"+steer
		DriveLesson.Step.FIRE:
			var fire:="Ateş" if touch else (Controls.binding_name("drive_fire",true)+"/RT" if pad else Controls.binding_name("drive_fire"))
			return "Öne ateş et\n"+fire
		DriveLesson.Step.MINE:
			var mine:="Mayın" if touch else Controls.binding_name("drive_mine",pad)
			return "Arkaya mayın bırak\n"+mine
	return "İki silah da hazır"

func _physics_process(delta: float) -> void:
	if paused or over:
		return
	if not box.visible and (_held("drive_fire") or (lesson==null and bool(save["settings"]["auto_fire"]))):
		_fire({})
	_simulate(delta)


func _move_player(delta: float) -> void:
	var axis := Vector2(Input.get_action_strength("drive_right")-Input.get_action_strength("drive_left"),Input.get_action_strength("drive_down")-Input.get_action_strength("drive_up"))
	if is_instance_valid(joystick) and joystick.enabled and joystick.value.length()>0.0:
		axis=joystick.value
	axis=axis.limit_length(1.0).rotated(-road_camera.angle) if not box.visible else Vector2.ZERO
	if axis.length()>0.01:
		lane_target=NAN
		last_drive=axis.normalized()
	var desired := axis*155.0
	drive_velocity=drive_velocity.move_toward(desired,2400.0*delta)
	if not is_nan(lane_target) and axis.length()<0.01:
		car_x=move_toward(car_x,lane_target,256.0*delta)
		drive_velocity.x=0.0
		if is_equal_approx(car_x,lane_target): lane_target=NAN
	var proposed := Vector2(car_x,car_y)+drive_velocity*delta
	var bounded := proposed.clamp(drive_bounds.position,drive_bounds.end)
	if bounded.x!=proposed.x: drive_velocity.x=0.0
	if bounded.y!=proposed.y: drive_velocity.y=0.0
	car_x=bounded.x
	car_y=bounded.y
	var nearest := _lane_of(car_x)
	if nearest!=lane:
		prev_lane=lane
		lane_changed_at=game_time
		lane=nearest


func _simulate(delta: float) -> void:
	if paused or over:
		return
	arcade.tick(delta)
	boss_fall_left = maxf(0.0,boss_fall_left-delta)
	var framing_target := 0.0
	if boss.active or boss_fall_left>0.0:
		var front_framing := 42.0 if was_portrait and boss.stage<2 else 0.0
		var rear_weight := smoothstep(Boss.FRONT_Y+55.0,Boss.REAR_Y-22.0,boss.position.y) if boss.phase==2 and boss.stage>0 else 0.0
		framing_target=lerpf(front_framing,Boss.REAR_CAMERA_OFFSET,rear_weight)
	rear_framing_y = move_toward(rear_framing_y,framing_target,72.0*delta) if motion_enabled else framing_target
	shield_left = maxf(0.0, shield_left - delta)
	comfort_cooldown = maxf(0.0, comfort_cooldown - delta)
	var normal_speed := _cfg("player.base_speed", 220)
	boosting=false
	target_speed=normal_speed
	game_time += delta
	fire_cooldown -= delta
	mine_cooldown = maxf(0.0,mine_cooldown-delta)
	if not box.visible and _held("drive_mine"):
		_execute({"intent":"drop_mine"})
	invulnerable -= delta
	dodge_left -= delta
	dodge_cooldown -= delta
	shake = maxf(0.0, shake - delta)
	for item in pending:
		item["t"] = float(item["t"]) - delta
	if not pending.is_empty():
		var due: Array = []
		for item in pending:
			if float(item["t"]) <= 0.0:
				due.append(item)
		for item in due:
			pending.erase(item)
			_execute(item["command"])

	_move_player(delta)
	speed = move_toward(speed, target_speed, _cfg("player.acceleration", 160) * delta)
	scroll = fposmod(scroll + speed * delta, 48.0)
	if practice_stage<0:distance += speed * delta * float(run_cfg.get("distance_per_pixel", 0.05))
	var finish_distance := _cfg("arcade.finish_distance", 1200)
	if scripted_route:
		distance = minf(distance,finish_distance)
	for line in journey.advance(distance):
		_say(line,true)
		bubble_left=7.0
	car.position = Vector2(round(car_x),round(car_y))

	_update_encounter(delta)
	_spawn(delta)
	_update_bullets(delta)
	_update_mines(delta)
	_update_obstacles(delta)
	_update_enemies(delta)
	if over:
		return
	if lesson!=null:
		if lesson.tick(Vector2(car_x,car_y),delta):_end_run("survived")
	elif practice_stage<0:
		_update_pickups(delta)
		var score_before: int = arcade.score
		if arcade.complete_contract(distance, kills):
			var healed := _repair(_cfg("arcade.contract_heal", 10))
			mine_cooldown = 0.0
			var recovery := "+%d can · " % healed if healed > 0 else ""
			_notice("GÖREV TAMAM! +%d puan\n%smayın hazır" % [arcade.score-score_before,recovery])
		if distance >= finish_distance and (not scripted_route or (boss.defeated and boss_fall_left<=0.0)):
			_end_run("survived")
	elif boss.defeated and boss_fall_left<=0.0:
		_end_run("survived")
	for fx in effects:
		fx["t"] = float(fx["t"]) + delta
		if not fx.get("still", false):
			var k := str(fx["kind"])
			var mul := 0.6 if k.begins_with("wreck_") else (3.0 if k == "speed" else 1.0)
			fx["pos"] = fx["pos"] + Vector2(0, speed * delta * mul)
	if motion_enabled and speed > _cfg("player.base_speed", 220) + 20.0 and visual_rng.randf() < delta * 18.0:
		var sx := visual_rng.randf_range(200, 230) if visual_rng.randf() < 0.5 else visual_rng.randf_range(410, 440)
		effects.append({"pos": Vector2(sx, visual_rng.randf_range(-40, 200)), "t": 0.0, "kind": "speed"})
	effects = effects.filter(func(f: Dictionary) -> bool: return float(f["t"]) < 1.0)
	_scroll_scenery(delta)


func _spawn(delta: float) -> void:
	if practice_stage>=0 or lesson!=null:return
	if scripted_route:
		_spawn_story_traffic()
		return
	spawn_timer -= delta
	if spawn_timer > 0.0 or enemies.size() >= int(_cfg("spawn.max_alive", 5)):
		return
	var interval := maxf(_cfg("spawn.interval_min", 1.1), _cfg("spawn.interval_start", 3.0) - _cfg("spawn.interval_decay_per_minute", 0.6) * game_time / 60.0)
	spawn_timer = interval * rng.randf_range(0.8, 1.2)
	var weights: Dictionary = DataLoader.dig(run_cfg, "spawn.weights", {"rammer": 1.0})
	var unlocks: Dictionary = DataLoader.dig(run_cfg, "spawn.distance_unlocks", {})
	var pool := {}
	var total := 0.0
	for kind in weights:
		if distance >= float(unlocks.get(kind, 0.0)):
			pool[kind] = float(weights[kind])
			total += float(weights[kind])
	var roll := rng.randf() * total
	var kind := "rammer"
	for k in pool:
		roll -= float(pool[k])
		if roll <= 0.0:
			kind = k
			break
	_add_enemy(kind, rng.randi_range(0, lane_count - 1), _traffic_spawn_y(kind))


func _spawn_story_traffic() -> void:
	var entry := story_schedule.due_encounter(distance)
	if entry.is_empty():
		return
	var occupied := 0
	var engaged := 0
	for enemy in enemies:
		if enemy["state"] == "withdraw":
			continue
		occupied |= 1 << int(enemy["lane"])
		engaged += 1
	for obstacle in obstacles:
		occupied |= 1 << _lane_of(obstacle["pos"].x)
	if engaged >= story_schedule.active_limit():
		return
	var free: Array[int] = []
	for candidate in lane_count:
		if (occupied & (1 << candidate)) == 0:
			free.append(candidate)
	# Leave a second free lane after a new enemy enters the formation.
	if free.size() < 2:
		return
	var kind: String = entry[1]
	var preferred := int(entry[2]) if entry.size()>2 else -1
	var chosen := preferred if free.has(preferred) else free[rng.randi_range(0,free.size()-1)]
	var cargo := str(entry[3]) if entry.size()>3 else ""
	_add_enemy(kind, chosen, _traffic_spawn_y(kind), true, cargo)
	story_schedule.encounter_index += 1


func _traffic_is_visible(enemy: Dictionary) -> bool:
	var half := _enemy_half(enemy["type"])
	return get_viewport_rect().intersects(transform * _rect(enemy["pos"], half))


func _traffic_spawn_y(kind: String) -> float:
	var visible := _camera_bounds()
	if road_camera.turn_imminent(distance):
		# A corner reveals a diagonal of the viewport before the next scan.
		var reach := road_camera.turn_reach(get_viewport_rect().size,world_origin,world_zoom,rear_framing_y)
		visible = visible.expand(Vector2(W/2.0,224.0-reach)).expand(Vector2(W/2.0,224.0+reach))
	return minf(-120,visible.position.y-150) if kind=="truck" else maxf(H+120,visible.end.y+150)


func _update_pickups(delta: float) -> void:
	if scripted_route and not boss.started:
		var entry := story_schedule.take_supply(distance)
		while not entry.is_empty():
			pickups.append({"pos":Vector2(_lane_x(int(entry[1])),-18),"kind":entry[2]})
			entry=story_schedule.take_supply(distance)
	pickup_timer -= delta
	if pickup_timer <= 0.0:
		pickup_timer = _cfg("arcade.pickup_interval", 5.5) * rng.randf_range(0.85, 1.15)
		# Prefer the least occupied lane; the player chooses whether to leave safety.
		var chosen := rng.randi_range(0, lane_count - 1)
		var lowest_threat := _lane_threat(chosen)
		for index in range(lane_count):
			var threat := _lane_threat(index)
			if threat < lowest_threat:
				chosen = index
				lowest_threat = threat
		var kinds := ["repair", "shield"]
		var kind: String = kinds[rng.randi_range(0, kinds.size()-1)]
		if wide_road and hp < max_hp * .5:
			kind = "repair"
		pickups.append({"pos": Vector2(_lane_x(chosen), -18), "kind": kind})
	for pickup in pickups:
		pickup["pos"] += Vector2(0, speed * delta * 0.65)
		if _rect(pickup["pos"], Vector2(12, 12)).intersects(_player_rect()):
			_collect_pickup(str(pickup["kind"]))
			pickup["dead"] = true
	pickups = pickups.filter(func(p: Dictionary) -> bool: return not p.has("dead") and p["pos"].y < H + 20)


func _collect_pickup(kind: String) -> void:
	sounds.cue("pickup")
	arcade.collected += 1
	arcade.award(int(_cfg("arcade.pickup_points", 15)))
	match kind:
		"repair":
			var healed := _repair(_cfg("arcade.repair_amount", 18))
			_notice("ONARIM +%d CAN" % healed if healed > 0 else "CAN DOLU")
		"energy":
			energy = minf(_cfg("arcade.boost_capacity", 100), energy + _cfg("arcade.energy_amount", 30))
			mine_cooldown = 0.0
			_notice("İKMAL · Mayın hazır")
		"shield":
			shield_left = _cfg("arcade.shield_seconds", 7)
			_notice("KALKAN · Bir darbeye koruma")


## Test hook: puts an enemy of `kind` in `e_lane` at screen y.
func _spawn_enemy_for_test(kind: String, e_lane: int, y: float) -> void:
	_add_enemy(kind, e_lane, y)


func _add_enemy(kind: String, e_lane: int, y: float, scheduled: bool = false, cargo := "") -> void:
	next_enemy_id+=1
	var cfg: Dictionary = DataLoader.dig(run_cfg, "enemies." + kind, {})
	# Read the real viewport at entry. The camera can turn before a QA sample arrives.
	var view := _camera_bounds() if QA.active() else Rect2()
	var e := {
		"id": next_enemy_id, "type": kind, "pos": Vector2(_lane_x(e_lane), y), "lane": e_lane,
		"hp": float(cfg.get("hp", 40)), "max_hp": float(cfg.get("hp", 40)),
		"cd": float(cfg.get("fire_cooldown", cfg.get("obstacle_cooldown", 2.0))) * 0.6,
		"state": "drive", "t": 0.0, "near": false, "passed": false, "flash": 0.0,
		"slot": rng.randf_range(70.0, 130.0), "lane_cd": 0.0, "spawn_y": y, "spawn_view_edge": view.end.y if y > 0.0 else view.position.y, "hatch_open": 0.0,
	}
	if scheduled:
		e["scheduled"] = true
		if cargo!="":e["cargo"]=cargo
		if kind == "pickup":
			e["volleys_left"] = 2
	enemies.append(e)


func _player_rect() -> Rect2:
	return Rect2(Vector2(car_x, car_y) - PLAYER_HALF, PLAYER_HALF * 2)

func _enemy_half(kind: String) -> Vector2:
	return ENEMY_HALF[kind] * npc_scale


func _rect(pos: Vector2, half: Vector2) -> Rect2:
	return Rect2(pos - half, half * 2)


func _update_bullets(delta: float) -> void:
	for b in bullets:
		b["pos"] = b["pos"] + b["vel"] * delta
		if boss.settled() and boss.rect().has_point(b["pos"]):
			if boss.vulnerable():
				effects.append({"pos": b["pos"], "t": 0.0, "kind": "hit_spark", "still": true})
				sounds.cue("bullet_hit")
				_hurt_boss(_cfg("weapon.damage",20))
			else:
				effects.append({"pos": b["pos"], "t": 0.0, "kind": "armor_spark", "still": true})
				sounds.cue("armor_spark")
			b["dead"]=true
			continue
		for e in enemies:
			if e.has("dead"):
				continue
			if _rect(e["pos"], _enemy_half(e["type"])).has_point(b["pos"]):
				effects.append({"pos": b["pos"], "t": 0.0, "kind": "hit_spark", "still": true})
				sounds.cue("bullet_hit")
				_hurt_enemy(e, _cfg("weapon.damage", 20))
				b["dead"] = true
				break
		if not b.has("dead"):
			for o in obstacles:
				if o.has("dead"):
					continue
				if _rect(o["pos"], Vector2(8, 8)).has_point(b["pos"]):
					effects.append({"pos": b["pos"], "t": 0.0, "kind": "hit_spark", "still": true})
					sounds.cue("bullet_hit")
					o["hp"] = float(o["hp"]) - _cfg("weapon.damage", 20)
					b["dead"] = true
					break
	bullets = bullets.filter(func(b: Dictionary) -> bool: return not b.has("dead") and COMBAT_BOUNDS.has_point(b["pos"]))
	var pr := _player_rect()
	for b in enemy_bullets:
		b["pos"] = b["pos"] + b["vel"] * delta
		if pr.has_point(b["pos"]):
			b["dead"] = true
			_damage_player(float(b["dmg"]))
		else:
			_check_near(b, Rect2(b["pos"] - Vector2(2, 2), Vector2(4, 4)), lane)
	enemy_bullets = enemy_bullets.filter(func(b: Dictionary) -> bool: return not b.has("dead") and COMBAT_BOUNDS.has_point(b["pos"]))


func _update_mines(delta: float) -> void:
	for m in mines:
		if bool(m.get("detonated", false)):
			continue
		m["pos"] = m["pos"] + Vector2(0, speed * delta)
		m["age"] = float(m.get("age", 0.0)) + delta
		m["arm"] = float(m["arm"]) - delta
		m["life"] = float(m["life"]) - delta
		if float(m["arm"]) > 0.0:
			continue
		var detonate: bool=boss.settled() and boss.rect().grow(12).has_point(m["pos"])
		for e in enemies:
			if e.has("dead"):
				continue
			if _rect(e["pos"], _enemy_half(e["type"]) + Vector2(10, 10)).has_point(m["pos"]):
				detonate = true
				break
		# Rear fire is counterable even before its shooter reaches the mine.
		if not detonate:
			for bullet in enemy_bullets:
				if bullet["pos"].distance_to(m["pos"]) <= 24:
					detonate = true
					break
		if detonate:
			m["detonated"] = true
			m["life"] = -1.0
			var blast_pos: Vector2 = m["pos"]
			var hit_ids: Dictionary = {}
			# The displayed wave can touch the outer edge of the exposed core.
			if boss.vulnerable() and boss.position.distance_to(blast_pos)<=MINE_BLAST_RADIUS+Boss.CORE_REACH:
				_hurt_boss(_cfg("mine.damage", 60))
			for e in enemies:
				if e.has("dead"):
					continue
				var eid := int(e.get("id", 0))
				if eid > 0 and hit_ids.has(eid):
					continue
				if e["pos"].distance_to(blast_pos) <= MINE_BLAST_RADIUS:
					if eid > 0:
						hit_ids[eid] = true
					_hurt_enemy(e, _cfg("mine.damage", 60))
			enemy_bullets = enemy_bullets.filter(func(b): return b["pos"].distance_to(blast_pos) > MINE_BLAST_RADIUS)
			effects.append({"pos": blast_pos, "t": 0.0, "kind": "mine_blast"})
			_shake(float(DataLoader.dig(run_cfg, "screen_shake.kill", 2.0)) * 0.75)
			if sounds.streams.has("mine_boom"):
				sounds.cue("mine_boom")
			elif hit_ids.is_empty():
				sounds.cue("hit")
	mines = mines.filter(func(m: Dictionary) -> bool: return not bool(m.get("detonated", false)) and float(m["life"]) > 0.0 and COMBAT_BOUNDS.has_point(m["pos"]))


func _update_obstacles(delta: float) -> void:
	var pr := _player_rect()
	for o in obstacles:
		o["pos"] = o["pos"] + Vector2(0, speed * delta)
		var r := _rect(o["pos"], Vector2(8, 8))
		if float(o["hp"]) <= 0.0:
			effects.append({"pos": o["pos"], "t": 0.0, "kind": str(o["kind"]) + "_break"})
			o["dead"] = true
		elif r.intersects(pr):
			o["dead"] = true
			effects.append({"pos": o["pos"], "t": 0.0, "kind": str(o["kind"]) + "_break"})
			_damage_player(float(o["dmg"]))
		else:
			_check_near(o, r, _lane_of(o["pos"].x))
	obstacles = obstacles.filter(func(o: Dictionary) -> bool: return not o.has("dead") and o["pos"].y < H + 20)


func _update_enemies(delta: float) -> void:
	var pr := _player_rect()
	for e in enemies:
		var kind := str(e["type"])
		var cfg: Dictionary = DataLoader.dig(run_cfg, "enemies." + kind, {})
		var e_speed := float(cfg.get("speed", 200))
		var scheduled: bool = e.get("scheduled", false)
		e["t"] = float(e["t"]) + delta
		e["flash"] = maxf(0.0, float(e["flash"]) - delta)
		if e["state"] == "withdraw":
			e["pos"] += Vector2(0,-110.0*delta)
			continue
		e["cd"] = float(e["cd"]) - delta
		e["lane_cd"] = float(e["lane_cd"]) - delta
		var vy := speed - e_speed  # positive = moves down the screen
		match kind:
			"rammer":
				if scheduled and e["pos"].y < car_y-80.0:
					e["state"] = "withdraw"
				if scheduled and e["pos"].y > car_y+145.0:
					vy = minf(vy,-128.0)
				var dist := absf(e["pos"].y - car_y)
				if e["state"] != "withdraw" and dist < float(cfg.get("aggro_distance", 180)) and float(e["lane_cd"]) <= 0.0 and int(e["lane"]) != lane:
					e["lane"] = lane
					e["lane_cd"] = float(cfg.get("lane_change_seconds", 0.6)) * 2.0
					e["state"] = "attack"
			"pickup":
				# Overtakes from behind, then holds a slot ahead and shoots back.
				if e["pos"].y > float(e["slot"]) + 4.0:
					vy = minf(vy, -114.0 if scheduled else -60.0)
				elif scheduled and e["volleys_left"] == 0 and str(e["state"]) != "attack":
					e["state"] = "withdraw"
				else:
					vy = 0.0
					if str(e["state"]) == "windup":
						if float(e["t"]) >= _warning_seconds(kind):
							var origin: Vector2 = e["pos"] + Vector2(0, 20) * npc_scale
							var dir: Vector2 = (e["aim"] - origin).normalized()
							enemy_bullets.append({"pos":origin,"vel":dir * float(cfg.get("bullet_speed",300)),"dmg":float(cfg.get("bullet_damage",8)),"near":false,"passed":false})
							e["state"] = "attack"
							e["t"] = 0.0
							if scheduled:
								e["volleys_left"] -= 1
					elif float(e["cd"]) <= 0.0:
						e["cd"] = float(cfg.get("fire_cooldown", 1.6))
						e["state"] = "windup"
						e["aim"] = Vector2(car_x, car_y)
						e["t"] = 0.0
					if not scheduled and float(e["lane_cd"]) <= 0.0 and rng.randf() < 0.01:
						e["lane"] = clampi(int(e["lane"]) + (1 if rng.randf() < 0.5 else -1), 0, lane_count - 1)
						e["lane_cd"] = 2.0
			"truck":
				if scheduled and e["pos"].y < -55.0:
					vy = maxf(vy,115.0)
				elif e["pos"].y < 120:
					vy = minf(vy,70.0)
				if str(e["state"]) == "windup":
					if e["pos"].y >= car_y - 80:
						# A passed truck cannot drop an untelegraphed obstacle onto the car.
						e["state"] = "drive"
					elif float(e["t"]) >= _warning_seconds(kind):
						var release_pos: Vector2 = e["pos"] + TruckHatch.RELEASE * npc_scale
						obstacles.append({"pos":release_pos,"source_id":e["id"],"kind":e["drop_kind"],"hp":20.0,"dmg":float(cfg.get("obstacle_damage",20)),"near":false,"passed":false})
						effects.append({"pos": release_pos, "t": 0.0, "kind": "hatch_puff"})
						sounds.cue("truck_hatch")
						e["state"] = "attack"
						e["t"] = 0.0
				elif float(e["cd"]) <= 0.0 and e["pos"].y > 0.0 and e["pos"].y < car_y - 80:
					e["cd"] = float(cfg.get("obstacle_cooldown", 3.0))
					e["state"] = "windup"
					e["t"] = 0.0
					e["drop_kind"] = e["cargo"] if e.has("cargo") else ["crate","barrel","spikes"][rng.randi()%3]
		if kind=="truck":e["hatch_open"]=TruckHatch.step(float(e.get("hatch_open",0)),str(e["state"]),float(e["t"]),delta)
		if str(e["state"]) == "attack" and float(e["t"]) > 0.5 and kind != "rammer":
			e["state"] = "drive"
		e["pos"] = Vector2(move_toward(e["pos"].x, _lane_x(int(e["lane"])), lane_width / maxf(float(cfg.get("lane_change_seconds", 0.6)), 0.05) * delta), e["pos"].y + vy * delta)
		var r := _rect(e["pos"], _enemy_half(kind))
		if r.intersects(pr):
			_collide(e, cfg)
		else:
			_check_near(e, r, int(e["lane"]))
	enemies = enemies.filter(func(e: Dictionary) -> bool: return not e.has("dead") and e["pos"].y > minf(-120,float(e.get("spawn_y",-40))-80) and e["pos"].y < maxf(H+120,float(e.get("spawn_y",H))+80))


func _collide(e: Dictionary, cfg: Dictionary) -> void:
	_damage_player(float(cfg.get("contact_damage", 15))*npc_scale)
	if str(e["type"]) == "rammer":
		e["hp"] = 0.0
		_explode(e, false)
	elif e.get("scheduled",false):
		e["state"] = "withdraw"
	else:
		e["pos"] = e["pos"] + Vector2(0, -30 if e["pos"].y < car_y else 30)


## Near miss / successful manoeuvre: something passed the car without touching it.
func _check_near(thing: Dictionary, r: Rect2, thing_lane: int) -> void:
	if thing.get("passed", false):
		return
	var pr := _player_rect()
	var center_y := r.get_center().y
	if center_y < car_y:
		return
	thing["passed"] = true
	if r.position.y > pr.end.y + 40:
		return  # it came from behind and never really overlapped
	var gap := maxf(r.position.x - pr.end.x, pr.position.x - r.end.x)
	if game_time - lane_changed_at < 1.2 and thing_lane == prev_lane:
		arcade.near_misses += 1
		arcade.award(int(_cfg("arcade.near_points", 25)))
		_event("manoeuvre_success")
	elif gap >= 0.0 and gap < float(run_cfg.get("near_miss_distance", 18)):
		arcade.near_misses += 1
		arcade.award(int(_cfg("arcade.near_points", 25)))
		_event("near_miss")
		var side := -1.0 if r.get_center().x < car_x else 1.0
		effects.append({"pos": Vector2(car_x + side * 16.0, car_y), "t": 0.0, "kind": "near_miss", "still": true})


func _hurt_enemy(e: Dictionary, amount: float) -> void:
	if e.has("dead"):
		return
	e["hp"] = float(e["hp"]) - amount
	e["flash"] = 0.12
	if float(e["hp"]) <= 0.0:
		_explode(e, true)


func _explode(e: Dictionary, by_player: bool) -> void:
	if e.has("dead"):
		return
	e["dead"] = true
	effects.append({"pos": e["pos"], "t": 0.0, "kind": "wreck_" + str(e["type"])})
	_shake(float(DataLoader.dig(run_cfg, "screen_shake.kill", 2.0)))
	if by_player:
		sounds.cue("kill")
		arcade.award(int(_cfg("arcade.kill_points", 40)))
		kills += 1
		_event("kill")


func _damage_player(amount: float, tell := true) -> void:
	if invulnerable > 0.0 or dodge_left > 0.0 or over:
		return
	if shield_left > 0.0:
		shield_left = 0.0
		invulnerable = _cfg("player.invulnerable_after_hit", 0.6)
		sounds.cue("shield_block")
		_notice("Kalkan darbeyi emdi!")
		return
	arcade.break_chain()
	if bool(save["settings"]["vibration"]):
		if touch_enabled: Input.vibrate_handheld(35)
		for device in Input.get_connected_joypads():
			Input.start_joy_vibration(device, 0.25, 0.4, 0.15)
	sounds.cue("hit")
	hp -= amount
	invulnerable = _cfg("player.invulnerable_after_hit", 0.6)
	_shake(float(DataLoader.dig(run_cfg, "screen_shake.hit", 3.0)))
	_play("hit")
	vehicle_motion.trigger_hit()
	face.hurt = 0.35
	if tell:
		_event({"type": "damage", "amount": amount})
	if hp <= 0.0:
		_end_run()


func _shake(power: float) -> void:
	if not effects_enabled:
		return
	shake = float(DataLoader.dig(run_cfg, "screen_shake.seconds", 0.2))
	shake_power = power


func _to_garage() -> void:
	Engine.time_scale = 1.0
	if lesson!=null:
		_to_title()
		return
	if practice_stage>=0 or replay_stage>=0:
		Session.end_standalone()
		get_tree().call_deferred("change_scene_to_file",Session.PRACTICE_MENU)
		return
	Session.came_from_run = true
	get_tree().call_deferred("change_scene_to_file", "res://scenes/garage.tscn")


func _end_run(outcome := "destroyed") -> void:
	if over:
		return
	over = true
	if is_instance_valid(sounds):
		sounds.set_paused(false)
		sounds.set_bed("")
	sounds.cue("finish" if outcome == "survived" else "hit")
	paused = false
	pause_panel.hide()
	_clear_pointers()
	_close_box()
	anim = "destroyed" if outcome == "destroyed" else "drive"
	anim_t = 0.0
	pending.clear()
	if practice_stage>=0:
		end_result={"outcome":outcome}
		end_panel.text=("%s durduruldu." if outcome=="survived" else "%s antrenmanı sona erdi.") % Boss.NAMES[practice_stage]
		_show_result("Tekrar antrenman","Bölümlere dön")
		return
	if lesson!=null:
		end_result={"outcome":outcome}
		end_panel.text="SÜRÜŞ DENEMESİ TAMAM\nÖne ateş açtın ve arkaya mayın bıraktın."
		_show_result("Tekrar dene","Ana menü")
		return
	if replay_stage>=0:
		end_result={"outcome":outcome}
		end_panel.text="ETAP TEKRARI\n%s\n%d m · %d puan" % ["Etap tamamlandı" if outcome=="survived" else "Sürüş sona erdi",int(distance),arcade.score]
		_show_result("Yeniden sür","Bölümlere dön")
		return
	if outcome == "survived":
		arcade.score += int(_cfg("arcade.finish_reward", 500))
	end_result = momo.end_run(outcome, companion_rng)
	var garage := Garage.new(DataLoader.load_json(DataLoader.GARAGE_PATH), balance)
	save["trust"] = momo.trust
	var run_info := end_result.duplicate()
	run_info["distance"] = distance
	run_info["kills"] = kills
	save["memory"] = garage.record_run(save.get("memory", {}), run_info)
	save["memory"]["last_route"]=journey.route
	save["memory"]["last_route_goal"]=int(journey.goal_met(comfort_count,arcade.collected))
	if outcome=="survived":
		save["memory"]["chapter_clears"]=int(save["memory"]["chapter_clears"])+1
	save["best_score"] = maxi(int(save.get("best_score", 0)), arcade.score)
	if Session.story_mode:
		campaign=Book.complete(campaign,outcome=="survived",arcade.score,journey.goal_met(comfort_count,arcade.collected))
		save["campaign"]=campaign
		Session.campaign_state=campaign.duplicate(true)
	var saved: bool = store.save_data(save)
	if Session.story_mode: Session.campaign_save_failed=not saved
	var final_line: String=journey.ending(outcome=="survived",comfort_count,arcade.collected)
	journey.log_lines.append(final_line)
	# Four short lines: outcome, score, distance, one Omega-3 line. Trust and route
	# goals still save; the full line also stays in the road journal.
	end_panel.text = "%s\nPUAN %d · REKOR %d\n%d m · %d düşman\n%s%s" % [
		"ETAP TAMAMLANDI" if outcome=="survived" and Session.story_mode else ("EVE DÖNDÜK" if outcome=="survived" else "BU AYRIMDAN YENİDEN"),
		arcade.score,int(save["best_score"]),int(distance),kills,final_line,"" if saved else "\nKayıt yazılamadı."]
	var retry_label := ("Ara sahneye geç" if outcome=="survived" else "Yeniden dene") if Session.story_mode else "Yeniden sür"
	_show_result(retry_label,"Garaj")


func _show_result(retry_label: String,exit_label: String) -> void:
	for button in touch_controls:
		button.hide()
	var layer := end_panel.get_parent()
	var retry := _control_button(layer, Rect2(166, 300, 148, 44), retry_label, _restart_run)
	retry.grab_focus()
	retry.z_index=40
	result_buttons.append(retry)
	result_buttons.append(_control_button(layer, Rect2(326, 300, 148, 44), exit_label, _to_garage))
	result_buttons[-1].z_index=40
	for i in result_buttons.size():
		var button: Button=result_buttons[i]
		button.focus_mode=Control.FOCUS_ALL
		button.focus_neighbor_left=button.get_path_to(result_buttons[maxi(0,i-1)])
		button.focus_neighbor_right=button.get_path_to(result_buttons[mini(result_buttons.size()-1,i+1)])
		button.focus_neighbor_top=button.focus_neighbor_left
		button.focus_neighbor_bottom=button.focus_neighbor_right
		button.focus_previous=button.get_path_to(result_buttons[(i+result_buttons.size()-1)%result_buttons.size()])
		button.focus_next=button.get_path_to(result_buttons[(i+1)%result_buttons.size()])
	_layout()

	end_panel.visible = true


# ---------------------------------------------------------------------------
# Drawing (enemy sprites are drawn in code until their sheets land in assets/)
# ---------------------------------------------------------------------------

func _animate(delta: float) -> void:
	var name := anim
	if name == "drive" and hp <= max_hp * 0.25:
		name = "critical"
	elif name == "drive" and hp <= max_hp * 0.5:
		name = "damaged"
	var a: Array = ANIMS[name]
	anim_t += delta * float(a[2])
	var frame := int(anim_t)
	if frame >= int(a[1]):
		if bool(a[3]):
			frame %= int(a[1])
		elif anim == "destroyed":
			frame = int(a[1]) - 1
		else:
			anim = "drive"
			anim_t = 0.0
			frame = 0
			a = ANIMS["drive"]
	_configure_car_visual()
	vehicle_motion.step(delta, drive_velocity, name, hp, max_hp, mine_cooldown, over, motion_enabled, save.get("vehicle"))
	VehicleStack.set_view(car,road_camera.view_index())
	vehicle_motion.apply_to_sprite(car, VehicleStack.WORLD_SCALE, invulnerable, game_time, over, dodge_left, motion_enabled)


func _scroll_scenery(delta: float) -> void:
	if not motion_enabled:
		return
	road_scroll = fposmod(road_scroll + speed * delta, 640.0)
	for d in decals:
		d["pos"] = d["pos"] + Vector2(0, speed * delta)
	for pr in props:
		pr["pos"] = pr["pos"] + Vector2(0, speed * delta * float(pr["parallax"]))
	decals = decals.filter(func(d: Dictionary) -> bool: return d["pos"].y < H + 40)
	props = props.filter(func(pr: Dictionary) -> bool: return pr["pos"].y < H + 80)
	if visual_rng.randf() < delta * 0.6:
		decals.append({"pos": Vector2(_lane_x(visual_rng.randi_range(0, lane_count - 1)) + visual_rng.randf_range(-14, 14), -30), "frame": visual_rng.randi_range(0, 5)})
	if visual_rng.randf() < delta * 0.5:
		var names := ["billboard_obey", "billboard_buy", "neon_fuel", "neon_open", "pylon", "wreck", "toxic_puddle", "barrels"]
		var anim: String = names[visual_rng.randi() % names.size()]
		var left := visual_rng.randf() < 0.5
		var par: Variant = DataLoader.dig(sheets.sheet("roadside_props"), "parallax." + anim, null)
		if par == null:
			par = 1.15 if anim.begins_with("billboard") or anim.begins_with("neon") else 1.0
		var shoulder_shift := Surface.ROAD_WIDTH * .5 if wide_road else 0.0
		var x := visual_rng.randf_range(40, 157)-shoulder_shift if left else visual_rng.randf_range(483, 600)+shoulder_shift
		props.append({"pos": Vector2(x, -70), "anim": anim, "parallax": float(par)})


func _camera_offset() -> Vector2:
	# Sample simulation time, not a random stream or render-frame count.
	if shake <= 0.0 or not effects_enabled or not motion_enabled or paused or over:
		return Vector2.ZERO
	return (Vector2(sin(game_time*83.13+2.7),sin(game_time*107.71+0.9))*shake_power).round()


func _warning_seconds(kind: String) -> float:
	return maxf(0.1,_cfg("enemies."+kind+".warning_seconds",0.55))


func _enemy_warnings() -> Array[Dictionary]:
	var warnings: Array[Dictionary] = []
	if over: return warnings
	var rear_lanes := {}
	for enemy in enemies:
		if enemy.has("dead") or enemy["state"]=="withdraw": continue
		var p: Vector2 = enemy["pos"]
		var enemy_lane: int = int(enemy["lane"])
		if p.y > H:
			if not rear_lanes.has(enemy_lane):
				rear_lanes[enemy_lane]=true
				warnings.append({"kind":"rear","lane":enemy_lane,"progress":0.0,"origin":p,"target":Vector2(_lane_x(enemy_lane),H-13)})
		elif str(enemy["state"]) == "windup":
			var shot: bool = str(enemy["type"]) == "pickup"
			var target: Vector2 = enemy["aim"] if shot else p+TruckHatch.RELEASE*npc_scale
			warnings.append({"kind":"shot" if shot else "drop","lane":_lane_of(target.x),"progress":clampf(float(enemy["t"])/_warning_seconds(str(enemy["type"])),0,1),"origin":p+Vector2(0,20)*npc_scale,"target":target})
		elif str(enemy["type"]) == "rammer" and absf(p.x-_lane_x(enemy_lane)) > 2:
			warnings.append({"kind":"ram","lane":enemy_lane,"progress":clampf(1.0-absf(p.x-_lane_x(enemy_lane))/lane_width,0,1),"origin":p,"target":Vector2(_lane_x(enemy_lane),p.y)})
	if boss.active:
		if boss.rear and boss.position.y>H: warnings.append({"kind":"rear","lane":_lane_of(boss.position.x),"progress":0.0,"origin":boss.position,"target":Vector2(clampf(boss.position.x,drive_bounds.position.x,drive_bounds.end.x),H-13)})
		for i in boss.targets.size():
			var target: Vector2=boss.targets[i]
			warnings.append({"kind":boss.warning_kind(),"lane":_lane_of(target.x),"progress":boss.warning_progress(),"origin":boss.aim_origins[i],"target":target})
	return warnings


func _camera_bounds() -> Rect2:
	return RoadCamera.bounds(transform,get_viewport_rect().size)


func _draw() -> void:
	var coverage := _camera_bounds()
	var near_view := coverage.grow(24.0)
	var vehicle_view := coverage.grow(70.0)
	Surface.draw(self,maxi(0,biome_index),road_scroll,coverage.grow(2),wide_road)
	Biomes.draw(self,maxi(0,biome_index),distance*9,motion_enabled,effects_enabled and motion_enabled,wide_road)
	_draw_roadside_props(coverage)
	for pickup in pickups:
		if near_view.has_point(pickup["pos"]):_draw_pickup(pickup)
	vehicle_motion.draw_underlay(self, Vector2(car_x, car_y), save.get("vehicle"), motion_enabled, over)
	if shield_left > 0.0 and not over:
		draw_arc(Vector2(car_x, car_y), 32, 0, TAU, 32, Color("79d4ff"), 2)
	if boosting and not over:
		for side in [-1, 1]:
			draw_line(Vector2(car_x + side * 7, car_y + 28), Vector2(car_x + side * 7, car_y + 38 + sin(game_time * 40) * 5), Color("79d4ff"), 3)
	for m in mines:
		var armed := float(m["arm"]) <= 0.0
		var mp: Vector2 = m["pos"]
		if not near_view.has_point(mp):continue
		if not armed:
			var arm_ratio := clampf(float(m["arm"]) / maxf(0.01, _cfg("mine.arm_seconds", 0.12)), 0.0, 1.0)
			var deploy_r := 11.0 + arm_ratio * 9.0 if motion_enabled else 14.0
			draw_arc(mp, deploy_r, 0.0, TAU, 18, Color(1.0, 0.78, 0.42, 0.42), 1.4)
		else:
			var pulse := 0.5 + 0.5 * sin(float(m.get("age", game_time)) * 10.0) if motion_enabled else 0.65
			var ring_r := 11.5 + pulse * 3.5
			draw_arc(mp, ring_r, 0.0, TAU, 20, Color(0.95, 0.36, 0.42, 0.32 + pulse * 0.36), 1.4)
		Stacks.at(self,"gadgets",0,mp,Vector2(24,24),Color.WHITE if armed else Color(.8,.8,.8))
	for o in obstacles:
		if near_view.has_point(o["pos"]):
			Stacks.at(self,"gadgets",{"crate":4,"barrel":5,"spikes":6}.get(str(o["kind"]),4),o["pos"],Vector2(32,32))
	for e in enemies:
		if vehicle_view.has_point(e["pos"]):_draw_enemy_sprite(e)
	if boss.active or boss_fall_left>0.0:
		if coverage.intersects(boss.visual_rect().grow(26)):
			var clip_top := -INF
			if absf(angle_difference(road_camera.angle,0)) < .01:
				clip_top = to_local(Vector2(0,story_caption.get_global_rect().end.y+4)).y
				if was_portrait and bubble.visible:
					clip_top = maxf(clip_top,to_local(Vector2(0,ui_panels[1].get_global_rect().end.y+4)).y)
			BossArt.draw_encounter(self,boss,motion_enabled,clip_top,road_camera.view_index(),boss_fall_left,road_camera.angle)
	for b in bullets:
		if near_view.has_point(b["pos"]):Stacks.at(self,"weapons",1,b["pos"],Vector2(12,22))
	for b in enemy_bullets:
		if near_view.has_point(b["pos"]):Stacks.at(self,"weapons",2,b["pos"],Vector2(14,14))
	for fx in effects:
		_draw_effect_sprite(fx)


func _draw_roadside_props(coverage: Rect2) -> void:
	var visible := coverage.grow(72.0)
	for prop in props:
		var p: Vector2 = prop["pos"]
		if not visible.has_point(p) or p.y < 0.0 or p.y > H - rear_framing_y + 60.0:
			continue
		var name: String = prop["anim"]
		var frame := sheets.frame_at("roadside_props", name, game_time if motion_enabled else 0.0)
		if name == "toxic_puddle":
			sheets.draw_frame(self, "roadside_props", frame, p)
		else:
			Stacks.draw(self, "roadside", frame, Rect2(p - Vector2(32, 60), Vector2(64, 64)))


func _draw_pickup(pickup: Dictionary) -> void:
	Stacks.at(self,"gadgets",{"repair":1,"energy":2,"shield":3}[str(pickup["kind"])],pickup["pos"],Vector2(30,30))


func _draw_enemy_sprite(e: Dictionary) -> void:
	var kind: String=str(e["type"]);var index: int={"rammer":0,"pickup":1,"truck":2}[kind]
	var dimensions: Vector2={"rammer":Vector2(48,68),"pickup":Vector2(48,72),"truck":Vector2(56,108)}[kind]
	var p: Vector2=e["pos"]
	var view := road_camera.view_index()
	var footprint := _enemy_half(kind)
	_draw_enemy_contact_shadow(p, footprint, view)
	var tint:=Color(1.4,1.4,1.4) if float(e["flash"])>0 else Color.WHITE
	if kind=="truck":
		draw_set_transform(p,0.0,Vector2.ONE*npc_scale)
		TruckHatch.draw(self,Vector2.ZERO,float(e.get("hatch_open",0)),str(e.get("drop_kind","crate")),str(e["state"])=="windup",tint,view)
		draw_set_transform(Vector2.ZERO)
	else:Stacks.at(self,"enemies",index+(3 if str(e["state"])=="attack" else 0),p,dimensions*npc_scale,tint,view)
	if kind=="pickup":
		var tp:=p+Vector2(0,12)*npc_scale
		var aim: Vector2=e.get("aim",Vector2(car_x,car_y)) if str(e["state"]) in ["windup","attack"] else Vector2(car_x,car_y)
		draw_circle(tp,5.75*npc_scale,Color("272229"))
		var stand_highlight := tp + Vector2(-1, -2).rotated(-view * PI * .5)*npc_scale
		draw_arc(stand_highlight,4.8*npc_scale,0,TAU,12,Color("aa8060"),1)
		draw_set_transform(tp,(aim-tp).angle()+PI/2,Vector2.ONE*npc_scale)
		var source:=Art.region("weapons",0);var scale:=Vector2(18,20)/source.size
		Stacks.draw(self,"weapons",0,Rect2(-Vector2(313,384)*scale,Vector2(18,20)))
		draw_set_transform(Vector2.ZERO)
	var frac := float(e["hp"]) / maxf(float(e["max_hp"]), 1.0)
	if frac < 1.0:
		var half := footprint
		draw_rect(Rect2(p + Vector2(-half.x, -half.y - 8), Vector2(half.x * 2, 2)), Color("101018"))
		draw_rect(Rect2(p + Vector2(-half.x, -half.y - 8), Vector2(half.x * 2 * frac, 2)), Color("e05a5a"))


func _draw_enemy_contact_shadow(pivot: Vector2, footprint: Vector2, view: int) -> void:
	var drop := Vector2(2, 3).rotated(-view * PI * .5)
	var ground := PackedVector2Array()
	for point_index in 12:
		var outward := Vector2.from_angle(TAU * point_index / 12.0)
		ground.append((pivot + drop + outward * footprint * Vector2(1.15, .91)).round())
	draw_colored_polygon(ground, Color(.02, .024, .033, .58))


func _draw_effect_sprite(fx: Dictionary) -> void:
	var kind := str(fx["kind"])
	var t := float(fx["t"])
	var p: Vector2 = fx["pos"]
	if kind=="muzzle": p=Vector2(car_x,car_y)+fx.get("offset",Vector2(0,-30))
	elif kind=="pulse": p=Vector2(car_x,car_y)
	if kind=="pulse":
		if t>0.45: return
		var radius:=18.0+t*160.0 if motion_enabled else 36.0
		var tint:=Color("79d4ff")
		tint.a=clampf(1.0-t/0.45,0,1)
		for i in 8:
			var direction:=Vector2.from_angle(i*TAU/8)
			var tangent:=Vector2(-direction.y,direction.x)
			var points:=PackedVector2Array([p+direction*12,p+direction*(radius*0.45)+tangent*4,p+direction*(radius*0.7)-tangent*3,p+direction*radius])
			draw_polyline(points,tint,2,false)
	elif kind=="muzzle":
		if t>0.1:return
		Art.at(self,"gadgets",7,p,Vector2(24,24))
	elif kind=="hit_spark":
		if t>0.18: return
		var ratio := clampf(t / 0.18, 0.0, 1.0)
		var alpha := 1.0 - ratio
		draw_circle(p, 3.0 * (1.0 - ratio * 0.5), Color(1.0, 0.96, 0.78, alpha * 0.9))
		var reach := 4.0 + (ratio * 8.0 if motion_enabled else 4.0)
		for i in 4:
			var a := i * PI * 0.5 + 0.35
			var dir := Vector2(cos(a), sin(a))
			draw_line(p + dir * 2.0, p + dir * reach, Color(1.0, 0.84, 0.44, alpha), 1.4)
	elif kind=="armor_spark":
		if t>0.16:return
		var opacity:=1.0-t/.16
		var steel:=Color(.64,.77,.83,opacity)
		draw_polyline(PackedVector2Array([p+Vector2(-6,-2),p+Vector2(0,2),p+Vector2(6,-2)]),steel,2)
		draw_line(p+Vector2(-3,4),p+Vector2(3,4),steel,1.25)
	elif kind=="hatch_puff":
		if t>0.28: return
		var ratio := clampf(t / 0.28, 0.0, 1.0)
		var r := 6.0 + (ratio * 12.0 if motion_enabled else 6.0)
		draw_arc(p, r, 0.0, TAU, 16, Color(0.95, 0.86, 0.64, (1.0 - ratio) * 0.55), 1.6)
	elif kind=="boss_phase_ring":
		if t>0.60: return
		var ratio := clampf(t / 0.60, 0.0, 1.0)
		var r := 18.0 + (ratio * 32.0 if motion_enabled else 36.0)
		draw_arc(p, r, 0.0, TAU, 32, Color(1.0, 0.82, 0.44, (1.0 - ratio) * 0.65), 2.0)
	elif kind=="mine_blast":
		if t>0.78: return
		# Stage 1: brief hot flash core.
		if t < 0.10:
			var flash_a := 1.0 - t / 0.10
			draw_circle(p, 18.0 + t * 80.0, Color(1.0, 0.96, 0.82, flash_a * 0.65))
		# Stage 2: honest-radius 60 px shockwave ring.
		if t < 0.30:
			var wave_ratio := clampf(t / 0.30, 0.0, 1.0)
			var wave_r:=lerpf(14.0,MINE_BLAST_RADIUS,wave_ratio) if motion_enabled else MINE_BLAST_RADIUS
			draw_arc(p, wave_r, 0.0, TAU, 28, Color(1.0, 0.72, 0.36, (1.0 - wave_ratio) * 0.82), 2.2)
		# Stage 3: 6-frame pixel-art blast cloud from assets/art/fx.png.
		if t >= 0.03 and t < 0.63:
			Art.explosion(self, p, t - 0.03, 68)
		# Stage 4: cosmetic lingering smoke puffs (zero damage).
		if t >= 0.28:
			var smoke_ratio := clampf((t - 0.28) / 0.50, 0.0, 1.0)
			var smoke_a := (1.0 - smoke_ratio) * 0.30
			for i in 3:
				var angle := float(i) * TAU / 3.0 + 0.5
				var drift := (8.0 + smoke_ratio * 14.0) if motion_enabled else 10.0
				var sp := p + Vector2(cos(angle), sin(angle)) * drift
				draw_circle(sp, 6.0 + smoke_ratio * 4.0, Color(0.58, 0.62, 0.68, smoke_a))
	elif kind.begins_with("wreck_"):
		if t<0.35:
			var index: int={"rammer":0,"pickup":1,"truck":2}.get(kind.substr(6),0)
			Stacks.at(self,"wrecks",index,p,Vector2(48,74)*npc_scale,Color(.5,.5,.5,1-t/.35),road_camera.view_index())
		if t<.6:Art.explosion(self,p,t,80)
	elif kind == "near_miss":
		if t < sheets.anim_length("near_miss", "streak"):
			sheets.draw_frame(self, "near_miss", sheets.frame_at("near_miss", "streak", t, 0), p)
	elif kind == "speed":
		if t < sheets.anim_length("speed_lines", "line"):
			sheets.draw_frame(self, "speed_lines", sheets.frame_at("speed_lines", "line", t, 0), p)
	elif kind == "small":
		if t<.6:Art.explosion(self,p,t,40)
	elif kind.ends_with("_break"):
		if t<.6:Art.at(self,"weapons",3,p,Vector2(28,28),Color(1,1,1,1-t/.6))
	else:
		_draw_effect(fx)


func _draw_fallback_road() -> void:
	draw_rect(Rect2(-8, -8, W + 16, H + 16), Color("1b1d2b"))
	var road_w := lane_count * lane_width
	var left := W / 2 - road_w / 2
	draw_rect(Rect2(left, -8, road_w, H + 16), Color("3a3d4d"))
	var y := scroll - 48.0
	while y < H + 8:
		for i in range(1, lane_count):
			draw_rect(Rect2(left + i * lane_width - 1, y, 2, 24), Color("d8d8e0"))
		y += 48.0


func _box(c: Vector2, half: Vector2, fill: Color, outline := Color("101018")) -> void:
	draw_rect(Rect2((c - half - Vector2.ONE).round(), (half * 2 + Vector2(2, 2)).round()), outline)
	draw_rect(Rect2((c - half).round(), (half * 2).round()), fill)


func _draw_enemy(e: Dictionary) -> void:
	var p: Vector2 = (e["pos"] as Vector2).round()
	var flash := float(e["flash"]) > 0.0
	var wheel := Color("15151c")
	var bob := 1.0 if int(float(e["t"]) * 10.0) % 2 == 0 else 0.0
	match str(e["type"]):
		"rammer":
			var body := Color("c0392b") if not flash else Color.WHITE
			for wy in [-14.0, 12.0]:
				_box(p + Vector2(-11, wy + bob * 0.0), Vector2(2, 5), wheel)
				_box(p + Vector2(11, wy), Vector2(2, 5), wheel)
			_box(p, Vector2(9, 20), body)
			_box(p + Vector2(0, -4), Vector2(6, 6), Color("2b1a24"))
			draw_rect(Rect2(p + Vector2(-5, -9), Vector2(10, 2)), Color("6a8caf"))
			_box(p + Vector2(0, -21), Vector2(10, 2), Color("9aa0aa"))  # spiked bumper
			for sx in [-8.0, -3.0, 2.0, 7.0]:
				draw_rect(Rect2(p + Vector2(sx, -25 - bob), Vector2(1, 2)), Color("d8dde6"))
			draw_rect(Rect2(p + Vector2(-6, 14), Vector2(12, 2)), Color("ff9a3a") if str(e["state"]) == "attack" else Color("7a2a2a"))
		"pickup":
			var body := Color("d4a017") if not flash else Color.WHITE
			for wy in [-15.0, 13.0]:
				_box(p + Vector2(-12, wy), Vector2(2, 5), wheel)
				_box(p + Vector2(12, wy), Vector2(2, 5), wheel)
			_box(p, Vector2(10, 22), body)
			_box(p + Vector2(0, -10), Vector2(8, 6), Color("2b2a1a"))
			draw_rect(Rect2(p + Vector2(-6, -16), Vector2(12, 2)), Color("6a8caf"))
			_box(p + Vector2(0, 9), Vector2(8, 10), Color("8a6a10"))  # bed
			var turret := p + Vector2(0, 9)
			_box(turret, Vector2(4, 4), Color("3a3d4d"))
			var dir: Vector2 = (Vector2(car_x, car_y) - turret).normalized()
			for i in range(3, 10):
				draw_rect(Rect2((turret + dir * i).round(), Vector2(2, 2)), Color("1a1a22"))
			if str(e["state"]) == "attack" and float(e["t"]) < 0.12:
				draw_rect(Rect2((turret + dir * 11 - Vector2(2, 2)).round(), Vector2(5, 5)), Color("ffe08a"))
		"truck":
			var body := Color("5b6b7a") if not flash else Color.WHITE
			for wy in [-32.0, -20.0, 22.0, 32.0]:
				_box(p + Vector2(-14, wy), Vector2(2, 4), wheel)
				_box(p + Vector2(14, wy), Vector2(2, 4), wheel)
			_box(p + Vector2(0, -28), Vector2(12, 11), Color("8e3b2e") if not flash else Color.WHITE)  # cab in front
			draw_rect(Rect2(p + Vector2(-8, -36), Vector2(16, 3)), Color("6a8caf"))
			_box(p + Vector2(0, 11), Vector2(13, 26), body)  # cargo box
			for sy in range(-12, 34, 6):
				draw_rect(Rect2(p + Vector2(-12, sy), Vector2(24, 1)), Color("4a5866"))
			var open := str(e["state"]) == "attack"
			draw_rect(Rect2(p + Vector2(-10, 36 if not open else 39), Vector2(20, 3)), Color("e0b84a"))
	var frac := float(e["hp"]) / maxf(float(e["max_hp"]), 1.0)
	if frac < 1.0:
		var half: Vector2 = ENEMY_HALF[e["type"]]
		draw_rect(Rect2(p + Vector2(-half.x, -half.y - 6), Vector2(half.x * 2, 2)), Color("101018"))
		draw_rect(Rect2(p + Vector2(-half.x, -half.y - 6), Vector2(half.x * 2 * frac, 2)), Color("e05a5a"))


func _draw_obstacle(o: Dictionary) -> void:
	var p: Vector2 = (o["pos"] as Vector2).round()
	match str(o["kind"]):
		"crate":
			_box(p, Vector2(7, 7), Color("8b5a2b"))
			draw_rect(Rect2(p + Vector2(-7, -1), Vector2(14, 2)), Color("5c3a1a"))
			draw_rect(Rect2(p + Vector2(-1, -7), Vector2(2, 14)), Color("5c3a1a"))
		"barrel":
			_box(p, Vector2(6, 7), Color("2e7d32"))
			draw_rect(Rect2(p + Vector2(-6, -3), Vector2(12, 1)), Color("1b4d1e"))
			draw_rect(Rect2(p + Vector2(-6, 2), Vector2(12, 1)), Color("1b4d1e"))
			draw_rect(Rect2(p + Vector2(-2, -2), Vector2(4, 3)), Color("c6ff3a"))
		_:
			_box(p, Vector2(9, 3), Color("3a3d4d"))
			for sx in range(-8, 9, 4):
				draw_rect(Rect2(p + Vector2(sx, -6), Vector2(1, 3)), Color("d8dde6"))


func _draw_effect(fx: Dictionary) -> void:
	var t := float(fx["t"])
	var p: Vector2 = (fx["pos"] as Vector2).round()
	if str(fx["kind"]) == "boom":
		var r := 4.0 + t * 30.0
		var cols := [Color("fff3b0"), Color("ffb347"), Color("e0552b"), Color("4a3a4a")]
		var c: Color = cols[mini(int(t / 0.2), 3)]
		draw_circle(p, r, c)
		draw_circle(p, r * 0.55, cols[mini(int(t / 0.2) + 1, 3)] if t > 0.1 else Color.WHITE)
	else:
		for i in range(6):
			var a := i * TAU / 6.0 + t * 3.0
			draw_rect(Rect2((p + Vector2(cos(a), sin(a)) * (t * 40.0)).round(), Vector2(2, 2)), Color("ffe08a"))


func _clear_pointers() -> void:
	touch_held.clear()
	if is_instance_valid(joystick): joystick.reset()
	mouse_fire=false
	mouse_mine=false
	for button in touch_controls:
		button.release_visual()


func _sync_touch() -> void:
	var show_controls := touch_enabled and not paused and not over and not box.visible
	for button in touch_controls:
		button.visible=show_controls
	if is_instance_valid(joystick):
		joystick.enabled=show_controls
		joystick.visible=show_controls
		if not show_controls: joystick.reset()


func _place(control: Control, rect: Rect2) -> void:
	control.position=rect.position
	control.size=rect.size


func _layout() -> void:
	if not is_instance_valid(end_panel):return
	var view:=get_viewport_rect().size;var portrait:=view.y>view.x
	var touch_layout:=touch_enabled or UiSkin.has_touch_input()
	var action_height:=UiSkin.action_height(view,touch_layout)
	pause_grid.columns=2 if touch_layout and not portrait else 1
	for child in pause_grid.get_children():
		child.custom_minimum_size.y=action_height if touch_layout or portrait else 36
	_clear_pointers()
	if layout_initialized and portrait!=was_portrait and not over:_set_paused(true)
	was_portrait=portrait;layout_initialized=true
	var offset: Vector2=(view-Vector2(640,360))/2 if not portrait else Vector2.ZERO
	for node in base_rects:
		if is_instance_valid(node):_place(node,Rect2(base_rects[node].position+offset,base_rects[node].size))
	for node in [ui_panels[0],ui_panels[2],brand_label,mission,status_label,energy_bar,energy_caption]:node.hide()
	face.scale=Vector2.ONE
	radio_portrait.custom_minimum_size=Vector2.ZERO
	for label in [hud,score_label,distance_caption,hint,toast,story_caption]:
		label.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		label.add_theme_color_override("font_color",Color("f5f1e8"))
		label.add_theme_color_override("font_outline_color",Color.BLACK)
		label.add_theme_constant_override("outline_size",3)
	story_caption.add_theme_color_override("font_color",Color("9de1c3"));toast.add_theme_color_override("font_color",Color("ffd18a"))
	# Phone portrait/landscape render one HUD unit at ~1.08 CSS px; 12 keeps live text ~13 px.
	for label in [hud,score_label,distance_caption,bubble,momo_title,toast,story_caption]:
		label.add_theme_font_size_override("font_size",HUD_FONT_MIN)
	radio_page_caption.add_theme_font_size_override("font_size",10)
	distance_caption.show()
	_place(hud,Rect2(12,2,176,20))
	_place(hp_bar,Rect2(12,25,minf(180,view.x-100),10))
	_place(score_label,Rect2(12,40,84,20));_place(distance_caption,Rect2(106,40,94,20))
	_place(pause_button,Rect2(view.x-76,8,64,action_height));pause_button.text="Mola"
	_place(route_bar,Rect2(view.x/2-92,4,184,4));route_bar.visible=boss.active
	_place(story_caption,Rect2(view.x/2-112,6,224,46))
	_place(toast,Rect2(12,70 if touch_enabled else 154,172,100))
	var radio_box:=Rect2(view.x-212,60,204,62)
	if portrait:
		_place(hp_bar,Rect2(12,25,minf(150,view.x-168),10))
		_place(score_label,Rect2(12,41,92,20))
		_place(distance_caption,Rect2(110,41,view.x-122,20))
		_place(route_bar,Rect2(12,68,view.x-24,5))
		_place(story_caption,Rect2(12,75,view.x-24,38))
		_place(toast,Rect2(12,200,view.x-24,80))
		radio_box=Rect2(8,116,view.x-16,62)
		var play_height:=maxf(220,view.y-230)
		var zoom:=minf(play_height/360.0,(view.x-24)/224.0)
		world_zoom=zoom;world_origin=Vector2(view.x/2-320*zoom,80)
		road_touch_rect=Rect2(12,80,view.x-24,play_height)
		joystick.fit(Rect2(10,view.y-144,124,124))
		var bw:=minf(94,(view.x-156)/2)
		touch_by_action["drive_fire"].fit(Rect2(view.x-2*bw-20,view.y-82,bw,60))
		touch_by_action["drive_mine"].fit(Rect2(view.x-bw-10,view.y-82,bw,60))
		_place(pause_panel,Rect2(20,40,view.x-40,minf(view.y-80,440)))
		_place(end_panel,Rect2(12,view.y-236,view.x-24,160))
		_place(box,Rect2(12,view.y-56,view.x-24,40))
	else:
		world_zoom=1.0;world_origin=offset
		road_touch_rect=Rect2(offset+Vector2(192,12),Vector2(256,336))
		joystick.fit(Rect2(10,view.y-138,124,124))
		touch_by_action["drive_fire"].fit(Rect2(view.x-164,view.y-74,72,60))
		touch_by_action["drive_mine"].fit(Rect2(view.x-84,view.y-74,72,60))
		var pause_size:=Vector2(380,264) if touch_layout else Vector2(300,280)
		_place(pause_panel,Rect2((view-pause_size)/2,pause_size))
		_place(end_panel,Rect2(offset+Vector2(150,140),Vector2(340,148)))
	_place(ui_panels[1],radio_box)
	face.position=radio_box.position+Vector2(6,6);face.scale=Vector2.ONE*.6
	_place(radio_portrait,Rect2(radio_box.position+Vector2(6,6),Vector2(28,28)))
	var text_w:=radio_box.size.x-46
	_place(momo_title,Rect2(radio_box.position+Vector2(40,2),Vector2(text_w-36,20)))
	_place(radio_page_caption,Rect2(radio_box.position+Vector2(radio_box.size.x-40,4),Vector2(34,16)))
	radio_page_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	_place(bubble,Rect2(radio_box.position+Vector2(40,22),Vector2(text_w,36)))
	_place(hint,Rect2(12,70,172,76));hint.visible=not touch_enabled and not portrait
	_update_camera(0.0)
	queue_redraw()
	if not result_buttons.is_empty():
		for i in result_buttons.size():_place(result_buttons[i],Rect2(Vector2(12+i*(view.x/2),view.y-64),Vector2(view.x/2-24,action_height)) if portrait else Rect2(offset+Vector2(166+i*160,300),Vector2(148,action_height)))
	_place(journal_panel,Rect2(Vector2(12,24),view-Vector2(24,48)) if portrait else Rect2(offset+Vector2(80,24),Vector2(480,312)))
	_sync_touch();_update_hud()
	if not radio_text.is_empty():_reflow_radio()

func _radio_snapshot() -> Dictionary:
	var labels: Dictionary={"speech":bubble,"page":radio_page_caption,"status":status_label,"controls":hint,"stage":story_caption,"notice":toast,"mission":mission,"speaker":momo_title,"health":hud,"score":score_label,"energy":energy_caption,"distance":distance_caption,"brand":brand_label}
	var widgets: Array=[]
	for id in labels:
		var label: Label=labels[id]
		if label.is_visible_in_tree() and not label.text.is_empty():widgets.append({"id":id,"rect":QA.rect(label),"outline":label.get_theme_constant("outline_size"),"fits":TextFit.fits(label),"text":label.text})
	return {"speaker":radio_speaker,"anchor":radio_offset,"page":radio_page,"pages":radio_pages.size(),"bubble":QA.rect(bubble),"status":QA.rect(status_label),"caption":QA.rect(radio_page_caption),"hint":QA.rect(hint),"widgets":widgets}

func _build_journal(parent: Node) -> void:
	journal_panel=PanelContainer.new()
	journal_panel.z_index=30
	journal_panel.theme=ui_theme
	journal_panel.add_theme_stylebox_override("panel",UiSkin.panel(Color("9de1c3")))
	parent.add_child(journal_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	journal_panel.add_child(column)
	var title := Label.new()
	title.text="YOL GÜNLÜĞÜ · Omega-3"
	column.add_child(title)
	journal_reader=Reader.new()
	journal_reader.size_flags_vertical=Control.SIZE_EXPAND_FILL
	column.add_child(journal_reader)
	journal_scroll=journal_reader
	journal_text=journal_reader.content
	var back := Button.new()
	back.text="Molaya dön · Esc / B"
	back.custom_minimum_size.y=44
	UiSkin.style_button(back)
	back.pressed.connect(_close_journal)
	column.add_child(back)
	journal_panel.hide()


func _open_journal() -> void:
	_set_paused(true)
	_clear_pointers()
	pause_panel.hide()
	journal_reader.size=Vector2(journal_panel.size.x-20,journal_panel.size.y-100)
	journal_reader.set_text("\n\n".join(journey.log_lines)+"\n\n"+journey.goal_text(comfort_count,arcade.collected))
	journal_panel.show()
	(journal_panel.get_child(0).get_child(2) as Button).grab_focus()


func _close_journal() -> void:
	journal_panel.hide()
	pause_panel.show()
	(pause_grid.get_child(0) as Button).grab_focus()


func _drive_bed() -> String:
	return "ice" if wide_road and int(campaign.get("stage",0))==1 else "road"


func _start_boss(stage: int) -> void:
	enemies.clear()
	obstacles.clear()
	enemy_bullets.clear()
	boss.start(stage,wide_road,lane_width)
	if is_instance_valid(sounds):
		sounds.set_bed("boss")
	if practice_stage<0:
		if replay_stage<0 and not store.unlock_boss_practice(save,stage):
			Session.campaign_save_failed=true
		journey.log_lines.append("%s yolunu kesti. Uyarı çizgilerinden uzaklaş; öndeyken ateş, arkadayken mayın kullan." % Boss.NAMES[boss.stage])
	toast_left=0.0


func _update_encounter(delta: float) -> void:
	var stage: int=int(campaign.get("stage",0))
	var next_biome:=Biomes.index(stage,distance)
	if biome_index!=next_biome:
		biome_index=next_biome
		if distance>1: _notice("BİYOM · "+Biomes.NAMES[biome_index])
	if not wide_road: return
	if practice_stage<0 and distance>=float(story_road["boss_at"]) and not boss.started:
		_start_boss(stage)
	if boss.active:
		distance=minf(distance,float(story_road["finish"])-.1)
		enemy_bullets.append_array(boss.step(delta,Vector2(car_x,car_y)))
		if boss.settled() and boss.rect().intersects(_player_rect()): _damage_player(8,false)
	for message in boss.take_messages():
		if practice_stage<0: _say(message,true)
	for cue in boss.take_cues():
		if cue == "boss_phase":
			effects.append({"pos": boss.position, "t": 0.0, "kind": "boss_phase_ring", "still": true})
			_shake(2.5)
		if sounds.streams.has(cue):
			sounds.cue(cue)

func _hurt_boss(amount: float) -> void:
	if not boss.active: return
	var center: Vector2=boss.position
	if boss.hit(amount):
		boss_fall_left = .6
		enemy_bullets.clear()
		var healed := _repair(15)
		var points: int = arcade.award(400)
		kills+=1
		effects.append({"pos": center, "t": 0.0, "kind": "mine_blast", "still": true})
		for x in [-28,28]: effects.append({"pos":center+Vector2(x,0),"t":0.0,"kind":"small","still":true})
		_shake(3.5)
		if is_instance_valid(sounds):
			sounds.set_bed(_drive_bed())
		var recovery := " · +%d can" % healed if healed > 0 else ""
		_notice("%s DURDURULDU\n+%d puan%s" % [Boss.NAMES[boss.stage],points,recovery])
