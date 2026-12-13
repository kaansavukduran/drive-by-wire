extends Node
## Chapter overview and honest end-of-current-content marker, not an ending gallery.
const Book=preload("res://scripts/core/story_book.gd")
const Boss=preload("res://scripts/core/boss_encounter.gd")
const Session=preload("res://scripts/game/session.gd")
const Store=preload("res://scripts/core/save_store.gd")
const UiSkin=preload("res://scripts/game/ui_skin.gd")
const Controls=preload("res://scripts/game/controls.gd")
const QA=preload("res://scripts/game/qa_snapshot.gd")
const Reader=preload("res://scripts/game/text_reader.gd")
@export var gallery:=false
var panel: Panel
var reader: Control
var heading: Label
var status: Label
var primary: Button
var gallery_button: Button
var back: Button
var new_story: Button
var restart_prompt: ConfirmationDialog
var leaving := false
var campaign: Dictionary
var ending_buttons: Array[Button]=[] # Kept empty: no invented/unlockable endings.
var practice_buttons: Array[Button]=[]
var scene_buttons: Array[Button]=[]
var chapter_summaries: Array[Label]=[]
var accept_input_at := 0
func _ready() -> void:
 Engine.time_scale=1
 Session.end_standalone()
 if not gallery and Session.arriving_from_final_interlude:
  accept_input_at=Time.get_ticks_msec()+350
 Session.arriving_from_final_interlude=false
 var save: Dictionary=Store.new().load_data()
 campaign=Book.sanitize(Session.campaign_state if not Session.campaign_state.is_empty() else save["campaign"])
 Controls.install(save["settings"]["bindings"],save["settings"]["pad_bindings"],save["settings"]["deadzone"])
 panel=Panel.new();panel.theme=UiSkin.theme();panel.add_theme_stylebox_override("panel",UiSkin.panel());add_child(panel)
 heading=_label("BÖLÜMLER" if gallery else "DEVAM EDECEK",18)
 heading.theme_type_variation="BrandLabel"
 if gallery:
  var summaries := ["1. etap · Son geçiş\nMühür-01’i durdur, Emre ve Eren ile buluş.", "2. etap · Kırık hat\nYankı-02’yi durdur, Kurt ile uçurumdan uzaklaş."]
  for i in Book.AVAILABLE:
   chapter_summaries.append(_label(summaries[i],13))
   var unlocked:=Store.boss_practice_unlocked(save,i)
   var button:=_button("%s · %s" % [Boss.NAMES[i],"Antrenman" if unlocked else "Ulaşınca açılır"],_practice.bind(i))
   button.disabled=not unlocked
   practice_buttons.append(button)
   var watch:=_button("Sahneyi izle",_watch.bind(i))
   watch.visible=i<int(campaign["stage"])
   if watch.visible:button.text="Antrenman"
   scene_buttons.append(watch)
 else:
  reader=Reader.new();panel.add_child(reader)
  var reached: bool=campaign["phase"]=="continued"
  heading.text="DEVAM EDECEK" if reached else "HİKÂYE DEVAM EDİYOR"
  reader.set_text("Kurt: “Merak etme, sana yeni bir araba getireceğim.”\n\nAion anahtarı cebine koydu. Bu kez yolun sonuna tek başına gelmemişti.\n\n2. etap ve 2. ara sahne tamamlandı. Hikâye burada şimdilik duruyor.\n3–13. etaplar gelecek bölümlerdir; bu sürümde oynanamaz." if reached else "Bu sürüm iki etap ve iki ara sahne içeriyor. Hikâyeye kaldığın yerden devam edebilirsin.")
 var caption: String="Kayıt bu cihazda."
 if Session.campaign_save_failed:caption="Kayıt yazılamadı; ilerleme bu oturumda."
 elif gallery:caption="Etap %d / %d · Tekrar ve antrenman hikâyeyi etkilemez." % [int(campaign["stage"]),Book.AVAILABLE]
 status=_label(caption,10)
 primary=_button("Hikâyeye dön" if gallery else "1. etabı tekrar oyna",_continue if gallery else _replay)
 gallery_button=_button("1. etabı tekrar oyna" if gallery else "Bölümler",func():
  if not gallery:get_tree().call_deferred("change_scene_to_file","res://scenes/endings.tscn")
  else:_replay())
 back=_button("Ana menü",_back)
 if gallery and (int(campaign["stage"])>0 or campaign["phase"]=="interlude" or int(campaign["failures"])>0):
  restart_prompt=ConfirmationDialog.new()
  UiSkin.prepare_confirmation(restart_prompt)
  restart_prompt.title="Yeni hikâye"
  restart_prompt.dialog_text="Hikâye ilerlemesi ve hikâye puanı sıfırlanacak. Araç, rekor, ayarlar ve açılmış antrenmanlar korunacak."
  restart_prompt.ok_button_text="Yeni hikâyeye başla"
  restart_prompt.cancel_button_text="Vazgeç"
  restart_prompt.confirmed.connect(_start_new_story)
  restart_prompt.canceled.connect(func():new_story.grab_focus())
  add_child(restart_prompt)
  new_story=_button("Yeni hikâye",func():restart_prompt.popup_centered(Vector2i(288,160)))
 get_viewport().size_changed.connect(_layout);_layout();primary.grab_focus()
func _label(text: String,font_size: int) -> Label:
 var l:=Label.new();l.clip_text=true;l.text=text;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",font_size);panel.add_child(l);return l
func _button(text: String,action: Callable) -> Button:
 var b:=Button.new();b.text=text;b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;UiSkin.style_button(b);b.pressed.connect(action);panel.add_child(b);return b
func _layout() -> void:
 var view:=get_viewport().get_visible_rect().size
 var size:=Vector2(minf(view.x-16,540),minf(view.y-16,400));panel.position=(view-size)/2;panel.size=size
 heading.position=Vector2(12,8);heading.size=Vector2(size.x-24,28)
 var portrait:=view.y>view.x
 var button_height:=UiSkin.action_height(view)
 var footer_y:=size.y-2.0*(button_height+8)
 if is_instance_valid(reader):
  reader.position=Vector2(12,42);reader.size=Vector2(size.x-24,footer_y-84);reader.reflow()
 status.position=Vector2(12,footer_y-38);status.size=Vector2(size.x-24,34)
 var pair_width: float=(size.x-32)*.5
 for i in chapter_summaries.size():
  var origin:=Vector2(12,40+i*104) if portrait else Vector2(12+i*(pair_width+8),54)
  var width:=size.x-24 if portrait else pair_width
  var summary_height:=50.0 if portrait else 64.0
  chapter_summaries[i].position=origin;chapter_summaries[i].size=Vector2(width,summary_height)
  practice_buttons[i].position=origin+Vector2(0,summary_height)
  var split: bool=scene_buttons[i].visible
  var cell_width: float=(width-6.0)*.5 if split else width
  practice_buttons[i].size=Vector2(cell_width,button_height)
  if split:
   scene_buttons[i].size=Vector2(cell_width,button_height)
   scene_buttons[i].position=practice_buttons[i].position+Vector2(cell_width+6,0)
 primary.position=Vector2(12,footer_y);primary.size=Vector2(size.x-24,button_height)
 var footer_actions: Array[Button]=[gallery_button,back]
 if is_instance_valid(new_story):footer_actions.insert(1,new_story)
 var action_width:=(size.x-24-8*(footer_actions.size()-1))/footer_actions.size()
 for i in footer_actions.size():
  footer_actions[i].position=Vector2(12+i*(action_width+8),footer_y+button_height+8)
  footer_actions[i].size=Vector2(action_width,button_height)
 var actions: Array=[primary]
 for i in practice_buttons.size():
  if not practice_buttons[i].disabled:actions.append(practice_buttons[i])
  if scene_buttons[i].visible:actions.append(scene_buttons[i])
 actions.append_array(footer_actions)
 for i in actions.size():
  for direction in ["bottom","right"]:actions[i].set("focus_neighbor_"+direction,actions[i].get_path_to(actions[(i+1)%actions.size()]))
  for direction in ["top","left"]:actions[i].set("focus_neighbor_"+direction,actions[i].get_path_to(actions[posmod(i-1,actions.size())]))
  actions[i].focus_next=actions[i].get_path_to(actions[(i+1)%actions.size()])
  actions[i].focus_previous=actions[i].get_path_to(actions[posmod(i-1,actions.size())])
func _watch(stage: int) -> void:
 if leaving or stage<0 or stage>=int(campaign["stage"]):return
 leaving=true
 Session.replay_interlude=stage
 get_tree().call_deferred("change_scene_to_file","res://scenes/road_story.tscn")
func _practice(stage: int) -> void:
 if Session.practice_boss>=0 or not Store.boss_practice_unlocked(Store.new().load_data(),stage):return
 Session.begin_practice(stage)
 get_tree().call_deferred("change_scene_to_file","res://scenes/main.tscn")
func _continue() -> void:
 Session.story_mode=true;Session.campaign_state=campaign.duplicate(true)
 get_tree().call_deferred("change_scene_to_file",Session.play_scene() if campaign["phase"] in ["interlude","continued"] else "res://scenes/journey.tscn")
func _replay() -> void:
 if Session.replay_stage>=0:return
 Session.begin_replay(0)
 get_tree().call_deferred("change_scene_to_file","res://scenes/main.tscn")
func _start_new_story() -> void:
 if leaving:return
 var store:=Store.new()
 var save:=store.load_data()
 var previous: Dictionary=save["campaign"]
 var fresh:=Book.defaults(previous["unlocked"])
 fresh["legacy"]=previous["legacy"].duplicate(true)
 save["campaign"]=fresh
 if not store.save_data(save):
  status.text="Kayıt yazılamadı. Mevcut hikâye açık."
  new_story.grab_focus()
  return
 leaving=true
 Session.campaign_state=fresh
 Session.campaign_save_failed=false
 Session.story_mode=true
 get_tree().call_deferred("change_scene_to_file","res://scenes/journey.tscn")
func _back() -> void:get_tree().call_deferred("change_scene_to_file","res://scenes/title.tscn")
func _input(event: InputEvent) -> void:
 Controls.observe(event)
 if Time.get_ticks_msec()<accept_input_at:
  if event is InputEventScreenTouch or event is InputEventMouseButton or event.is_action("ui_accept") or event.is_action("ui_cancel"):
   get_viewport().set_input_as_handled()
   return
 if is_instance_valid(restart_prompt) and restart_prompt.visible:return
 if event.is_action_pressed("ui_cancel"):_back();get_viewport().set_input_as_handled()
func _process(_delta: float) -> void:
 if QA.active():
  var practice:=practice_buttons.map(func(button: Button):return {"rect":QA.rect(button),"unlocked":not button.disabled})
  QA.publish("endings" if gallery else "ending",{"view":[get_viewport().get_visible_rect().size.x,get_viewport().get_visible_rect().size.y],"panel":QA.rect(panel),"title":heading.text,"primary":QA.rect(primary),"back":QA.rect(back),"overview":QA.rect(gallery_button),"unlocked":campaign["unlocked"],"entries":[],"replays":scene_buttons.map(func(b: Button):return QA.rect(b) if b.visible else []),"practice":practice,"chapters":chapter_summaries.map(func(label):return {"rect":QA.rect(label),"text":label.text}),"reader":reader.snapshot() if is_instance_valid(reader) else {},"stage":campaign["stage"],"phase":campaign["phase"],"scrollbars":0})
