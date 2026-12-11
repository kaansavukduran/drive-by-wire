extends RefCounted
## Deterministic road encounters; drawing and cosmetic RNG never affect attacks.
const NAMES: Array[String]=["Mühür-01","Yankı-02","Tasnif-13"]
const IDS: Array[String]=["muhur","yanki","tasnif"]
const INTRO: Array[String]=["Geçiş mührü kilitli. Omega-3’ü teslim et, kapı açılsın.","Duyduğun her sesi ben saklıyorum. Bakalım hangisine ateş edeceksin?","Omega-3 bir yol arkadaşı değil, benim silme yetkimdi. Neden sana söylemedi?"]
const PHASE: Array[String]=["İlk mührü kırdın. Şimdi iki namlu yolu tutacak.","Arkana bak. Kaybettiğin sesler hep arkandan gelir.","Yetkisi ne olursa olsun, şimdi neyi seçtiği önemli."]
const VICTORY: Array[String]=["omer: Bu makine kapıyı korumuyordu; kimin geri dönemeyeceğine karar veriyordu. İmza senin eski geçiş kartın.","kurt: Sinyal sustu. Kuzey yolunda köprü görünmüyor. Aion, yavaşla; sana geliyorum.","omega: Evet, o kapıları kapattım. Bunu saklamak seni korumadı. Bundan sonra kalıp hesap vereceğim; beni bağışlamak zorunda değilsin."]
const WARNING_DURATION:=1.05
const RECOVER_DURATION:=1.8
const CAST_RECOIL:=0.24
const ECHO_WARNING:=1.15
const ECHO_RECOIL:=0.34
const ECHO_RECOVER:=2.15
const GROWTH := 1.19
const ART_SIZE := Vector2(100,76)
const REAR_CAMERA_OFFSET := -66.0
const SCALE: Array[float]=[1.35,1.45,1.0]
const BODY: Array[Vector2]=[Vector2(112,76),Vector2(102,86),Vector2(90,60)]
const FRONT_Y:=156.0
const REAR_Y:=379.0
const CORE_REACH:=16.0
const TURN_SPEED:=8.0
var stage:=0
var active:=false
var started:=false
var defeated:=false
var hp:=0.0
var max_hp:=0.0
var position:=Vector2(320,-60)
var clock:=0.0
var phase:=1
var warning_left:=0.0
var cooldown:=1.5
var targets: Array[Vector2]=[]
var casts:=0
var flash:=0.0
var rear:=false
var facing:=0.0 # Clockwise angle from world south, independent of the camera.
var act_state:="idle"
var fire_recoil:=0.0
var phase_burst:=0.0
var messages: Array[String]=[]
var cues: Array[String]=[]
var phase_casts:=0
var positioning_step:=0
var bypass: Array[Vector2]=[]
var state_time:=0.0
var aim_origins: Array[Vector2]=[]
var aim_velocities: Array[Vector2]=[]
var lane_centers: Array[float]=[]

func start(index: int,wide:=false,lane_width:=64.0) -> void:
 lane_centers.clear()
 var lanes:=6 if wide else 3
 for i in lanes:
  lane_centers.append(320.0+(float(i)-float(lanes-1)*.5)*lane_width)
 stage=clampi(index,0,2);active=true;started=true;defeated=false
 max_hp=[380.0,480.0,620.0][stage];hp=max_hp;clock=0;phase=1;cooldown=.45
 warning_left=0;casts=0;phase_casts=0;positioning_step=0;rear=false;facing=0.0;flash=0.0
 act_state="entering";state_time=0.0;fire_recoil=0.0;phase_burst=0.0
 targets.clear();aim_origins.clear();aim_velocities.clear();messages.clear();cues.clear();bypass.clear()
 position=Vector2(320,-70)
 messages.append(IDS[stage]+": "+INTRO[stage])
 cues.append("boss_enter")
func vulnerable() -> bool:
 return active and act_state=="recover" and phase_casts>0
func settled() -> bool:
 return active and act_state not in ["entering","phase_shift"]
func hit(amount: float) -> bool:
 if not vulnerable() or amount<=0:return false
 var floor_hp:=max_hp*.5 if phase==1 else 0.0
 hp=maxf(floor_hp,hp-amount);flash=0.12
 if phase==1 and hp<=floor_hp:
  _begin_phase()
 if hp>0:return false
 active=false;defeated=true;warning_left=0.0;fire_recoil=0.0
 _state("defeated");_clear_aim()
 messages.append(VICTORY[stage]);cues.append("boss_defeat")
 return true
func _begin_phase() -> void:
 phase=2;phase_casts=0;phase_burst=.75;cooldown=.65
 positioning_step=0
 if stage>0:
  var shoulder:=558.0 if lane_centers.size()>3 else 515.0
  bypass.assign([
   Vector2(shoulder-68,FRONT_Y+22),Vector2(shoulder,FRONT_Y+80),
   Vector2(shoulder,REAR_Y-66),Vector2(shoulder-66,REAR_Y-10),
   Vector2(374,REAR_Y+15),Vector2(320,REAR_Y),
  ])
 _clear_aim()
 _state("phase_shift")
 cues.append("boss_phase")
 messages.append(("aion" if stage==2 else IDS[stage])+": "+PHASE[stage])
func rect() -> Rect2:
 return Rect2(position-BODY[stage]*.5,BODY[stage])
func visual_scale() -> float:
 return SCALE[stage] * GROWTH
func visual_rect() -> Rect2:
 var extent := ART_SIZE * visual_scale()
 return Rect2(position - extent * 0.5, extent)
func _rear_echo() -> bool:
 return stage==1 and rear

func _warning_span() -> float:
 return ECHO_WARNING if _rear_echo() else WARNING_DURATION

func warning_progress() -> float:
 return clampf(1.0-warning_left/_warning_span(),0.0,1.0) if warning_left>0.0 else 0.0

func recover_ratio() -> float:
 var duration:=ECHO_RECOVER if _rear_echo() else RECOVER_DURATION
 return clampf(cooldown/duration,0.0,1.0) if vulnerable() else 0.0

func warning_kind() -> String:
 if stage==0:return "boss_lane"
 return "boss_echo" if _rear_echo() else "shot"

func hint() -> String:
 match act_state:
  "entering":return "ÖNDE · YOL KAPANIYOR" if stage==0 else "ÖNDE · SİNYAL YAKLAŞIYOR"
  "phase_shift":return "ARKAYA GEÇİYOR" if not bypass.is_empty() else "ÖNDE · İKİNCİ MÜHÜR"
  "telegraph":
   if _rear_echo():return "ARKANDA · YANKI ATIŞI"
   return "İŞARETLİ ŞERİTTEN ÇIK" if stage==0 else "İŞARETLİ ÇİZGİDEN ÇIK"
  "firing":return "ARKANDA · MAYINA HAZIRLAN" if rear else "ATIŞ · AÇILMASINI BEKLE"
  "recover":return "ÇEKİRDEK AÇIK · "+("MAYIN" if rear else "ATEŞ")
 return "UYARIYI İZLE"

func muzzle(index: int) -> Vector2:
 # Each projected casing registers this world-space socket. The same position
 # starts both the warning and the projectile, independent of camera angle.
 var left: bool=(index==0)!=rear
 var socket:=Vector2(-17.5 if left else 17.5,15.2).rotated(-PI if rear else facing)
 return position+socket*visual_scale()+Vector2(0,-6.5)

func _state(next: String) -> void:
 act_state=next
 state_time=0.0

func _clear_aim() -> void:
 targets.clear()
 aim_origins.clear()
 aim_velocities.clear()

func _position(delta: float) -> bool:
 if not bypass.is_empty():
  if positioning_step<bypass.size():
   var next:=bypass[positioning_step]
   facing=rotate_toward(facing,(next-position).angle()-PI*.5,TURN_SPEED*delta)
   position=position.move_toward(next,255.0*delta)
   if position==next:positioning_step+=1
   return false
  facing=rotate_toward(facing,-PI,TURN_SPEED*delta)
  rear=absf(angle_difference(facing,-PI))<.001
  return rear and phase_burst<=0.0
 var destination:=Vector2(320.0,FRONT_Y)
 position=position.move_toward(destination,175.0*delta)
 return position==destination and phase_burst<=0.0

func _lane_of(x: float) -> int:
 var nearest:=0
 for i in range(1,lane_centers.size()):
  if absf(lane_centers[i]-x)<absf(lane_centers[nearest]-x):
   nearest=i
 return nearest

func _flanking_lanes(lane: int) -> Vector2i:
 var last:=lane_centers.size()-1
 # A lane on the road edge has only one direct neighbor. Leave that lane
 # free by shifting the outer warning inward by two.
 if lane==0:return Vector2i(0,2)
 if lane==last:return Vector2i(last-2,last)
 return Vector2i(lane-1,lane+1)

func _seal_lanes(lane: int) -> Vector2i:
 if phase==2 and phase_casts%2==0:return _flanking_lanes(lane)
 var offset:=-1 if phase_casts%2==0 else 1
 if lane+offset<0 or lane+offset>=lane_centers.size():offset=-offset
 return Vector2i(mini(lane,lane+offset),maxi(lane,lane+offset))

func _aim(player: Vector2) -> void:
 _clear_aim()
 var aim_y:=minf(player.y,REAR_Y-36.0) if rear else maxf(player.y,FRONT_Y+45.0)
 if stage==0:
  var covered:=_seal_lanes(_lane_of(player.x))
  targets.assign([Vector2(lane_centers[covered.x],aim_y),Vector2(lane_centers[covered.y],aim_y)])
 elif _rear_echo() and phase_casts%2==0:
  # The first return pulse brackets the player's previous position. Next
  # time the wider echo covers the neighboring lanes and leaves a clear
  # approach to the center for the mine window.
  var lock:=clampf(player.x,lane_centers.front()+8.0,lane_centers.back()-8.0)
  targets.assign([Vector2(lock-8.0,aim_y),Vector2(lock+8.0,aim_y)])
 elif _rear_echo():
  var covered:=_flanking_lanes(_lane_of(player.x))
  targets.assign([Vector2(lane_centers[covered.x],aim_y),Vector2(lane_centers[covered.y],aim_y)])
 elif stage==1 and phase==1:
  var left: float=lane_centers.front()-10.0
  var right: float=lane_centers.back()+10.0
  var lock:=clampf(player.x,left+34.0,right-34.0)
  targets.assign([Vector2(lock+34.0,aim_y),Vector2(lock-34.0,aim_y)])
 elif lane_centers.size()>3:
  var focus:=clampf(player.x+(-38.0 if phase_casts%2==0 else 38.0),216,424)
  targets.assign([Vector2(focus-64,aim_y),Vector2(focus+64,aim_y)])
 else:
  targets.assign([Vector2(256,aim_y),Vector2(384,aim_y)])
 for i in targets.size():
  var origin:=muzzle(i)
  aim_origins.append(origin)
  aim_velocities.append((targets[i]-origin).normalized()*(155.0+stage*16.0))
 warning_left=_warning_span()
 _state("telegraph")
 cues.append("boss_echo" if _rear_echo() else "boss_warn")

func step(delta: float,player: Vector2) -> Array[Dictionary]:
 var shots: Array[Dictionary]=[]
 if not active:return shots
 clock+=delta;state_time+=delta;flash=maxf(0,flash-delta)
 phase_burst=maxf(0,phase_burst-delta)
 fire_recoil=maxf(0,fire_recoil-delta)
 match act_state:
  "entering","phase_shift":
   if not _position(delta):return shots
   cooldown-=delta
   if cooldown<=0.0:_aim(player)
  "telegraph":
   warning_left=maxf(0,warning_left-delta)
   if warning_left>0:return shots
   for i in targets.size():
    shots.append({"pos":aim_origins[i],"vel":aim_velocities[i],"dmg":8.0+stage*2,"near":false,"passed":false})
   casts+=1;phase_casts+=1;targets.clear()
   fire_recoil=ECHO_RECOIL if _rear_echo() else CAST_RECOIL
   _state("firing");cues.append("boss_fire")
  "firing":
   if fire_recoil<=0.0:
    cooldown=ECHO_RECOVER if _rear_echo() else RECOVER_DURATION
    _state("recover")
    cues.append("boss_open")
  "recover":
   cooldown-=delta
   if cooldown<=0.0:_aim(player)
 return shots

func take_messages() -> Array[String]:
 var output:=messages.duplicate();messages.clear();return output
func take_cues() -> Array[String]:
 var output:=cues.duplicate();cues.clear();return output
func snapshot() -> Dictionary:
 return {"active":active,"started":started,"defeated":defeated,"stage":stage,"name":NAMES[stage],"hp":hp,"max_hp":max_hp,"phase":phase,"position":[position.x,position.y],"rear":rear,"facing":facing,"warning":warning_left,"warning_progress":warning_progress(),"act_state":act_state,"targets":targets.map(func(p):return [p.x,p.y]),"casts":casts,"phase_casts":phase_casts,"vulnerable":vulnerable(),"recover_ratio":recover_ratio(),"warning_kind":warning_kind(),"scale":visual_scale()}
