"""Render the two new party columns with blender -b -noaudio -P art/source/build_guild_portraits.py."""
from pathlib import Path
from math import pi
import bpy
import bmesh

art = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 12
scene.cycles.use_denoising = True
scene.world = bpy.data.worlds.new("Twilight")
scene.world.color = (.19, .23, .26)
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
scene.render.resolution_x, scene.render.resolution_y = 384, 960
scene.render.resolution_percentage = 100
scene.render.filepath = str(art/"ui/guild_portraits.png")
bpy.ops.object.camera_add(location=(0,-8,0),rotation=(pi/2,0,0))
scene.camera = bpy.context.object
scene.camera.data.type = "ORTHO"
side = .636
scene.camera.data.ortho_scale = 5*side
for i, (origin, height) in enumerate(zip(["woodland","highland","harbor","underfolk","marshfolk"],
                                        [1.92,1.85,1.76,1.50,1.83])):
    for j, key in enumerate(["skald","alchemist"]):
        bpy.ops.object.select_all(action="DESELECT")
        bpy.ops.import_scene.gltf(filepath=str(art/"models/party"/f"{key}_{origin}.glb"))
        model = next(obj for obj in bpy.context.selected_objects if obj.type=="MESH")
        matrix = model.matrix_world.copy()
        model.parent = None
        model.modifiers.clear()
        mesh = bmesh.new()
        mesh.from_mesh(model.data)
        mesh.transform(matrix)
        bmesh.ops.bisect_plane(mesh, geom=list(mesh.verts)+list(mesh.edges)+list(mesh.faces),
                               plane_co=(0,0,height-.195-side/2), plane_no=(0,0,1), clear_inner=True)
        mesh.to_mesh(model.data)
        mesh.free()
        model.location = ((j-.5)*side,0,(2-i)*side-height+.195)
        model.rotation_mode = "XYZ"
        model.rotation_euler = (0,0,.34 if not j else -.34)
        model.scale = (1,1,1)
        bpy.ops.mesh.primitive_cube_add(location=((j-.5)*side,.36,(2-i)*side),scale=(side*.501,.01,side*.501))
        velvet = bpy.data.materials.new(key)
        velvet.diffuse_color = (.138,.032,.071,1) if not j else (.018,.112,.113,1)
        velvet.use_nodes = True
        velvet.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = velvet.diffuse_color
        bpy.context.object.data.materials.append(velvet)
for pos, power, tint in [((-2,-3,2.4),370,(1,.81,.63)),((2,-1,1),116,(.54,.79,1))]:
    bpy.ops.object.light_add(type="AREA",location=pos)
    light = bpy.context.object
    light.rotation_euler = (-light.location).to_track_quat("-Z","Y").to_euler()
    light.data.energy, light.data.size, light.data.color = power, 3.0, tint
bpy.ops.render.render(write_still=True)
