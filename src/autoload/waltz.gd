extends Node
## «Ледяной вальс»: the music is a 3/4 waltz and the Nutcracker fights to it.
##
## An action on the beat (saber, snowball, dash) plays the celesta note of
## that beat of the bar (раз — два — три), so a rhythmic player literally
## plays along with the music, and earns style. Three on-beat actions in a
## row charge the Grand Waltz: the next saber swing becomes a golden spin
## that freezes every mouse it touches. The beat ring under the Nutcracker
## (BeatRing) shows the timing; nothing is added to the HUD.

signal beat(index: int, downbeat: bool)
signal judged(on_beat: bool, streak: int)
signal charge_changed(charged: bool)

## Must match WALTZ_BEAT in tools/make_placeholder_sfx.py.
const BEAT := 0.36
const BEATS_PER_BAR := 3
## Seconds either side of a beat that still count as "on the beat".
const WINDOW := 0.075
const CHARGE_STREAK := 3
const STREAK_TIMEOUT := BEAT * 4.0
const CHARGE_TIMEOUT := 3.5
const NOTES := [&"beat_1", &"beat_2", &"beat_3"]

var streak := 0
var charged := false
## Off in tests that need exact damage numbers.
var enabled := true

## Real time, kept in step with the music: hitstop slows the game, not the
## music, and the clock keeps going while the music is not heard yet (web
## builds before the first click, headless tests).
var _clock := 0.0
var _last_ticks := 0
var _last_music := -1.0
var _last_beat := -1
var _last_judged_beat := -1000
var _since_action := 0.0
var _charged_for := 0.0


func _process(delta: float) -> void:
	_tick_clock()
	_since_action += delta
	if charged:
		_charged_for += delta
		if _charged_for > CHARGE_TIMEOUT:
			_set_charged(false)
			streak = 0
	elif streak > 0 and _since_action > STREAK_TIMEOUT:
		streak = 0
	var index := floori(time() / BEAT)
	if index != _last_beat:
		_last_beat = index
		beat.emit(index, posmod(index, BEATS_PER_BAR) == 0)


func reset() -> void:
	streak = 0
	_set_charged(false)
	_last_judged_beat = -1000


## Music time in seconds, in sync with what is heard.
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
	# Snap on a jump (start, loop, seek), ease out small mixing jitter.
	_clock = music if absf(drift) > 0.1 else _clock + drift * 0.25


## 0..1 through the current beat.
func phase() -> float:
	return fposmod(time(), BEAT) / BEAT


## True if the beat coming next is the first of a bar ("раз").
func next_is_downbeat() -> bool:
	return posmod(floori(time() / BEAT) + 1, BEATS_PER_BAR) == 0


## Call when the player acts. Returns true if the action was on the beat.
## One action per beat counts, so mashing does not build a streak.
func judge_action() -> bool:
	if not enabled:
		return false
	var t := time()
	var nearest := roundi(t / BEAT)
	var on_beat := absf(t - nearest * BEAT) <= WINDOW
	_since_action = 0.0
	# A second action on the same beat (saber and snowball together) still
	# counts as in time, but the bar moves on only once per beat.
	if on_beat and nearest == _last_judged_beat:
		return true
	if on_beat:
		_last_judged_beat = nearest
		streak += 1
		Audio.play(NOTES[posmod(nearest, BEATS_PER_BAR)], 0.0, -3.0)
		StyleMeter.register(&"on_beat")
		Events.player_action.emit(&"on_beat")
		if streak >= CHARGE_STREAK and not charged:
			_set_charged(true)
	elif not charged:
		streak = 0
	judged.emit(on_beat, streak)
	return on_beat


## Uses up the Grand Waltz charge, if there is one.
func consume_charge() -> bool:
	if not charged:
		return false
	_set_charged(false)
	streak = 0
	return true


func _set_charged(value: bool) -> void:
	_charged_for = 0.0
	if charged != value:
		charged = value
		charge_changed.emit(value)
