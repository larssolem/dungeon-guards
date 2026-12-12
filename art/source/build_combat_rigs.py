"""Rig the Blender fighter and guard for the editable animation collection."""
from math import radians
from pathlib import Path
import bpy
from mathutils import Matrix

HERE = Path(__file__).resolve().parent

BONES = {
    "root": ((0,0,0), (0,0,.27), None),
    "body": ((0,0,.61), (0,0,1.19), "root"),
    "head": ((0,0,1.20), (0,0,1.50), "body"),
    "arm.L": ((-.266,0,1.08), (-.266,0,1.35), "body"),
    "arm.R": ((.266,0,1.08), (.266,0,1.35), "body"),
    "leg.L": ((-.119,.018,.61), (-.119,.018,.89), "root"),
    "leg.R": ((.119,.018,.61), (.119,.018,.89), "root"),
}
JOINTS = {"LeftArm":"arm.L", "RightArm":"arm.R", "LeftLeg":"leg.L", "RightLeg":"leg.R"}
HEAD_PARTS = ("Head", "Helmet", "Brow plate", "Nasal guard", "Cheek guard", "Steel faceplate", "Visor slit", "Nose", "Left eye", "Right eye")


def bind(collection, name):
    old_root = next(obj for obj in collection.objects if obj.parent is None)
    old_root.location = (0,0,0)
    bpy.context.view_layer.update()
    data = bpy.data.armatures.new(name + " skeleton")
    rig = bpy.data.objects.new(name + " rig", data)
    rig.show_in_front = True
    collection.objects.link(rig)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for bone_name, (head, tail, parent) in BONES.items():
        bone = data.edit_bones.new(bone_name)
        bone.head = head
        bone.tail = tail
        if parent:
            bone.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")

    meshes = [obj for obj in collection.objects if obj.type == "MESH"]
    for obj in meshes:
        old_parent = obj.parent.name.split(".")[0]
        target = JOINTS.get(old_parent)
        if not target:
            target = "head" if obj.name.startswith(HEAD_PARTS) else "body"
        transform = obj.matrix_world.copy()
        obj.parent = rig
        obj.matrix_parent_inverse = Matrix.Identity(4)
        obj.matrix_world = transform
        group = obj.vertex_groups.new(name=target)
        group.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
        modifier = obj.modifiers.new("Combat skin", "ARMATURE")
        modifier.object = rig
    for obj in list(collection.objects):
        if obj.type == "EMPTY":
            bpy.data.objects.remove(obj, do_unlink=True)
    return rig


def pose(rig, frame, rotations, lift=0.0):
    for bone in rig.pose.bones:
        bone.rotation_mode = "XYZ"
        bone.rotation_euler = tuple(radians(x) for x in rotations.get(bone.name, (0,0,0)))
        # The root's local Y axis is vertical in Blender.
        bone.location = (0,lift,0) if bone.name == "root" else (0,0,0)
        bone.keyframe_insert(data_path="rotation_euler", frame=frame)
        if bone.name == "root":
            bone.keyframe_insert(data_path="location", frame=frame)


def clips(rig, guard):
    store = rig.animation_data_create()
    spear = 20 if guard else 0
    ready = {"arm.L":(-19,0,-9),"arm.R":(spear,0,12),"leg.L":(-12,0,0),"leg.R":(10,0,0)}
    windup = {"body":(-9,-13,3),"arm.L":(-30,4,-18),"arm.R":((-30 if guard else 47),16,28),
              "leg.L":(-24,0,0),"leg.R":(15,0,0)}
    swing = {"body":(15,21,-4),"arm.L":(5,0,-14),"arm.R":((72 if guard else -79),-24,9),
             "leg.L":(-13,0,0),"leg.R":(21,0,0)}
    hit = {"body":(-23,-8,12),"head":(-15,0,8),"arm.L":(12,0,-23),"arm.R":(21,0,34),
           "leg.L":(-12,0,0),"leg.R":(12,0,0)}
    fallen = {"root":(-86,0,-12),"body":(-6,-17,0),"arm.L":(14,0,-32),"arm.R":(-18,0,40),
              "leg.L":(18,0,-3),"leg.R":(-9,0,6)}
    walk_a = {"body":(5,2,0),"arm.L":(10,0,-5),"arm.R":(-13+spear,0,3),"leg.L":(-29,0,0),"leg.R":(23,0,0)}
    walk_b = {"body":(5,-2,0),"arm.L":(-9,0,-5),"arm.R":(13+spear,0,3),"leg.L":(23,0,0),"leg.R":(-29,0,0)}
    walk_mid = {"body":(5,0,0),"leg.L":(0,0,0),"leg.R":(0,0,0),"arm.R":(spear,0,2)}
    frames = {
        "idle": [(1,ready,.018),(20,ready,.025),(41,ready,.018)],
        "walk": [(1,walk_a,.0),(7,walk_mid,.017),(13,walk_b,.0),(19,walk_mid,.017),(25,walk_a,.0)],
        "strike": [(1,ready,.018),(7,windup,.023),(13,swing,.025),(18,swing,.014),(29,ready,.018)],
        "recoil": [(1,ready,.018),(5,hit,.009),(14,ready,.018),(20,ready,.018)],
        "fall": [(1,ready,.018),(6,hit,.013),(15,fallen,.15),(27,fallen,.15),(33,fallen,.15)],
    }
    for name, samples in frames.items():
        action = bpy.data.actions.new(name)
        store.action = action
        for frame, rotation, lift in samples:
            pose(rig, frame, rotation, lift)
        slot = store.action_slot
        store.action = None
        track = store.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, 1, action)
        strip.action_slot = slot
        track.mute = True


if __name__ == "__main__":
    bpy.ops.wm.open_mainfile(filepath=str(HERE / "gruvevakten.blend"))
    bpy.context.scene.render.fps = 30
    keep = {"Fighter", "Guard"}
    for col in list(bpy.context.scene.collection.children):
        if col.name not in keep:
            bpy.context.scene.collection.children.unlink(col)

    for index, name in enumerate(sorted(keep)):
        collection = bpy.data.collections[name]
        rig = bind(collection, name)
        clips(rig, name == "Guard")
        rig.location.x = index * 2.25
        idle = rig.animation_data.nla_tracks["idle"]
        for track in rig.animation_data.nla_tracks:
            track.mute = track != idle

    bpy.context.scene.frame_set(1)
    for workspace in bpy.data.workspaces:
        for screen in workspace.screens:
            for area in screen.areas:
                if area.type == "VIEW_3D":
                    area.spaces.active.region_3d.view_location=(1.1,0,.7)
                    area.spaces.active.region_3d.view_distance=5.8
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"kamp_rigger.blend"), compress=True)
