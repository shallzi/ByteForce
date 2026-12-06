class_name LevelNavigation
extends Node3D

const CELL := 0.25
const AGENT_RADIUS := 0.5
const AGENT_HEIGHT := 1.0
const AGENT_CLIMB := 0.25


static func bake_level(scene: Node3D) -> LevelNavigation:
	var navigation := LevelNavigation.new()
	navigation.name = "Navigation"
	scene.add_child(navigation)
	navigation.bake()
	return navigation


func bake() -> void:
	var rooms := get_tree().get_nodes_in_group(&"arena_rooms")
	if rooms.is_empty():
		return
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(_template(), source, get_parent())
	for room: ArenaRoom in rooms:
		var navmesh := _template()
		navmesh.filter_baking_aabb = room.inner_bounds()
		NavigationServer3D.bake_from_source_geometry_data(navmesh, source)
		var region := NavigationRegion3D.new()
		region.name = "Nav_" + room.name
		region.navigation_mesh = navmesh
		add_child(region)


static func _template() -> NavigationMesh:
	var navmesh := NavigationMesh.new()
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = Layers.WORLD
	navmesh.cell_size = CELL
	navmesh.cell_height = CELL
	navmesh.agent_radius = AGENT_RADIUS
	navmesh.agent_height = AGENT_HEIGHT
	navmesh.agent_max_climb = AGENT_CLIMB
	navmesh.region_min_size = 4.0
	return navmesh


static func path(world: World3D, from: Vector3, to: Vector3) -> PackedVector3Array:
	var map := world.navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return PackedVector3Array([to])
	var points := NavigationServer3D.map_get_path(map, from, to, true)
	if points.is_empty():
		return PackedVector3Array([to])
	return points

