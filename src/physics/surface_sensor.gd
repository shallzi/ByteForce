class_name SurfaceSensor
extends Area3D

var current: SurfaceProfile = SlidePhysics.DEFAULT_SURFACE

var _zones: Array[SurfaceZone] = []


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.SURFACES
	monitorable = false
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


func _on_area_entered(area: Area3D) -> void:
	var zone := area as SurfaceZone
	if zone:
		_zones.append(zone)
		_refresh()


func _on_area_exited(area: Area3D) -> void:
	var zone := area as SurfaceZone
	if zone:
		_zones.erase(zone)
		_refresh()


func _refresh() -> void:
	current = SlidePhysics.DEFAULT_SURFACE
	var best_priority := -1
	for zone in _zones:
		if zone.profile and zone.surface_priority >= best_priority:
			best_priority = zone.surface_priority
			current = zone.profile

