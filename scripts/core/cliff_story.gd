extends RefCounted
## One authored rescue; timeline positions are deterministic, not gameplay physics.
const PATH="res://data/cliff_story.json"
const STEPS=["approach","impact","brake","exit","check","thanks","wreck","aion_exit","promise","complete"]
static var _data: Dictionary={}
static func data() -> Dictionary:
 if _data.is_empty():_data=JSON.parse_string(FileAccess.get_file_as_string(PATH))
 return _data
static func defaults() -> Dictionary:return {"step":"approach","reply":"","skip_dialogue":false}
static func sanitize(raw: Variant) -> Dictionary:
 var out:=defaults()
 if raw is Dictionary:
  out["skip_dialogue"]=raw.get("skip_dialogue",false)==true
  if raw.get("step") in STEPS:out["step"]=raw["step"]
  if raw.get("reply") in ["shaken","joke"]:out["reply"]=raw["reply"]
 return out
static func advance(raw: Dictionary) -> Dictionary:
 var out:=sanitize(raw);out["step"]=STEPS[mini(STEPS.find(out["step"])+1,STEPS.size()-1)];return out
static func choose(raw: Dictionary,id: String) -> Dictionary:
 var out:=sanitize(raw)
 if out["step"]=="check" and id in ["shaken","joke"]:out["reply"]=id;out["step"]="thanks"
 return out
static func duration(step: String) -> float:return float(data()["nodes"][step].get("duration",0))
# Centers and foot anchors are in the backdrop's 640 × 360 world. The collision
# offsets were registered at the first opaque bumper/door contact for each car.
const RIM_Y := 108.0
const CAR_SIZE := Vector2(48, 74)
const ACTOR_SCALE := 0.90
const CONTACT_GAP := [47.0, 48.0, 46.5]
const CONTACT_SIDE := [Vector2(-15.0, 7.75), Vector2(-15.5, 6.75), Vector2(-14.5, 7.75)]
const HIT_CENTER := Vector2(318, 168)
const AION_APPROACH := Vector2(318, 250)
const IMPACT_TRAVEL := Vector2(44, -8.2)
const STOP_TRAVEL := Vector2(30, 0)
const AION_STOP := HIT_CENTER + IMPACT_TRAVEL + STOP_TRAVEL
const KURT_IMPACT_TRAVEL := Vector2(24, 0)
const KURT_STOP_TRAVEL := Vector2(12, 0)
const KURT_DRIVER_DOOR := Vector2(-4, 20)
const PASSENGER_HINGE := Vector2(15, -10)
const PASSENGER_THRESHOLD := Vector2(16, 22)
const KURT_DOOR_FOOT := Vector2(438, 177)
const KURT_HELP_FOOT := Vector2(454, 181)
const AION_SAFE_FOOT := Vector2(467, 226)
const AION_EXIT_AT := 0.32

# With linear braking, half of the starting speed remains as average speed.
# The impact curve ends at that starting brake speed to keep the join smooth.
static func _impact_offset(travel: Vector2, stop: Vector2, t: float) -> Vector2:
 var brake_start := stop * (2.0 * duration("impact") / duration("brake"))
 return (travel * 2.0 - brake_start) * t + (brake_start - travel) * t * t


static func poses(step: String,time: float,reduced: bool=false,vehicle: int=0) -> Dictionary:
 vehicle = clampi(vehicle,0,CONTACT_GAP.size()-1)
 var t := clampf(time / maxf(.01, duration(step)), 0, 1)
 var kurt_hit := HIT_CENTER - Vector2(CONTACT_GAP[vehicle], 0)
 var kurt_stop := kurt_hit + KURT_IMPACT_TRAVEL + KURT_STOP_TRAVEL
 var aion_car := AION_STOP
 var kurt_car := kurt_stop
 var aion_angle := deg_to_rad(8.0)
 var kurt_angle := PI/2 + deg_to_rad(3.0)
 var kurt_foot := KURT_DOOR_FOOT
 var aion_foot := AION_SAFE_FOOT
 var actors := step in ["exit","check","thanks","wreck","aion_exit","promise","complete"]
 var aion_visible := step in ["promise","complete"] or (step == "aion_exit" and t >= AION_EXIT_AT)
 var kurt_left := true
 var aion_left := step in ["promise","complete"]
 var door := 0.0
 var stride := 3
 var settled := step not in ["approach","impact","brake"]
 match step:
  "approach":
   aion_car = AION_APPROACH.lerp(HIT_CENTER, t)
   kurt_car = Vector2(76, HIT_CENTER.y).lerp(kurt_hit, .35*t + .65*t*t)
   aion_angle = 0.0
   kurt_angle = PI/2
  "impact":
   aion_car = HIT_CENTER + _impact_offset(IMPACT_TRAVEL, STOP_TRAVEL, t)
   kurt_car = kurt_hit + _impact_offset(KURT_IMPACT_TRAVEL, KURT_STOP_TRAVEL, t)
   aion_angle = deg_to_rad(12.0) * smoothstep(0.0,1.0,t)
   kurt_angle = PI/2 + deg_to_rad(7.0) * smoothstep(0.0,1.0,t)
  "brake":
   var braking := 1.0 - (1.0 - t) * (1.0 - t)
   aion_car = HIT_CENTER + IMPACT_TRAVEL + STOP_TRAVEL * braking
   kurt_car = kurt_hit + KURT_IMPACT_TRAVEL + KURT_STOP_TRAVEL * braking
   aion_angle = deg_to_rad(lerpf(12.0,8.0,smoothstep(0.0,1.0,t)))
   kurt_angle = PI/2 + deg_to_rad(lerpf(7.0,3.0,smoothstep(0.0,1.0,t)))
   settled = t >= .96
  "exit":
   actors = t >= .16
   var walk := smoothstep(.16,.97,t)
   kurt_foot = (kurt_stop + KURT_DRIVER_DOOR).lerp(KURT_DOOR_FOOT,walk)
   kurt_foot.y += sin(walk * PI) * 56.0
   kurt_left = walk >= .95
   stride = int(walk*12.0) % 2 if not reduced and not kurt_left else 3
  "check","thanks","wreck":
   stride = 3
  "aion_exit":
   door = smoothstep(.03,.29,t)
   kurt_foot = KURT_DOOR_FOOT.lerp(KURT_HELP_FOOT,smoothstep(.14,.38,t))
   var threshold := aion_car + PASSENGER_THRESHOLD.rotated(aion_angle)
   aion_foot = threshold.lerp(AION_SAFE_FOOT,smoothstep(AION_EXIT_AT,.92,t))
   aion_left = t >= .92
   kurt_left = t < .92
   stride = 2 if t < .69 else 3
  "promise","complete":
   kurt_foot = KURT_HELP_FOOT
   kurt_left = false
   door = 1.0
 var aion_frame := 2 if reduced or step != "aion_exit" else clampi(int((t-AION_EXIT_AT)*6.0),0,2)
 return {"aion_car":aion_car,"kurt_car":kurt_car,"aion_foot":aion_foot,"kurt_foot":kurt_foot,
  "frame":stride,"aion_frame":aion_frame,"wrecked":settled,"actors":actors,
  "aion_visible":aion_visible,"door":door,"settled":settled,"edge_y":RIM_Y,
  "aion_angle":aion_angle,"kurt_angle":kurt_angle,"aion_left":aion_left,"kurt_left":kurt_left,
  "contact":HIT_CENTER + CONTACT_SIDE[vehicle]}
