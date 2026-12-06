extends Node

const LEVEL := "res://src/level/level.tscn"
const CROWD := [
	"res://src/enemies/mouse_scout.tscn", "res://src/enemies/mouse_heavy.tscn",
	"res://src/enemies/mouse_shooter.tscn", "res://src/enemies/mouse_scout.tscn",
	"res://src/enemies/mouse_scout.tscn", "res://src/enemies/mouse_heavy.tscn",
	"res://src/enemies/mouse_shooter.tscn", "res://src/enemies/mouse_scout.tscn",
	"res://src/enemies/mouse_scout.tscn", "res://src/enemies/mouse_heavy.tscn",
	"res://src/enemies/mouse_scout.tscn", "res://src/enemies/mouse_shooter.tscn",
]

var _args := {"mice": "10", "rounds": "4", "seconds": "4", "warmup": "4", "zone": "ThroneRoom"}
var _player: Node3D


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		_args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	Settings.persist = false
	GameState.persist = false
	GameState.tutorial_done = true
	seed(12345)
	OS.low_processor_usage_mode_sleep_usec = 0
	for option: Array in [[&"fullscreen", false], [&"vsync", false], [&"fps_limit", 0], [&"shadows", true],
			[&"post_grade", true], [&"render_scale", 1.0], [&"show_fps", false]]:
		Settings.set_option(option[0], option[1])
	var level: Node3D = load(LEVEL).instantiate()
	get_tree().root.add_child.call_deferred(level)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = level
	for zone_name in LevelDirector.ZONES:
		var zone := level.get_node(zone_name) as Zone
		zone.is_cleared = true
		zone.is_active = false
	var tutorial := level.get_node_or_null("Tutorial")
	if tutorial:
		tutorial.queue_free()
	_player = level.get_node("Player")
	var center := (level.get_node(String(_args.zone)) as Node3D).global_position
	_player.global_position = center + Vector3(0.0, 0.5, 4.0)
	if _args.has("at"):
		var at := String(_args.at).split_floats(",")
		_player.global_position = center + Vector3(at[0], 0.5, at[1])
	level.get_node("Camera").call(&"snap")
	if _args.has("zoom"):
		level.get_node("Camera").set(&"size", float(_args.zoom))
	await get_tree().create_timer(1.0).timeout
	var count := int(_args.mice)
	for i in count:
		var enemy: Node3D = load(CROWD[i % CROWD.size()]).instantiate()
		var angle := TAU * i / count
		enemy.position = level.to_local(_player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 6.0)
		level.add_child(enemy)
	if _args.has("king"):
		var king: Node3D = load("res://src/enemies/mouse_king.tscn").instantiate()
		king.position = level.to_local(_player.global_position + Vector3(2.0, 0.0, -2.0))
		level.add_child(king)
	if _args.has("idle"):
		for enemy in get_tree().get_nodes_in_group(&"enemies"):
			enemy.set_physics_process(false)
	if _args.has("frozen"):
		for enemy in get_tree().get_nodes_in_group(&"enemies"):
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
	await _hold(float(_args.warmup))
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy.global_position.distance_to(_player.global_position) > 40.0:
			enemy.queue_free()
	if _args.has("shot"):
		get_tree().root.get_texture().get_image().save_png(String(_args.shot))
	if _args.has("moves"):
		var path := String(_args.moves)
		var actions := [&"attack_saber", &"attack_saber", &"dash", &"attack_saber", &"throw_snowball"]
		for i in actions.size():
			Input.action_press(actions[i])
			await get_tree().create_timer(0.06).timeout
			Input.action_release(actions[i])
			await get_tree().create_timer(0.12).timeout
			get_tree().root.get_texture().get_image().save_png(path % i)
	if _args.has("census"):
		_census([_player] + get_tree().get_nodes_in_group(&"enemies").slice(0, 3))
	var results: Array[float] = []
	for round in int(_args.rounds):
		results.append(await _measure(float(_args.seconds)))
	var mean := 0.0
	for fps in results:
		mean += fps / results.size()
	var line := "BENCH %s mice=%d %s  mean %.1f fps (%.2f ms)  rounds %s  draws %d" % [
		"headless" if DisplayServer.get_name() == "headless" else str(DisplayServer.window_get_size()),
		get_tree().get_nodes_in_group(&"enemies").size(), " ".join(PackedStringArray(["frozen", "idle"].filter(func(f): return _args.has(f)))),
		mean, 1000.0 / mean, str(results.map(func(f): return snappedf(f, 0.1))),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
	print(line)
	if get_tree().root.has_meta(&"bench_report"):
		print((get_tree().root.get_meta(&"bench_report") as Callable).call())
	get_tree().quit()


func _census(bodies: Array) -> void:
	for body: Node in bodies:
		var instances := 0
		var surfaces := 0
		var shadow_surfaces := 0
		var materials := {}
		var kinds := {}
		for node in body.find_children("*", "MeshInstance3D", true, false):
			var mesh_instance := node as MeshInstance3D
			if mesh_instance.mesh == null or not mesh_instance.is_visible_in_tree():
				continue
			instances += 1
			var kind := String(mesh_instance.name).rstrip("0123456789").trim_prefix("@MeshInstance3D@")
			kind = kind if not kind.is_empty() else "part"
			kinds[kind] = kinds.get(kind, 0) + 1
			var count := mesh_instance.mesh.get_surface_count()
			surfaces += count
			if mesh_instance.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				shadow_surfaces += count
			for i in count:
				var material := mesh_instance.get_active_material(i)
				materials[material] = true
		print("census %-28s instances %3d  surfaces %3d  shadow surfaces %3d  materials %d  %s" % [
			body.scene_file_path.get_file() if body.scene_file_path else String(body.name), instances, surfaces, shadow_surfaces, materials.size(), kinds])


func _hold(seconds: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < seconds * 1000.0:
		_player.set(&"health", _player.get(&"max_health"))
		await get_tree().process_frame


func _measure(seconds: float) -> float:
	var frames := 0
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < seconds * 1000000.0:
		_player.set(&"health", _player.get(&"max_health"))
		await get_tree().process_frame
		frames += 1
	return frames / ((Time.get_ticks_usec() - t0) / 1000000.0)

