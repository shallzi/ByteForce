class_name Zone
extends Node3D
## One area of the seamless level (courtyard, tree hall, throne room).
##
## Walking in starts the zone: the gate behind closes and the Wave children
## spawn one after another, each once the previous one is beaten. After the
## last wave the gate ahead opens. No loading screens: all zones live in one
## scene and the camera simply follows the Nutcracker through them.

signal activated(zone: Zone)
signal cleared(zone: Zone)

## Translation keys shown as a banner on entering: the zone's name and a
## short hint of what to do there (optional).
@export var title_key := "ZONE_COURTYARD"
@export var goal_key := ""
## Size of the area that starts the zone (centred on the zone, plus offset).
## Keep it a few metres away from the entry door, so the gate never closes
## on top of the Nutcracker.
@export var trigger_size := Vector2(24.0, 24.0)
@export var trigger_offset := Vector3.ZERO
@export var entry_gate: Gate
@export var exit_gate: Gate
## Pause before the first wave (time to read the banner).
@export var start_delay := 1.0
@export var wave_delay := 1.5

var is_active := false
var is_cleared := false

var _waves: Array[Wave] = []
var _wave_index := -1
var _alive: Array = []
## Counts down to the next wave; negative while a wave is being fought.
var _next_wave_in := -1.0


func _ready() -> void:
	for child in get_children():
		if child is Wave:
			_waves.append(child)
	_build_trigger()


func _physics_process(delta: float) -> void:
	if not is_active:
		return
	_alive = _alive.filter(func(enemy) -> bool: return is_instance_valid(enemy) and enemy.is_in_group(&"enemies"))
	if not _alive.is_empty():
		return
	if _next_wave_in < 0.0:
		# The current wave is beaten.
		if _wave_index >= _waves.size() - 1:
			_clear()
			return
		_next_wave_in = wave_delay
	_next_wave_in -= delta
	if _next_wave_in <= 0.0:
		_next_wave_in = -1.0
		_wave_index += 1
		_alive = _waves[_wave_index].spawn()


## "Wave 2/3" style progress for the HUD.
func wave_progress() -> Vector2i:
	return Vector2i(maxi(_wave_index + 1, 0), _waves.size())


func _activate() -> void:
	is_active = true
	_next_wave_in = start_delay
	if entry_gate:
		entry_gate.close()
	activated.emit(self)
	Events.zone_entered.emit(self)


func _clear() -> void:
	is_active = false
	is_cleared = true
	if exit_gate:
		exit_gate.open()
	cleared.emit(self)
	Events.zone_cleared.emit(self)
	Audio.play(&"zone_clear", 0.0)


func _build_trigger() -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(trigger_size.x, 3.0, trigger_size.y)
	var shape_node := CollisionShape3D.new()
	shape_node.shape = box
	shape_node.position = trigger_offset + Vector3(0.0, 1.5, 0.0)

	var trigger := Area3D.new()
	trigger.name = "EntryTrigger"
	trigger.collision_layer = 0
	trigger.collision_mask = Layers.PLAYER
	trigger.monitorable = false
	trigger.add_child(shape_node)
	add_child(trigger)
	trigger.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is Player and not is_active and not is_cleared:
		_activate()
