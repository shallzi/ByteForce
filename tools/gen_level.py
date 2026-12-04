"""Writes src/level/level.tscn: three zones in one seamless scene.

    python3 tools/gen_level.py src/level/level.tscn

The level is laid out here in code (rooms, ice, props, waves) and the props
themselves are modelled in code too (src/level/props), so the scene file is
small and every layout change is a one-line edit.
"""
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
]

# LevelProp.Kind and ArenaRoom styles, as in the scripts.
FIR, LAMP, FENCE, FOUNTAIN, FIREPLACE, CANDY_CANE, RUG, BANNER, BRAZIER, CHEESE, MOUSE_HOLE, THRONE, GARLAND = range(13)
WALL_PLAIN, WALL_CASTLE, WALL_INTERIOR = range(3)
FLOOR_PLAIN, FLOOR_PLANKS, FLOOR_CHECKER = range(3)

SUB = """
[sub_resource type="Environment" id="Environment_winter"]
background_mode = 1
background_color = Color(0.5, 0.62, 0.8, 1)
ambient_light_source = 2
ambient_light_color = Color(0.7, 0.76, 0.95, 1)
ambient_light_energy = 0.4

[sub_resource type="BoxShape3D" id="Shape_ground"]
size = Vector3(80, 1, 150)

[sub_resource type="BoxMesh" id="Mesh_ground"]
material = ExtResource("19_snow")
size = Vector3(80, 1, 150)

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


def node(name, type_=None, parent=None, instance=None, attrs="", props=None):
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
    """Position plus a turn around Y in degrees (+90: the prop's +Z faces world +X).

    The basis is written row by row, as Godot stores it in scenes."""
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
    """A StaticBody3D with one collision shape and several meshes (local offsets)."""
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
         wall_style=WALL_PLAIN, floor_style=FLOOR_PLAIN):
    props = {"transform": at(*pos), "script": 'ExtResource("8_room")', "size": f"Vector2({size[0]}, {size[1]})"}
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
            scene = {"scout": "12_scout", "heavy": "13_heavy", "king": "14_king"}[kind]
            node(f"{kind.capitalize()}{s}", "Marker3D", wave_path,
                 props={"transform": at(x, 0, z), "script": 'ExtResource("11_spawn")', "enemy_scene": f'ExtResource("{scene}")'})


def zone(name, pos, title, goal, trigger, entry=None, exit_=None, start_delay=1.0, trigger_offset=None, indoors=False):
    paths = [p for p, g in (("entry_gate", entry), ("exit_gate", exit_)) if g]
    attrs = f'node_paths=PackedStringArray({", ".join(chr(34) + p + chr(34) for p in paths)})' if paths else ""
    if indoors:  # ArtStyle: no snow settles on things under a roof.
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


# --- Root, light, camera, ground ----------------------------------------------
node("Level", "Node3D", None, props={"script": 'ExtResource("1_director")'})
node("WorldEnvironment", "WorldEnvironment", ".", props={"environment": 'SubResource("Environment_winter")'})
node("Sun", "DirectionalLight3D", ".", props={"rotation": "Vector3(-0.872665, 0.523599, 0)",
                                             "light_color": "Color(1, 0.97, 0.92, 1)", "light_energy": "0.65",
                                             "shadow_enabled": "true", "directional_shadow_mode": 0,
                                             "directional_shadow_max_distance": "55.0"})
node("Camera", "Camera3D", ".", attrs='node_paths=PackedStringArray("target")',
     props={"projection": 1, "size": "14.0", "far": "200.0", "script": 'ExtResource("3_camera")',
            "target": 'NodePath("../Player")'})
node("Ground", "StaticBody3D", ".", props={"transform": at(0, -0.5, -38)})
node("Shape", "CollisionShape3D", "Ground", props={"shape": 'SubResource("Shape_ground")'})
node("Mesh", "MeshInstance3D", "Ground", props={"mesh": 'SubResource("Mesh_ground")'})

# --- Zone 1: moonlit garden (interior z -15..15) --------------------------------
# A frozen fountain in the middle of the pond (mice slide into it), lamps with
# warm pools of light, a fenced snowman garden, firs all round.
# The first wave waits a little longer: time to try moving (tutorial step 1).
zone("Courtyard", (0, 0, 0), "ZONE_COURTYARD", "HUD_GOAL", (28, 28), exit_="Gate1", start_delay=4.0)
STONE = (0.62, 0.66, 0.8)
room("Courtyard", (30, 30), door_north=True, wall=STONE, wall_style=WALL_CASTLE)
surface("Courtyard", "IcePond", (-7, 0, -4), (9, 12), "5_ice")
surface("Courtyard", "IcePath", (6, 0, -9), (10, 4), "5_ice")
surface("Courtyard", "Snowdrift", (9, 0, 6), (6, 5), "6_drift", priority=2)
prop("Courtyard", "Fountain", FOUNTAIN, (-7, 0, -4))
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
# Easter egg: a road sign to Karaganda.
node("Signpost", "Node3D", "Courtyard", props={"transform": at(12, 0, 12)})
node("Post", "MeshInstance3D", "Courtyard/Signpost", props={"transform": at(0, 1.1, 0), "mesh": 'SubResource("Mesh_post")'})
node("Board", "MeshInstance3D", "Courtyard/Signpost", props={"transform": at(0, 2.0, 0), "mesh": 'SubResource("Mesh_sign")'})
node("Text", "Label3D", "Courtyard/Signpost", props={
    "transform": at(0, 2.6, 0), "billboard": 1, "text": '"Қарағанды — 4 км"', "font": 'ExtResource("23_signfont")', "font_size": 72,
    "outline_size": 18, "modulate": "Color(1, 0.95, 0.8, 1)"})
waves("Courtyard", [
    [("scout", -8, -10), ("scout", 8, -12), ("scout", 0, -12)],
    [("scout", -12, -2), ("scout", 12, -2), ("scout", -6, -12), ("scout", 6, -12), ("heavy", 0, -11)],
])

node("Gate1", "StaticBody3D", ".", props={"transform": at(0, 0, -15.5), "script": 'ExtResource("9_gate")'})
room(".", (8, 6), door_north=True, door_south=True, wall=STONE, name="Corridor1", pos=(0, 0, -19), wall_style=WALL_CASTLE)

# --- Zone 2: the tree hall (interior z -23..-53) ----------------------------------
# A toy train circles the tree and runs over anything on its rails; presents
# to smash for treats; a fireplace, garlands and candy canes.
zone("TreeHall", (0, 0, -38), "ZONE_TREE_HALL", "ZONE_TREE_HALL_GOAL", (24, 24), entry="Gate1", exit_="Gate2", start_delay=0.8, indoors=True)
room("TreeHall", (30, 30), door_north=True, door_south=True, floor=(0.62, 0.42, 0.26), wall=(0.88, 0.8, 0.66),
     wall_style=WALL_INTERIOR, floor_style=FLOOR_PLANKS)
surface("TreeHall", "IceSlideLeft", (-9, 0, 0), (5, 26), "5_ice")
surface("TreeHall", "IceSlideRight", (9, 0, 0), (5, 26), "5_ice")
surface("TreeHall", "IceSlideBack", (0, 0, -9), (13, 3), "5_ice")
prop("TreeHall", "ChristmasTree", FIR, (0, 0, 0), variant=10)
node("ToyTrain", "Node3D", "TreeHall", props={"script": 'ExtResource("22_train")', "radius": 6.5})
prop("TreeHall", "Fireplace", FIREPLACE, (-14.5, 0, 4), yaw=90)
prop("TreeHall", "RugFireplace", RUG, (-13.2, 0, 4), yaw=90, length=3.2, depth=2.0)
prop("TreeHall", "RugEntrance", RUG, (0, 0, 10.8), variant=1, length=8.0, depth=3.4)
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
waves("TreeHall", [
    [("scout", -10, -10), ("scout", 10, -10), ("scout", 0, -12), ("scout", -12, 4)],
    [("scout", -6, -12), ("scout", 6, -12), ("scout", 12, 6), ("heavy", -10, -6), ("heavy", 10, -6)],
    [("scout", -12, -12), ("scout", 12, -12), ("scout", 0, -13), ("scout", -12, 8), ("scout", 12, 8), ("heavy", 0, -10)],
])

node("Gate2", "StaticBody3D", ".", props={"transform": at(0, 0, -53.5), "script": 'ExtResource("9_gate")'})
room(".", (8, 6), door_north=True, door_south=True, wall=STONE, name="Corridor2", pos=(0, 0, -57), wall_style=WALL_CASTLE)

# --- Zone 3: the Mouse King's throne room (interior z -61..-91) --------------------
# Green braziers, banners with the cheese crest, mouse holes the waves pour
# out of, cheese hoards, and a frozen floor in front of the throne.
zone("ThroneRoom", (0, 0, -76), "ZONE_THRONE", "ZONE_THRONE_GOAL", (24, 22), entry="Gate2", start_delay=1.0, trigger_offset=(0, 0, -1), indoors=True)
room("ThroneRoom", (30, 30), door_south=True, floor=(0.42, 0.36, 0.5), wall=(0.4, 0.37, 0.48),
     wall_style=WALL_CASTLE, floor_style=FLOOR_CHECKER)
# The carpet stops at the ice: what looks like carpet must not be slippery.
prop("ThroneRoom", "RunnerDoor", RUG, (0, 0, 10.4), variant=2, length=3.2, depth=6.4)
prop("ThroneRoom", "RunnerThrone", RUG, (0, 0, -8.6), variant=2, length=3.2, depth=3.0)
# Lure the King onto the ice: he slips and opens up for combos.
surface("ThroneRoom", "FrozenFloor", (0, 0, 0), (14, 14), "5_ice")
prop("ThroneRoom", "Throne", THRONE, (0, 0, -12.2))
for i, (x, z) in enumerate([(-8.5, -4.5), (8.5, -4.5), (-8.5, 8.5), (8.5, 8.5), (-4.2, -11.5), (4.2, -11.5)], 1):
    prop("ThroneRoom", f"Brazier{i}", BRAZIER, (x, 0, z))
for i, (x, z) in enumerate([(-13.8, -10.5), (13.8, -10.5), (-13.8, -1.5), (13.8, -1.5), (-13.8, 7.5), (13.8, 7.5)], 1):
    prop("ThroneRoom", f"Banner{i}", BANNER, (x, 0, z), yaw=90 if x < 0 else -90)
for i, (x, z, v) in enumerate([(-12, -12.8, 0), (12, -12.8, 1), (-12.6, 12.4, 1), (12.6, 12.4, 0)], 1):
    prop("ThroneRoom", f"Cheese{i}", CHEESE, (x, 0, z), yaw=i * 70, variant=v)
for i, (x, z, yaw) in enumerate([(-6, -14.95, 0), (6, -14.95, 0), (-14.95, -8, 90), (14.95, -8, -90),
                                 (-14.95, 4, 90), (14.95, 4, -90)], 1):
    prop("ThroneRoom", f"MouseHole{i}", MOUSE_HOLE, (x, 0, z), yaw=yaw)
waves("ThroneRoom", [
    [("scout", -10, -8), ("scout", 10, -8), ("scout", -10, 4), ("scout", 10, 4), ("heavy", 0, -9)],
    [("king", 0, -9), ("scout", -6, -11), ("scout", 6, -11)],
])

# --- A snowy forest round the castle (no collision needed out there) ---------------
forest = []
for z in range(14, -96, -5):
    for side in (-1, 1):
        for row, offset in enumerate((19.0, 23.5)):
            if (z // 5 + row) % 3 == 2 and row == 1:
                continue
            jitter = ((z * 7 + row * 13 + side * 5) % 7 - 3) * 0.5
            forest.append((side * (offset + jitter * 0.4), z + jitter))
for i, (x, z) in enumerate(forest, 1):
    prop(".", f"ForestFir{i}", FIR, (round(x, 2), 0, round(z, 2)), yaw=(i * 61) % 360, variant=i % 4, shadow=False)

# --- Player and UI ---------------------------------------------------------------
node("Player", None, ".", instance="2_player", props={"transform": at(0, 0, 10)})
node("HUD", None, ".", instance="15_hud")
node("Tutorial", None, ".", instance="18_tutorial")
node("PauseMenu", None, ".", instance="17_pause")
node("ResultsScreen", None, ".", instance="16_results")

# Only the sub-resources something still uses (props replaced the old blocks).
body = "\n\n".join(nodes)
blocks = [b.strip() for b in SUB.split("\n\n") if b.strip()]
used = []
for block in reversed(blocks):  # Materials come before the meshes that use them.
    block_id = block.split('id="')[1].split('"')[0]
    if f'SubResource("{block_id}")' in body + "".join(used):
        used.insert(0, block)
text = "[gd_scene format=3]\n\n"
text += "\n".join(f'[ext_resource type="{t}" path="{p}" id="{i}"]' for t, p, i in EXT) + "\n\n"
text += "\n\n".join(used) + "\n\n" + body + "\n"
out.write_text(text, encoding="utf-8")
print(f"wrote {out} ({len(nodes)} nodes)")
