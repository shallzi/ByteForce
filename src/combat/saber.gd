class_name Saber
extends Node3D

signal swing_started(move: Dictionary, aim: Vector3)

const MOVES := {
	&"attack_1": {"damage": 1, "knockback": 3.0, "lunge": 4.0, "reach": 1.9, "arc": 150.0,
		"duration": 0.24, "hit_delay": 0.07, "hitstop": 0.035, "shake": 0.12, "pose": &"slash_r", "sweep": 1.0},
	&"attack_2": {"damage": 1, "knockback": 3.5, "lunge": 4.0, "reach": 1.9, "arc": 150.0,
		"duration": 0.24, "hit_delay": 0.07, "hitstop": 0.035, "shake": 0.12, "pose": &"slash_l", "sweep": -1.0},
	&"attack_3": {"damage": 1, "knockback": 4.0, "lunge": 4.5, "reach": 2.0, "arc": 160.0,
		"duration": 0.26, "hit_delay": 0.08, "hitstop": 0.04, "shake": 0.15, "pose": &"slash_r", "sweep": 1.0},
	&"attack_4": {"damage": 1, "knockback": 5.5, "lunge": 7.5, "reach": 2.7, "arc": 50.0,
		"duration": 0.26, "hit_delay": 0.09, "hitstop": 0.05, "shake": 0.2, "pose": &"thrust", "sweep": 1.0},
	&"attack_5": {"damage": 2, "knockback": 15.0, "lunge": 6.0, "reach": 2.2, "arc": 360.0,
		"duration": 0.42, "hit_delay": 0.12, "hitstop": 0.09, "shake": 0.45, "knockdown": true, "pose": &"spin", "sweep": 2.0},
	&"pause_1": {"damage": 1, "knockback": 4.0, "lunge": 5.0, "reach": 2.0, "arc": 170.0,
		"duration": 0.22, "hit_delay": 0.06, "hitstop": 0.05, "shake": 0.18, "pose": &"slash_l", "sweep": -1.0},
	&"pause_finisher": {"damage": 3, "knockback": 18.0, "lunge": 5.0, "reach": 2.7, "arc": 220.0,
		"duration": 0.58, "hit_delay": 0.26, "hitstop": 0.14, "shake": 0.7, "knockdown": true,
		"shockwave": 2.4, "pose": &"flourish", "sweep": 2.0},
	&"launcher": {"damage": 1, "knockback": 1.5, "lunge": 2.5, "reach": 2.0, "arc": 130.0,
		"duration": 0.36, "hit_delay": 0.1, "hitstop": 0.06, "shake": 0.3, "launch": 11.0, "pose": &"uppercut", "sweep": 1.0},
	&"air_1": {"damage": 1, "knockback": 1.5, "lunge": 1.5, "reach": 2.0, "arc": 170.0,
		"duration": 0.24, "hit_delay": 0.07, "hitstop": 0.04, "shake": 0.12, "air": true, "pose": &"slash_r", "sweep": 1.0},
	&"air_3": {"damage": 2, "knockback": 10.0, "lunge": 2.0, "reach": 2.2, "arc": 360.0,
		"duration": 0.36, "hit_delay": 0.1, "hitstop": 0.08, "shake": 0.35, "knockdown": true, "air": true, "pose": &"spin", "sweep": 2.0},
	&"helm_breaker": {"damage": 1, "knockback": 0.0, "lunge": 0.0, "reach": 1.4, "arc": 360.0,
		"duration": 1.2, "hit_delay": 99.0, "hitstop": 0.0, "shake": 0.0, "plunge": true, "pose": &"plunge", "sweep": 0.0},
	&"helm_breaker_land": {"damage": 2, "knockback": 9.0, "lunge": 0.0, "reach": 3.0, "arc": 360.0,
		"duration": 0.26, "hit_delay": 99.0, "hitstop": 0.12, "shake": 0.85, "knockdown": true, "pose": &"plunge_land", "sweep": 0.0},
	&"surf_slash": {"damage": 1, "knockback": 12.0, "lunge": 0.0, "reach": 2.5, "arc": 360.0,
		"duration": 0.32, "hit_delay": 0.09, "hitstop": 0.06, "shake": 0.3, "knockdown": true, "pose": &"surf_spin", "sweep": 2.0},
	&"grand_waltz": {"damage": 1, "knockback": 13.0, "lunge": 3.0, "reach": 3.4, "arc": 360.0,
		"duration": 0.5, "hit_delay": 0.14, "hitstop": 0.12, "shake": 0.6, "knockdown": true,
		"freeze": 4.0, "grand": true, "pose": &"spin", "sweep": 2.0},
	&"pause_flurry": {"damage": 1, "knockback": 1.0, "lunge": 7.0, "reach": 2.9, "arc": 110.0,
		"duration": 0.6, "hit_delay": 0.07, "hits": 6, "hit_interval": 0.075, "hitstop": 0.025, "shake": 0.1,
		"final_knockback": 15.0, "pose": &"flurry", "sweep": 1.0},
	&"frost_lunge": {"damage": 3, "knockback": 12.0, "lunge": 17.0, "reach": 3.2, "arc": 70.0,
		"duration": 0.42, "hit_delay": 0.12, "hitstop": 0.1, "shake": 0.45, "knockdown": true,
		"freeze": 1.2, "frost": true, "pose": &"thrust", "sweep": 1.0},
	&"blizzard": {"damage": 2, "knockback": 11.0, "lunge": 1.5, "reach": 4.2, "arc": 360.0,
		"duration": 0.62, "hit_delay": 0.16, "hitstop": 0.16, "shake": 0.7, "knockdown": true,
		"freeze": 3.0, "frost": true, "grand": true, "pose": &"spin", "sweep": 2.0},
}
const SPECIAL_CALLOUTS := {
	&"grand_waltz": "CALLOUT_GRAND_WALTZ",
	&"frost_lunge": "CALLOUT_FROST_LUNGE",
	&"blizzard": "CALLOUT_BLIZZARD",
	&"pause_flurry": "CALLOUT_FLURRY",
}
const BEAT_PATTERN_GAP := 1.15
const QUICK_PATTERN_GAP := 0.75
const PATTERN_MIN_GAP := 0.2
const HISTORY_SIZE := 6
const GROUND_CHAIN: Array[StringName] = [&"attack_1", &"attack_2", &"attack_3", &"attack_4", &"attack_5"]
const AIR_CHAIN: Array[StringName] = [&"air_1", &"air_3"]
const MAX_AIR_SWINGS := 2
const COMBO_WINDOW := 0.3
const PAUSE_MIN := 0.3
const PAUSE_MAX := 0.8
const PLUNGE_SPEED := 24.0
const LAUNCH_HOLD_TIME := 0.26
const LAUNCH_JUMP_SPEED := 9.0
const PLUNGE_GRAB_RADIUS := 1.5
const SLASH_COLOR := Color(1.0, 0.78, 0.4)
const ON_BEAT_COLOR := Color(1.0, 0.86, 0.3)
const GRAND_COLOR := Color(0.62, 0.9, 1.0)
const FROST_COLOR := Color(0.75, 0.95, 1.0)

var is_swinging := false

var _move: Dictionary = {}
var _move_name := &""
var _last_move := &""
var _aim := Vector3.FORWARD
var _swing_time := 0.0
var _hits_done := 0
var _registered := false
var _queued := false
var _queued_aim := Vector3.FORWARD
var _queued_back := false
var _queued_on_beat := false
var _queued_special := &""
var _time_since_swing := INF
var _on_beat := false
var _grabbed: Array[Node3D] = []
var _launch_jumped := false
var _history: Array[Dictionary] = []
var _clock := 0.0
var _air_swings := 0

@onready var _player: Player = get_parent() as Player


func attack(aim: Vector3, back := false) -> void:
	var on_beat := Waltz.judge_action()
	if is_swinging and (_move.get("plunge", false) or _move_name == &"helm_breaker_land"):
		return
	if not can_strike_in_air():
		return
	_remember(&"saber", on_beat)
	var special := _special_for_press(back)
	if is_swinging:
		_queued = true
		_queued_aim = aim
		_queued_back = back
		_queued_on_beat = on_beat
		_queued_special = special
	else:
		_start(special if special != &"" else _choose(back), aim, on_beat)


func note_snowball(on_beat: bool) -> void:
	_remember(&"snowball", on_beat)


func move_name() -> StringName:
	return _move_name if is_swinging else &""


func can_strike_in_air() -> bool:
	return not _player.is_airborne() or _player.state == Player.State.RIDE or _air_swings < MAX_AIR_SWINGS


func pose() -> StringName:
	return _move.get("pose", &"") if is_swinging else &""


func sweep() -> float:
	return _move.get("sweep", 1.0)


func is_grand() -> bool:
	return is_swinging and _move.get("grand", false)


func swing_progress() -> float:
	return clampf(_swing_time / _move["duration"], 0.0, 1.0) if is_swinging else 1.0


func cancel() -> void:
	is_swinging = false
	_queued = false
	_move_name = &""
	_time_since_swing = INF


func _physics_process(delta: float) -> void:
	_clock += delta
	if _player.is_on_floor() or _player.state == Player.State.RIDE:
		_air_swings = 0
	if not is_swinging:
		_time_since_swing += delta
		return
	_swing_time += delta
	if _move.get("plunge", false):
		_drag_down()
		if (_swing_time > 0.05 and _player.is_on_floor()) or _swing_time >= _move["duration"]:
			_slam()
		return
	if _move.has("launch") and not _launch_jumped and _swing_time >= LAUNCH_HOLD_TIME and _player.is_attack_held():
		_launch_jumped = true
		_player.jump_with(LAUNCH_JUMP_SPEED)
		StyleMeter.register(&"launcher_jump")
	var hits: int = _move.get("hits", 1)
	var interval: float = _move.get("hit_interval", 0.0)
	while _hits_done < hits and _swing_time >= _move["hit_delay"] + interval * _hits_done:
		_hits_done += 1
		_deal_damage(_hits_done == hits, hits > 1)
	if _swing_time >= _move["duration"]:
		_end_swing()


func _remember(kind: StringName, on_beat: bool) -> void:
	_history.append({"kind": kind, "on_beat": on_beat, "time": _clock})
	if _history.size() > HISTORY_SIZE:
		_history.pop_front()


func _special_for_press(back: bool) -> StringName:
	if back or _player.state == Player.State.RIDE or _player.is_airborne():
		return &""
	var special := &""
	if _pattern_matches([&"snowball", &"saber", &"snowball", &"saber"], true, BEAT_PATTERN_GAP):
		special = &"blizzard"
	elif _pattern_matches([&"snowball", &"saber", &"saber"], false, QUICK_PATTERN_GAP):
		special = &"frost_lunge"
	elif _pattern_matches([&"saber", &"saber", &"saber"], true, BEAT_PATTERN_GAP):
		special = &"grand_waltz"
	if special != &"":
		_history.clear()
	return special


func _pattern_matches(pattern: Array[StringName], on_beat: bool, max_gap: float) -> bool:
	var count := pattern.size()
	if _history.size() < count:
		return false
	var start := _history.size() - count
	for i in count:
		var entry: Dictionary = _history[start + i]
		if entry["kind"] != pattern[i] or (on_beat and not entry["on_beat"]):
			return false
		if i > 0:
			var gap: float = entry["time"] - _history[start + i - 1]["time"]
			if gap > max_gap or (on_beat and gap < PATTERN_MIN_GAP):
				return false
	return true


func _choose(back: bool) -> StringName:
	if _player.state == Player.State.RIDE:
		return &"surf_slash"
	if _player.is_airborne():
		return &"helm_breaker" if back else _next_in(AIR_CHAIN)
	if back:
		return &"launcher"
	if _last_move == &"attack_1" and _time_since_swing >= PAUSE_MIN and _time_since_swing <= PAUSE_MAX:
		return &"pause_1"
	if _last_move == &"pause_1" and _time_since_swing <= COMBO_WINDOW:
		return &"pause_finisher"
	if _last_move == &"pause_1" and _time_since_swing <= PAUSE_MAX:
		return &"pause_flurry"
	return _next_in(GROUND_CHAIN)


func _next_in(chain: Array[StringName]) -> StringName:
	var index := chain.find(_last_move)
	if index >= 0 and index < chain.size() - 1 and _time_since_swing <= COMBO_WINDOW:
		return chain[index + 1]
	return chain[0]


func _start(move: StringName, aim: Vector3, on_beat := false) -> void:
	var scene := get_tree().current_scene
	_move_name = move
	_move = MOVES[move]
	_aim = aim
	_swing_time = 0.0
	_hits_done = 0
	_registered = false
	_launch_jumped = false
	_queued = false
	_on_beat = on_beat
	_grabbed.clear()
	is_swinging = true
	if _player.is_airborne() and _player.state != Player.State.RIDE:
		_air_swings += 1
	if SPECIAL_CALLOUTS.has(move):
		_announce_special(move, aim)
	if _move.get("air", false):
		_player.air_hover(_move["duration"])
	if _move.get("plunge", false):
		_player.start_plunge(aim, PLUNGE_SPEED)
		Audio.play(&"launch", 0.05, -2.0)
	var sweep_value: float = _move["sweep"]
	if sweep_value != 0.0:
		SlashFx.slash(scene, global_position, aim, _move["reach"], _move["arc"], sweep_value, _slash_color())
	Audio.play(&"launch" if move == &"launcher" else &"saber_swing")
	swing_started.emit(_move, aim)


func _end_swing() -> void:
	is_swinging = false
	_last_move = _move_name
	_time_since_swing = 0.0
	if _queued and not can_strike_in_air():
		_queued = false
	if _queued:
		var next := _queued_special if _queued_special != &"" else _choose(_queued_back)
		_start(next, _queued_aim, _queued_on_beat)
	else:
		_move_name = &""


func _announce_special(move: StringName, aim: Vector3) -> void:
	var scene := get_tree().current_scene
	var color := FROST_COLOR if _move.get("frost", false) else (GRAND_COLOR if _move.get("grand", false) else ON_BEAT_COLOR)
	Fx.callout(global_position + Vector3.UP * 2.6, SPECIAL_CALLOUTS[move], color, 1.3)
	match move:
		&"grand_waltz":
			Audio.play(&"grand_waltz", 0.0)
			SlashFx.slash(scene, global_position, aim, 2.7, 360.0, 2.0, ON_BEAT_COLOR)
		&"blizzard":
			Audio.play(&"grand_waltz", 0.0, 1.0)
			Audio.play(&"freeze", 0.0)
			SlashFx.slash(scene, global_position, aim, 3.4, 360.0, -2.0, FROST_COLOR)
			Fx.ice_burst(global_position + Vector3.UP * 0.8, 40)
			Fx.shockwave(global_position, _move["reach"], FROST_COLOR)
		&"frost_lunge":
			Audio.play(&"launch", 0.0)
			Fx.ice_burst(global_position + Vector3.UP * 0.6, 16)
		&"pause_flurry":
			Audio.play(&"hit_chime", 0.05, -4.0)
	Events.player_action.emit(move)


func _slash_color() -> Color:
	if _move.get("frost", false):
		return FROST_COLOR
	if _move.get("grand", false):
		return GRAND_COLOR
	if _on_beat:
		return ON_BEAT_COLOR
	return SLASH_COLOR.lerp(UiPalette.rank_color(StyleMeter.rank), clampf((StyleMeter.rank - 2) / 4.0, 0.0, 0.8))


func _deal_damage(last := true, multi := false) -> void:
	var targets := CombatQuery.hittables_in_arc(self, global_position, _aim, _move["reach"], _move["arc"])
	var launches: float = _move.get("launch", 0.0)
	if _move_name == &"blizzard" and _hits_done == 1:
		_shard_ring()
	if Bullets.slash(get_tree(), global_position, _aim, _move["reach"] + 0.4, _move["arc"]) > 0 and _hits_done == 1:
		StyleMeter.register(&"deflect")
	if targets.is_empty():
		return
	var is_finisher: bool = _move.get("knockdown", false) or (multi and last)
	var is_grand: bool = _move.get("grand", false)
	var knockback: float = _move.get("final_knockback", _move["knockback"]) if last else _move["knockback"]
	var damage: int = _move["damage"] + (1 if _on_beat else 0) + _player.aura_damage_bonus()
	for target in targets:
		var away := IsoMath.flat(target.global_position - global_position).normalized()
		var spin: bool = _move["arc"] >= 360.0
		var direction := away if spin else (_aim * 0.7 + away * 0.3).normalized()
		var hit := HitInfo.new(damage, direction * knockback, 0.3 if not multi or last else 0.15, is_finisher, _player)
		hit.freeze = _move.get("freeze", 0.0)
		hit.launch = launches
		hit.air = _move.get("air", false)
		target.take_hit(hit)
	if _move.has("shockwave"):
		_shockwave(global_position, _move["shockwave"], damage, targets)
	_impact_feedback(targets, is_finisher, is_grand)
	if not _registered:
		_registered = true
		StyleMeter.register(_move_name, 1.0, {"targets": targets.size()})


func _shard_ring() -> void:
	var scene := get_tree().current_scene
	for i in 12:
		var angle := TAU * i / 12.0
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		SlashFx.slash(scene, global_position + direction * 1.5, direction, 1.6, 30.0, 1.0, FROST_COLOR)
	for target in CombatQuery.hittables_in_radius(self, global_position + Vector3.UP * 0.4, _move["reach"] + 2.5):
		var away := IsoMath.flat(target.global_position - global_position)
		if away.length() <= _move["reach"]:
			continue
		var hit := HitInfo.new(1, away.normalized() * 5.0, 0.4, false, _player)
		hit.freeze = 1.5
		target.take_hit(hit)
	Fx.ice_burst(global_position + Vector3.UP * 0.5, 30)


func _drag_down() -> void:
	for target in CombatQuery.hittables_in_radius(self, global_position + Vector3.DOWN * 0.4, PLUNGE_GRAB_RADIUS):
		if _grabbed.has(target):
			continue
		_grabbed.append(target)
		var hit := HitInfo.new(1, Vector3.ZERO, 0.3, true, _player)
		hit.slam = true
		target.take_hit(hit)


func _slam() -> void:
	var center := _player.global_position
	_move_name = &"helm_breaker_land"
	_move = MOVES[_move_name]
	_swing_time = 0.0
	_hits_done = 99
	var land: Dictionary = _move
	var targets := _shockwave(center, land["reach"], land["damage"], [])
	Fx.snow_burst(center + Vector3.UP * 0.3, 30)
	Fx.shake(land["shake"])
	Fx.hitstop(land["hitstop"])
	Audio.play(&"slam", 0.05)
	if not targets.is_empty() or not _grabbed.is_empty():
		Fx.callout(center + Vector3.UP * 2.2, "CALLOUT_HELM_BREAKER", Color(1.0, 0.6, 0.3), 0.9)
	StyleMeter.register(&"helm_breaker", 1.0, {"targets": maxi(targets.size(), _grabbed.size())})
	Events.player_action.emit(&"helm_breaker")


func _shockwave(center: Vector3, radius: float, damage: int, skip: Array) -> Array[Node3D]:
	var hit_bodies: Array[Node3D] = []
	for target in CombatQuery.hittables_in_radius(_player, center + Vector3.UP * 0.4, radius):
		if skip.has(target):
			continue
		var away := IsoMath.flat(target.global_position - center)
		var direction := away.normalized() if away.length() > 0.2 else _aim
		target.take_hit(HitInfo.new(damage, direction * 9.0, 0.4, true, _player))
		hit_bodies.append(target)
	Fx.shockwave(center, radius, Color(1.0, 0.85, 0.45))
	return hit_bodies


func _impact_feedback(targets: Array[Node3D], is_finisher: bool, is_grand: bool) -> void:
	var scene := get_tree().current_scene
	Fx.hitstop(_move["hitstop"])
	Fx.shake(_move["shake"])
	Fx.snow_burst(targets[0].global_position + Vector3.UP * 0.6, 10)
	for target in targets:
		SlashFx.impact(scene, target.global_position + Vector3.UP * 0.8,
				1.4 if is_finisher else 1.0, GRAND_COLOR if is_grand else Color(1.0, 0.9, 0.6))
	var rank := StyleMeter.rank
	Audio.play(&"saber_hit", 0.08, minf(rank * 0.7, 4.0))
	if is_finisher and rank >= 3:
		Audio.play_at_pitch(&"hit_chime", 1.0 + 0.06 * (rank - 3), -6.0 + rank)

