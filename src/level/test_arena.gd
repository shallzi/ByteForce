extends Node3D
## Sandbox arena for tuning mechanics: endless mice from a spawner, no zones,
## no boss. Run it with F6 in the editor; the real game is level.tscn.


func _ready() -> void:
	GameState.start_session()
	Audio.play_music(Audio.THEME_MUSIC)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart"):
		GameState.restart()
