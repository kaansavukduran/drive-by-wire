extends Node2D
const Reader=preload("res://scripts/game/text_reader.gd")
const QA := preload("res://scripts/game/qa_snapshot.gd")
## Front door: pick a car, press Oyna. Everything else is one small row below.

const UiSkin := preload("res://scripts/game/ui_skin.gd")
const GarageCast := preload("res://scripts/game/garage_cast.gd")
const Art=preload("res://scripts/game/visual_art.gd")
const Sheets := preload("res://scripts/game/sheets.gd")
const SettingsPanel := preload("res://scripts/game/settings_panel.gd")
const SaveStore := preload("res://scripts/core/save_store.gd")
const Garage := preload("res://scripts/core/garage.gd")
const DataLoader := preload("res://scripts/core/data_loader.gd")
const Controls := preload("res://scripts/game/controls.gd")
const Book := preload("res://scripts/core/story_book.gd")
const Session := preload("res://scripts/game/session.gd")
const Vehicles := preload("res://scripts/core/vehicles.gd")

var sheets := Sheets.new()
var ui_theme := UiSkin.theme()
var store := SaveStore.new()
var save: Dictionary
var settings: Control
var help_panel: Panel
var start_button: Button
var cast: Control
var motion := true
var _t := 0.0
## Focus order and QA indices: play, garage, endings, help, settings, vehicles.
var menu_buttons: Array[Button] = []
var car_buttons: Array[Button] = []
var car_preview: Sprite2D
var car_name: Label
var vehicle := "roadster"
var footer: Label
var brand_label: Label
var help_title: Label
var help_body: Label
var help_scroll: Control
var help_start: Button
var help_lesson: Button
var help_back: Button
var campaign: Dictionary = {}

func _ready() -> void:
	add_to_group("appearance_views")
	Engine.time_scale = 1.0
	Session.end_standalone()
	save = store.load_data()
	vehicle = Vehicles.sanitize(save["vehicle"])
	campaign=Book.sanitize(Session.campaign_state if not Session.campaign_state.is_empty() else save["campaign"])
	Controls.install(save["settings"]["bindings"], save["settings"]["pad_bindings"], save["settings"]["deadzone"])
	motion = bool(save["settings"]["motion"])
	var ui := CanvasLayer.new()
	add_child(ui)
	brand_label = _label(ui, "FRAGARIA INTERACTIVE", 10)
	brand_label.theme_type_variation="BrandLabel"
	start_button = _button(ui, "Oyna", _start)
	start_button.add_theme_font_size_override("font_size", 18)
	_button(ui, "Garaj", _garage)
	_button(ui, "Bölümler", _endings)
	_button(ui, "?", _show_help).accessibility_name = "Nasıl oynanır"
	_button(ui, "Ayarlar", _show_settings)
	cast=GarageCast.new()
	ui.add_child(cast)
	car_preview = Sprite2D.new()
	ui.add_child(car_preview)
	# The preview itself opens the turnaround gallery; arrows change the car in place.
	var inspect := _button(ui, "", func():get_tree().call_deferred("change_scene_to_file","res://scenes/vehicles.tscn"))
	inspect.flat = true
	inspect.tooltip_text = "Arabayı her açıdan gör"
	inspect.accessibility_name = inspect.tooltip_text
	for step in [-1, 1]:
		var arrow := _button(ui, "<" if step < 0 else ">", _cycle_car.bind(step), false)
		arrow.add_theme_font_size_override("font_size", 20)
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.tooltip_text = "Önceki araba" if step < 0 else "Sonraki araba"
		arrow.accessibility_name = arrow.tooltip_text
		car_buttons.append(arrow)
	car_name = _label(ui, "", 13)
	car_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	car_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	car_name.theme_type_variation="AccentLabel"
	footer = _label(ui, "v%s  ·  Rekor %d" % [str(ProjectSettings.get_setting("application/config/version")),int(save["best_score"])], 10)
	if store.last_error.begins_with("recovered_"):
		footer.text = "İlerleme kurtarma kopyasından geri alındı."
	elif store.last_error not in ["", "missing"]:
		footer.text = "Kayıt okunamadı. Bu oturumda oynayabilirsin."
	_make_help(ui)
	settings = SettingsPanel.new()
	settings.z_index = 20
	settings.changed.connect(func(value: Dictionary): motion = bool(value["motion"]))
	settings.closed.connect(func():
		settings.hide()
		_set_menu_enabled(true)
		start_button.grab_focus())
	settings.data_reset.connect(func():
		Session.next_run_modifiers = []
		get_tree().call_deferred("reload_current_scene"))
	ui.add_child(settings)
	_show_car()
	get_viewport().size_changed.connect(_layout)
	_layout()
	start_button.grab_focus()

func _link_menu_focus() -> void:
	# play ↔ car above, secondary row below; left/right on play change the car.
	var play := menu_buttons[0]
	var inspect := menu_buttons[5]
	var row: Array[Button] = [menu_buttons[1], menu_buttons[2], menu_buttons[3], menu_buttons[4]]
	play.focus_neighbor_top = play.get_path_to(inspect)
	play.focus_neighbor_bottom = play.get_path_to(row[0])
	play.focus_neighbor_left = play.get_path_to(play)
	play.focus_neighbor_right = play.get_path_to(play)
	inspect.focus_neighbor_bottom = inspect.get_path_to(play)
	inspect.focus_neighbor_top = inspect.get_path_to(row[0])
	inspect.focus_neighbor_left = inspect.get_path_to(inspect)
	inspect.focus_neighbor_right = inspect.get_path_to(inspect)
	for i in row.size():
		row[i].focus_neighbor_top = row[i].get_path_to(play)
		row[i].focus_neighbor_bottom = row[i].get_path_to(inspect)
		row[i].focus_neighbor_left = row[i].get_path_to(row[posmod(i-1,row.size())])
		row[i].focus_neighbor_right = row[i].get_path_to(row[(i+1)%row.size()])
	var order: Array[Button] = [play]
	order.append_array(row)
	order.append(inspect)
	for i in order.size():
		order[i].focus_next = order[i].get_path_to(order[(i+1)%order.size()])
		order[i].focus_previous = order[i].get_path_to(order[posmod(i-1,order.size())])

func _label(parent: Node, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.theme = ui_theme
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func _button(parent: Node, text: String, action: Callable, menu := true) -> Button:
	var button := Button.new()
	button.theme = ui_theme
	button.text = text
	UiSkin.style_button(button)
	button.pressed.connect(action)
	parent.add_child(button)
	if menu and parent is CanvasLayer:
		menu_buttons.append(button)
	return button

func _cycle_car(step: int) -> void:
	var ids: Array = Vehicles.IDS
	vehicle = ids[posmod(ids.find(vehicle) + step, ids.size())]
	save = store.load_data()
	save["vehicle"] = vehicle
	if not store.save_data(save):
		footer.text = "Araba seçimi kaydedilemedi; bu oturumda kullanılır."
	_show_car()

func _show_car() -> void:
	Vehicles.configure(car_preview, vehicle, 1.9, true)
	car_name.text = str(Vehicles.ITEMS[vehicle]["name"])
	menu_buttons[5].tooltip_text = car_name.text + " · her açıdan gör"

func _make_help(parent: Node) -> void:
	help_panel = Panel.new()
	help_panel.add_theme_stylebox_override("panel", UiSkin.panel(Color("f4a8c5")))
	parent.add_child(help_panel)
	help_title = _label(help_panel, "Nasıl oynanır", 18)
	help_scroll=Reader.new()
	help_scroll.font_size=13
	help_scroll.clip_contents=true
	help_panel.add_child(help_scroll)
	help_scroll.set_text("Sür: oklar / WASD, kumandada sol çubuk, dokunmatikte joystick.\nAteş: fare sol / Space. Mayın: fare sağ / X.\nArtı onarır, kalkan korur. Kesik çizgiden uzak dur.\nMola: Esc.")
	help_body=help_scroll.content
	help_start = _button(help_panel, "Oyna", _start, false)
	help_lesson = _button(help_panel, "Sürüşü dene", _start_lesson, false)
	help_lesson.tooltip_text="Güvenli yol · Sürüş, ateş ve mayın · Kayıtsız"
	help_back = _button(help_panel, "Geri", _hide_help, false)
	help_panel.hide()

func _show_help() -> void:
	_set_menu_enabled(false)
	help_panel.show()
	help_lesson.grab_focus()

func _start_lesson() -> void:
	if Session.lesson:return
	Session.begin_lesson()
	get_tree().call_deferred("change_scene_to_file","res://scenes/main.tscn")

func _hide_help() -> void:
	help_panel.hide()
	_set_menu_enabled(true)
	start_button.grab_focus()

func _show_settings() -> void:
	_set_menu_enabled(false)
	settings.open()

func _set_menu_enabled(value: bool) -> void:
	for button in menu_buttons + car_buttons:
		button.disabled = not value

func _start() -> void:
	save = store.load_data()
	var garage := Garage.new(DataLoader.load_json(DataLoader.GARAGE_PATH), DataLoader.load_json(DataLoader.BALANCE_PATH))
	save["upgrades"] = garage.apply_upgrade({}, "armor") if save["upgrades"].is_empty() else save["upgrades"]
	Session.story_mode=true
	Session.view_ending=""
	if campaign["phase"]=="continued":
		get_tree().call_deferred("change_scene_to_file","res://scenes/ending.tscn");return
	save["campaign"]=campaign
	Session.campaign_state=campaign.duplicate(true)
	Session.campaign_save_failed=not store.save_data(save)
	Session.next_run_modifiers = []
	get_tree().call_deferred("change_scene_to_file", "res://scenes/journey.tscn")

func _endings() -> void:
	get_tree().call_deferred("change_scene_to_file","res://scenes/endings.tscn")

func _garage() -> void:
	get_tree().call_deferred("change_scene_to_file", "res://scenes/garage.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if settings.visible:
			settings.close()
		elif help_panel.visible:
			_hide_help()
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	Controls.observe(event)
	if help_panel.visible and (event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up")):
		help_scroll.turn(1 if event.is_action_pressed("ui_down") else -1)
		get_viewport().set_input_as_handled()
	elif start_button.has_focus() and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		_cycle_car(-1 if event.is_action_pressed("ui_left") else 1)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if QA.active():
		QA.publish("title",{"vehicles":QA.rect(menu_buttons[5]),"vehicle":vehicle,"car_prev":QA.rect(car_buttons[0]),"car_next":QA.rect(car_buttons[1]),"view":[get_viewport_rect().size.x,get_viewport_rect().size.y],"cast":cast.snapshot() if cast.visible else {},"play":QA.rect(start_button),"garage":QA.rect(menu_buttons[1]),"endings":QA.rect(menu_buttons[2]),"help":QA.rect(menu_buttons[3]),"settings":QA.rect(menu_buttons[4]),"settings_ui":QA.settings(settings),"settings_visible":settings.visible,"help_visible":help_panel.visible,"help_lesson":QA.rect(help_lesson),"help_scroll":QA.rect(help_scroll),"help_content":QA.rect(help_body),"help_scroll_value":help_scroll.page_index,"help_reader":help_scroll.snapshot()})
	var caption := _start_caption()
	start_button.text = caption
	if motion:
		_t += delta
	queue_redraw()

func _start_caption() -> String:
	match campaign["phase"]:
		"continued":return "Finali aç"
		"interlude":return "Devam et · Ara sahne"
	return "Devam et · Etap %d" % [int(campaign["stage"])+1] if campaign["stage"]>0 else "Oyna"

## The car stage: backdrop panel holding the car, its arrows and the cast.
func _stage(view: Vector2) -> Rect2:
	if view.y > view.x:
		var top := 16.0 + _logo_height(view) + 12.0
		return Rect2(16, top, view.x-32, maxf(220, view.y-170-top))
	var offset := (view-Vector2(640,360))/2
	return Rect2(offset+Vector2(366,24), Vector2(258,312))

func _logo_height(view: Vector2) -> float:
	var logo := sheets.texture("assets/ui/logo.png")
	if logo == null: return 48.0
	var width := minf(view.x-32, 320.0)
	return width*logo.get_height()/float(logo.get_width())

func _draw() -> void:
	var view: Vector2=get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO,view),UiSkin.color("background"))
	var stage := _stage(view)
	draw_style_box(UiSkin.panel(Color("9de1c3")),stage)
	var inner:=stage.grow(-2)
	Art.backdrop_cover(self,"garage",Art.texture("garage"),inner)
	draw_rect(inner,Color(0.025,0.045,0.08,0.55))
	# A quiet plate keeps the chosen car and its name readable over the garage art.
	var plate := Rect2(menu_buttons[5].position-Vector2(4,4), Vector2(menu_buttons[5].size.x+8, car_name.position.y+car_name.size.y+6-menu_buttons[5].position.y))
	draw_rect(plate, Color(0.02,0.03,0.06,0.78))
	var logo := sheets.texture("assets/ui/logo.png")
	if logo:
		var portrait := view.y>view.x
		var offset := (view-Vector2(640,360))/2
		var width := minf(view.x-32, 320.0) if portrait else float(logo.get_width())
		var origin := Vector2((view.x-width)/2, 34) if portrait else offset+Vector2(24, 64)
		draw_texture_rect(logo,Rect2(origin,Vector2(width,width*logo.get_height()/float(logo.get_width()))),false)

func _layout() -> void:
	var view: Vector2=get_viewport_rect().size
	var portrait := view.y>view.x
	var action_height:=UiSkin.action_height(view)
	var stage := _stage(view)
	# Car, arrows and name sit in the upper stage; the cast stands on its floor.
	var car_center := Vector2(stage.get_center().x, stage.position.y + minf(stage.size.y*0.34, 110))
	car_preview.position = car_center
	_set_rect(menu_buttons[5], Rect2(car_center-Vector2(80,56), Vector2(160,112)))
	_set_rect(car_buttons[0], Rect2(stage.position.x+8, car_center.y-action_height/2, action_height, action_height))
	_set_rect(car_buttons[1], Rect2(stage.end.x-8-action_height, car_center.y-action_height/2, action_height, action_height))
	_set_rect(car_name, Rect2(stage.position.x+56, car_center.y+58, stage.size.x-112, 22))
	cast.size = Vector2(minf(216, stage.size.x-16), 74)
	cast.position = Vector2(stage.get_center().x-cast.size.x/2, stage.end.y-cast.size.y-6)
	cast._layout()
	if portrait:
		_set_rect(brand_label, Rect2(16,12,view.x-32,18))
		var y := stage.end.y + 14
		var w := view.x-32
		_set_rect(start_button, Rect2(16,y,w,56))
		_row(Rect2(16,y+64,w,action_height))
		_set_rect(footer, Rect2(16,view.y-30,w,20))
		_set_rect(help_panel, Rect2(12,24,view.x-24,view.y-48))
	else:
		var offset := (view-Vector2(640,360))/2
		_set_rect(brand_label, Rect2(offset+Vector2(24,24),Vector2(320,18)))
		_set_rect(start_button, Rect2(offset+Vector2(24,170),Vector2(318,56)))
		_row(Rect2(offset+Vector2(24,236),Vector2(318,action_height)))
		_set_rect(footer, Rect2(offset+Vector2(24,322),Vector2(318,18)))
		_set_rect(help_panel, Rect2(offset+Vector2(96,24),Vector2(448,312)))
	var inner := help_panel.size-Vector2(36,0)
	_set_rect(help_title, Rect2(18,12,inner.x,28))
	_set_rect(help_scroll, Rect2(18,48,inner.x,help_panel.size.y-action_height-68))
	var help_actions: Array[Button]=[help_lesson,help_start,help_back]
	var help_width:=(inner.x-16)/3
	for index in help_actions.size():
		var button:=help_actions[index]
		_set_rect(button,Rect2(18+index*(help_width+8),help_panel.size.y-action_height-14,help_width,action_height))
		var next:=button.get_path_to(help_actions[(index+1)%help_actions.size()])
		var previous:=button.get_path_to(help_actions[posmod(index-1,help_actions.size())])
		button.focus_next=next;button.focus_neighbor_right=next
		button.focus_previous=previous;button.focus_neighbor_left=previous
	_link_menu_focus()
	queue_redraw()

## Garaj · Bölümler · ? · Ayarlar in one row; "?" stays a square.
func _row(rect: Rect2) -> void:
	var gap := 6.0
	var wide := (rect.size.x - rect.size.y - gap*3) / 3.0
	var x := rect.position.x
	for i in [1, 2, 3, 4]:
		var width := rect.size.y if i == 3 else wide
		_set_rect(menu_buttons[i], Rect2(x, rect.position.y, width, rect.size.y))
		x += width + gap

func _set_rect(node: Control,rect: Rect2) -> void:
	node.position=rect.position
	node.size=rect.size
