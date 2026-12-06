import math
import sys
from pathlib import Path

out = Path(sys.argv[1])

EXT = [
    ("Script", "res://src/level/level_director.gd", "1_director"),
    ("PackedScene", "res://src/player/player.tscn", "2_player"),
    ("Script", "res://src/camera/iso_camera.gd", "3_camera"),
    ("Script", "res://src/physics/surface_zone.gd", "4_surface"),
    ("Resource", "res://src/physics/surfaces/ice.tres", "5_ice"),
    ("Resource", "res://src/physics/surfaces/drift.tres", "6_drift"),
    ("Script", "res://src/level/zone.gd", "7_zone"),
    ("Script", "res://src/level/arena_room.gd", "8_room"),
    ("Script", "res://src/level/gate.gd", "9_gate"),
    ("Script", "res://src/level/wave.gd", "10_wave"),
    ("Script", "res://src/level/spawn_point.gd", "11_spawn"),
    ("PackedScene", "res://src/enemies/mouse_scout.tscn", "12_scout"),
    ("PackedScene", "res://src/enemies/mouse_heavy.tscn", "13_heavy"),
    ("PackedScene", "res://src/enemies/mouse_king.tscn", "14_king"),
    ("PackedScene", "res://src/ui/hud.tscn", "15_hud"),
    ("PackedScene", "res://src/ui/results_screen.tscn", "16_results"),
    ("PackedScene", "res://src/ui/pause_menu.tscn", "17_pause"),
    ("PackedScene", "res://src/ui/tutorial.tscn", "18_tutorial"),
    ("Material", "res://src/visual/materials/snow_ground.tres", "19_snow"),
    ("Script", "res://src/level/props/level_prop.gd", "20_prop"),
    ("Script", "res://src/level/props/gift_box.gd", "21_gift"),
    ("Script", "res://src/level/props/toy_train.gd", "22_train"),
    ("FontVariation", "res://src/ui/fonts/strong.tres", "23_signfont"),
    ("PackedScene", "res://src/enemies/mouse_shooter.tscn", "24_shooter"),
    ("Script", "res://src/level/staircase.gd", "25_stairs"),
    ("Script", "res://src/level/props/snow_heap.gd", "26_heap"),
    ("Script", "res://src/level/props/nut_pile.gd", "27_nuts"),
    ("Script", "res://src/level/props/cracked_wall.gd", "28_cracked"),
    ("Script", "res://src/level/props/pendulum.gd", "29_pendulum"),
    ("Script", "res://src/fx/atmosphere.gd", "30_atmosphere"),
]

(FIR, LAMP, FENCE, FOUNTAIN, FIREPLACE, CANDY_CANE, RUG, BANNER, BRAZIER, CHEESE, MOUSE_HOLE, THRONE, GARLAND,
 MINER_STATUE, BARREL, SACK, SHELF, CLOCK, PATH, WINDOW, CANDELABRA, WREATH) = range(22)
WALL_PLAIN, WALL_CASTLE, WALL_INTERIOR = range(3)
FLOOR_PLAIN, FLOOR_PLANKS, FLOOR_CHECKER, FLOOR_HERRINGBONE, FLOOR_TILES, FLOOR_MARBLE = range(6)

SUB = """
[sub_resource type="Environment" id="Environment_winter"]
background_mode = 1
background_color = Color(0.05, 0.07, 0.17, 1)
ambient_light_source = 2
ambient_light_color = Color(0.46, 0.52, 0.92, 1)
ambient_light_energy = 0.5
tonemap_mode = 2
tonemap_exposure = 1.0
tonemap_white = 5.0
glow_enabled = true
glow_intensity = 0.55
glow_strength = 0.9
glow_bloom = 0.0
glow_blend_mode = 1
glow_hdr_threshold = 0.95

[sub_resource type="BoxShape3D" id="Shape_ground"]
size = Vector3(80, 1, 92)

[sub_resource type="BoxMesh" id="Mesh_ground"]
material = ExtResource("19_snow")
size = Vector3(80, 1, 92)

[sub_resource type="StandardMaterial3D" id="Mat_slab"]
albedo_color = Color(0.12, 0.1, 0.13, 1)

[sub_resource type="BoxShape3D" id="Shape_slab2"]
size = Vector3(40, 1, 58)

[sub_resource type="BoxMesh" id="Mesh_slab2"]
material = SubResource("Mat_slab")
size = Vector3(40, 1, 58)

[sub_resource type="BoxShape3D" id="Shape_slab3"]
size = Vector3(44, 1, 96)

[sub_resource type="BoxMesh" id="Mesh_slab3"]
material = SubResource("Mat_slab")
size = Vector3(44, 1, 96)

[sub_resource type="StandardMaterial3D" id="Mat_gift_red"]
albedo_color = Color(0.75, 0.1, 0.14, 1)

[sub_resource type="StandardMaterial3D" id="Mat_gift_green"]
albedo_color = Color(0.1, 0.48, 0.25, 1)

[sub_resource type="BoxShape3D" id="Shape_gift"]
size = Vector3(1.6, 1.6, 1.6)

[sub_resource type="BoxMesh" id="Mesh_gift_red"]
material = SubResource("Mat_gift_red")
size = Vector3(1.6, 1.6, 1.6)

[sub_resource type="BoxMesh" id="Mesh_gift_green"]
material = SubResource("Mat_gift_green")
size = Vector3(1.6, 1.6, 1.6)

[sub_resource type="StandardMaterial3D" id="Mat_snowman"]
albedo_color = Color(0.92, 0.95, 1, 1)

[sub_resource type="StandardMaterial3D" id="Mat_coal"]
albedo_color = Color(0.08, 0.08, 0.1, 1)

[sub_resource type="StandardMaterial3D" id="Mat_carrot"]
albedo_color = Color(1, 0.5, 0.1, 1)

[sub_resource type="CylinderShape3D" id="Shape_snowman"]
height = 2.6
radius = 0.8

[sub_resource type="SphereMesh" id="Mesh_snow_big"]
material = SubResource("Mat_snowman")
radius = 0.8
height = 1.6

[sub_resource type="SphereMesh" id="Mesh_snow_mid"]
material = SubResource("Mat_snowman")
radius = 0.55
height = 1.1

[sub_resource type="SphereMesh" id="Mesh_snow_small"]
material = SubResource("Mat_snowman")
radius = 0.38
height = 0.76

[sub_resource type="SphereMesh" id="Mesh_coal"]
material = SubResource("Mat_coal")
radius = 0.06
height = 0.12

[sub_resource type="SphereMesh" id="Mesh_carrot"]
material = SubResource("Mat_carrot")
radius = 0.08
height = 0.16

[sub_resource type="StandardMaterial3D" id="Mat_wood"]
albedo_color = Color(0.45, 0.28, 0.15, 1)

[sub_resource type="CylinderMesh" id="Mesh_post"]
material = SubResource("Mat_wood")
top_radius = 0.08
bottom_radius = 0.08
height = 2.2

[sub_resource type="BoxMesh" id="Mesh_sign"]
material = SubResource("Mat_wood")
size = Vector3(1.8, 0.5, 0.08)

[sub_resource type="StandardMaterial3D" id="Mat_tree"]
albedo_color = Color(0.1, 0.42, 0.22, 1)

[sub_resource type="StandardMaterial3D" id="Mat_gold"]
albedo_color = Color(0.95, 0.75, 0.25, 1)
metallic = 0.7
roughness = 0.3
emission_enabled = true
emission = Color(0.4, 0.3, 0.05, 1)

[sub_resource type="StandardMaterial3D" id="Mat_ornament_red"]
albedo_color = Color(0.85, 0.1, 0.15, 1)
metallic = 0.5
roughness = 0.2

[sub_resource type="CylinderShape3D" id="Shape_tree"]
height = 6.0
radius = 2.0

[sub_resource type="CylinderMesh" id="Mesh_trunk"]
material = SubResource("Mat_wood")
top_radius = 0.45
bottom_radius = 0.5
height = 1.0

[sub_resource type="CylinderMesh" id="Mesh_tree_low"]
material = SubResource("Mat_tree")
top_radius = 0.0
bottom_radius = 3.0
height = 2.6

[sub_resource type="CylinderMesh" id="Mesh_tree_mid"]
material = SubResource("Mat_tree")
top_radius = 0.0
bottom_radius = 2.3
height = 2.3

[sub_resource type="CylinderMesh" id="Mesh_tree_top"]
material = SubResource("Mat_tree")
top_radius = 0.0
bottom_radius = 1.5
height = 2.0

[sub_resource type="SphereMesh" id="Mesh_star"]
material = SubResource("Mat_gold")
radius = 0.35
height = 0.7

[sub_resource type="SphereMesh" id="Mesh_ornament_red"]
material = SubResource("Mat_ornament_red")
radius = 0.2
height = 0.4

[sub_resource type="SphereMesh" id="Mesh_ornament_gold"]
material = SubResource("Mat_gold")
radius = 0.18
height = 0.36

[sub_resource type="StandardMaterial3D" id="Mat_stone"]
albedo_color = Color(0.55, 0.52, 0.6, 1)

[sub_resource type="CylinderShape3D" id="Shape_pillar"]
height = 3.0
radius = 0.8

[sub_resource type="CylinderMesh" id="Mesh_pillar"]
material = SubResource("Mat_stone")
top_radius = 0.7
bottom_radius = 0.8
height = 3.0

[sub_resource type="StandardMaterial3D" id="Mat_throne_red"]
albedo_color = Color(0.55, 0.06, 0.12, 1)

[sub_resource type="BoxShape3D" id="Shape_throne"]
size = Vector3(4, 4, 3)

[sub_resource type="BoxMesh" id="Mesh_throne_base"]
material = SubResource("Mat_gold")
size = Vector3(4, 1, 3)

[sub_resource type="BoxMesh" id="Mesh_throne_seat"]
material = SubResource("Mat_throne_red")
size = Vector3(2.4, 0.5, 1.8)

[sub_resource type="BoxMesh" id="Mesh_throne_back"]
material = SubResource("Mat_throne_red")
size = Vector3(2.8, 3, 0.6)
"""

nodes = []


UPPER_FLOORS_X = 60


def _upper_floor(parent, props):
    if parent != "." or not props or "transform" not in props:
        return False
    numbers = str(props["transform"]).split("(", 1)[-1].rstrip(")").split(",")
    return len(numbers) == 12 and float(numbers[9]) >= UPPER_FLOORS_X


def node(name, type_=None, parent=None, instance=None, attrs="", props=None):
    if _upper_floor(parent, props) and "groups=" not in attrs:
        attrs = (attrs + ' groups=["indoors"]').strip()
    header = f'[node name="{name}"'
    if type_:
        header += f' type="{type_}"'
    if parent is not None:
        header += f' parent="{parent}"'
    if instance:
        header += f' instance=ExtResource("{instance}")'
    if attrs:
        header += " " + attrs
    header += "]"
    lines = [header] + [f"{k} = {v}" for k, v in (props or {}).items()]
    nodes.append("\n".join(lines))


def at(x, y, z, yaw=0.0):
    c = round(math.cos(math.radians(yaw)), 6)
    s_ = round(math.sin(math.radians(yaw)), 6)
    return f"Transform3D({c}, 0, {s_}, 0, 1, 0, {-s_}, 0, {c}, {x}, {y}, {z})"


def prop(parent, name, kind, pos, yaw=0.0, variant=0, length=None, depth=None, shadow=True):
    props = {"transform": at(*pos, yaw), "script": 'ExtResource("20_prop")', "kind": kind}
    if not shadow:
        props["casts_shadow"] = "false"
    if variant:
        props["variant"] = variant
    if length is not None:
        props["length"] = length
    if depth is not None:
        props["depth"] = depth
    node(name, "Node3D", parent, props=props)


def gift_box(parent, name, pos, variant=0, size=1.0, yaw=0.0):
    node(name, "StaticBody3D", parent, props={"transform": at(pos[0], 0, pos[1], yaw), "script": 'ExtResource("21_gift")',
                                              "size": size, "variant": variant})


def static_prop(parent, name, pos, shape, meshes, shape_y=0.0):
    node(name, "StaticBody3D", parent, props={"transform": at(*pos)})
    path = f"{parent}/{name}" if parent != "." else name
    node("Shape", "CollisionShape3D", path, props={"transform": at(0, shape_y, 0), "shape": f'SubResource("{shape}")'})
    for i, (mesh, offset) in enumerate(meshes):
        node(f"Mesh{i + 1}", "MeshInstance3D", path, props={"transform": at(*offset), "mesh": f'SubResource("{mesh}")'})


def gift(parent, name, pos, color):
    static_prop(parent, name, pos, "Shape_gift", [(f"Mesh_gift_{color}", (0, 0, 0))])


def surface(parent, name, pos, size, profile, priority=None):
    props = {"transform": at(*pos), "script": 'ExtResource("4_surface")', "profile": f'ExtResource("{profile}")',
             "size": f"Vector2({size[0]}, {size[1]})"}
    if priority:
        props["surface_priority"] = priority
    node(name, "Area3D", parent, props=props)


def room(parent, size, door_north=False, door_south=False, floor=None, wall=None, name="Room", pos=(0, 0, 0),
         wall_style=WALL_PLAIN, floor_style=FLOOR_PLAIN, floor_b=None):
    props = {"transform": at(*pos), "script": 'ExtResource("8_room")', "size": f"Vector2({size[0]}, {size[1]})"}
    if floor_b:
        props["floor_color_b"] = f"Color({floor_b[0]}, {floor_b[1]}, {floor_b[2]}, 1)"
    if wall_style:
        props["wall_style"] = wall_style
    if floor_style:
        props["floor_style"] = floor_style
    if door_north:
        props["door_north"] = "true"
    if door_south:
        props["door_south"] = "true"
    if floor:
        props["floor_color"] = f"Color({floor[0]}, {floor[1]}, {floor[2]}, 1)"
    if wall:
        props["wall_color"] = f"Color({wall[0]}, {wall[1]}, {wall[2]}, 1)"
    node(name, "Node3D", parent, props=props)


def waves(zone, wave_list):
    for w, spawns in enumerate(wave_list, 1):
        wave_path = f"{zone}/Wave{w}"
        node(f"Wave{w}", "Node3D", zone, props={"script": 'ExtResource("10_wave")'})
        for s, (kind, x, z) in enumerate(spawns, 1):
            scene = {"scout": "12_scout", "heavy": "13_heavy", "king": "14_king", "shooter": "24_shooter"}[kind]
            node(f"{kind.capitalize()}{s}", "Marker3D", wave_path,
                 props={"transform": at(x, 0, z), "script": 'ExtResource("11_spawn")', "enemy_scene": f'ExtResource("{scene}")'})


def heap(parent, name, pos):
    node(name, "Node3D", parent, props={"transform": at(*pos), "script": 'ExtResource("26_heap")'})


def nuts(parent, name, pos):
    node(name, "Node3D", parent, props={"transform": at(*pos), "script": 'ExtResource("27_nuts")'})


def staircase(name, pos, destination, floor_index, title, mood):
    props = {"transform": at(*pos), "script": 'ExtResource("25_stairs")', "destination": f'NodePath("../{destination}")',
             "floor_index": floor_index, "title_key": f'"{title}"'}
    for key, value in mood.items():
        props[key] = f"Color({value[0]}, {value[1]}, {value[2]}, 1)" if isinstance(value, tuple) else value
    node(name, "Node3D", ".", attrs='node_paths=PackedStringArray("destination")', props=props)


def zone(name, pos, title, goal, trigger, entry=None, exit_=None, start_delay=1.0, trigger_offset=None, indoors=False):
    paths = [p for p, g in (("entry_gate", entry), ("exit_gate", exit_)) if g]
    attrs = f'node_paths=PackedStringArray({", ".join(chr(34) + p + chr(34) for p in paths)})' if paths else ""
    if indoors:
        attrs = (attrs + ' groups=["indoors"]').strip()
    props = {"transform": at(*pos), "script": 'ExtResource("7_zone")', "title_key": f'"{title}"',
             "goal_key": f'"{goal}"', "trigger_size": f"Vector2({trigger[0]}, {trigger[1]})"}
    if trigger_offset:
        props["trigger_offset"] = f"Vector3({trigger_offset[0]}, {trigger_offset[1]}, {trigger_offset[2]})"
    if entry:
        props["entry_gate"] = f'NodePath("../{entry}")'
    if exit_:
        props["exit_gate"] = f'NodePath("../{exit_}")'
    props["start_delay"] = start_delay
    node(name, "Node3D", ".", attrs=attrs, props=props)


node("Level", "Node3D", None, props={"script": 'ExtResource("1_director")'})
node("WorldEnvironment", "WorldEnvironment", ".", props={"environment": 'SubResource("Environment_winter")'})
node("Sun", "DirectionalLight3D", ".", props={"rotation": "Vector3(-0.663225, 0.20944, 0)",
                                             "light_color": "Color(1, 0.66, 0.42, 1)", "light_energy": "1.2",
                                             "shadow_enabled": "true", "directional_shadow_mode": 0,
                                             "directional_shadow_max_distance": "55.0"})
node("Camera", "Camera3D", ".", attrs='node_paths=PackedStringArray("target")',
     props={"projection": 1, "size": "14.0", "far": "200.0", "script": 'ExtResource("3_camera")',
            "target": 'NodePath("../Player")'})
node("Ground", "StaticBody3D", ".", props={"transform": at(0, -0.5, -24)})
node("Shape", "CollisionShape3D", "Ground", props={"shape": 'SubResource("Shape_ground")'})
node("Mesh", "MeshInstance3D", "Ground", props={"mesh": 'SubResource("Mesh_ground")'})

zone("Courtyard", (0, 0, 0), "ZONE_COURTYARD", "HUD_GOAL", (28, 28), exit_="Gate1", start_delay=4.0)
STONE = (0.44, 0.47, 0.64)
room("Courtyard", (30, 30), door_north=True, wall=STONE, wall_style=WALL_CASTLE)
surface("Courtyard", "IcePond", (-7, 0, -4), (9, 12), "5_ice")
surface("Courtyard", "IcePath", (6, 0, -9), (10, 4), "5_ice")
surface("Courtyard", "Snowdrift", (9, 0, 6), (6, 5), "6_drift", priority=2)
prop("Courtyard", "Fountain", FOUNTAIN, (-7, 0, -4))
prop("Courtyard", "Path", PATH, (-0.4, 0, -0.5), length=2.4, depth=29.0, shadow=False)
for i, (x, z) in enumerate([(2.5, 6), (-1.6, -7.5), (12.6, -12.6), (-12.6, 12.6)], 1):
    prop("Courtyard", f"Lamp{i}", LAMP, (x, 0, z))
for i, (x, z, v) in enumerate([(-13.2, -13.2, 1), (-10.6, -13.7, 2), (-13.7, -10.2, 3), (13.3, -6.5, 0), (13.6, -3.4, 2),
                               (-13.5, 4.8, 1), (-13.6, 8.4, 3), (7.8, 13.5, 0), (-9.5, 13.5, 2), (2.6, 13.7, 3)], 1):
    prop("Courtyard", f"Fir{i}", FIR, (x, 0, z), yaw=i * 47, variant=v)
prop("Courtyard", "FenceIcePath", FENCE, (8.0, 0, -6.4), length=4.5)
prop("Courtyard", "FenceGardenSouth", FENCE, (-6.0, 0, 11.2), length=4.5)
prop("Courtyard", "FenceGardenWest", FENCE, (-8.8, 0, 8.2), yaw=90, length=3.0)
gift_box("Courtyard", "GiftRed", (10, -3), variant=0, size=1.3, yaw=15)
gift_box("Courtyard", "GiftSmall", (11.4, -1.6), variant=2, size=0.8, yaw=-20)
gift_box("Courtyard", "GiftGreen", (-11, 11), variant=1, size=1.2)
gift_box("Courtyard", "GiftGold", (4.2, 1.5), variant=3, size=0.8, yaw=40)
static_prop("Courtyard", "Snowman", (-6, 0, 8), "Shape_snowman", [
    ("Mesh_snow_big", (0, 0.8, 0)), ("Mesh_snow_mid", (0, 1.9, 0)), ("Mesh_snow_small", (0, 2.7, 0)),
    ("Mesh_coal", (-0.13, 2.8, -0.33)), ("Mesh_coal", (0.13, 2.8, -0.33)), ("Mesh_carrot", (0, 2.68, -0.4)),
], shape_y=1.3)
node("Signpost", "Node3D", "Courtyard", props={"transform": at(12, 0, 12)})
node("Post", "MeshInstance3D", "Courtyard/Signpost", props={"transform": at(0, 1.1, 0), "mesh": 'SubResource("Mesh_post")'})
node("Board", "MeshInstance3D", "Courtyard/Signpost", props={"transform": at(0, 2.0, 0), "mesh": 'SubResource("Mesh_sign")'})
node("Text", "Label3D", "Courtyard/Signpost", props={
    "transform": at(0, 2.6, 0), "billboard": 1, "text": '"Қарағанды — 4 км"', "font": 'ExtResource("23_signfont")', "font_size": 72,
    "outline_size": 18, "modulate": "Color(1, 0.95, 0.8, 1)"})
prop("Courtyard", "MinerStatue", MINER_STATUE, (11.6, 0, 8.4), yaw=30)
heap("Courtyard", "SnowHeap1", (10.5, 0, 4.2))
heap("Courtyard", "SnowHeap2", (-12.2, 0, -6.5))
waves("Courtyard", [
    [("scout", -8, -10), ("scout", 8, -12), ("scout", 0, -12)],
    [("scout", -12, -2), ("scout", 12, -2), ("scout", -6, -12), ("scout", 6, -12), ("heavy", 0, -11)],
])

node("Gate1", "StaticBody3D", ".", props={"transform": at(0, 0, -15.5), "script": 'ExtResource("9_gate")'})
room(".", (8, 6), door_north=True, door_south=True, wall=STONE, name="Corridor1", pos=(0, 0, -19), wall_style=WALL_CASTLE)

zone("TreeHall", (0, 0, -38), "ZONE_TREE_HALL", "ZONE_TREE_HALL_GOAL", (24, 24), entry="Gate1", exit_="Gate2", start_delay=0.8, indoors=True)
room("TreeHall", (30, 30), door_north=True, door_south=True, floor=(0.74, 0.5, 0.27), wall=(0.88, 0.8, 0.66),
     wall_style=WALL_INTERIOR, floor_style=FLOOR_HERRINGBONE, floor_b=(0.58, 0.35, 0.17))
surface("TreeHall", "IceSlideLeft", (-9, 0, 0), (5, 26), "5_ice")
surface("TreeHall", "IceSlideRight", (9, 0, 0), (5, 26), "5_ice")
surface("TreeHall", "IceSlideBack", (0, 0, -9), (13, 3), "5_ice")
prop("TreeHall", "ChristmasTree", FIR, (0, 0, 0), variant=10)
node("ToyTrain", "Node3D", "TreeHall", props={"script": 'ExtResource("22_train")', "radius": 6.5})
prop("TreeHall", "Fireplace", FIREPLACE, (-14.5, 0, 4), yaw=90)
prop("TreeHall", "RugFireplace", RUG, (-13.2, 0, 4), yaw=90, length=3.2, depth=2.0)
prop("TreeHall", "RugEntrance", RUG, (0, 0, 10.8), variant=4, length=8.0, depth=3.4)
for i, x in enumerate([-12.0, -6.6, 6.6, 12.0], 1):
    prop("TreeHall", f"WindowNorth{i}", WINDOW, (x, 0, -14.98), shadow=False)
for i, z in enumerate([-11.0, -6.5, -2.0, 11.0], 1):
    prop("TreeHall", f"WindowWest{i}", WINDOW, (-14.98, 0, z), yaw=90, shadow=False)
for i, x in enumerate([-9.3, 9.3], 1):
    prop("TreeHall", f"Wreath{i}", WREATH, (x, 1.15, -14.98), shadow=False)
for i, z in enumerate([1.3, 6.7], 1):
    prop("TreeHall", f"Candelabra{i}", CANDELABRA, (-13.9, 0, z), yaw=90)
for i, (x, z) in enumerate([(-13.3, -13.3), (13.3, -13.3), (-13.3, 13.3), (13.3, 13.3), (-5.6, -13.6), (5.6, -13.6)], 1):
    prop("TreeHall", f"CandyCane{i}", CANDY_CANE, (x, 0, z), yaw=180 if x > 0 else 0)
for name, pos, yaw, length in [("GarlandNorthW", (-9.5, 1.98, -14.95), 0, 10.0), ("GarlandNorthE", (9.5, 1.98, -14.95), 0, 10.0),
                               ("GarlandSouthW", (-9.5, 1.98, 14.95), 180, 10.0), ("GarlandSouthE", (9.5, 1.98, 14.95), 180, 10.0),
                               ("GarlandEast", (14.95, 1.98, 0), -90, 28.0),
                               ("GarlandWestN", (-14.95, 1.98, -6.5), 90, 15.0), ("GarlandWestS", (-14.95, 1.98, 10.5), 90, 7.0)]:
    prop("TreeHall", name, GARLAND, pos, yaw=yaw, length=length)
for i, (x, z, v, size, yaw) in enumerate([(3.1, 3.2, 0, 1.1, 10), (4.2, 2.0, 2, 0.7, -25), (-3.3, 3.3, 1, 1.0, 30),
                                          (-2.5, -3.7, 3, 0.9, 5), (3.5, -2.9, 4, 0.8, -40), (-12.2, 12.2, 4, 1.2, 0),
                                          (12.4, 11.0, 0, 1.0, 20)], 1):
    gift_box("TreeHall", f"Gift{i}", (x, z), variant=v, size=size, yaw=yaw)
heap("TreeHall", "SnowHeap1", (12.8, 0, -6))
heap("TreeHall", "SnowHeap2", (-12.8, 0, -7.5))
waves("TreeHall", [
    [("scout", -10, -10), ("scout", 10, -10), ("scout", 0, -12), ("scout", -12, 4)],
    [("scout", -6, -12), ("scout", 6, -12), ("scout", 12, 6), ("heavy", -10, -6), ("heavy", 10, -6)],
    [("scout", -12, -12), ("scout", 12, -12), ("scout", 0, -13), ("scout", -12, 8), ("scout", 12, 8), ("heavy", 0, -10)],
])

node("Gate2", "StaticBody3D", ".", props={"transform": at(0, 0, -53.5), "script": 'ExtResource("9_gate")'})
room(".", (8, 6), door_south=True, wall=STONE, name="StairHall1", pos=(0, 0, -57), wall_style=WALL_CASTLE)
PANTRY_MOOD = {"background": (0.1, 0.055, 0.035), "ambient": (0.95, 0.66, 0.46), "ambient_energy": 0.55,
               "sun_color": (1.0, 0.74, 0.5), "sun_energy": 0.6}
GALLERY_MOOD = {"background": (0.035, 0.035, 0.1), "ambient": (0.5, 0.52, 0.98), "ambient_energy": 0.5,
                "sun_color": (0.72, 0.78, 1.0), "sun_energy": 0.7}
staircase("Stairs1", (0, 0, -55.6), "Floor2Arrival", 2, "FLOOR_2", PANTRY_MOOD)

node("Slab2", "StaticBody3D", ".", props={"transform": at(120, -0.5, -17)})
node("Shape", "CollisionShape3D", "Slab2", props={"shape": 'SubResource("Shape_slab2")'})
node("Mesh", "MeshInstance3D", "Slab2", props={"mesh": 'SubResource("Mesh_slab2")'})
WOOD_WALL = (0.74, 0.55, 0.4)
TERRACOTTA = (0.78, 0.64, 0.48)
TERRACOTTA_B = (0.66, 0.52, 0.38)
node("Floor2Arrival", "Marker3D", ".", props={"transform": at(120, 0, 7.4)})
room(".", (8, 6), door_north=True, floor=TERRACOTTA, wall=WOOD_WALL, name="Landing2", pos=(120, 0, 6),
     wall_style=WALL_INTERIOR, floor_style=FLOOR_TILES, floor_b=TERRACOTTA_B)
node("Gate3", "StaticBody3D", ".", props={"transform": at(120, 0, 2.5), "script": 'ExtResource("9_gate")', "starts_open": "true"})
zone("Pantry", (120, 0, -14), "ZONE_PANTRY", "ZONE_PANTRY_GOAL", (26, 26), entry="Gate3", exit_="Gate4", start_delay=1.2, indoors=True)
room("Pantry", (32, 32), door_north=True, door_south=True, floor=TERRACOTTA, wall=WOOD_WALL,
     wall_style=WALL_INTERIOR, floor_style=FLOOR_TILES, floor_b=TERRACOTTA_B)
surface("Pantry", "FrozenMilk", (0, 0, -2), (10, 7), "5_ice")
surface("Pantry", "FlourDrift", (-10, 0, 8), (6, 5), "6_drift", priority=2)
for i, (x, z, length) in enumerate([(-9, -15.4, 9.0), (9, -15.4, 9.0)], 1):
    prop("Pantry", f"ShelfNorth{i}", SHELF, (x, 0, z), length=length, variant=i)
for i, (z, side) in enumerate([(-7, -1), (5, -1), (-7, 1), (5, 1)], 1):
    prop("Pantry", f"ShelfSide{i}", SHELF, (side * 15.4, 0, z), yaw=90 if side < 0 else -90, length=6.0, variant=i + 2)
for i, (x, z, v) in enumerate([(-12.5, -12.5, 1), (12.6, -12.4, 0), (-12.8, 12.6, 0), (6.5, 9.5, 1)], 1):
    prop("Pantry", f"Barrel{i}", BARREL, (x, 0, z), variant=v)
for i, (x, z) in enumerate([(-5.5, -12.8), (12.6, 12.5), (-3.5, 12.8)], 1):
    prop("Pantry", f"Sack{i}", SACK, (x, 0, z), variant=i)
for i, (x, z, v) in enumerate([(9.5, -6.5, 0), (-9.0, 1.5, 1)], 1):
    prop("Pantry", f"Cheese{i}", CHEESE, (x, 0, z), yaw=i * 50, variant=v)
prop("Pantry", "Fireplace", FIREPLACE, (15.0, 0, 11.5), yaw=-90)
for i, z in enumerate([-13.0, -1.0], 1):
    prop("Pantry", f"Window{i}", WINDOW, (-15.98, 0, z), yaw=90, variant=1, shadow=False)
prop("Pantry", "Chillies", GARLAND, (-15.95, 1.98, 12.0), yaw=90, variant=1, length=7.0)
for i, x in enumerate([-4.25, 4.25], 1):
    prop("Pantry", f"Sconce{i}", CANDELABRA, (x, 1.15, -15.98), variant=1, shadow=False)
for i, (x, z) in enumerate([(-12.5, -12.5), (-12.8, 12.6), (6.5, 9.5)], 1):
    prop("Pantry", f"Candles{i}", CANDELABRA, (x, 1.0, z), yaw=i * 70, variant=2, shadow=False)
prop("Pantry", "RagRug", RUG, (0, 0, 9.5), variant=3, length=4.2, depth=2.6)
prop("Pantry", "RagRugFire", RUG, (13.0, 0, 11.5), yaw=90, variant=3, length=3.2, depth=2.0)
for i, (x, z) in enumerate([(-6, 14), (6, 14), (0, -13.5)], 1):
    prop("Pantry", f"Lamp{i}", LAMP, (x, 0, z))
nuts("Pantry", "NutPile1", (-6.5, 0, 6.5))
nuts("Pantry", "NutPile2", (7.0, 0, -9.5))
heap("Pantry", "SnowHeap1", (-13.2, 0, -2.0))
heap("Pantry", "SnowHeap2", (13.0, 0, 3.0))
waves("Pantry", [
    [("scout", -8, -10), ("scout", 8, -10), ("scout", 0, -12), ("shooter", -12, -12), ("shooter", 12, -12)],
    [("heavy", 0, -10), ("scout", -12, 0), ("scout", 12, 0), ("shooter", -12, -13), ("shooter", 12, -13), ("scout", 0, -13)],
    [("heavy", -8, -10), ("heavy", 8, -10), ("shooter", 0, -13), ("shooter", -13, 4), ("shooter", 13, 4),
     ("scout", -4, -12), ("scout", 4, -12)],
])
node("Gate4", "StaticBody3D", ".", props={"transform": at(120, 0, -30.5), "script": 'ExtResource("9_gate")'})
room(".", (8, 10), door_south=True, floor=(0.4, 0.32, 0.26), wall=(0.62, 0.46, 0.36), name="Vault", pos=(120, 0, -36),
     wall_style=WALL_CASTLE)
nuts(".", "VaultNuts1", (117.6, 0, -32.0))
nuts(".", "VaultNuts2", (122.4, 0, -32.0))
node("CrackedWall", "StaticBody3D", ".", props={"transform": at(120, 0, -34.6), "script": 'ExtResource("28_cracked")', "width": 8.0})
staircase("Stairs2", (120, 0, -37.2), "Floor3Arrival", 3, "FLOOR_3", GALLERY_MOOD)

node("Slab3", "StaticBody3D", ".", props={"transform": at(240, -0.5, -34)})
node("Shape", "CollisionShape3D", "Slab3", props={"shape": 'SubResource("Shape_slab3")'})
node("Mesh", "MeshInstance3D", "Slab3", props={"mesh": 'SubResource("Mesh_slab3")'})
GALLERY_WALL = (0.46, 0.52, 0.7)
MARBLE = (0.88, 0.86, 0.82)
MARBLE_B = (0.4, 0.45, 0.6)
node("Floor3Arrival", "Marker3D", ".", props={"transform": at(240, 0, 7.4)})
room(".", (8, 6), door_north=True, floor=MARBLE, wall=GALLERY_WALL, name="Landing3", pos=(240, 0, 6),
     wall_style=WALL_CASTLE, floor_style=FLOOR_MARBLE, floor_b=MARBLE_B)
node("Gate5", "StaticBody3D", ".", props={"transform": at(240, 0, 2.5), "script": 'ExtResource("9_gate")', "starts_open": "true"})
zone("Gallery", (240, 0, -15), "ZONE_GALLERY", "ZONE_GALLERY_GOAL", (24, 28), entry="Gate5", exit_="Gate6", start_delay=1.2, indoors=True)
room("Gallery", (30, 34), door_north=True, door_south=True, floor=MARBLE, wall=GALLERY_WALL,
     wall_style=WALL_INTERIOR, floor_style=FLOOR_MARBLE, floor_b=MARBLE_B)
for i, (x, z, phase) in enumerate([(-6, 7, 0.0), (6, 7, 3.14), (0, -3, 1.57), (-6, -12, 0.8), (6, -12, 2.4)], 1):
    node(f"Pendulum{i}", "Node3D", "Gallery", props={"transform": at(x, 0, z), "script": 'ExtResource("29_pendulum")', "phase": phase})
for i, (x, z, yaw) in enumerate([(-14.4, -13, 90), (-14.4, -1, 90), (-14.4, 11, 90), (14.4, -13, -90), (14.4, -1, -90),
                                 (14.4, 11, -90), (-7, -16.4, 0), (7, -16.4, 0)], 1):
    prop("Gallery", f"Clock{i}", CLOCK, (x, 0, z), yaw=yaw)
for i, (x, z) in enumerate([(-11, 15), (11, 15), (-11, -15.5), (11, -15.5)], 1):
    prop("Gallery", f"Lamp{i}", LAMP, (x, 0, z))
prop("Gallery", "Runner", RUG, (0, 0, 13.5), variant=5, length=3.2, depth=5.0)
for i, z in enumerate([-7.0, 5.0], 1):
    prop("Gallery", f"WindowWest{i}", WINDOW, (-14.98, 0, z), yaw=90, shadow=False)
for i, x in enumerate([-12.6, -4.9, 4.9, 12.6], 1):
    prop("Gallery", f"WindowNorth{i}", WINDOW, (x, 0, -16.98), shadow=False)
for name, pos, yaw, length in [("TinselWestN", (-14.95, 1.98, -7.0), 90, 10.0), ("TinselWestS", (-14.95, 1.98, 5.0), 90, 10.0),
                               ("TinselNorthW", (-11.3, 1.98, -16.95), 0, 6.6), ("TinselNorthE", (11.3, 1.98, -16.95), 0, 6.6)]:
    prop("Gallery", name, GARLAND, pos, yaw=yaw, variant=2, length=length)
surface("Gallery", "Polished", (0, 0, -8), (8, 8), "5_ice")
heap("Gallery", "SnowHeap1", (-12.5, 0, 4.5))
heap("Gallery", "SnowHeap2", (12.5, 0, -7.0))
waves("Gallery", [
    [("scout", -10, -12), ("scout", 10, -12), ("shooter", -12, -14), ("shooter", 12, -14), ("scout", 0, -14)],
    [("heavy", -6, -14), ("heavy", 6, -14), ("shooter", -12, -6), ("shooter", 12, -6), ("scout", 0, -15),
     ("scout", -10, 4), ("scout", 10, 4)],
    [("heavy", 0, -15), ("shooter", -12, -15), ("shooter", 12, -15), ("shooter", 0, -16), ("scout", -12, 0),
     ("scout", 12, 0), ("scout", -9, -9), ("scout", 9, -9)],
])
node("Gate6", "StaticBody3D", ".", props={"transform": at(240, 0, -32.5), "script": 'ExtResource("9_gate")'})
room(".", (8, 6), door_north=True, door_south=True, wall=GALLERY_WALL, name="Corridor3", pos=(240, 0, -36), wall_style=WALL_CASTLE)
node("Gate7", "StaticBody3D", ".", props={"transform": at(240, 0, -39.5), "script": 'ExtResource("9_gate")', "starts_open": "true"})

zone("ThroneRoom", (240, 0, -57), "ZONE_THRONE", "ZONE_THRONE_GOAL", (28, 26), entry="Gate7", start_delay=1.0, trigger_offset=(0, 0, -1), indoors=True)
room("ThroneRoom", (34, 34), door_south=True, floor=(0.42, 0.36, 0.5), wall=(0.4, 0.37, 0.48),
     wall_style=WALL_CASTLE, floor_style=FLOOR_CHECKER)
prop("ThroneRoom", "RunnerDoor", RUG, (0, 0, 12.2), variant=2, length=3.2, depth=8.0)
prop("ThroneRoom", "RunnerThrone", RUG, (0, 0, -10.2), variant=2, length=3.2, depth=3.0)
surface("ThroneRoom", "FrozenFloor", (0, 0, 0), (15, 15), "5_ice")
prop("ThroneRoom", "Throne", THRONE, (0, 0, -14.2))
for i, (x, z) in enumerate([(-9.6, -5.1), (9.6, -5.1), (-9.6, 9.6), (9.6, 9.6), (-4.7, -13), (4.7, -13)], 1):
    prop("ThroneRoom", f"Brazier{i}", BRAZIER, (x, 0, z))
for i, (x, z) in enumerate([(-15.8, -12), (15.8, -12), (-15.8, -1.7), (15.8, -1.7), (-15.8, 8.5), (15.8, 8.5)], 1):
    prop("ThroneRoom", f"Banner{i}", BANNER, (x, 0, z), yaw=90 if x < 0 else -90)
for i, (x, z, v) in enumerate([(-13.6, -14.5, 0), (13.6, -14.5, 1), (-14.2, 14.1, 1), (14.2, 14.1, 0)], 1):
    prop("ThroneRoom", f"Cheese{i}", CHEESE, (x, 0, z), yaw=i * 70, variant=v)
for i, (x, z, yaw) in enumerate([(-6.8, -16.95, 0), (6.8, -16.95, 0), (-16.95, -9, 90), (16.95, -9, -90),
                                 (-16.95, 4.5, 90), (16.95, 4.5, -90)], 1):
    prop("ThroneRoom", f"MouseHole{i}", MOUSE_HOLE, (x, 0, z), yaw=yaw)
heap("ThroneRoom", "SnowHeap1", (-14.5, 0, 1.5))
heap("ThroneRoom", "SnowHeap2", (14.5, 0, 1.5))
waves("ThroneRoom", [
    [("scout", -10, -8), ("scout", 10, -8), ("shooter", -12, -12), ("shooter", 12, -12), ("heavy", 0, -10)],
    [("king", 0, -10)],
])

forest = []
for z in range(14, -68, -5):
    for side in (-1, 1):
        for row, offset in enumerate((19.0, 23.5)):
            if (z // 5 + row) % 3 == 2 and row == 1:
                continue
            jitter = ((z * 7 + row * 13 + side * 5) % 7 - 3) * 0.5
            forest.append((side * (offset + jitter * 0.4), z + jitter))
for i, (x, z) in enumerate(forest, 1):
    prop(".", f"ForestFir{i}", FIR, (round(x, 2), 0, round(z, 2)), yaw=(i * 61) % 360, variant=i % 4, shadow=False)

node("Player", None, ".", instance="2_player", props={"transform": at(0, 0, 10)})
node("Atmosphere", "Node3D", ".", props={"script": 'ExtResource("30_atmosphere")'})
node("HUD", None, ".", instance="15_hud")
node("Tutorial", None, ".", instance="18_tutorial")
node("PauseMenu", None, ".", instance="17_pause")
node("ResultsScreen", None, ".", instance="16_results")

body = "\n\n".join(nodes)
blocks = [b.strip() for b in SUB.split("\n\n") if b.strip()]
used = []
for block in reversed(blocks):
    block_id = block.split('id="')[1].split('"')[0]
    if f'SubResource("{block_id}")' in body + "".join(used):
        used.insert(0, block)
text = "[gd_scene format=3]\n\n"
text += "\n".join(f'[ext_resource type="{t}" path="{p}" id="{i}"]' for t, p, i in EXT) + "\n\n"
text += "\n\n".join(used) + "\n\n" + body + "\n"
out.write_text(text, encoding="utf-8")
print(f"wrote {out} ({len(nodes)} nodes)")

