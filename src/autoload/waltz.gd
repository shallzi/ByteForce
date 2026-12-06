extends Node

signal beat(index: int, downbeat: bool)
signal judged(on_beat: bool, streak: int)

const BEAT := 0.36
const BEATS_PER_BAR := 3
const WINDOW := 0.085
const RING_BEATS := 2
const STREAK_TIMEOUT := BEAT * 4.0
const NOTES := [&"beat_1", &"beat_2", &"beat_3"]

var streak := 0
var enabled := true

var _clock := 0.0
var _last_ticks := 0
var _last_music := -1.0
var _last_beat := -1
var _last_judged_beat := -1000
var _since_action := 0.0


func _process(delta: float) -> void:
	_tick_clock()
	_since_action += delta
	if streak > 0 and _since_action > STREAK_TIMEOUT:
		streak = 0
	var index := floori(time() / BEAT)
	if index != _last_beat:
		_last_beat = index
		beat.emit(index, posmod(index, BEATS_PER_BAR) == 0)


func reset() -> void:
	streak = 0
	_last_judged_beat = -1000


func time() -> float:
	return _clock


func _tick_clock() -> void:
	var ticks := Time.get_ticks_usec()
	if _last_ticks > 0:
		_clock += minf((ticks - _last_ticks) / 1000000.0, 0.25)
	_last_ticks = ticks
	var music := Audio.music_time()
	if music < 0.0 or is_equal_approx(music, _last_music):
		return
	_last_music = music
	var drift := music - _clock
	_clock = music if absf(drift) > 0.1 else _clock + drift * 0.25


func phase() -> float:
	return fposmod(time(), BEAT) / BEAT


func next_is_downbeat() -> bool:
	return posmod(floori(time() / BEAT) + 1, BEATS_PER_BAR) == 0


func ring_phase(ring: int) -> float:
	var span := BEAT * RING_BEATS
	return fposmod(time() + ring * BEAT, span) / span


func ring_lands_on_downbeat(ring: int) -> bool:
	var span := BEAT * RING_BEATS
	var landing := (floori((time() + ring * BEAT) / span) + 1) * RING_BEATS - ring
	return posmod(landing, BEATS_PER_BAR) == 0


func judge_action() -> bool:
	if not enabled:
		return false
	var t := time()
	var nearest := roundi(t / BEAT)
	var on_beat := absf(t - nearest * BEAT) <= WINDOW
	_since_action = 0.0
	if on_beat and nearest == _last_judged_beat:
		return true
	if on_beat:
		_last_judged_beat = nearest
		streak += 1
		Audio.play(NOTES[posmod(nearest, BEATS_PER_BAR)], 0.0, -3.0)
		Events.player_action.emit(&"on_beat")
	else:
		streak = 0
	judged.emit(on_beat, streak)
	return on_beat

