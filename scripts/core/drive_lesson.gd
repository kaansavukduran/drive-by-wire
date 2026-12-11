extends RefCounted
## Optional lesson with the same physical controls as the road.

enum Step { STEER, FIRE, MINE, COMPLETE }
const STEER_DISTANCE := 36.0
const FEEDBACK_SECONDS := 0.8

var step := Step.STEER
var remaining := FEEDBACK_SECONDS
var origin: Vector2


func _init(start: Vector2) -> void:
 origin = start


func tick(position: Vector2, delta: float) -> bool:
 if step == Step.STEER and position.distance_squared_to(origin) >= STEER_DISTANCE * STEER_DISTANCE:
  step = Step.FIRE
 if step != Step.COMPLETE:
  return false
 remaining -= delta
 return remaining <= 0.0


func fired() -> void:
 if step == Step.FIRE:
  step = Step.MINE


func laid_mine() -> void:
 if step == Step.MINE:
  step = Step.COMPLETE
