extends RefCounted
## Distance-based authored encounters and supplies. Collision, spawning and RNG
## remain with the driving scene.

var wave_index := 0
var encounter_index := 0
var supply_index := 0
var waves: Array
var supplies: Array


func _init(road: Dictionary) -> void:
 waves = road["waves"]
 supplies = road.get("supplies", [])


func due_encounter(distance: float) -> Array:
 while wave_index < waves.size() and distance >= float(waves[wave_index]["until"]):
  wave_index += 1
  encounter_index = 0
 if wave_index < waves.size():
  var entries: Array = waves[wave_index]["traffic"]
  if encounter_index < entries.size() and distance >= float(entries[encounter_index][0]):
   return entries[encounter_index]
 return []


func active_limit() -> int:
 return int(waves[wave_index].get("max_active", 3))


func take_supply(distance: float) -> Array:
 if supply_index >= supplies.size() or distance < float(supplies[supply_index][0]):
  return []
 var entry: Array = supplies[supply_index]
 supply_index += 1
 return entry
