extends SceneTree
const Pilot=preload("res://tests/autopilot.gd")
const H=preload("res://tests/harness.gd")
const Store=preload("res://scripts/core/save_store.gd")
const Session=preload("res://scripts/game/session.gd")
const Book=preload("res://scripts/core/story_book.gd")
var h:=H.new("book_flow")
func _initialize() -> void:call_deferred("run")
func frames(n:=3) -> void:
 for i in n:await process_frame
func tap(code: int=JOY_BUTTON_A) -> void:
 var e:=InputEventJoypadButton.new();e.button_index=code;e.pressed=true;Input.parse_input_event(e);Input.flush_buffered_events();await frames(1)
 e=e.duplicate();e.pressed=false;Input.parse_input_event(e);Input.flush_buffered_events();await frames()
func run() -> void:
 Store.new().clear();Session.campaign_state={};change_scene_to_file("res://scenes/title.tscn");await frames();await tap()
 await frames(4)
 h.check("Oyna enters combat without a briefing screen",current_scene.get("boss")!=null)
 for stage in 2:
  h.eq("chapter index follows fixed order",current_scene.campaign["stage"],stage)
  var game:=current_scene
  if not h.check("A enters actual combat for both stages",game.get("boss")!=null):quit(h.finish());return
  game.set_physics_process(false);game.rng.seed=42+stage
  var visible_traffic := {}
  var max_traffic:=0
  for tick in 60*330:
   if game.over:break
   Pilot.drive(game);game._simulate(1.0/60.0)
   game._update_camera(1.0/60.0)
   max_traffic=maxi(max_traffic,game.enemies.filter(func(enemy):return enemy["state"]!="withdraw").size())
   for enemy in game.enemies:
    if game._traffic_is_visible(enemy):visible_traffic[enemy["id"]]=enemy["type"]
  h.check("real authored distance and boss completed",game.over and game.end_result.get("outcome")=="survived" and game.boss.defeated)
  h.eq("authored stage finish reached",game.distance,float([2100,2550][stage]))
  h.eq("every authored supply entry appears before the boss",game.story_schedule.supply_index,game.story_road["supplies"].size())
  h.check("visible traffic fills the planned stage range: %d" % visible_traffic.size(),
   visible_traffic.size()>=[25,31][stage] and visible_traffic.size()<=[35,44][stage])
  h.eq("formations can reach three live attacks without filling all six lanes",max_traffic,3)
  h.check("encounters show all three vehicle types",["rammer","pickup","truck"].all(func(kind):return visible_traffic.values().has(kind)))
  h.eq("checkpoint enters corresponding interlude",[Store.new().load_data()["campaign"]["stage"],Store.new().load_data()["campaign"]["phase"]],[stage,"interlude"])
  h.eq("clear result action","Ara sahneye geç",game.result_buttons[0].text)
  await tap();game=current_scene
  h.eq("interlude number matches combat",game.cliff_scene,stage==1)
  game.set_process(false)
  var seen:=[]
  for beat in 3000:
   var step: String=game.chapter["step"]
   if not step in seen:seen.append(step)
   if step=="complete":break
   if game._cinematic():game._process(1.0/60.0)
   else:await tap()
  h.eq("gamepad advances full interlude",game.chapter["step"],"complete")
  if stage==1:h.check("rescue animation and promise actually reached",seen.has("impact") and seen.has("exit") and seen.has("check") and seen.has("thanks") and seen.has("promise"))
  while game.page+1<game.pages.size():await tap()
  await tap();await frames(4)
 h.eq("end of current content, no third route",current_scene.heading.text,"DEVAM EDECEK")
 h.eq("persisted boundary",[Store.new().load_data()["campaign"]["stage"],Store.new().load_data()["campaign"]["phase"]],[2,"continued"])
 Session.campaign_state={};change_scene_to_file("res://scenes/title.tscn");await frames();await tap()
 h.eq("reopening completed save stays at continued",current_scene.heading.text,"DEVAM EDECEK")
 var saved_final:=Store.new().load_data()
 await tap();await frames(4);h.eq("final replay opens first chapter",current_scene.campaign["stage"],0)
 h.eq("replay opens a full authored stage",current_scene.story_road["finish"],2100)
 h.eq("opening replay leaves final save intact",Store.new().load_data(),saved_final)
 var game:=current_scene;game.set_physics_process(false);game._damage_player(1000);await tap();await frames(4)
 h.eq("failure retries same stage",current_scene.campaign["stage"],0)
 h.eq("failed replay and retry preserve the full save",Store.new().load_data(),saved_final)
 game=current_scene;game.set_physics_process(false);game._end_run("survived")
 h.eq("successful replay preserves the full save",Store.new().load_data(),saved_final)
 game.result_buttons[1].pressed.emit()
 await frames()
 h.eq("return opens chapters with final status",current_scene.campaign["phase"],"continued")
 current_scene.new_story.pressed.emit()
 await frames()
 h.eq("opening the confirmation preserves save",Store.new().load_data(),saved_final)
 current_scene.restart_prompt.canceled.emit()
 current_scene.restart_prompt.hide()
 await frames()
 h.eq("cancelling the confirmation preserves save",Store.new().load_data(),saved_final)
 current_scene.new_story.pressed.emit()
 await frames()
 current_scene.restart_prompt.get_ok_button().pressed.emit()
 await frames(5)
 var fresh:=Store.new().load_data()
 h.eq("confirming new story resets only campaign progress",[fresh["campaign"]["stage"],fresh["campaign"]["score"]],[0,0])
 for key in ["settings","vehicle","best_score","boss_practice"]:
  h.eq("new story retains "+key,fresh[key],saved_final[key])
 Store.new().clear();Session.story_mode=false;Session.campaign_state={};quit(h.finish())
