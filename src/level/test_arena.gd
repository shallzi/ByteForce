extends Node3D


func _ready() -> void:
	GameState.start_session()
	Audio.play_music(Audio.THEME_MUSIC)
	ShaderWarmup.run(self)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart"):
		GameState.restart()

