extends Node

var _failed := 0


func _ready() -> void:
	_scan("res://src")
	_scan("res://tests")
	print("check_scripts: %d failed" % _failed)
	get_tree().quit(1 if _failed > 0 else 0)


func _scan(dir_path: String) -> void:
	for file in DirAccess.get_files_at(dir_path):
		if file.ends_with(".gd"):
			var path := dir_path.path_join(file)
			var script := load(path) as GDScript
			if script == null or not script.can_instantiate():
				_failed += 1
				print("FAILED: ", path)
	for sub in DirAccess.get_directories_at(dir_path):
		_scan(dir_path.path_join(sub))

