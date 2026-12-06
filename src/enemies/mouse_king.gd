class_name MouseKing
extends MouseEnemy

signal phase_changed(phase: int)

const PHASE_AT := [1.0, 0.66, 0.33]
const ORB_DAMAGE := 8
const STAR_DAMAGE := 10
const ENRAGED_SPEED := 1.3
const SCOUT_SCENE: PackedScene = preload("res://src/enemies/mouse_scout.tscn")
const SHOOTER_SCENE: PackedScene = preload("res://src/enemies/mouse_shooter.tscn")
const MAX_MINIONS := 3
const ENRAGED_TINT := Color(1.0, 0.25, 0.2, 0.22)
const QUICK_RISE_TIME := 0.35
const RIDE_LOCK_TIME := 9.0
const LEAP_STARS := 16
const BAUBLE_COLORS := [Color(0.9, 0.12, 0.2), Color(1.0, 0.8, 0.25), Color(0.25, 0.55, 1.0), Color(0.3, 0.85, 0.45)]

const KING_ATTACKS := {
	&"sceptre_combo": {"kind": &"combo", "min": 0.0, "range": 2.8, "windup": 0.6, "recover": 0.3, "lunge": 9.0,
		"damage": 0.75, "reach": 2.8, "hits": 3, "cooldown": 1.6, "pose": &"smash", "weight": 1.2},
	&"royal_rush": {"kind": &"charge", "min": 4.0, "range": 14.0, "windup": 0.8, "recover": 0.7, "speed": 17.0,
		"time": 0.8, "damage": 0.9, "cooldown": 3.0, "pose": &"charge", "danger": true, "weight": 1.0},
	&"slam_ring": {"kind": &"slam", "min": 0.0, "range": 3.5, "windup": 0.9, "recover": 0.8, "radius": 3.2,
		"offset": 0.5, "damage": 1.0, "cooldown": 3.5, "pose": &"slam", "danger": true, "weight": 1.0,
		"ring": 18, "armor": true},
	&"call_scouts": {"kind": &"summon", "min": 0.0, "range": 30.0, "windup": 1.0, "recover": 0.5, "count": 2,
		"scene": &"scout", "cooldown": 12.0, "pose": &"summon", "weight": 0.6, "armor": true},
	&"twin_spiral": {"kind": &"pattern", "min": 0.0, "range": 30.0, "windup": 0.7, "recover": 0.6, "time": 2.6,
		"pattern": &"spiral", "arms": 2, "interval": 0.09, "step": 13.0, "speed": 6.5, "cooldown": 4.0,
		"pose": &"summon", "weight": 1.2, "armor": true},
	&"aimed_fans": {"kind": &"pattern", "min": 0.0, "range": 30.0, "windup": 0.6, "recover": 0.6, "time": 1.5,
		"pattern": &"fans", "interval": 0.45, "count": 7, "spread": 60.0, "speed": 9.0, "cooldown": 3.0,
		"pose": &"aim", "weight": 1.0, "armor": true},
	&"bauble_rain": {"kind": &"pattern", "min": 0.0, "range": 30.0, "windup": 0.8, "recover": 0.8, "time": 2.2,
		"pattern": &"rain", "interval": 0.28, "radius": 1.4, "fall": 1.0, "cooldown": 5.0, "pose": &"summon",
		"weight": 0.9, "armor": true},
	&"triple_spiral": {"kind": &"pattern", "min": 0.0, "range": 30.0, "windup": 0.8, "recover": 0.6, "time": 3.0,
		"pattern": &"triple", "arms": 3, "interval": 0.1, "step": 11.0, "speed": 6.0, "cooldown": 4.5,
		"pose": &"summon", "weight": 1.2, "armor": true},
	&"gap_rings": {"kind": &"pattern", "min": 0.0, "range": 30.0, "windup": 0.7, "recover": 0.7, "time": 2.4,
		"pattern": &"gap_rings", "interval": 0.6, "count": 30, "gap": 4, "speed": 6.5, "cooldown": 4.5,
		"pose": &"roar", "weight": 1.0, "armor": true},
	&"call_shooters": {"kind": &"summon", "min": 0.0, "range": 30.0, "windup": 1.0, "recover": 0.5, "count": 2,
		"scene": &"shooter", "cooldown": 14.0, "pose": &"summon", "weight": 0.6, "armor": true},
	&"royal_leap": {"kind": &"leap", "min": 2.5, "range": 13.0, "windup": 0.85, "recover": 1.0, "radius": 4.2,
		"damage": 1.15, "falloff": true, "leap_time": 1.0, "leap_gravity": 3.0, "cooldown": 4.5, "pose": &"leap",
		"danger": true, "weight": 1.6, "armor": true},
	&"phase_roar": {"kind": &"roar", "min": 0.0, "range": 99.0, "windup": 1.3, "recover": 0.5, "cooldown": 0.6,
		"pose": &"roar", "armor": true},
}
const PHASE_ATTACKS := [
	[&"sceptre_combo", &"royal_rush", &"slam_ring", &"call_scouts"],
	[&"twin_spiral", &"aimed_fans", &"bauble_rain", &"sceptre_combo"],
	[&"royal_leap", &"triple_spiral", &"gap_rings", &"royal_rush", &"call_shooters", &"slam_ring"],
]

var phase := 1

var _pattern_clock := 0.0
var _pattern_angle := 0.0
var _combo_left := 0
var _pending_phase := 0
var _roaring := false
var _base_speed := 0.0
var _tint_time := 0.0
var _ride_lock := 0.0
var _quick_rise := false


func _ready() -> void:
	super()
	uses_tokens = false
	classic_attack = false
	_base_speed = move_speed
	_set_arena.call_deferred()


func can_be_hit() -> bool:
	return not _roaring and super()


func can_be_mounted() -> bool:
	return _ride_lock <= 0.0 and super()


func end_ride() -> void:
	super()
	_ride_lock = RIDE_LOCK_TIME
	_quick_rise = true


func take_hit(hit: HitInfo) -> void:
	if not can_be_hit():
		return
	if _armored():
		if hit.source is Player:
			StyleMeter.count_hit()
		_visual.flash(0.06)
		Audio.play(&"saber_hit", 0.1, -6.0)
		_damage(hit.damage)
		return
	super(hit)


func _physics_process(delta: float) -> void:
	if _pending_phase > 0 and not _roaring and state != State.DEAD:
		_begin_phase_change()
	_ride_lock -= delta
	if _quick_rise:
		if state != State.KNOCKED_DOWN:
			_quick_rise = false
		elif _state_time >= QUICK_RISE_TIME:
			_quick_rise = false
			velocity = IsoMath.flat(velocity) * 0.3
			Fx.snow_burst(global_position + Vector3.UP * 0.4, 18)
			Audio.play(&"roar", 0.2, -8.0)
			_enter(State.CHASE)
	super(delta)
	if phase == 3 and state != State.DEAD:
		_tint_time += delta
		if fmod(_tint_time, 1.2) < delta:
			_visual.flash(0.15, ENRAGED_TINT)


func _armored() -> bool:
	return (state == State.WINDUP or state == State.STRIKE) and _attack.get("armor", false)


func _attack_names() -> Array[StringName]:
	var names: Array[StringName] = []
	for attack_name: StringName in PHASE_ATTACKS[phase - 1]:
		if KING_ATTACKS[attack_name]["kind"] == &"summon" and _minions() >= MAX_MINIONS:
			continue
		names.append(attack_name)
	return names


func _attack_info(attack_name: StringName) -> Dictionary:
	if KING_ATTACKS.has(attack_name):
		return KING_ATTACKS[attack_name]
	return super(attack_name)


func _damage(amount: int) -> void:
	super(amount)
	if state == State.DEAD or _pending_phase > 0 or _roaring:
		return
	var share := float(maxi(_health, 0)) / max_health
	if phase < 3 and share <= PHASE_AT[phase]:
		_pending_phase = phase + 1


func _begin_phase_change() -> void:
	_roaring = true
	_release_token()
	if state == State.RIDDEN:
		board_crashed.emit()
	if is_instance_valid(_ice_block) or state == State.FROZEN:
		_thaw(false)
	_attack_name = &"phase_roar"
	_attack = KING_ATTACKS[&"phase_roar"]
	_enter(State.WINDUP)
	velocity = Vector3.ZERO
	Bullets.clear_all(get_tree())
	Audio.play(&"roar", 0.0, 2.0)
	Fx.shake(0.6)
	Fx.callout(global_position + Vector3.UP * 4.2, "BOSS_ROAR", Color(1.0, 0.4, 0.35), 1.6)


func _strike() -> void:
	var kind: StringName = _attack.get("kind", &"melee")
	match kind:
		&"roar":
			_enter(State.STRIKE)
			_strike_hit = false
			var player := _find_player()
			if player:
				var away := IsoMath.flat(player.global_position - global_position)
				player.velocity += (away.normalized() if away.length() > 0.1 else Vector3.BACK) * 14.0
			Fx.shockwave(global_position, 7.0, Color(1.0, 0.5, 0.4))
			Fx.shake(0.8)
			phase = _pending_phase
			_pending_phase = 0
			if phase == 3:
				move_speed = _base_speed * ENRAGED_SPEED
				acceleration *= 1.2
			_attack_cooldowns.clear()
			_cooldown_left = 0.8
			phase_changed.emit(phase)
		&"combo":
			_enter(State.STRIKE)
			_strike_hit = false
			_tween_scale(Vector3.ONE, 0.1, Tween.TRANS_BACK)
			velocity += _facing * _attack["lunge"]
			Audio.play(&"saber_swing", 0.1)
		&"summon":
			_enter(State.STRIKE)
			_summon(_attack.get("scene", &"scout"), _attack.get("count", 2))
		&"pattern":
			_enter(State.STRIKE)
			_pattern_clock = 0.0
			_pattern_angle = randf() * 360.0
			Audio.play(&"grand_waltz", 0.1, -6.0)
		_:
			super()
			if kind == &"slam" and _attack.has("ring"):
				Bullets.ring(self, _target_point + Vector3.UP * 0.8, _attack["ring"], 7.0, Bullets.Kind.ORB, ORB_DAMAGE, randf() * 30.0)
				Audio.play(&"orb_shot", 0.1)


func _strike_update(delta: float) -> void:
	var kind: StringName = _attack.get("kind", &"melee")
	match kind:
		&"roar", &"summon":
			_coast(delta)
			if _state_time >= _attack["recover"]:
				_roaring = false
				_finish_attack()
				_enter(State.CHASE)
		&"combo":
			_coast(delta)
			var player := _find_player()
			if not _strike_hit and _state_time >= 0.06 and player:
				_strike_hit = true
				var to_player := IsoMath.flat(player.global_position - global_position)
				var reach: float = _attack["reach"]
				var in_reach := to_player.length() <= reach and _facing.dot(to_player.normalized()) > 0.3
				_hit_player(player, in_reach, to_player.length() <= reach + DODGE_SLACK, _facing * 8.0)
			if _state_time >= _attack["recover"]:
				if _combo_left > 0:
					_combo_left -= 1
					_attack = _attack.duplicate()
					_attack["windup"] = 0.3
					if player:
						_face(player.global_position - global_position)
					_enter(State.WINDUP)
					_tween_scale(Vector3.ONE * 1.15, 0.3, Tween.TRANS_SINE)
				else:
					_attack = KING_ATTACKS[&"sceptre_combo"]
					_finish_attack()
					_enter(State.CHASE)
		&"pattern":
			velocity.x = 0.0
			velocity.z = 0.0
			var time: float = _attack["time"]
			if _state_time < time:
				_pattern_clock -= delta
				if _pattern_clock <= 0.0:
					_pattern_clock += _attack["interval"]
					_cast_pattern()
			elif _state_time >= time + _attack["recover"]:
				_finish_attack()
				_enter(State.CHASE)
		_:
			super(delta)


func _cast_pattern() -> void:
	var center := global_position + Vector3.UP * 0.9
	var player := _find_player()
	match _attack["pattern"]:
		&"spiral":
			var arms: int = _attack["arms"]
			for arm in arms:
				_shoot_at_angle(center, _pattern_angle + 360.0 * arm / arms, _attack["speed"], Bullets.Kind.ORB, ORB_DAMAGE)
			_pattern_angle += _attack["step"]
		&"triple":
			var arms: int = _attack["arms"]
			for arm in arms:
				_shoot_at_angle(center, _pattern_angle + 360.0 * arm / arms, _attack["speed"], Bullets.Kind.STAR, STAR_DAMAGE, 0.0)
				_shoot_at_angle(center, -_pattern_angle * 1.3 + 360.0 * arm / arms + 60.0, _attack["speed"] * 0.85,
					Bullets.Kind.ORB, ORB_DAMAGE, 0.0, Color(0.6, 0.35, 1.0))
			_pattern_angle += _attack["step"]
		&"fans":
			if player == null:
				return
			var to_player := IsoMath.flat(player.global_position - global_position)
			var base := rad_to_deg(atan2(to_player.z, to_player.x))
			var count: int = _attack["count"]
			var spread: float = _attack["spread"]
			for i in count:
				var angle := base - spread * 0.5 + spread * i / (count - 1)
				_shoot_at_angle(center, angle, _attack["speed"], Bullets.Kind.ORB, ORB_DAMAGE)
			Audio.play(&"orb_shot", 0.1)
		&"rain":
			if player == null:
				return
			var spot := player.global_position + IsoMath.flat(player.velocity) * 0.4
			if randf() < 0.55:
				spot += Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-4.0, 4.0))
			_drop_bauble(spot)
		&"gap_rings":
			var count: int = _attack["count"]
			var gap: int = _attack["gap"]
			var gap_from := randi() % count
			if player:
				var to_player := IsoMath.flat(player.global_position - global_position)
				var angle := fposmod(atan2(to_player.z, to_player.x) + PI + randf_range(-1.2, 1.2), TAU)
				gap_from = int(angle / TAU * count)
			Bullets.ring(self, center, count, _attack["speed"], Bullets.Kind.STAR, STAR_DAMAGE, 0.0, 0.0, gap_from, gap)
			Audio.play(&"orb_shot", 0.05, 2.0)
	if _attack["pattern"] in [&"spiral", &"triple"] and fmod(_state_time, 0.3) < 0.1:
		Audio.play(&"orb_shot", 0.1, -6.0)


func _on_leap_landed() -> void:
	if _attack_name != &"royal_leap":
		return
	Fx.shake(0.9)
	Fx.hitstop(0.08)
	Fx.shockwave(global_position, _attack["radius"] * 0.6, Color(1.0, 0.85, 0.4))
	Fx.snow_burst(global_position + Vector3.UP * 0.3, 40)
	Audio.play(&"slam", 0.05, 2.0)
	Bullets.ring(self, global_position + Vector3.UP * 0.8, LEAP_STARS, 6.5, Bullets.Kind.STAR, STAR_DAMAGE, randf() * 22.0)


func _on_attack_started(attack_name: StringName) -> void:
	if KING_ATTACKS.has(attack_name) and KING_ATTACKS[attack_name]["kind"] == &"combo":
		_combo_left = int(KING_ATTACKS[attack_name].get("hits", 3)) - 1


func _shoot_at_angle(center: Vector3, degrees: float, speed: float, kind: Bullets.Kind, damage: int,
		turn := 0.0, color := Color(0, 0, 0, 0)) -> void:
	var direction := Vector3(cos(deg_to_rad(degrees)), 0.0, sin(deg_to_rad(degrees)))
	Bullets.fire(self, center + direction * 1.2, direction * speed, kind, damage, turn, 0.0, color)


func _drop_bauble(spot: Vector3) -> void:
	var scene := get_tree().current_scene
	var fall: float = _attack["fall"]
	var radius: float = _attack["radius"]
	spot.y = 0.0
	Fx.danger_zone(spot, radius, fall)
	var bauble := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.45
	sphere.height = 0.9
	bauble.mesh = sphere
	bauble.material_override = ModelKit.paint(BAUBLE_COLORS[randi() % BAUBLE_COLORS.size()], true)
	bauble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(bauble)
	bauble.global_position = spot + Vector3.UP * 12.0
	var tween := bauble.create_tween()
	tween.tween_property(bauble, "global_position", spot + Vector3.UP * 0.4, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_bauble_lands.bind(spot, radius))
	tween.tween_callback(bauble.queue_free)


func _bauble_lands(spot: Vector3, radius: float) -> void:
	if not is_inside_tree() or state == State.DEAD:
		return
	Audio.play(&"shatter", 0.15)
	Fx.ice_burst(spot + Vector3.UP * 0.4, 14)
	Fx.shockwave(spot, radius, Color(1.0, 0.5, 0.6))
	var player := _find_player()
	if player:
		var gap := IsoMath.flat(player.global_position - spot).length()
		var hit := HitInfo.new(ORB_DAMAGE + 4, IsoMath.flat(player.global_position - spot).normalized() * 7.0, 0.3, false, self)
		if gap <= radius + 0.3 or (gap <= radius + DODGE_SLACK and player.is_dodging()):
			player.take_hit(hit)
	Bullets.ring(self, spot + Vector3.UP * 0.6, 6, 5.0, Bullets.Kind.ORB, ORB_DAMAGE, randf() * 60.0)


func _summon(kind: StringName, count: int) -> void:
	var scene := SHOOTER_SCENE if kind == &"shooter" else SCOUT_SCENE
	Audio.play(&"roar", 0.2, -6.0)
	for i in count:
		var angle := randf() * TAU
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * randf_range(3.0, 5.0)
		var minion := scene.instantiate() as Node3D
		minion.add_to_group(&"king_minions")
		get_parent().add_child(minion)
		minion.global_position = global_position + offset
		Fx.snow_burst(minion.global_position + Vector3.UP * 0.5, 20)


func _minions() -> int:
	var alive := 0
	for node in get_tree().get_nodes_in_group(&"king_minions"):
		if node.is_in_group(&"enemies"):
			alive += 1
	return alive


func _set_arena() -> void:
	var bullets := Bullets.ensure(get_tree().current_scene)
	if bullets == null:
		return
	for node in get_tree().get_nodes_in_group(&"arena_rooms"):
		var room := node as ArenaRoom
		var bounds := room.inner_bounds()
		if bounds.has_point(Vector3(global_position.x, bounds.position.y + 0.5, global_position.z)):
			bullets.arena = bounds
			return


func _die() -> void:
	Bullets.clear_all(get_tree())
	super()

