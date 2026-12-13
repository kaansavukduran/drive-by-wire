extends RefCounted
## Hands garage choices to the next run within one game session (not saved:
## dialogue effects are for the next run only; trust and memory live in the save).

const PRACTICE_MENU := "res://scenes/endings.tscn"

static var next_run_modifiers: Array = []
static var came_from_run := false

static var next_route := "steady"

static var story_mode := false
static var campaign_state: Dictionary = {}
static var campaign_save_failed := false
static var view_ending := ""
static var practice_boss := -1
## 0.25.0: story stages start straight from the title. The briefing screen opens
## only when a caller asks for it (tests, or a future "read the story" entry).
static var show_briefing := false
static var replay_stage := -1
static var replay_interlude := -1
static var lesson := false
static var arriving_from_final_interlude := false

static func begin_practice(boss_index: int) -> void:
 end_standalone()
 practice_boss = boss_index
 story_mode = false

static func begin_replay(stage: int) -> void:
 end_standalone()
 replay_stage = stage
 story_mode = false

static func begin_lesson() -> void:
 end_standalone()
 lesson = true
 story_mode = false

static func end_standalone() -> void:
 lesson = false
 practice_boss = -1
 replay_stage = -1
 replay_interlude = -1

static func play_scene() -> String:
 if story_mode and campaign_state.get("phase")=="continued":return "res://scenes/ending.tscn"
 if story_mode and campaign_state.get("phase")=="interlude":return "res://scenes/road_story.tscn"
 return "res://scenes/main.tscn"
