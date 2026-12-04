extends Node3D
## Root of the playable level: courtyard → tree hall → throne room, all in
## one seamless scene. Starts the session and ends it in victory when the
## Mouse King falls (defeat is handled by GameState when the player dies).


func _ready() -> void:
	GameState.start_session()
	Audio.play_music(Audio.THEME_MUSIC)
	Events.enemy_killed.connect(_on_enemy_killed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart"):
		GameState.restart()


func _on_enemy_killed(enemy: Node3D) -> void:
	if not enemy.is_in_group(&"boss"):
		return
	Fx.hitstop(0.3)
	Fx.shake(1.0)
	# Ends right away, so a late hit can't turn the win into a defeat; the
	# results screen waits a moment on its own.
	GameState.end_session(true)
