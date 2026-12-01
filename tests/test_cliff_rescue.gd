extends SceneTree
const H=preload("res://tests/harness.gd")
const Book=preload("res://scripts/core/story_book.gd")
const Cliff=preload("res://scripts/core/cliff_story.gd")
const Session=preload("res://scripts/game/session.gd")
const Store=preload("res://scripts/core/save_store.gd")
const UiSkin=preload("res://scripts/game/ui_skin.gd")
const TextFit=preload("res://scripts/game/text_fit.gd")
const Stacks=preload("res://scripts/game/world_stacks.gd")
const Art=preload("res://scripts/game/visual_art.gd")
var h:=H.new("cliff_rescue")
func _initialize() -> void:call_deferred("run")
func frames() -> void:await process_frame;await process_frame
func run() -> void:
 for step in ["approach","impact","brake"]:
  var safe:=true
  for tick in 101:
   var p:=Cliff.poses(step,Cliff.duration(step)*tick/100.0)
   var aion:=Transform2D(p["aion_angle"],p["aion_car"])
   var kurt:=Transform2D(p["kurt_angle"],p["kurt_car"])
   for anchor in [aion,kurt]:
    var body_box: Rect2=anchor*Rect2(-Cliff.CAR_SIZE*0.5,Cliff.CAR_SIZE)
    if body_box.position.y<p["edge_y"]:safe=false
  h.check("rotated car silhouettes always stay on the solid side of the rim "+step,safe)
 h.check("Aion remains in the car during the stuck-door line",not Cliff.poses("wreck",0)["aion_visible"])
 var before_exit:=Cliff.poses("aion_exit",.65)
 var stepping:=Cliff.poses("aion_exit",.82)
 h.check("door opens before any exterior Aion pose",before_exit["door"]>0.0 and not before_exit["aion_visible"] and stepping["door"]==1.0 and stepping["aion_visible"])
 var last_exit:=Cliff.poses("aion_exit",Cliff.duration("aion_exit"))
 var promise:=Cliff.poses("promise",0)
 h.eq("Aion's foot and facing are continuous into the final dialogue",[last_exit["aion_foot"],last_exit["aion_left"]],[promise["aion_foot"],promise["aion_left"]])
 h.eq("Kurt's foot and facing are continuous into the final dialogue",[last_exit["kurt_foot"],last_exit["kurt_left"]],[promise["kurt_foot"],promise["kurt_left"]])
 for step in ["check","thanks","wreck","aion_exit"]:
  var p:=Cliff.poses(step,0)
  h.check("Kurt looks left at the car door during "+step,p["kurt_left"] and p["aion_car"].x<p["kurt_foot"].x)
 for join in [["approach","impact"],["impact","brake"],["brake","exit"]]:
  var ending:=Cliff.poses(join[0],Cliff.duration(join[0]))
  var opening:=Cliff.poses(join[1],0)
  for key in ["aion_car","kurt_car","aion_angle","kurt_angle"]:
   h.eq("%s/%s joins %s at the same transform"%[join[0],join[1],key],ending[key],opening[key])
 var settle:=Cliff.duration("brake")
 var previous:=Cliff.poses("brake",settle-.01)
 var stopped:=Cliff.poses("brake",settle)
 h.check("both vehicles brake to rest before Kurt begins to walk",Vector2(previous["aion_car"]).distance_to(stopped["aion_car"])<.003 and Vector2(previous["kurt_car"]).distance_to(stopped["kurt_car"])<.003)
 for i in 4:
  var cell:=Art.region("kurt_scene",i);var foot: Array=Art.data()["kurt_scene_feet"][i]
  h.check("registered planted paw is opaque %d"%i,Art.texture("kurt_scene").get_image().get_pixelv(Vector2i(cell.position+Vector2(foot[0],foot[1]))).a>=.94)
 var atlas:=Stacks.texture().get_image()
 var kurt_body:=opaque_points(atlas,"cliff_cars",0)
 for car in 3:
  var aion_body:=opaque_points(atlas,"traffic",car)
  var hit:=Cliff.poses("impact",0,false,car)
  h.check("visible bumper exactly touches chosen car %d"%car,footprint_relation(aion_body,kurt_body,hit)==1)
  var clear_before:=Cliff.poses("approach",Cliff.duration("approach")-.03,false,car)
  h.check("cars remain distinct before touching %d"%car,footprint_relation(aion_body,kurt_body,clear_before)==0)
  var separated:=true
  for time in [.01,.08,.20,.45,.60]:
   var pose:=Cliff.poses("impact",time,false,car)
   separated=separated and footprint_relation(aion_body,kurt_body,pose)!=2
  var brake_pose:=Cliff.poses("brake",.12,false,car)
  h.check("cars never interpenetrate after impact %d"%car,separated and footprint_relation(aion_body,kurt_body,brake_pose)==0)
 var store:=Store.new("user://cliff-test.json");Session.story_mode=true
 for theme in ["dark","light"]:
  for dimensions in [Vector2i(640,360),Vector2i(360,640),Vector2i(320,568),Vector2i(844,390)]:
   UiSkin.configure(theme,"system");root.size=dimensions;root.content_scale_size=dimensions;await frames()
   var s:=Book.defaults();s["stage"]=1;s["phase"]="interlude";Session.campaign_state=s
   var game=load("res://scenes/road_story.tscn").instantiate();root.add_child(game);await frames();game.store=store;game.set_process(false)
   var fit:=true;var clear:=true;var all_words:=true
   for key in Cliff.STEPS:
    game.chapter={"step":key,"reply":"shaken"};game.elapsed=Cliff.duration(key);game._present();await frames()
    var recovered: Array[String]=[]
    for page in game.pages.size():
     game.page=page;game._reflow();recovered.append(game.body.text)
     if not TextFit.fits(game.body) or not TextFit.fits(game.speaker):fit=false
    if " ".join(" ".join(recovered).split(" ",false))!=" ".join(str(Cliff.data()["nodes"][key]["text"]).split(" ",false)):all_words=false
    var actions: Array=[game.skip_button]
    if game.next_button.visible:actions.append(game.next_button)
    for b in actions:
     if b.size.y<44 or not game.panel.get_global_rect().encloses(b.get_global_rect()) or b.get_global_rect().intersects(game.body.get_global_rect()):clear=false
   h.check("cliff dialogue fits %s %s"%[theme,dimensions],fit)
   h.check("all words retained %s %s"%[theme,dimensions],all_words)
   h.check("actions reach without a wheel %s %s"%[theme,dimensions],clear)
   h.check("compact normal panel",game.panel.size.y<=140 if dimensions.y>dimensions.x else game.panel.size.y<=132)
   game.chapter={"step":"check","reply":""};game.elapsed=0;game._present();game._sync_cliff_pose()
   var before: Vector2=game.cliff_kurt.global_position
   var kurt_rect: Rect2=Art.region("kurt_scene",game.cliff_frame)
   var foot: Array=Art.data()["kurt_scene_feet"][game.cliff_frame]
   var kurt_scaled: Vector2=game.cliff_kurt.get_rect().size*game.cliff_kurt.scale
   var mirrored_foot: Vector2=Vector2(1.0-float(foot[0])/kurt_rect.size.x,float(foot[1])/kurt_rect.size.y)*game.cliff_kurt.region_rect.size
   h.check("Kurt faces the car with a grounded mirrored pivot",game.cliff_kurt.flip_h and (mirrored_foot+Vector2(game.cliff_kurt.offset)).length()<.001)
   h.check("actor sprites are scaled to exactly 90 percent inside this scene",is_equal_approx(kurt_scaled.y,54.0) and is_equal_approx(float(game.cliff_aion.get_rect().size.y*game.cliff_aion.scale.y),96*.62*.9))
   game._process(1);h.eq("talking actor never drifts",game.cliff_kurt.global_position,before)
   game._pause(true);var t: float=game.elapsed;game._process(2);h.eq("pause freezes timeline",game.elapsed,t);game._pause(false)
   game.chapter=Cliff.defaults();game._present()
   for beat in 1200:
    if game.chapter["step"]=="complete":break
    if game._cinematic():game._process(1.0/60)
    elif game.next_button.visible:game.next_button.pressed.emit()
   if dimensions==Vector2i(640,360):
    game.chapter={"step":"wreck","reply":""}
    game._present()
    game.skip_button.pressed.emit()
    h.eq("skip all reaches the authored passenger exit",game.chapter["step"],"aion_exit")
    h.check("skipping text leaves the exit animation running",game._cinematic() and not game.panel.visible and not game.completed)
    game._process(1.0)
    h.check("Aion visibly leaves the car during skipped dialogue",game.cliff_pose["aion_visible"] and not game.completed)
    h.check("skip preference and exit checkpoint persist together",store.load_data()["campaign"]["cliff"]["skip_dialogue"] and store.load_data()["campaign"]["cliff"]["step"]=="aion_exit")
    game.chapter["skip_dialogue"]=false
    game._process(2.0)
    while game.chapter["step"]!="complete":game._next()
   h.eq("real scene reaches promise and continued",game.chapter["step"],"complete")
   h.check("commit exactly once",game._commit_completion() and not game._commit_completion())
   var saved: Dictionary=store.load_data()["campaign"]
   h.eq("end marker persists",[saved["stage"],saved["phase"]],[2,"continued"])
   h.eq("cliff checkpoint survives reopen",saved["cliff"]["step"],"complete")
   game.queue_free();await frames()
 UiSkin.configure("dark","system");Session.campaign_state={};Session.story_mode=false;store.clear();quit(h.finish())

func opaque_points(atlas: Image,group: String,index: int) -> PackedVector2Array:
 var source:=Rect2i(Stacks.region(group,index))
 var result:=PackedVector2Array()
 for y in source.size.y:
  for x in source.size.x:
   if atlas.get_pixelv(source.position+Vector2i(x,y)).a>=.94:
    result.append((Vector2(x,y)+Vector2(.5,.5))*Cliff.CAR_SIZE/Vector2(source.size)-Cliff.CAR_SIZE*0.5)
 return result

# Return 0 for separated, 1 for adjacent and 2 for an overlapping opaque sample.
func footprint_relation(aion: PackedVector2Array,kurt: PackedVector2Array,pose: Dictionary) -> int:
 var aion_transform:=Transform2D(pose["aion_angle"],pose["aion_car"])
 var kurt_transform:=Transform2D(pose["kurt_angle"],pose["kurt_car"])
 var occupied: Dictionary={}
 for local in aion:occupied[Vector2i((aion_transform*local*2.0).floor())]=true
 var touching:=false
 for local in kurt:
  var pixel:=Vector2i((kurt_transform*local*2.0).floor())
  if occupied.has(pixel):return 2
  for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   touching=touching or occupied.has(pixel+offset)
 return int(touching)
