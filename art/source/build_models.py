"""Build the editable Dungeon Guards collection and export Godot's lightweight models.

Run with Blender's Python interpreter:
    blender -b -t 2 --python art/source/build_models.py
"""
from pathlib import Path
from math import radians, sin, cos, tau

import bpy
from mathutils import Vector


SOURCE_DIR = Path(__file__).resolve().parent
MODEL_DIR = SOURCE_DIR.parent / "models"
MODEL_DIR.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)


def palette(name, hex_color, metallic=0.0, roughness=0.75, glow=0.0):
    def linear(channel):
        return channel / 12.92 if channel <= 0.04045 else ((channel + 0.055) / 1.055) ** 2.4

    rgb = tuple(linear(int(hex_color[i:i + 2], 16) / 255) for i in (0, 2, 4))
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    if glow:
        shader.inputs["Emission Color"].default_value = mat.diffuse_color
        shader.inputs["Emission Strength"].default_value = glow
    return mat


leather = palette("Bark leather", "3c2820")
sole = palette("Boot soles", "211a19")
charcoal = palette("Dark canvas", "222932")
cold_iron = palette("Cold iron", "8a9ba0", 0.48, 0.38)
iron_edge = palette("Silver edges", "b9c3bd", 0.52, 0.32)
bronze = palette("Hammered brass", "c68b46", 0.55, 0.37)
oak = palette("Dark oak", "644335")
teal = palette("Juniper cloth", "38796b")
deep_teal = palette("Juniper hood", "2a534e")
sage = palette("Green trim", "84b5a0")
skin = palette("Copper skin", "bc8261")
light_skin = palette("Ochre skin", "d7a679")
shadow = palette("Visor and eye", "201e22")
blue = palette("Steel blue wool", "324456")
red = palette("Ember scarf", "974d3a")
rust = palette("Oxide steel", "654b49", 0.28)
ember = palette("Bright red tabard", "a84745")
brown = palette("Rat fur", "61505b")
warm_gray = palette("Rat muzzle", "b08077")
pink = palette("Rat ears", "bc716f")
amber = palette("Rat iris", "ffae57", glow=0.4)
ivory = palette("Ivory", "e5d8ae")
lamp = palette("Lamp glass", "ffde82", glow=2.0)
yellow = palette("Miner canvas", "be8840")
wick = palette("Lantern patina", "385b58", 0.25)


def empty(name, location, collection, parent=None):
    obj = bpy.data.objects.new(name, None)
    collection.objects.link(obj)
    obj.parent = parent
    obj.location = location
    obj.empty_display_size = 0.08
    return obj


def finish(name, mat, collection, parent):
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    if collection not in obj.users_collection:
        collection.objects.link(obj)
    for linked in list(obj.users_collection):
        if linked != collection:
            linked.objects.unlink(obj)
    obj.parent = parent
    return obj


def block(name, point, dimensions, mat, collection, parent, angle=(0, 0, 0), bevel=0.025):
    bpy.ops.mesh.primitive_cube_add(size=1, location=point)
    obj = finish(name, mat, collection, parent)
    obj.dimensions = dimensions
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler = tuple(radians(value) for value in angle)
    if bevel:
        modifier = obj.modifiers.new(name="Soft edge", type="BEVEL")
        modifier.width = bevel
        modifier.segments = 1
    return obj


def facet(name, point, radii, mat, collection, parent, detail=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=1, location=point)
    obj = finish(name, mat, collection, parent)
    obj.scale = radii
    return obj


def tube(name, start, end, radius, mat, collection, parent, tip=None, vertices=8):
    a, b = Vector(start), Vector(end)
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices, radius1=radius, radius2=radius if tip is None else tip,
        depth=(b - a).length, location=(a + b) / 2,
    )
    obj = finish(name, mat, collection, parent)
    obj.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    return obj


def torso(collection, root, coat):
    rings = [(0.52, 0.20, 0.15), (0.83, 0.225, 0.15), (1.12, 0.285, 0.16), (1.20, 0.15, 0.12)]
    vertices = []
    for z, width, depth in rings:
        vertices.extend((cos(i * tau / 8) * width, sin(i * tau / 8) * depth, z) for i in range(8))
    faces = [tuple(reversed(range(8))), tuple(range(24, 32))]
    for row in range(3):
        for i in range(8):
            a, b = row * 8 + i, row * 8 + (i + 1) % 8
            faces.append((a, b, b + 8, a + 8))
    mesh = bpy.data.meshes.new("Tailored coat")
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new("Tailored coat", mesh)
    collection.objects.link(obj)
    obj.parent = root
    obj.data.materials.append(coat)


def humanoid(collection, root, style):
    coat, accent, face = {
        "rogue": (deep_teal, sage, skin),
        "fighter": (blue, red, light_skin),
        "guard": (leather, ember, skin),
        "miner": (yellow, leather, skin),
    }[style]
    torso(collection, root, coat)
    block("Waist belt", (0, 0, 0.72), (0.46, 0.32, 0.075), leather, collection, root)
    block("Buckle", (0.025, -0.173, 0.723), (0.10, 0.045, 0.077), bronze, collection, root)
    block("Satchel", (-0.20, 0.022, 0.65), (0.125, 0.165, 0.22), oak, collection, root, angle=(8, 4, 7))
    facet("Head", (0, -0.013, 1.335), (0.151, 0.137, 0.181), face, collection, root)
    facet("Nose", (0, -0.147, 1.325), (0.041, 0.061, 0.039), face, collection, root)
    for sign in [-1, 1]:
        side = "Left" if sign < 0 else "Right"
        leg = empty(side + "Leg", (sign * 0.119, 0.018, 0.61), collection, root)
        block(side + " trousers", (0, 0, -0.20), (0.17, 0.177, 0.37), charcoal, collection, leg, bevel=0.035)
        block(side + " greave", (0, -0.035, -0.35), (0.17, 0.15, 0.23), leather, collection, leg)
        block(side + " boot", (0, -0.075, -0.52), (0.196, 0.29, 0.147), leather, collection, leg)
        block(side + " sole", (0, -0.069, -0.584), (0.204, 0.28, 0.045), sole, collection, leg, bevel=0.011)
        arm = empty(side + "Arm", (sign * 0.266, 0, 1.08), collection, root)
        arm.rotation_euler.y = radians(sign * -8)
        facet(side + " shoulder", (sign * 0.02, 0, -0.041),
              (0.14, 0.149, 0.13), accent, collection, arm)
        block(side + " sleeve", (sign * 0.032, -0.01, -0.149),
              (0.145, 0.16, 0.27), coat, collection, arm)
        block(side + " bracer", (sign * 0.029, -0.031, -0.273),
              (0.139, 0.145, 0.153), rust if style == "guard" else leather, collection, arm)
        facet(side + " glove", (sign * 0.027, -0.054, -0.373),
              (0.079, 0.083, 0.088), leather, collection, arm)
        block(side + " eye", (sign * 0.06, -0.142, 1.36),
              (0.057, 0.022, 0.019), shadow, collection, root, bevel=0.003)

    right, left = bpy.data.objects.get("RightArm"), bpy.data.objects.get("LeftArm")
    # Blender adds numeric suffixes to repeated names; use the local hierarchy.
    for joint in root.children:
        if joint.name.startswith("RightArm"):
            right = joint
        if joint.name.startswith("LeftArm"):
            left = joint

    if style == "rogue":
        facet("Pointed hood", (0, 0.038, 1.397), (0.21, 0.21, 0.223), teal, collection, root)
        facet("Hood shadow", (0, -0.134, 1.36), (0.151, 0.057, 0.141), shadow, collection, root)
        facet("Face under hood", (0, -0.165, 1.343), (0.095, 0.039, 0.105), face, collection, root)
        for sign in [-1, 1]:
            block("Glint beneath hood", (sign * 0.044, -0.202, 1.36),
                  (0.026, 0.006, 0.01), ivory, collection, root, bevel=0.001)
        block("Scarf", (0.009, -0.074, 1.246), (0.30, 0.23, 0.105), teal, collection, root, angle=(0, -9, -6))
        block("Cloak", (0.013, 0.144, 0.735), (0.45, 0.082, 0.82), teal, collection, root, angle=(-11, 0, 7), bevel=0.041)
        blade(collection, right, (0.028, -0.083, -0.35), 0.31)
        tube("Lockpicks", (-0.177, -0.19, 0.63), (-0.20, -0.19, 0.80), 0.012, bronze, collection, root)
    elif style in {"fighter", "guard"}:
        armor = cold_iron if style == "fighter" else rust
        facet("Helmet", (0, 0.012, 1.435), (0.187, 0.166, 0.192), armor, collection, root)
        block("Brow plate", (0, -0.13, 1.406), (0.29, 0.157, 0.10), armor, collection, root)
        block("Nasal guard", (0, -0.219, 1.354), (0.056, 0.057, 0.138), armor, collection, root)
        for sign in [-1, 1]:
            block("Cheek guard", (sign * 0.12, -0.102, 1.30),
                  (0.094, 0.14, 0.12), armor, collection, root, angle=(0, -sign * 13, 0))
        block("Chest armor", (0, -0.094, 0.986), (0.43, 0.219, 0.27), armor, collection, root, bevel=0.072)
        block("Tabard", (0.035, -0.201, 0.794), (0.185, 0.038, 0.43), accent, collection, root, angle=(0, 8, 0))
        if style == "fighter":
            right.rotation_euler.x = radians(-22)
            blade(collection, right, (0.023, -0.085, -0.35), 0.53)
            shield_at = (-0.08, -0.20, -0.19)
            tube("Shield rim", (shield_at[0], -0.15, shield_at[2]), shield_at,
                 0.267, bronze, collection, left, vertices=10)
            tube("Shield face", shield_at, (-0.08, -0.232, -0.19),
                 0.239, teal, collection, left, vertices=10)
            facet("Shield boss", (-0.08, -0.257, -0.19), (0.08, 0.044, 0.08), cold_iron, collection, left)
        else:
            block("Steel faceplate", (0, -0.151, 1.336), (0.245, 0.122, 0.149), rust, collection, root)
            block("Visor slit", (0, -0.221, 1.365), (0.197, 0.020, 0.019), shadow, collection, root, bevel=0.003)
            facet("Helmet crest", (0, 0.007, 1.56), (0.059, 0.16, 0.134), ember, collection, root)
            tube("Spear shaft", (0.057, -0.13, -0.94), (0.057, -0.13, 0.61), 0.044, oak, collection, right)
            tube("Spear head", (0.057, -0.13, 0.53), (0.057, -0.13, 0.86), 0.121, cold_iron, collection, right, tip=0, vertices=4)
    else:
        facet("Miner's helmet", (0, 0.004, 1.434), (0.194, 0.181, 0.13), bronze, collection, root)
        block("Helmet rim", (0, -0.016, 1.409), (0.44, 0.423, 0.057), yellow, collection, root)
        block("Lamp housing", (0, -0.174, 1.451), (0.13, 0.12, 0.12), iron_edge, collection, root)
        block("Helmet lamp", (0, -0.231, 1.452), (0.095, 0.03, 0.079), lamp, collection, root)
        block("Work apron", (0.015, -0.148, 0.875), (0.28, 0.057, 0.334), oak, collection, root)


def blade(collection, parent, grip, length):
    x, y, z = grip
    tube("Wrapped hilt", (x, y, z + 0.073), (x, y, z - 0.10), 0.036, leather, collection, parent)
    block("Cross guard", (x, y, z - 0.082), (0.166, 0.05, 0.037), bronze, collection, parent, bevel=0.010)
    tube("Faceted blade", (x, y, z - 0.092), (x, y, z - 0.092 - length), 0.059,
         iron_edge, collection, parent, tip=0, vertices=4)


def rat(collection, root):
    facet("Shoulders", (0, -0.135, 0.365), (0.301, 0.334, 0.285), brown, collection, root)
    facet("Haunches", (0, 0.23, 0.26), (0.303, 0.355, 0.226), brown, collection, root)
    facet("Head", (0, -0.411, 0.271), (0.227, 0.273, 0.188), brown, collection, root)
    facet("Muzzle", (0, -0.595, 0.213), (0.129, 0.187, 0.101), warm_gray, collection, root)
    facet("Nose", (0, -0.757, 0.236), (0.058, 0.058, 0.043), shadow, collection, root)
    for sign in [-1, 1]:
        x = sign * 0.163
        ear = facet("Ear", (x, -0.33, 0.463), (0.100, 0.054, 0.147), brown, collection, root)
        ear.rotation_euler.y = radians(sign * 22)
        inner = facet("Ear lining", (x, -0.372, 0.47), (0.07, 0.023, 0.107), pink, collection, root)
        inner.rotation_euler.y = radians(sign * 20)
        facet("Eye", (sign * 0.151, -0.535, 0.316), (0.055, 0.043, 0.045), amber, collection, root)
        facet("Pupil", (sign * 0.164, -0.568, 0.317), (0.021, 0.018, 0.027), shadow, collection, root)
        tube("Incisor", (sign * 0.05, -0.715, 0.163), (sign * 0.05, -0.727, 0.085), 0.027, ivory, collection, root, tip=0.018)
        for y in [-0.24, 0.29]:
            foot = empty(("Left" if sign < 0 else "Right") + ("Leg" if y < 0 else "HindLeg"),
                         (sign * 0.20, y, 0.22), collection, root)
            facet("Paw", (sign * 0.048, -0.03, -0.15), (0.112, 0.146, 0.072), warm_gray, collection, foot)
    tail = [(0.02, .45, .24), (.15, .67, .12), (.33, .86, .10), (.55, .92, .089), (.69, .85, .08)]
    for i in range(4):
        tube("Tail", tail[i], tail[i + 1], 0.064 - i * 0.013, pink, collection, root, tip=0.053 - i * 0.012)


def lantern(collection, root):
    block("Footing", (0, 0, 0.055), (0.32, 0.32, 0.11), wick, collection, root)
    block("Glass lantern", (0, 0, 0.23), (0.20, 0.20, 0.27), lamp, collection, root)
    for x in [-0.112, 0.112]:
        for y in [-0.112, 0.112]:
            tube("Corner metalwork", (x, y, 0.08), (x, y, 0.375), 0.021, bronze, collection, root)
    tube("Riveted hood", (0, 0, 0.34), (0, 0, 0.49), 0.237, wick, collection, root, tip=0.083, vertices=4)
    tube("Copper handle", (-0.08, 0, 0.46), (0.08, 0, 0.46), 0.034, bronze, collection, root)


def create(name, action, index):
    collection = bpy.data.collections.new(name.capitalize())
    bpy.context.scene.collection.children.link(collection)
    root = empty(name.capitalize(), (0, 0, 0), collection)
    action(collection, root)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in collection.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = root
    if name in {"miner", "lantern"}:
        bpy.ops.export_scene.gltf(
            filepath=str(MODEL_DIR / (name + ".glb")), export_format="GLB",
            use_selection=True, export_apply=True, export_animations=False, export_materials="EXPORT",
        )
    root.location.x = index * 2.25
    return root


if __name__ == "__main__":
    assets = [
        ("rogue", lambda col, root: humanoid(col, root, "rogue")),
        ("fighter", lambda col, root: humanoid(col, root, "fighter")),
        ("guard", lambda col, root: humanoid(col, root, "guard")),
        ("cave_rat", rat),
        ("miner", lambda col, root: humanoid(col, root, "miner")),
        ("lantern", lantern),
    ]
    for index, (name, action) in enumerate(assets):
        create(name, action, index)

    for workspace in bpy.data.workspaces:
        for screen in workspace.screens:
            for area in screen.areas:
                if area.type == "VIEW_3D":
                    area.spaces.active.region_3d.view_location = (5.3, 0, 0.7)
                    area.spaces.active.region_3d.view_distance = 12.5
                    area.spaces.active.shading.color_type = "MATERIAL"

    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE_DIR / "gruvevakten.blend"))
