extends Node

signal rank_changed(new_rank: int, old_rank: int)
signal ranked_up(new_rank: int)
signal ranked_down(new_rank: int, old_rank: int, from_damage: bool)
signal points_gained(points: float, action: StringName)
signal hits_changed(hits: int)

const RANK_LETTERS := ["D", "C", "B", "A", "S", "SS", "SSS"]
const RANK_THRESHOLDS := [0.0, 100.0, 220.0, 370.0, 560.0, 820.0, 1150.0, 1500.0]
const RANK_GAIN := [1.0, 1.0, 0.95, 0.9, 0.78, 0.66, 0.55]
const DECAY := [5.0, 9.0, 14.0, 20.0, 30.0, 42.0, 60.0]
const COMBO_WINDOW := 1.0
const HIT_TIMEOUT := 1.6
const IDLE_SPEED := 0.4
const IDLE_GRACE := 0.5
const IDLE_DECAY_MULTIPLIER := 3.0
const MEMORY_SIZE := 6
const REPEAT_FACTORS := [1.0, 0.45, 0.15, 0.0]
const SWITCH_BONUS := 1.35
const MULTI_TARGET_BONUS := 0.5
const AERIAL_BONUS := 1.5
const REWARD_PER_RANK := 0.5

const ACTIONS := {
	&"attack_1": {"points": 8.0, "family": &"saber"},
	&"attack_2": {"points": 9.0, "family": &"saber"},
	&"attack_3": {"points": 10.0, "family": &"saber"},
	&"attack_4": {"points": 12.0, "family": &"saber"},
	&"attack_5": {"points": 24.0, "family": &"saber"},
	&"pause_1": {"points": 12.0, "family": &"saber"},
	&"pause_finisher": {"points": 34.0, "family": &"saber"},
	&"launcher": {"points": 18.0, "family": &"aerial"},
	&"launcher_jump": {"points": 10.0, "family": &"aerial"},
	&"air_1": {"points": 10.0, "family": &"aerial"},
	&"air_3": {"points": 22.0, "family": &"aerial"},
	&"helm_breaker": {"points": 36.0, "family": &"aerial"},
	&"surf_slash": {"points": 20.0, "family": &"surf"},
	&"grand_waltz": {"points": 45.0, "family": &"waltz"},
	&"blizzard": {"points": 60.0, "family": &"waltz"},
	&"frost_lunge": {"points": 34.0, "family": &"special"},
	&"pause_flurry": {"points": 36.0, "family": &"saber"},
	&"nut_bomb": {"points": 30.0, "family": &"physics"},
	&"deflect": {"points": 20.0, "family": &"dodge"},
	&"snowball_hit": {"points": 8.0, "family": &"snowball"},
	&"enemy_collision": {"points": 25.0, "family": &"physics"},
	&"wall_splat": {"points": 18.0, "family": &"physics"},
	&"perfect_dodge": {"points": 30.0, "family": &"dodge"},
	&"taunt": {"points": 14.0, "family": &"taunt"},
	&"surf_mount": {"points": 30.0, "family": &"surf"},
	&"surf_bowl": {"points": 35.0, "family": &"surf"},
	&"surf_dismount_slash": {"points": 40.0, "family": &"surf"},
	&"kill": {"points": 12.0, "family": &"kill"},
	&"figure_skate": {"points": 50.0, "family": &"skate"},
	&"ice_shatter": {"points": 25.0, "family": &"physics"},
	&"train_hit": {"points": 30.0, "family": &"physics"},
	&"gift_smash": {"points": 8.0, "family": &"physics"},
}

var value := 0.0
var rank := 0
var hits := 0
var max_hits := 0

var _since_action := COMBO_WINDOW
var _idle_time := 0.0
var _airborne := false
var _recent: Array[StringName] = []
var _last_family := &""
var _since_hit := 0.0


func _ready() -> void:
	Events.enemy_killed.connect(_on_enemy_killed)


func reset() -> void:
	value = 0.0
	rank = 0
	hits = 0
	max_hits = 0
	_since_hit = 0.0
	_since_action = COMBO_WINDOW
	_idle_time = 0.0
	_recent.clear()
	_last_family = &""


func _process(delta: float) -> void:
	_since_action += delta
	if hits > 0:
		_since_hit += delta
		if _since_hit > HIT_TIMEOUT:
			_set_hits(0)
	var idle := _idle_time > IDLE_GRACE
	if value <= 0.0 or (_since_action < COMBO_WINDOW and not idle):
		return
	var drain: float = DECAY[rank]
	if idle:
		drain *= IDLE_DECAY_MULTIPLIER
	_change(-drain * delta, false)


func register(action: StringName, multiplier := 1.0, context := {}) -> void:
	var info: Dictionary = ACTIONS.get(action, {})
	if info.is_empty():
		push_warning("Unknown style action: %s" % action)
		return
	var family: StringName = info["family"]
	var points: float = info["points"] * multiplier * _variety_factor(action, family) * RANK_GAIN[rank]
	var targets: int = context.get("targets", 1)
	points *= 1.0 + MULTI_TARGET_BONUS * maxi(targets - 1, 0)
	if _airborne:
		points *= AERIAL_BONUS
	_remember(action, family)
	_since_action = 0.0
	_change(points, false)
	points_gained.emit(points, action)


func add_flow(points: float) -> void:
	_since_action = 0.0
	_change(points, false)
	points_gained.emit(points, &"flow")


func on_player_damaged(ranks := 1) -> void:
	_recent.clear()
	_last_family = &""
	_set_hits(0)
	var old_rank := rank
	value = RANK_THRESHOLDS[maxi(rank - clampi(ranks, 1, 3), 0)]
	_update_rank(true)
	if rank == old_rank:
		ranked_down.emit(rank, old_rank, true)


func track_player_motion(speed: float, delta: float, airborne := false) -> void:
	_idle_time = 0.0 if speed > IDLE_SPEED or airborne else _idle_time + delta
	_airborne = airborne


func rank_letter(of_rank := -1) -> String:
	return RANK_LETTERS[rank if of_rank < 0 else of_rank]


func rank_name_key(of_rank := -1) -> String:
	return "STYLE_RANK_" + rank_letter(of_rank)


func rank_progress() -> float:
	var start: float = RANK_THRESHOLDS[rank]
	return clampf((value - start) / (RANK_THRESHOLDS[rank + 1] - start), 0.0, 1.0)


func count_hit() -> void:
	_since_hit = 0.0
	_set_hits(hits + 1)


func hit_ratio() -> float:
	return clampf(1.0 - _since_hit / HIT_TIMEOUT, 0.0, 1.0) if hits > 0 else 0.0


func _set_hits(count: int) -> void:
	if count == hits:
		return
	hits = count
	max_hits = maxi(max_hits, hits)
	hits_changed.emit(hits)


func combo_ratio() -> float:
	return clampf(1.0 - _since_action / COMBO_WINDOW, 0.0, 1.0)


func reward_multiplier(of_rank := -1) -> float:
	return 1.0 + REWARD_PER_RANK * (rank if of_rank < 0 else of_rank)


func _variety_factor(action: StringName, family: StringName) -> float:
	var repeats := _recent.count(action)
	var factor: float = REPEAT_FACTORS[mini(repeats, REPEAT_FACTORS.size() - 1)]
	if _last_family != &"" and family != _last_family:
		factor *= SWITCH_BONUS
	return factor


func _remember(action: StringName, family: StringName) -> void:
	_recent.append(action)
	if _recent.size() > MEMORY_SIZE:
		_recent.pop_front()
	_last_family = family


func _change(amount: float, from_damage: bool) -> void:
	value = clampf(value + amount, 0.0, RANK_THRESHOLDS[-1] - 0.01)
	_update_rank(from_damage)


func _rank_of(points: float) -> int:
	var found := 0
	for i in RANK_LETTERS.size():
		if points >= RANK_THRESHOLDS[i]:
			found = i
	return found


func _update_rank(from_damage := false) -> void:
	var new_rank := _rank_of(value)
	if new_rank == rank:
		return
	var old_rank := rank
	rank = new_rank
	rank_changed.emit(rank, old_rank)
	if rank > old_rank:
		ranked_up.emit(rank)
	else:
		ranked_down.emit(rank, old_rank, from_damage)


func _on_enemy_killed(_enemy: Node3D) -> void:
	register(&"kill")

