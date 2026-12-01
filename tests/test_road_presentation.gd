extends SceneTree
const H=preload("res://tests/harness.gd")
const Session=preload("res://scripts/game/session.gd")
const Controls=preload("res://scripts/game/controls.gd")
const Book=preload("res://scripts/core/story_book.gd")
const Biomes=preload("res://scripts/game/road_biomes.gd")
const Store=preload("res://scripts/core/save_store.gd")
const TextFit=preload("res://scripts/game/text_fit.gd")
const Loader=preload("res://scripts/game/loading_screen.gd")
var h:=H.new("road_presentation")
func _initialize() -> void:call_deferred("run")
func frames() -> void:await process_frame;await process_frame
func run() -> void:
 h.check("strawberry is a shipped Godot resource",ResourceLoader.exists(Loader.BRAND_PATH))
 var logo: Texture2D=load(Loader.BRAND_PATH);h.eq("original strawberry dimensions preserved",logo.get_size(),Vector2(1058,1487))
 for stage in 2:
  for distance in [0,179,180,280,399,400]:h.eq("one biome throughout stage %d at %d"%[stage,distance],Biomes.index(stage,distance),[2,3][stage])
 var configurations: Array=[]
 for key in Book.data()["nodes"]:
  var replies: Array=Book.data()["nodes"][key]["responses"]
  h.eq("three actual narrative replies in "+key,replies.size(),3)
  var next_states: Array=[]
  for reply in replies:
   var state:=Book.defaults();state["stage"]=int(key.trim_prefix("chapter_"))-1
   var answered:=Book.answer(state,reply["id"])
   h.eq("reply is really saved",Book.radio_reply(answered)["id"],reply["id"])
   next_states.append(Book.current(Book.choose(answered,"depart")))
  h.check("all replies lead to same driving rules",next_states[0]==next_states[1] and next_states[1]==next_states[2])
 Session.story_mode=false;Session.campaign_state={}
 for view in [Vector2i(640,360),Vector2i(640,480),Vector2i(360,640),Vector2i(360,780),Vector2i(320,568)]:
  root.size=view;root.content_scale_size=view;await frames()
  var game=load("res://scenes/main.tscn").instantiate();root.add_child(game);await frames();game.set_physics_process(false);game.set_process(false)
  game.touch_enabled=true;game._layout();game._update_hud()
  h.eq("only two visible combat action owners",game.touch_by_action.keys().size(),2)
  h.check("fire and mine are the two actions",game.touch_by_action.has("drive_fire") and game.touch_by_action.has("drive_mine"))
  h.check("plain compact health bar replaces panel",not game.ui_panels[0].visible and game.hp_bar.size.y<=12)
  h.check("notifications are bare text",game.toast.get_theme_stylebox("normal") is StyleBoxEmpty and game.story_caption.get_theme_stylebox("normal") is StyleBoxEmpty)
  game._say("omer: Yolu açık tut. Yanındayım.",true);game._update_hud()
  h.check("real character dialogue keeps its panel",game.ui_panels[1].visible and game.bubble.visible)
  game.boss.active=true;game.boss.stage=0;game.boss.hp=200;game.boss.max_hp=200
  for rear_y in [200,390,500]:
   game.boss.rear=rear_y>200;game.boss.position.y=rear_y;game._update_hud();await frames()
   h.check("boss instruction fits without covering radio %s y%d"%[view,rear_y],TextFit.fits(game.story_caption) and not game.story_caption.get_global_rect().intersects(game.ui_panels[1].get_global_rect()))
  if view.y>view.x:
   h.check("mobile metrics clear boss bar",not game.distance_caption.get_global_rect().intersects(game.route_bar.get_global_rect()) and not game.score_label.get_global_rect().intersects(game.distance_caption.get_global_rect()))
  game.boss.active=false
  for action in Controls.RETIRED:
   h.check("removed action has no physical bindings",InputMap.action_get_events(action).is_empty())
   Input.action_press(action);game._direct_action(action)
   h.check("old synthetic hold cannot reactivate ability",not game._held(action))
   Input.action_release(action)
  for kind in ["rammer","pickup"]:
   var spawn: float=game._traffic_spawn_y(kind)
   var visible_top: float=game.world_origin.y+(spawn-54)*game.scale.y
   h.check("entire rear car begins beyond actual viewport %s %s"%[kind,view],visible_top>view.y+50)
   game.enemies.clear();game._add_enemy(kind,1,spawn);game._update_enemies(.1)
   h.eq("distant rear spawn is retained until arrival",game.enemies.size(),1)
   h.check("arrival moves forward continuously",game.enemies[0]["pos"].y<spawn and game.enemies[0]["pos"].y>spawn-60)
   var before: Vector2=game.enemies[0]["pos"];game._layout();h.eq("layout never teleports existing traffic",game.enemies[0]["pos"],before)
  game.enemies.clear();game.distance=0;game.spawn_timer=0;game._spawn(.01)
  h.check("normal real spawner also starts offscreen",game.enemies.size()==1 and absf(game.enemies[0]["pos"].y-game._traffic_spawn_y(game.enemies[0]["type"]))<.01)
  game.motion_enabled=false
  for direction in 4:
   game.road_camera.mode=direction
   game._update_camera(0.0)
   game.car_x=320.0;game.car_y=205.0;game.drive_velocity=Vector2.ZERO
   var start: Vector2=game.to_global(Vector2(game.car_x,game.car_y))
   Input.action_press("drive_right");game._move_player(.1);Input.action_release("drive_right")
   var end: Vector2=game.to_global(Vector2(game.car_x,game.car_y))
   h.check("right input still moves screen right in direction %d at %s"%[direction,view],end.x>start.x+1 and absf(end.y-start.y)<.01)
   h.check("world coordinates stay inside physical lanes at %s"%[view],game.car_x>=235 and game.car_x<=405 and game.car_y>=86 and game.car_y<=318)
   h.check("camera and pause buttons have separate input geometry at %s"%[view],not game.camera_button.get_global_rect().intersects(game.pause_button.get_global_rect()))
  game.queue_free();await frames()
 Session.story_mode=true;Session.campaign_state=Book.choose(Book.defaults(),"depart")
 root.size=Vector2i(320,568);root.content_scale_size=root.size;await frames()
 var wide=load("res://scenes/main.tscn").instantiate();root.add_child(wide);await frames()
 wide.set_physics_process(false);wide.set_process(false);wide.motion_enabled=false
 h.eq("expanded road has six evenly spaced centers",[wide.lane_count,wide._lane_x(0),wide._lane_x(5)],[6,160.0,480.0])
 h.eq("horizontal travel doubles",[wide.drive_bounds.position.x,wide.drive_bounds.end.x],[150.0,490.0])
 for kind in ["rammer","pickup","truck"]:
  h.check("traffic hitbox scales with body "+kind,wide._enemy_half(kind).is_equal_approx(wide.ENEMY_HALF[kind]*.8))
 h.eq("player keeps the physical dimensions",wide._player_rect().size,Vector2(22,52))
 wide.car_y=290
 var visible: Rect2=wide.get_viewport_rect()
 visible=visible.grow_individual(0,-68,0,-120)
 for direction in 4:
  wide.road_camera.mode=direction
  for edge in [150.0,490.0]:
   wide.car_x=edge;wide._update_camera(0)
   var screen: Vector2=wide.to_global(Vector2(edge,wide.car_y))
   h.check("portrait camera keeps outer lane visible in direction %d"%direction,visible.encloses(Rect2(screen,Vector2.ZERO).grow(20.0)),str([edge,screen,visible]))
 wide.car_x=wide._lane_x(3)
 wide._add_enemy("truck",3,wide.car_y,true)
 wide._update_enemies(0.0)
 h.eq("contact sends a scheduled truck out of combat",wide.enemies[0]["state"],"withdraw")
 h.near("smaller truck applies scaled impact damage",wide.max_hp-wide.hp,28.0,.001)
 wide.invulnerable=0
 var after_impact: float=wide.hp
 wide._update_enemies(.01)
 h.eq("overlapping withdrawing traffic cannot drain health again",wide.hp,after_impact)
 for i in 4:wide.arcade.award(40)
 wide._update_hud()
 h.check("arcade multiplier fits narrow score label","×2" in wide.score_label.text and TextFit.fits(wide.score_label))
 wide.queue_free();await frames()
 Controls.install();Session.story_mode=false;quit(h.finish())
