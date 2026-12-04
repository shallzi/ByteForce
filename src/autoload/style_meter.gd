extends Node
## DMC-style meter: D → C → B → A → S → SS → SSS.
##
## The meter is one number; every RANK_SIZE points is a rank. It drains all
## the time (faster at high ranks, much faster when the player stands still),
## and repeating the same move pays less each time. Mixing the saber,
## snowballs, slides and enemy surfing is the only way to stay on top.

signal rank_changed(new_rank: int, old_rank: int)
signal points_gained(points: float, action: StringName)

const RANK_LETTERS := ["D", "C", "B", "A", "S", "SS", "SSS"]
const RANK_SIZE := 100.0
## Drain per second for each rank.
const DECAY := [4.0, 7.0, 10.0, 14.0, 19.0, 25.0, 32.0]
## The combo timer: no drain for this long after any stylish action.
## Snowball hits from a distance are the cheap way to keep it running.
const COMBO_WINDOW := 1.8
const IDLE_SPEED := 0.4
const IDLE_GRACE := 0.5
const IDLE_DECAY_MULTIPLIER := 3.0
## How many recent actions count as "repeating yourself".
const MEMORY_SIZE := 6
const REPEAT_PENALTY := 0.45
const SWITCH_BONUS := 1.35

## Base points and family of every stylish action. Switching to another
## family (saber → snowball → surfing...) earns SWITCH_BONUS.
const ACTIONS := {
	&"saber_hit": {"points": 9.0, "family": &"saber"},
	&"saber_finisher": {"points": 22.0, "family": &"saber"},
	&"snowball_hit": {"points": 8.0, "family": &"snowball"},
	&"enemy_collision": {"points": 25.0, "family": &"physics"},
	&"wall_splat": {"points": 18.0, "family": &"physics"},
	&"perfect_dodge": {"points": 30.0, "family": &"dodge"},
	&"surf_mount": {"points": 30.0, "family": &"surf"},
	&"surf_bowl": {"points": 35.0, "family": &"surf"},
	&"surf_dismount_slash": {"points": 40.0, "family": &"surf"},
	&"kill": {"points": 12.0, "family": &"kill"},
	&"on_beat": {"points": 5.0, "family": &"waltz"},
	&"grand_waltz": {"points": 60.0, "family": &"waltz"},
	&"figure_skate": {"points": 50.0, "family": &"skate"},
	&"ice_shatter": {"points": 25.0, "family": &"physics"},
	&"train_hit": {"points": 30.0, "family": &"physics"},
	&"gift_smash": {"points": 8.0, "family": &"physics"},
}

var value := 0.0
var rank := 0

var _since_action := COMBO_WINDOW
var _idle_time := 0.0
var _recent: Array[StringName] = []
var _last_family := &""


func _ready() -> void:
	Events.enemy_killed.connect(_on_enemy_killed)


func reset() -> void:
	value = 0.0
	rank = 0
	_since_action = COMBO_WINDOW
	_idle_time = 0.0
	_recent.clear()
	_last_family = &""


func _process(delta: float) -> void:
	_since_action += delta
	var idle := _idle_time > IDLE_GRACE
	if value <= 0.0 or (_since_action < COMBO_WINDOW and not idle):
		return
	var drain: float = DECAY[rank]
	if idle:
		drain *= IDLE_DECAY_MULTIPLIER
	_change(-drain * delta)


## Reports a stylish action. `multiplier` rewards doing it big,
## e.g. one saber swing that hits three mice.
func register(action: StringName, multiplier := 1.0) -> void:
	var info: Dictionary = ACTIONS.get(action, {})
	if info.is_empty():
		push_warning("Unknown style action: %s" % action)
		return
	var family: StringName = info["family"]
	var points: float = info["points"] * multiplier * _variety_factor(action, family)
	_remember(action, family)
	_since_action = 0.0
	_change(points)
	points_gained.emit(points, action)


## Steady trickle of style (while surfing). Keeps the combo timer alive.
func add_flow(points: float) -> void:
	_since_action = 0.0
	_change(points)
	points_gained.emit(points, &"flow")


## Getting hit drops a whole rank, DMC-style.
func on_player_damaged() -> void:
	_recent.clear()
	_last_family = &""
	value = maxf(0.0, (rank - 1) * RANK_SIZE)
	_update_rank()


## The player reports its speed every physics frame; standing still drains style.
func track_player_motion(speed: float, delta: float) -> void:
	_idle_time = 0.0 if speed > IDLE_SPEED else _idle_time + delta


## Letter of a rank (the current one by default), e.g. "SS".
func rank_letter(of_rank := -1) -> String:
	return RANK_LETTERS[rank if of_rank < 0 else of_rank]


## Translation key of the current rank's name, e.g. STYLE_RANK_SS.
func rank_name_key(of_rank := -1) -> String:
	return "STYLE_RANK_" + rank_letter(of_rank)


## 0..1 progress inside the current rank (for the HUD bar).
func rank_progress() -> float:
	return clampf((value - rank * RANK_SIZE) / RANK_SIZE, 0.0, 1.0)


## 0..1 time left on the combo timer.
func combo_ratio() -> float:
	return clampf(1.0 - _since_action / COMBO_WINDOW, 0.0, 1.0)


## Repeating a recent move pays less; switching to another kind of move pays more.
func _variety_factor(action: StringName, family: StringName) -> float:
	var factor := 1.0 / (1.0 + REPEAT_PENALTY * _recent.count(action))
	if _last_family != &"" and family != _last_family:
		factor *= SWITCH_BONUS
	return factor


func _remember(action: StringName, family: StringName) -> void:
	_recent.append(action)
	if _recent.size() > MEMORY_SIZE:
		_recent.pop_front()
	_last_family = family


func _change(amount: float) -> void:
	value = clampf(value + amount, 0.0, RANK_SIZE * RANK_LETTERS.size() - 0.01)
	_update_rank()


func _update_rank() -> void:
	var new_rank := mini(int(value / RANK_SIZE), RANK_LETTERS.size() - 1)
	if new_rank != rank:
		var old_rank := rank
		rank = new_rank
		rank_changed.emit(rank, old_rank)


func _on_enemy_killed(_enemy: Node3D) -> void:
	register(&"kill")
