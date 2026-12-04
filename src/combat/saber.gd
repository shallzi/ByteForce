class_name Saber
extends Node3D
## Melee weapon with a three-hit combo.
##
## Pressing attack during a swing queues the next one (input buffer), and a
## press shortly after a swing continues the chain. The third hit is the
## finisher: it knocks mice down and launches them across the snow — onto
## the ice, into walls, into each other.

signal swing_started(swing: Dictionary, aim: Vector3)

## One entry per combo step. "sweep" picks the blade animation:
## ±1 = slash left/right, 2 = full spin.
const COMBO := [
	{"damage": 1, "knockback": 3.0, "lunge": 4.0, "reach": 1.9, "arc": 150.0,
		"duration": 0.24, "hit_delay": 0.07, "hitstop": 0.035, "shake": 0.12,
		"knockdown": false, "sweep": 1.0},
	{"damage": 1, "knockback": 3.5, "lunge": 4.0, "reach": 1.9, "arc": 150.0,
		"duration": 0.24, "hit_delay": 0.07, "hitstop": 0.035, "shake": 0.12,
		"knockdown": false, "sweep": -1.0},
	{"damage": 2, "knockback": 15.0, "lunge": 6.0, "reach": 2.2, "arc": 220.0,
		"duration": 0.42, "hit_delay": 0.12, "hitstop": 0.09, "shake": 0.45,
		"knockdown": true, "sweep": 2.0},
]
## Three actions on the beat charge the Grand Waltz (see Waltz): the next
## swing becomes a wide golden spin that freezes every mouse it touches.
const GRAND_WALTZ := {"damage": 1, "knockback": 13.0, "lunge": 3.0, "reach": 3.4, "arc": 360.0,
	"duration": 0.5, "hit_delay": 0.14, "hitstop": 0.12, "shake": 0.6,
	"knockdown": true, "sweep": 2.0, "freeze": 4.0, "grand": true}
const SLASH_COLOR := Color(1.0, 0.78, 0.4)
const ON_BEAT_COLOR := Color(1.0, 0.86, 0.3)
const GRAND_COLOR := Color(0.62, 0.9, 1.0)

## Time after a swing ends during which another press continues the combo.
@export var combo_window := 0.35

var is_swinging := false

var _step := -1
var _swing: Dictionary = {}
var _aim := Vector3.FORWARD
var _swing_time := 0.0
var _hit_done := false
var _queued := false
var _queued_aim := Vector3.FORWARD
var _time_since_swing := INF
var _on_beat := false
var _queued_on_beat := false


## Starts a swing, or queues the next one if a swing is in progress. The
## rhythm is judged at the press, not when a queued swing starts.
func attack(aim: Vector3) -> void:
	var on_beat := Waltz.judge_action()
	if is_swinging:
		_queued = true
		_queued_aim = aim
		_queued_on_beat = on_beat
	else:
		_start_swing(aim, on_beat)


## True while the current swing is the Grand Waltz.
func is_grand() -> bool:
	return is_swinging and _swing.get("grand", false)


## Combo step of the current swing: 0, 1, or 2 (the spinning finisher).
func swing_step() -> int:
	return maxi(_step, 0)


## 0..1 through the current swing (for the arm animation).
func swing_progress() -> float:
	return clampf(_swing_time / _swing["duration"], 0.0, 1.0) if is_swinging else 1.0


## Interrupts the combo (dash, getting hit).
func cancel() -> void:
	is_swinging = false
	_queued = false
	_time_since_swing = INF


func _physics_process(delta: float) -> void:
	if not is_swinging:
		_time_since_swing += delta
		return
	_swing_time += delta
	if not _hit_done and _swing_time >= _swing["hit_delay"]:
		_hit_done = true
		_deal_damage()
	if _swing_time >= _swing["duration"]:
		is_swinging = false
		_time_since_swing = 0.0
		if _queued:
			_start_swing(_queued_aim, _queued_on_beat)


func _start_swing(aim: Vector3, on_beat := false) -> void:
	var continues_combo := _time_since_swing <= combo_window and _step < COMBO.size() - 1
	_step = _step + 1 if continues_combo else 0
	_swing = COMBO[_step]
	_on_beat = on_beat
	var scene := get_tree().current_scene
	if Waltz.consume_charge():
		# The spin ends the combo: the next press starts a fresh one.
		_step = COMBO.size() - 1
		_swing = GRAND_WALTZ
		Audio.play(&"grand_waltz", 0.0)
		Fx.callout(global_position + Vector3.UP * 2.6, "CALLOUT_GRAND_WALTZ", GRAND_COLOR, 1.3)
		SlashFx.slash(scene, global_position, aim, _swing["reach"] * 0.8, 360.0, 2.0, ON_BEAT_COLOR)
	_aim = aim
	_swing_time = 0.0
	_hit_done = false
	_queued = false
	is_swinging = true
	var color := GRAND_COLOR if _swing.get("grand", false) else (ON_BEAT_COLOR if on_beat else SLASH_COLOR)
	SlashFx.slash(scene, global_position, aim, _swing["reach"], _swing["arc"], _swing["sweep"], color)
	Audio.play(&"saber_swing")
	swing_started.emit(_swing, aim)


func _deal_damage() -> void:
	var targets := CombatQuery.hittables_in_arc(self, global_position, _aim, _swing["reach"], _swing["arc"])
	if targets.is_empty():
		return
	var is_finisher: bool = _swing["knockdown"]
	var is_grand: bool = _swing.get("grand", false)
	var knockback: float = _swing["knockback"]
	# A swing on the beat hits harder.
	var damage: int = _swing["damage"] + (1 if _on_beat else 0)
	for target in targets:
		var away := IsoMath.flat(target.global_position - global_position).normalized()
		# Mostly along the aim, so a finisher sends mice where you pointed;
		# the Grand Waltz throws them outward all around.
		var direction := away if is_grand else (_aim * 0.7 + away * 0.3).normalized()
		var hit := HitInfo.new(damage, direction * knockback, 0.3, is_finisher, get_parent())
		hit.freeze = _swing.get("freeze", 0.0)
		target.take_hit(hit)

	Fx.hitstop(_swing["hitstop"])
	Fx.shake(_swing["shake"])
	Fx.snow_burst(targets[0].global_position + Vector3.UP * 0.6, 10)
	for target in targets:
		SlashFx.impact(get_tree().current_scene, target.global_position + Vector3.UP * 0.8,
				1.4 if is_finisher else 1.0, GRAND_COLOR if is_grand else Color(1.0, 0.9, 0.6))
	Audio.play(&"saber_hit")
	# One swing through a crowd is worth more than one target.
	var crowd_bonus := 1.0 + 0.5 * (targets.size() - 1)
	if is_grand:
		StyleMeter.register(&"grand_waltz", crowd_bonus)
	else:
		StyleMeter.register(&"saber_finisher" if is_finisher else &"saber_hit", crowd_bonus)
