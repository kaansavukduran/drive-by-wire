extends Node2D
const Vehicles=preload("res://scripts/core/vehicles.gd")
const Store=preload("res://scripts/core/save_store.gd")
const UiSkin=preload("res://scripts/game/ui_skin.gd")
const Controls=preload("res://scripts/game/controls.gd")
const TextFit=preload("res://scripts/game/text_fit.gd")
const QA=preload("res://scripts/game/qa_snapshot.gd")
var store:=Store.new()
var save: Dictionary
var buttons: Array[Button]=[]
var back: Button
var inspect_button: Button
var view_index := -1
const TURNAROUND_CELL := Vector2(176,112)
const VIEW_LABELS := ["Ön", "Sağ yan", "Arka", "Sol yan"]
var title: Label
var description: Label
var status: Label
var panel: Panel
var preview_stage: Panel
var preview: Sprite2D
var selected:="roadster"
func _ready() -> void:
 save=store.load_data();selected=save["vehicle"]
 Controls.install(save["settings"]["bindings"],save["settings"]["pad_bindings"],save["settings"]["deadzone"])
 panel=Panel.new();panel.theme=UiSkin.theme();panel.add_theme_stylebox_override("panel",UiSkin.panel());add_child(panel)
 title=_label("Arabanı seç",20);description=_label("",13);status=_label("",11)
 preview_stage=Panel.new();preview_stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var pad_style:=StyleBoxFlat.new();pad_style.bg_color=Color(0.06,0.08,0.12,0.82);pad_style.border_color=Color("3b4d63");pad_style.set_border_width_all(1);pad_style.set_corner_radius_all(4)
 preview_stage.add_theme_stylebox_override("panel",pad_style);panel.add_child(preview_stage)
 for id in Vehicles.IDS:
  var b:=Button.new();b.text=Vehicles.ITEMS[id]["name"];b.toggle_mode=true;UiSkin.style_button(b)
  b.pressed.connect(func():_select(id));panel.add_child(b);buttons.append(b)
 back=Button.new();back.text="Ana menü · Esc / B";UiSkin.style_button(back);back.pressed.connect(_back);panel.add_child(back)
 preview=Sprite2D.new();panel.add_child(preview)
 inspect_button=Button.new();inspect_button.text="Açıyı değiştir";UiSkin.style_button(inspect_button);panel.add_child(inspect_button)
 inspect_button.pressed.connect(_next_view)
 _refresh();get_viewport().size_changed.connect(_layout);_layout();buttons[Vehicles.IDS.find(selected)].grab_focus()
func _label(text: String,font_size: int) -> Label:
 var l:=Label.new();l.text=text;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",font_size);panel.add_child(l);return l
func _select(id: String) -> void:
 selected=Vehicles.sanitize(id);save["vehicle"]=selected
 var saved:=store.save_data(save)
 _refresh()
 if not saved:status.text="Kayıt yazılamadı. Yeniden seçerek dene."
func _next_view() -> void:
 view_index=-1 if view_index==3 else view_index+1
 _refresh_preview()
func _refresh_preview() -> void:
 Vehicles.configure(preview,selected,1.65,true)
 inspect_button.text="Açıyı değiştir" if view_index<0 else VIEW_LABELS[view_index]+" · Çevir"
 if view_index>=0:
  preview.texture=load("res://assets/art/vehicle_turnarounds.png")
  preview.region_rect=Rect2(Vector2(view_index,Vehicles.index(selected))*TURNAROUND_CELL,TURNAROUND_CELL)
  preview.offset=-TURNAROUND_CELL/2.0
  preview.scale=Vector2.ONE*.74
func _refresh() -> void:
 _refresh_preview()
 description.text=Vehicles.ITEMS[selected]["description"]+"\nSürüş ve silah dengesi tüm araçlarda aynı."
 for i in buttons.size():
  var active: bool = Vehicles.IDS[i]==selected
  buttons[i].set_pressed_no_signal(active)
  buttons[i].tooltip_text="Kayıtlı seçili araç" if active else "Bu aracı seç"
 status.text="Seçili: "+Vehicles.ITEMS[selected]["name"]
func _layout() -> void:
 var v:=get_viewport_rect().size;var p:=v.y>v.x
 panel.position=Vector2(12,12) if p else (v-Vector2(600,336))/2;panel.size=v-Vector2(24,24) if p else Vector2(600,336)
 var w:=panel.size.x;var bottom:=panel.size.y
 title.position=Vector2(12,10);title.size=Vector2(w-24,30)
 preview.position=Vector2(w/2,95) if p else Vector2(140,132)
 preview_stage.position=preview.position-Vector2(75,52);preview_stage.size=Vector2(150,104)
 inspect_button.position=Vector2(preview.position.x-75,154 if p else 198);inspect_button.size=Vector2(150,44)
 description.position=Vector2(12,208) if p else Vector2(268,55);description.size=Vector2(w-24,70) if p else Vector2(312,88)
 for i in buttons.size():
  buttons[i].position=Vector2(12,300+i*52) if p else Vector2(268,132+i*48);buttons[i].size=Vector2(w-24,44) if p else Vector2(312,44)
 status.position=Vector2(12,bottom-82);status.size=Vector2(w-24 if p else 230,28)
 back.position=Vector2(12,bottom-52);back.size=Vector2(w-24,44)
 var actions: Array=buttons+[inspect_button,back]
 for i in actions.size():
  for direction in ["top","left"]: actions[i].set("focus_neighbor_"+direction,actions[i].get_path_to(actions[posmod(i-1,actions.size())]))
  for direction in ["bottom","right"]:actions[i].set("focus_neighbor_"+direction,actions[i].get_path_to(actions[(i+1)%actions.size()]))
func _input(event: InputEvent) -> void:Controls.observe(event)
func _unhandled_input(event: InputEvent) -> void:
 if event.is_action_pressed("ui_cancel"):_back();get_viewport().set_input_as_handled()
func _back() -> void:get_tree().call_deferred("change_scene_to_file","res://scenes/title.tscn")
func _process(_delta: float) -> void:
 if QA.active():QA.publish("vehicles",{"view":[get_viewport_rect().size.x,get_viewport_rect().size.y],"selected":selected,"buttons":buttons.map(func(b):return QA.rect(b)),"back":QA.rect(back),"fits":TextFit.fits(description) and TextFit.fits(status),"status":status.text,"preview":QA.rect(preview_stage),"view_button":QA.rect(inspect_button),"view_index":view_index,"stack_frame":int(preview.region_rect.position.x/preview.region_rect.size.x),"stack_row":int(preview.region_rect.position.y/preview.region_rect.size.y)})
