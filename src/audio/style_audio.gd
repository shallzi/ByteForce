extends Node

const DRIVE_LAYER := 1
const LEAD_LAYER := 2
const DRIVE_RANK := 3
const LEAD_RANK := 4


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	StyleMeter.rank_changed.connect(_on_rank_changed)
	StyleMeter.ranked_up.connect(_on_ranked_up)
	StyleMeter.ranked_down.connect(_on_ranked_down)


func _on_rank_changed(new_rank: int, _old_rank: int) -> void:
	apply_layers(new_rank)


func apply_layers(for_rank: int) -> void:
	Audio.set_music_layer(DRIVE_LAYER, for_rank >= DRIVE_RANK, 0.6 if for_rank >= DRIVE_RANK else 1.6)
	Audio.set_music_layer(LEAD_LAYER, for_rank >= LEAD_RANK, 0.5 if for_rank >= LEAD_RANK else 1.4)


func _on_ranked_up(new_rank: int) -> void:
	Audio.play(StringName("rank_up_%d" % clampi(new_rank, 1, 6)), 0.0, -2.0 + new_rank * 0.6)


func _on_ranked_down(_new_rank: int, _old_rank: int, from_damage: bool) -> void:
	if from_damage:
		Audio.play(&"rank_down", 0.04, -1.0)

