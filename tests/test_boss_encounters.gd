extends SceneTree
const H=preload("res://tests/harness.gd")
const Pilot=preload("res://tests/autopilot.gd")
const Stacks=preload("res://scripts/game/world_stacks.gd")
const BossArt=preload("res://scripts/game/robot_art.gd")
const Boss=preload("res://scripts/core/boss_encounter.gd")
const Biomes=preload("res://scripts/game/road_biomes.gd")
const Session=preload("res://scripts/game/session.gd")
const Book=preload("res://scripts/core/story_book.gd")
const Store=preload("res://scripts/core/save_store.gd")
var h=H.new("boss_encounters")
func _initialize() -> void:call_deferred("run")
func run() -> void:
 _check_patterns()
 for stage in 3:
  var b=Boss.new();b.start(stage)
  var legacy_sizes := [Vector2(135,102.6),Vector2(145,110.2),Vector2(100,76)]
  h.check("boss art is exactly 19 percent wider and taller without moving its pivot", b.visual_rect().size.is_equal_approx(legacy_sizes[stage]*1.19) and b.visual_rect().get_center().is_equal_approx(b.position))
  for group in ["boss","boss_rear"]:
   var atlas_frame := Stacks.region(group,stage*7+2)
   h.check("each attack direction has a twofold density stack",atlas_frame.size.distance_to(b.visual_rect().size*2.0)<1.5)
  h.check("boss enters from outside road without a projectile",b.step(.1,Vector2(320,290)).is_empty() and b.position.y<0)
  for tick in 300:
   b.step(1.0/60,Vector2(320,290))
   if b.warning_left>0:break
  h.check("each robot warns before its first shot",b.warning_left>0 and b.casts==0 and not b.targets.is_empty())
  h.check("wind-up armor takes no damage",not b.hit(10000) and b.hp==b.max_hp)
  var locked=b.targets.duplicate();b.step(.2,Vector2(235,200))
  h.eq("warning target stays locked when player moves",b.targets,locked)
  var shots: Array=[]
  for tick in 90:shots.append_array(b.step(1.0/60,Vector2(235,200)))
  h.check("warning produces real moving damaging shots",shots.size()>0 and shots[0]["vel"].length()>0 and shots[0]["dmg"]>0)
  h.check("warning origins match actual muzzle sockets",shots[0]["pos"]==b.muzzle(0) and shots[1]["pos"]==b.muzzle(1))
  h.check("the exposed core stays below the front warning zone",b.position.y-Boss.CORE_REACH>=118)
  Pilot.open_core(b);b.hit(b.max_hp/2);b.step(.01,Vector2(320,290))
  h.eq("half health starts a second phase",b.phase,2)
  h.check("damage leaves pivot and collision aligned",b.rect().get_center()==b.position)
  for tick in 1200:b.step(1.0/60,Vector2(320,290))
  h.check("all robots cast several attacks",b.casts>=3)
  Pilot.open_core(b)
  h.check("an actual phase 2 cast is required before the core opens",b.phase_casts>=1 and b.casts>=2)
  h.check("phase 2 direction is front for Mühür and rear for Yankı",b.rear==(stage>0))
  h.check("lane salvo leaves the center line open from both muzzles",b.aim_origins[0].x<300 and b.aim_origins[1].x>340)
  h.check("killing the boss yields victory exactly once",b.hit(10000) and not b.hit(10000) and b.defeated and not b.active)
  h.check("defeated robot cannot keep firing",b.step(5,Vector2.ZERO).is_empty())
  h.eq("stage biome before old threshold",Biomes.index(stage,179),[2,3,4][stage])
  h.eq("stage biome never changes at old threshold",Biomes.index(stage,180),Biomes.index(stage,0))
 root.size=Vector2i(640,360);root.content_scale_size=Vector2i(640,360);await process_frame;await process_frame
 Session.story_mode=true;Session.campaign_state=Book.choose(Book.defaults(),"depart")
 var game=load("res://scenes/main.tscn").instantiate();root.add_child(game);await process_frame
 game.set_physics_process(false);game.set_process(false);game.store=Store.new("user://boss-fixture.json")
 game.touch_enabled=true;game._layout();game._notice("ROBOT SALDIRISI\nMühür-01");game._process(.01)
 var sample=Boss.new();sample.start(0);sample.position=Vector2(320,150)
 var rendered=Rect2(game.to_global(sample.rect().position),sample.rect().size*game.scale)
 h.check("touch landscape feedback clears front robot and steering hint",not rendered.intersects(game.toast.get_global_rect()) and not rendered.intersects(game.story_caption.get_global_rect()))
 var finish:=float(Book.road(Session.campaign_state)["finish"])
 game.distance=float(Book.road(Session.campaign_state)["boss_at"])-.1;game._simulate(.02)
 h.check("real story reaches an actual boss",game.boss.active and game.boss.started)
 game.distance=finish-.11;game._simulate(.02)
 h.check("driving past encounter cannot skip boss",not game.over and game.distance<finish)
 game.boss.position=Vector2(320,Boss.FRONT_Y)
 game.boss.act_state="telegraph"
 var armored_hp: float=game.boss.hp
 game.bullets=[{"pos":game.boss.position,"vel":Vector2.ZERO}];game._update_bullets(.01)
 h.check("closed armor deflects shots with distinct feedback",game.boss.hp==armored_hp and game.effects[-1]["kind"]=="armor_spark" and game.bullets.is_empty())
 Pilot.open_core(game.boss)
 var hp_before: float=game.boss.hp
 game.bullets=[{"pos":game.boss.position+Vector2(0,2),"vel":Vector2.UP}];game._update_bullets(.01)
 h.check("front projectile collides with robot and deals configured damage",game.boss.hp<hp_before and game.bullets.is_empty())
 game.car_y=318;game.boss.position=Vector2(game.car_x,430);hp_before=game.boss.hp
 game._execute({"intent":"drop_mine"})
 h.check("real mine leaves rear muzzle with its arming delay",game.mines.size()==1 and game.mines[0]["pos"].y>game.car_y and game.mines[0]["arm"]>0)
 for tick in 90:game._update_mines(1.0/60)
 h.check("rear mine arms in flight and hits robot even at rear movement bound",game.boss.hp<hp_before and game.mines.is_empty())
 game.boss.position=Vector2(game.car_x,game.car_y+56);hp_before=game.boss.hp
 game._direct_action("drive_comfort")
 h.check("retired support leaves robot hp and position unchanged",game.boss.hp==hp_before and game.boss.position==Vector2(game.car_x,game.car_y+56))
 var clock: float=game.boss.clock;game._set_paused(true);game._simulate(1)
 h.eq("pause freezes boss windup and movement",game.boss.clock,clock)
 game._set_paused(false);game._hurt_boss(10000)
 Pilot.open_core(game.boss);game._hurt_boss(10000)
 game.distance=finish-.11
 for tick in 43:game._simulate(1.0/60)
 h.check("only victory opens the normal chapter completion",game.boss.defeated and game.over and game.end_result["outcome"]=="survived")
 h.eq("victory pose never advances the story odometer past the stage limit",game.distance,finish)
 root.size=Vector2i(360,640);root.content_scale_size=root.size;await process_frame;await process_frame
 game.over=false;game._set_paused(false);game.boss.start(1,true);game.boss.position=Vector2(320,Boss.FRONT_Y)
 game.rear_framing_y=42.0;game.road_camera.mode=0;game.motion_enabled=false;game._update_camera(0.0)
 game._say("yanki: Çekirdek kilitli.",true)
 game._update_hud()
 h.check("portrait combat clears the view while preserving the complete journal line",not game.bubble.visible and game.journey.log_lines.has("Yankı-02: Çekirdek kilitli."))
 var core_top: Vector2=game.to_global(game.boss.position-Vector2(0,Boss.CORE_REACH))
 h.check("the front core clears the portrait radio at combat framing",core_top.y>game.ui_panels[1].get_global_rect().end.y)
 game.boss.act_state="phase_shift"
 game.boss.position=Vector2(558,303)
 game.car_x=162.0
 game.car_y=300.0
 var viewport: Vector2=game.get_viewport_rect().size
 for heading in 4:
  game.road_camera.mode=heading
  game._update_camera(1.0)
  var center: Vector2=game.to_global(game.boss.position)
  var extent: Vector2=Vector2(79,87)*game.scale.x
  var safe:=Rect2(11,139,viewport.x-22,viewport.y-290)
  h.check("portrait shoulder turn keeps the boss clear of edges and controls in view %d" % heading,safe.encloses(Rect2(center-extent,extent*2)))
 h.eq("camera framing leaves both physical actors in place",[game.boss.position,Vector2(game.car_x,game.car_y)],[Vector2(558,303),Vector2(162,300)])
 game.store.clear();game.queue_free();await process_frame
 Session.story_mode=false;Session.campaign_state={}
 quit(h.finish())


func _check_patterns() -> void:
 for wide in [false,true]:
  var seal:=Boss.new()
  seal.start(0,wide,64.0)
  seal.position=Vector2(320,Boss.FRONT_Y)
  for cycle in 2:
   seal.phase=cycle+1
   for cast in 2:
    seal.phase_casts=cast
    for center in seal.lane_centers:
     seal._aim(Vector2(center,290))
     var blocked: Array[float]=[]
     for point in seal.targets:blocked.append(point.x)
     h.check("front seal %s phase %d locks two reachable lanes and leaves an escape"%[wide,cycle+1],
      blocked.size()==2 and blocked[0]!=blocked[1] and blocked.all(func(x):return x in seal.lane_centers) and blocked.size()<seal.lane_centers.size())
     h.check("front suppression fires along the road ahead of its mounts",seal.aim_velocities.all(func(v):return v.y>0.0))
  seal._aim(Vector2(320,86))
  h.check("passing to the far side does not reverse the seal guns",seal.targets[0].y>=Boss.FRONT_Y+45.0 and seal.aim_velocities[0].y>0.0)
  h.check("seal HUD describes the visible lane warning",seal.warning_kind()=="boss_lane" and "ŞERİTTEN" in seal.hint())
 var echo:=Boss.new()
 echo.start(1,true,64.0)
 h.eq("entry cue happens when the robot enters the world",echo.take_cues(),["boss_enter"])
 Pilot.open_core(echo)
 var midpoint:=echo.position
 echo.hit(echo.max_hp*.5)
 h.check("phase shift closes the core without flipping the parked chassis",echo.take_cues().count("boss_phase")==1 and not echo.vulnerable() and not echo.rear and echo.position==midpoint and is_zero_approx(echo.facing))
 var headings: Dictionary={}
 var elapsed:=0.0
 for tick in 330:
  echo.step(1.0/60.0,Vector2(320,290))
  headings[BossArt.direction(echo.facing,0.0)]=true
  elapsed+=1.0/60.0
  if echo.act_state=="telegraph":break
 h.check("transition visibly steers through side and diagonal headings",headings.size()>=5)
 h.check("first rear shot is prepared only after the turn and faster than the old bypass",echo.rear and echo.position==Vector2(320,Boss.REAR_Y) and absf(angle_difference(echo.facing,PI))<.001 and elapsed<4.0)
 h.check("rear echo has a recognizable first warning",echo.warning_kind()=="boss_echo" and echo.take_cues().count("boss_echo")==1 and echo.targets.size()==2)
 var locked:=echo.targets.duplicate()
 var sockets:=echo.aim_origins.duplicate()
 var from_rear:=echo.step(Boss.ECHO_WARNING+.01,Vector2(460,250))
 h.check("rear bolts begin at the locked sockets and travel toward the prior target",from_rear.size()==2 and from_rear[0]["pos"]==sockets[0] and from_rear[1]["pos"]==sockets[1] and from_rear[0]["vel"].normalized().is_equal_approx((locked[0]-sockets[0]).normalized()) and from_rear[0]["vel"].y<0.0)
 h.check("the rear core stays closed through shot release",not echo.vulnerable())
 echo.step(Boss.ECHO_RECOIL-.02,Vector2(320,290))
 h.check("the rear core stays closed through recoil",not echo.vulnerable())
 echo.step(.03,Vector2(320,290))
 h.check("mine window opens after the rear recoil with a distinct cue",echo.vulnerable() and "MAYIN" in echo.hint() and echo.take_cues().count("boss_open")==1 and is_equal_approx(echo.recover_ratio(),1.0))
 echo.step(Boss.ECHO_RECOVER-.01,Vector2(320,290))
 h.check("mine window exposes a live timer while open",echo.vulnerable() and echo.recover_ratio()>0.0 and echo.recover_ratio()<.05)
 echo.step(.02,Vector2(320,290))
 h.check("the second rear volley locks a broader echo and closes the mine window",not echo.vulnerable() and echo.targets.size()==2 and echo.targets[0].distance_to(echo.targets[1])>locked[0].distance_to(locked[1]))
