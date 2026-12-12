"""Build the editable mine and its batched game mesh with Blender."""
from math import atan2, ceil, cos, floor, pi, sin, sqrt
import json
from pathlib import Path
import random
from contextlib import contextmanager

import bpy
import bmesh
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt

HERE = Path(__file__).resolve().parent
RNG = random.Random(1103)
LAYOUT = json.loads((HERE.parent.parent / "game" / "mine_layout.json").read_text())
ROOMS = {room: Vector(point) for room, point in LAYOUT["rooms"].items()}
ENTRANCE = ROOMS["entrance"] - Vector((-6.2, 0))
WATCH = ROOMS["direct"] - Vector((0, 3))
SHAFT = ROOMS["quiet"] - Vector((-1.14, -1.86))
RESCUE = ROOMS["goal"] - Vector((4.9, 0))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 30


def color(s):
    rgb = [int(s[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(value / 12.92 if value < 0.04045 else ((value + 0.055) / 1.055) ** 2.4 for value in rgb)


def material(name, tint, roughness, maps=None, metal=0, emission=0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    rgba = (*color(tint), 1)
    mat.diffuse_color = rgba
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = rgba
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    if maps:
        for suffix, label in (("diff", "Base Color"), ("nor", "Normal")):
            src = next((HERE / "materials").glob(f"{maps}_{suffix}.*"), None)
            if src is None:
                raise FileNotFoundError(f"Missing texture: {maps}_{suffix}")
            image = bpy.data.images.load(str(src), check_existing=True)
            image.pack()
            tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
            tex.image = image
            if suffix == "nor":
                image.colorspace_settings.name = "Non-Color"
                normal = mat.node_tree.nodes.new("ShaderNodeNormalMap")
                normal.inputs["Strength"].default_value = 0.69
                mat.node_tree.links.new(tex.outputs["Color"], normal.inputs["Color"])
                mat.node_tree.links.new(normal.outputs["Normal"], shader.inputs[label])
            else:
                mat.node_tree.links.new(tex.outputs["Color"], shader.inputs[label])
    if emission:
        shader.inputs["Emission Color"].default_value = rgba
        shader.inputs["Emission Strength"].default_value = emission
    return mat


FLOOR = material("Worn flagstone", "a58b68", 0.73, "stone_floor")
TUNNEL_FLOOR = material("Worn mine earth", "81735d", .92, "rock_face_04")
SHAFT_STONE = material("Shaft flagstone", "466a67", 0.82, "stone_floor")
ROCK = material("Fractured slate", "515452", 0.87, "rock_face_04")
WOOD = material("Old timber", "725033", 0.80, "wood_planks")
IRON = material("Rail iron", "8e8170", 0.51, metal=0.56)
RUST = material("Oxide", "61422d", 0.73, metal=0.25)
BRASS = material("Dull copper", "be884c", 0.37, metal=0.53)
DARK = material("Tunnel shadow", "1b292a", 0.95)
MOSS = material("Vein and moss", "5b6648", 0.89)
EMBLEM = material("Painted umber", "472719", .92)
CLOTH = material("Ochre canvas", "b27234", 0.91)
GLASS = material("Amber glass", "ffd58b", 0.35, emission=1.1)
WET = material("Wet stone", "3c4447", .28, "stone_floor", metal=.03)
VEIN = material("Turquoise fluorite", "4ed3ba", 0.45, emission=0.37)
VEIN_ROOT = material("Dark turquoise seam", "268b89", 0.59, emission=0.07)

GROUPS = {}
for name in ("Rock and foundations", "Guardroom", "Timber and rails", "Furnishings"):
    group = bpy.data.collections.new(name)
    scene.collection.children.link(group)
    GROUPS[name] = group


def space(x, depth, height):
    return (x, -depth, height)


def finish(obj, name, mat, group, uv_scale):
    obj.name = name
    obj.data.materials.append(mat)
    obj["uv_scale"] = uv_scale
    collection = GROUPS[group]
    collection.objects.link(obj)
    for old in list(obj.users_collection):
        if old != collection:
            old.objects.unlink(obj)
    return obj


@contextmanager
def place(region):
    old = set(scene.objects)
    yield
    added = set(scene.objects) - old
    for obj in added:
        if obj.parent not in added:
            obj.location += Vector(space(region.x, region.y, 0))


def block(name, point, dims, mat, group="Guardroom", angle=0, bevel=0.04):
    bpy.ops.mesh.primitive_cube_add(size=1, location=space(*point))
    obj = bpy.context.object
    obj.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler.z = -angle
    if bevel:
        modifier = obj.modifiers.new("Worn edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 1
    return finish(obj, name, mat, group, 0.62)


def raw_mesh(name, vertices, faces, mat, group, uv_scale):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    return finish(obj, name, mat, group, uv_scale)



def wall_run(name, outline, thickness, closed=False, group="Rock and foundations"):
    """One watertight stone wall, including the exposed cutaway top and foundation."""
    stations = []
    segment_count = len(outline) if closed else len(outline) - 1
    for index in range(segment_count):
        a = Vector(outline[index])
        b = Vector(outline[(index + 1) % len(outline)])
        spans = max(1, int(Vector((b.x-a.x, b.y-a.y)).length / .48))
        stations.extend(a.lerp(b, step / spans) for step in range(spans))
    if not closed:
        stations.append(Vector(outline[-1]))

    section = [
        (-1,-.26,.49),(1,-.26,.49),(1,.22,.54),(1,.47,.33),(1,.72,.52),(1,1.0,.34),
        (-1,1.0,.36),(-1,.74,.53),(-1,.48,.37),(-1,.23,.51),
    ]
    count = len(section)
    vertices = []
    for index, point in enumerate(stations):
        previous = stations[index - 1] if closed or index > 0 else point
        following = stations[(index+1) % len(stations)] if closed or index < len(stations)-1 else point
        dx, dz = following.x-previous.x, following.y-previous.y
        across = Vector((-dz, dx)).normalized()
        rim = point.z + sin(index*1.83) * min(.17, point.z*.21)
        for row, (side, level, spread) in enumerate(section):
            width = thickness * spread + .09 * sin(index*2.47 + row*.73)
            height = level if level < 0 else rim * level
            vertices.append(space(point.x+across.x*side*width, point.y+across.y*side*width, height))
    faces = []
    for i in range(len(stations) if closed else len(stations)-1):
        j = (i + 1) % len(stations)
        for row in range(count):
            after = (row + 1) % count
            faces.append((i*count+row, j*count+row, j*count+after, i*count+after))
    if not closed:
        faces.extend([tuple(range(count)), tuple(range((len(stations)-1)*count,len(stations)*count))])
    obj = raw_mesh(name, vertices, faces, ROCK, group, .52)
    normals = bmesh.new()
    normals.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(normals, faces=list(normals.faces))
    normals.to_mesh(obj.data)
    normals.free()
    return obj


def moving_gate(name, location):
    obj = bpy.data.objects.new(name, None)
    GROUPS["Guardroom"].objects.link(obj)
    obj.location = space(*location)
    return obj


def fixed_to_gate(obj, gate):
    bpy.context.view_layer.update()
    transform = obj.matrix_world.copy()
    obj.parent = gate
    obj.matrix_world = transform
    return obj

def shard(name, point, dims, mat=ROCK, group="Rock and foundations", detail=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=1, location=space(*point))
    obj = bpy.context.object
    for vertex in obj.data.vertices:
        vertex.co *= RNG.uniform(0.80, 1.16)
    obj.scale = dims
    obj.rotation_euler = (RNG.uniform(-0.47, 0.47), RNG.uniform(-0.28, 0.28), RNG.uniform(0, pi))
    return finish(obj, name, mat, group, 0.58)


def beam(name, start, end, width, mat=WOOD, group="Timber and rails", thickness=None):
    a, b = Vector(space(*start)), Vector(space(*end))
    location = (a + b) * 0.5
    obj = block(name, (location.x, -location.y, location.z), (width, thickness or width, (b - a).length), mat, group,
                bevel=min(0.025, width * 0.18))
    obj.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    return obj


def vertical_ring(name, point, radius, height, mat, vertices=12, group="Furnishings", radius_top=None):
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius, radius2=radius if radius_top is None else radius_top,
                                   depth=height, location=space(*point))
    return finish(bpy.context.object, name, mat, group, 0.64)


def passage_points(connection):
    return [ROOMS[connection["from"]], *map(Vector, connection["turns"]), ROOMS[connection["to"]]]


def segment_normal(a, b):
    direction = (b - a).normalized()
    return Vector((-direction.y, direction.x))


def passage_outline(center, width):
    """Offset each side of a route and soften corners with short bevels."""
    normals = [segment_normal(a, b) for a, b in zip(center, center[1:])]

    def bank(side):
        points = [center[0] + normals[0] * side * width]
        for i in range(1, len(center) - 1):
            previous, following = normals[i - 1], normals[i]
            mitre = (previous + following).normalized()
            points.append(center[i] + mitre * (side * width / max(.68, mitre.dot(following))))
        points.append(center[-1] + normals[-1] * side * width)
        return points

    return bank(-1) + bank(1)[::-1]


def oval(center, width, depth, count=10):
    return [center + Vector((width*cos(2*pi*i/count), depth*sin(2*pi*i/count))) for i in range(count)]


def placed(region, coords):
    return [region + Vector(point) for point in coords]


dead_ends = [(list(map(Vector, branch["points"])), branch["half_width"]) for branch in LAYOUT["dead_ends"]]
outlines = [passage_outline(passage_points(conn), conn["half_width"]) for conn in LAYOUT["connections"]]
outlines += [passage_outline(center, width) for center, width in dead_ends]
outlines += [
    passage_outline(placed(ENTRANCE, [(-8.15,0),(-6.14,0),(-4.86,0)]), 1.26),
    oval(ROOMS["crossing"], 1.48, 1.56),
    placed(WATCH, [(-3.30,2.26),(-2.55,1.62),(-1.64,1.18),(-.38,1.14),(1.22,1.15),
                   (2.25,1.27),(3.43,1.97),(3.80,2.99),(3.45,4.07),(2.67,4.94),
                   (1.36,5.22),(-.44,5.13),(-1.51,4.70),(-2.63,4.83),(-3.32,3.91)]),
    placed(RESCUE, [(2.08,1.45),(2.68,.22),(3.29,-.85),(3.45,-2.00),(4.21,-2.57),
                     (5.25,-2.65),(6.06,-2.11),(6.45,-1.27),(6.42,-.05),
                     (6.06,.95),(5.48,1.78),(4.41,2.58),(3.53,2.49),(2.63,2.29)]),
]

# Constraint faces overlap where a tunnel meets another tunnel or a chamber.
# Keep the triangles belonging to at least one opening and use their exposed edges as the walls.
vertices = []
areas = []
for outline in outlines:
    area = sum(a.cross(b) for a, b in zip(outline, outline[1:] + outline[:1]))
    if area < 0:
        outline.reverse()
    ids = []
    for a, b in zip(outline, outline[1:] + outline[:1]):
        steps = max(1, ceil((b - a).length / .50))
        for step in range(steps):
            ids.append(len(vertices))
            vertices.append(a.lerp(b, step / steps))
    areas.append(ids)

min_x, max_x = floor(min(p.x for p in vertices)), ceil(max(p.x for p in vertices))
min_z, max_z = floor(min(p.y for p in vertices)), ceil(max(p.y for p in vertices))
for i in range((max_x - min_x)*3):
    for j in range((max_z - min_z)*3):
        vertices.append(Vector((min_x + i/3, min_z + j/3)))
points, _, triangles, _, _, origins = delaunay_2d_cdt(vertices, [], areas, 0, .00001)
floor_faces = []
boundary = set()
for triangle, covered_by in zip(triangles, origins):
    if not covered_by:
        continue
    floor_faces.append(tuple(reversed(triangle)))
    for a, b in zip(triangle, triangle[1:] + triangle[:1]):
        if (b, a) in boundary:
            boundary.remove((b, a))
        else:
            boundary.add((a, b))
used = sorted({index for triangle in floor_faces for index in triangle})
vertex_index = {index: i for i, index in enumerate(used)}
floor_vertices = [space(p.x,p.y,-.036+.017*sin(p.x*3.1)*cos(p.y*3.8)) for p in (points[index] for index in used)]
remapped = [tuple(vertex_index[index] for index in face) for face in floor_faces]
raw_mesh("Ground inside the mine passages", floor_vertices, remapped, TUNNEL_FLOOR, "Rock and foundations", .35)

next_vertex = dict(boundary)
wall_index = 0
while next_vertex:
    start = min(next_vertex)
    ring = [points[start]]
    node = next_vertex.pop(start)
    while node != start:
        ring.append(points[node])
        node = next_vertex.pop(node)
    outline = []
    for index, point in enumerate(ring):
        if outline and (point - Vector(outline[-1][:2])).length < .21:
            continue
        if point.x < ENTRANCE.x - 7.85:
            continue
        normal = segment_normal(ring[index - 1], ring[(index + 1) % len(ring)])
        height = .46 + 1.36 * max(0, normal.dot(Vector((-.24,.97))))
        if -10.8 < point.x < -6.5 and -.35 < point.y < 2.2:
            height = max(height, .89)
        for center, width in dead_ends:
            along = (center[-1] - center[-2]).normalized()
            if (point - center[-1]).dot(along) > -.24 and (point - center[-1]).length < width + .13:
                height = max(height, 1.24)
        height += .13 * sin(index * 1.71)
        outline.append((point.x, point.y, height))
    # Break the outer ring at the entrance opening. The timber portal fills this opening.
    cuts = [(i, (Vector(outline[(i+1) % len(outline)][:2]) - Vector(point[:2])).length)
            for i,point in enumerate(outline)]
    cut, gap = max(cuts, key=lambda pair: pair[1])
    if gap > 1.08:
        outline = outline[cut+1:] + outline[:cut+1]
    wall_run(f"Rock enclosing passage {wall_index + 1}", outline, .96, closed=gap <= 1.08)
    wall_index += 1


def offset_wall(region, name, rows, width):
    wall_run(name, [(region.x+x, region.y+z, h) for x,z,h in rows], width)


offset_wall(RESCUE, "Rock securing the west side of the rescue gate", [
    (3.51,-1.98,1.55),(3.50,-1.31,1.58),(3.71,-.98,1.65),(3.98,-.72,1.88)], .50)
offset_wall(RESCUE, "Rock securing the east side of the rescue gate", [
    (5.87,-.68,1.91),(6.15,-.82,1.60),(6.46,-1.09,1.32)], .62)

# Worn wet patches, small sheets of slate and larger chips at the lane edges.
with place(WATCH):
    for x, depth, sx, sz in ((-.68,4.20,.56,.22),(2.98,2.77,.44,.25),(-2.85,3.43,.33,.21)):
        pts=[space(x,depth,-.006)]
        count=14
        for i in range(count):
            a=i*2*pi/count
            jitter=RNG.uniform(.63,1.11)
            pts.append(space(x+cos(a)*sx*jitter,depth+sin(a)*sz*jitter,-.009))
        faces=[(0,1+(i+1)%count,1+i) for i in range(count)]
        raw_mesh("Rainwater trapped between slabs",pts,faces,WET,"Rock and foundations",.41)
    for x, depth in ((-.98,2.00),(1.48,4.30),(-2.72,3.8),(2.78,3.31)):
        for index in range(8):
            size=RNG.uniform(.055,.19)
            shard("Slate litter", (x+RNG.uniform(-.66,.66),depth+RNG.uniform(-.16,.16),.024),
                  (size,size*.8,size*.35), ROCK)

# Local stone paving where the miners set up their watch post.
with place(WATCH):
    for row in range(5):
        for column in range(8):
            x = -1.96 + column * .60 + (row % 2) * .19
            depth = 1.92 + row * .43
            if x > 2.28 or (row < 1 and x < -1.40):
                continue
            block("Hand-laid watch-room flagstone", (x,depth,-.017),
                  (RNG.uniform(.53,.60),RNG.uniform(.39,.44),.078), FLOOR,
                  angle=RNG.uniform(-.055,.055), bevel=.028)

    # The working alcove is faced with stone and braced against the rock.
    for row in range(5):
        edges = [-1.48] + [i * .41 - 1.39 + (row % 2) * .18 for i in range(1, 9)] + [2.17]
        for left, right in zip(edges, edges[1:]):
            block("Watch post masonry course", ((left + right) * .5, 1.61 + RNG.uniform(-.03,.027), .15 + row * .30),
                  (right - left - .014, .39, RNG.uniform(.285,.33)), FLOOR, bevel=.036)
    block("Watch post timber cap", (.34,1.69,1.98), (3.80,.42,.21), WOOD, "Timber and rails", bevel=.036)
    for x, side in ((-1.49,1),(2.19,-1)):
        block("Stone footing beneath the watch timber", (x,1.69,.145), (.39,.39,.32), FLOOR)
        block("Watch timber mortised into the cap", (x,1.72,1.11), (.28,.35,1.77), WOOD, "Timber and rails")
        block("Iron collar on the timber", (x,1.73,1.67), (.31,.38,.107), RUST)
        beam("Timber knee brace", (x,1.80,1.35), (x+side*.59,1.80,1.94), .18)
        for h in (1.66,1.70):
            bolt = vertical_ring("Hammered collar rivet", (x,1.93,h), .027,.027,BRASS,vertices=8)
            bolt.rotation_euler.x = pi/2

# Dripstone on the rim and beside the damp turn of the shaft.
with place(SHAFT):
    for x, depth, base, height, radius, direction in (
            (-1.55,-2.31,.01,.72,.16,1),(.28,-3.84,.02,.63,.17,1),
            (1.30,-3.72,.04,.95,.22,1),(.08,-3.38,1.58,.46,.17,-1)):
        points = []
        for fraction, width in ((0,1),(.25,.79),(.46,.85),(.73,.45),(1,.05)):
            for side in range(7):
                angle = side * 2 * pi / 7
                r = width * radius * (1.0 + .20 * sin(side * 3.1 + fraction * 10))
                points.append(space(x+r*cos(angle)+fraction*.10,depth+r*sin(angle),base+fraction*height*direction))
        sides = [(row*7+i,row*7+(i+1)%7,(row+1)*7+(i+1)%7,(row+1)*7+i)
                 for row in range(4) for i in range(7)]
        sides += [tuple(reversed(range(7))),tuple(range(28,35))]
        if direction < 0:
            sides = [tuple(reversed(face)) for face in sides]
        raw_mesh("Cave calcite formation", points, sides, ROCK, "Rock and foundations", .58)

# The diagonal shaft door spans the actual route between its two rock faces.
with place(SHAFT):
    SX, SD = -.69, -2.31
    SKEW = sqrt(.5)

    def shaft(offset, height, thickness_offset=0):
        return (SX+(offset+thickness_offset)*SKEW, SD+(offset-thickness_offset)*SKEW, height)

    for offset in (-.86,.86):
        for level in (.23,.64,1.04):
            block("Shaft jamb tied into rock", shaft(offset, level), (.33,.53,.42), FLOOR, angle=pi*.25)
    block("Shaft lintel tied across both walls", shaft(0,1.43), (2.08,.59,.37), FLOOR, angle=pi*.25)
    block("Recessed shaft sill", shaft(0,.013), (1.96,.51,.083), SHAFT_STONE, angle=pi*.25, bevel=.018)
    shaft_gate = moving_gate("ShaftGate", shaft(0,0))
    bpy.context.view_layer.update()
    for i in range(9):
        bar = block("Shaft grate bar", shaft(-.64+i*.16,.60), (.051,.075,1.23), IRON, angle=pi*.25, bevel=.009)
        fixed_to_gate(bar, shaft_gate)
    for level in (.20,.93):
        band = block("Shaft grate strap", shaft(0,level,.04), (1.40,.089,.064), RUST, angle=pi*.25, bevel=.011)
        fixed_to_gate(band, shaft_gate)
    lock = block("Shaft grate lock", shaft(.50,.57,-.07), (.22,.14,.21), BRASS, angle=pi*.25, bevel=.018)
    fixed_to_gate(lock, shaft_gate)

    for x,depth in ((-1.39,-2.74),(.14,-3.71),(1.72,-4.04)):
        for i in range(4):
            scale=RNG.uniform(.13,.26)
            shard("Fluorite emerging from a seam in the wall", (x+i*.133,depth+RNG.uniform(-.08,.08),scale*.58),
                  (.082,.102,scale), VEIN, "Furnishings", detail=1)

with place(RESCUE):
    for x in (3.91,5.94):
        block("Rescue doorway jamb", (x,-.67,.82), (.37,.64,1.71), FLOOR)
    block("Rescue gate lintel", (4.93,-.65,1.74), (2.42,.73,.36), FLOOR)
    rescue_gate = moving_gate("RescueGate", (4.94,-.72,0))
    bpy.context.view_layer.update()
    for i in range(7):
        door = block("Rescue gate plank", (4.08 + i*.27,-.78,.73), (.28,.19,1.52), WOOD)
        fixed_to_gate(door, rescue_gate)
    for height in (.34,1.15):
        strap = block("Rescue gate iron strap", (4.94,-.65,height), (1.98,.09,.13), RUST)
        fixed_to_gate(strap, rescue_gate)
    latch = block("Rescue gate latch", (5.43,-.56,.73), (.31,.10,.16), BRASS)
    fixed_to_gate(latch, rescue_gate)

# Timber at the west is a tunnel portal, anchored in the two rock jambs.
with place(ENTRANCE):
    for depth in (-.91,.91):
        block("Western portal post", (-7.84,depth,.81), (.30,.28,1.67), WOOD,"Timber and rails")
        block("Western portal foot", (-7.78,depth,.13), (.32,.31,.25), RUST,"Timber and rails")
    block("Western portal header", (-7.87,0,1.73), (.35,2.22,.25), WOOD,"Timber and rails")
    block("Western portal threshold", (-7.91,0,.011), (.45,1.74,.085), FLOOR, bevel=.021)
    block("Shadow beyond west portal", (-8.23,0,.82), (.08,1.88,1.70), DARK, bevel=.024)

# Sweep two iron strips along the existing route. The sleepers stay level with the floor.
connections = {(link["from"], link["to"]): link for link in LAYOUT["connections"]}
main_track = []
for link in (("entrance","crossing"),("crossing","direct"),("direct","goal")):
    middle = passage_points(connections[link])
    main_track.extend(middle if not main_track else middle[1:])
anchors = [ENTRANCE + Vector((-8.06,.12)), *main_track[:-1], RESCUE + Vector((4.18,1.83))]
# Move the rails toward the chamber wall to leave the encounter area clear.
for p in anchors:
    if (p - ROOMS["direct"]).length < 1.0:
        p.y += 1.02

def track_curve(t):
    i = min(int(t), len(anchors)-2)
    q = t-i
    points = [Vector(anchors[max(0, min(len(anchors)-1, i+d))]) for d in (-1,0,1,2)]
    a,b,c,d = points
    return .5*((2*b)+(-a+c)*q+(2*a-5*b+4*c-d)*q*q+(-a+3*b-3*c+d)*q*q*q)

samples = [track_curve(i / 16) for i in range((len(anchors)-1)*16+1)]
last_sleep = None
for i, point in enumerate(samples):
    tangent = (samples[min(i+1,len(samples)-1)] - samples[max(0,i-1)]).normalized()
    side = Vector((-tangent.y, tangent.x))
    if last_sleep is None or (last_sleep-point).length > .28:
        last_sleep = point
        block("Railway sleeper", (point.x,point.y,.018), (.85,.14,.065), WOOD, "Timber and rails",
              atan2(side.y,side.x), bevel=.015)
for side_sign in (-1,1):
    vertices = []
    for i, point in enumerate(samples):
        tangent = (samples[min(i+1,len(samples)-1)] - samples[max(0,i-1)]).normalized()
        edge = Vector((-tangent.y,tangent.x))
        for offset, height in ((.028,.067),(-.028,.067),(-.034,.019),(.034,.019)):
            rail_pt = point + edge*(.25*side_sign+offset)
            vertices.append(space(rail_pt.x,rail_pt.y,height))
    faces = [(i*4+j, (i+1)*4+j, (i+1)*4+(j+1)%4, i*4+(j+1)%4)
             for i in range(len(samples)-1) for j in range(4)]
    raw_mesh("Continuous iron rail", vertices, faces, IRON, "Timber and rails", 1.0)


def crate(x, depth, size):
    block("Crate frame", (x,depth,size*.49), (size,size*.86,size*.95), WOOD,"Furnishings")
    for h in (.14,.79):
        block("Crate lath", (x,depth+size*.447,size*h), (size*.97,size*.07,size*.11), WOOD, "Furnishings", bevel=.014)
    beam("Diagonal crate lath", (x-size*.37,depth+size*.45,size*.17),
         (x+size*.38,depth+size*.45,size*.71), size*.10, WOOD, "Furnishings")


def barrel(x, depth, s):
    for start, end, rad1, rad2 in ((0,.22,.26,.30),(.22,.55,.30,.29),(.55,.72,.29,.25)):
        vertical_ring("Barrel staves", (x,depth,(start+end)*s*.5), rad1*s,(end-start)*s,WOOD,
                      radius_top=rad2*s)
    for height, rad in ((.15,.291),(.53,.30)):
        vertical_ring("Barrel band", (x,depth,height*s), rad*s,.043*s,RUST)
    vertical_ring("Barrel lid", (x,depth,.725*s), .249*s,.035*s,WOOD)


with place(ENTRANCE):
    crate(-6.98,.80,.55)
    crate(-6.05,.89,.47)
with place(WATCH):
    crate(-2.51,4.26,.63)
    barrel(2.12,2.01,.77)
with place(RESCUE):
    barrel(5.65,-.04,.72)
    crate(5.22,1.44,.53)

with place(WATCH):
    for x in (-.56,.69):
        for z in (1.53,1.95):
            block("Work bench leg", (x,z,.30), (.12,.12,.64), WOOD,"Furnishings")
    block("Workbench top", (.05,1.77,.68), (1.51,.62,.13), WOOD,"Furnishings")
    block("Bench shelf", (.05,1.73,.22), (1.29,.49,.085), WOOD,"Furnishings")
    block("Waxed plan", (.10,1.86,.76), (.35,.25,.024), material("Parchment","b69b64",.90), "Furnishings", angle=.14, bevel=.006)
    for level in (.31,.70):
        block("Tool rack crosspiece", (-.98,1.86,level), (.69,.12,.11), WOOD,"Furnishings")
    for x in (-1.27,-.69):
        block("Tool rack foot", (x,1.92,.43), (.11,.20,.86), WOOD,"Furnishings")
    for i in range(4):
        start=(-1.26+i*.15, 2.03, .07)
        end=(-1.36+i*.17, 1.94, .99+.052*i)
        beam("Pickaxe haft",start,end,.046,WOOD,"Furnishings")
        block("Forged pick",end,(.217,.075,.07),IRON,"Furnishings",angle=-.23)

    for x in (-.64,1.49):
        depth = 1.87
        beam("Pennant rod", (x-.27,depth,1.81), (x+.27,depth,1.81), .036, IRON)
        cloth = [(x-.22,depth+.044,1.79),(x+.22,depth+.044,1.79),(x+.21,depth+.062,1.20),
                 (x,depth+.093,1.29),(x-.20,depth+.052,1.18),(x-.02,depth+.067,1.53)]
        vertices=[space(*p) for p in cloth]
        faces=[(0,5,1),(1,5,2),(2,5,3),(3,5,4),(4,5,0)]
        raw_mesh("Station pennant",vertices,faces+[tuple(reversed(f)) for f in faces],CLOTH,"Furnishings",1.0)
        for side in (-1,1):
            beam("Painted crossed pick handle", (x-.11*side,depth+.079,1.40),
                 (x+.081*side,depth+.080,1.63), .023, EMBLEM, "Furnishings")
            beam("Painted pick head", (x+.028*side,depth+.080,1.67),
                 (x+.16*side,depth+.080,1.56), .042, EMBLEM, "Furnishings", thickness=.012)

    # A mine cart, with masses of ore, sits along the outer edge.
    cx,cz=1.95,4.10
    block("Cart tray", (cx,cz,.33), (.85,.60,.29), WOOD,"Furnishings",angle=.11)
    for dx in (-.43,.43):
        block("Iron cart rim", (cx+dx,cz,.51), (.066,.67,.098), RUST,"Furnishings")
    for dz in (-.29,.29):
        block("Cart reinforced top edge", (cx,cz+dz,.51), (.83,.063,.105), IRON,"Furnishings")
    for i in range(7):
        shard("Ore load",(cx+RNG.uniform(-.30,.29),cz+RNG.uniform(-.19,.19),.49),
              (.20,.17,.13),ROCK,"Furnishings")
    for dx in (-.28,.28):
        for dz in (-.36,.36):
            wheel=vertical_ring("Cart wheel", (cx+dx,cz+dz,.15), .127, .072,RUST)
            wheel.rotation_euler.x=pi/2

LIGHTS = []


def local_light(region, x, depth, height, color, strength):
    point = region + Vector((x,depth))
    LIGHTS.append((point.x,point.y,height,color,strength))


def lantern(x, depth, height):
    block("Lantern bracket", (x, depth-.16, height+.32), (.099,.42,.074), RUST)
    beam("Lantern chain", (x,depth,height+.20),(x,depth,height+.34),.027,RUST)
    block("Lantern glow box", (x,depth,height), (.153,.149,.242), GLASS, "Furnishings", bevel=.019)
    for h in (height-.13,height+.14):
        block("Lantern copper band", (x,depth,h), (.201,.192,.048), BRASS,"Furnishings",bevel=.018)
    for dx in (-.083,.083):
        for dz in (-.079,.079):
            beam("Lantern frame", (x+dx,depth+dz,height-.14), (x+dx,depth+dz,height+.14),
                 .017, RUST, "Furnishings")


for region,x,depth,height in [(ENTRANCE,-7.62,.91,1.27),(ENTRANCE,-5.80,-1.17,.99),
                            (WATCH,-1.30,1.99,1.56),(WATCH,1.89,1.99,1.56),(RESCUE,5.82,-.29,1.57)]:
    local_light(region,x,depth,height,(1.0,.56,.26),1.37)
    lantern(x+region.x,depth+region.y,height)

local_light(SHAFT,.41,-3.88,.82,(.19,.77,.69),1.16)
local_light(RESCUE,4.85,-2.25,2.48,(.65,.81,.91),.66)

# Lanterns stand against the wall along the longer mine passages.
for i, (x, depth) in enumerate(((-11.14,.24),(-8.52,-2.06),(-3.02,1.42),
                                (-5.5,5.52),(-3.30,7.83),(5.40,12.66),(9.16,9.00),
                                (13.43,10.02),(15.37,6.12),(18.74,6.84),(22.18,3.40),(10.63,12.87))):
    block("Lantern foot on the tunnel floor", (x,depth,.10), (.25,.25,.22), FLOOR, "Timber and rails")
    block("Timber lantern stand", (x,depth,.80), (.142,.15,1.49), WOOD, "Timber and rails")
    lantern(x,depth+.13,1.12)
    marker = bpy.data.objects.new(f"PassageLantern{i:02}", None)
    GROUPS["Furnishings"].objects.link(marker)
    marker.location = space(x,depth+.15,1.12)
    local_light(Vector((0,0)),x,depth+.13,1.12,(1.0,.58,.30),.93)

for x,depth in ((-5.29,-2.8),(-3.33,-6.28),(-.12,-6.22),(1.72,-8.2),(9.53,-10.91),
                (12.08,-8.30),(15.67,-5.86),(17.81,-5.10),(18.95,-2.78)):
    local_light(Vector((0,0)),x,depth,.28,(.22,.66,.67),.54)
    for i in range(4):
        scale = RNG.uniform(.07,.20)
        shard("Fluorite seam", (x+i*.113,depth+RNG.uniform(-.06,.06),scale*.52),
              (.05,.076,scale), VEIN, "Furnishings")


# A disused store with timber shoring, and a damp prospecting branch that ends at the seam.
crate(11.57,14.58,.44)
crate(11.00,14.44,.52)
barrel(10.24,13.80,.63)
for x, depth in ((10.30,14.35),(10.70,12.64)):
    block("Shoring post foot", (x,depth,.12), (.27,.25,.24), FLOOR, "Timber and rails")
    block("Abandoned gallery shoring post", (x,depth,.83), (.20,.22,1.59), WOOD, "Timber and rails")
beam("Shoring crosspiece at the end of the gallery", (10.30,14.35,1.58), (10.70,12.64,1.58), .19)

# The light is spent at the rock face, with a few damp fluorspar fragments under it.
for x,depth,height in ((11.48,-4.34,.14),(11.52,-4.08,.19),(11.84,-4.2,.10),(12.18,-4.04,.15)):
    shard("Spent fluorite seam", (x,depth,height*.56), (.052,.075,height), VEIN, "Furnishings")
local_light(Vector((0,0)),11.63,-4.23,.19,(.17,.56,.57),.61)
shard("Loose mining rubble", (12.3,-4.54,.12), (.25,.37,.17), ROCK)


def assign_uv(obj):
    # World-space stone scale, with timber grain along the modeled long axis.
    mesh = obj.data
    uv = mesh.uv_layers.active or mesh.uv_layers.new(name="Surface")
    is_wood = mesh.materials[0] == WOOD
    k = float(obj["uv_scale"])
    for polygon in mesh.polygons:
        normal = obj.matrix_world.to_3x3() @ polygon.normal
        if is_wood:
            normal = polygon.normal
        axis = max(range(3), key=lambda i: abs(normal[i]))
        for index in polygon.loop_indices:
            v = mesh.vertices[mesh.loops[index].vertex_index].co
            if is_wood:
                # Planks run parallel to one axis; use the longest local axis as the grain.
                u,w = ((v.y,v.z) if axis==0 else (v.x,v.z) if axis==1 else (v.y,v.x))
            else:
                v = obj.matrix_world @ v
                u,w = ((v.y,v.z) if axis==0 else (v.x,v.z) if axis==1 else (v.x,v.y))
            uv.data[index].uv = (u*k, w*k)


def paint_light(obj):
    mesh=obj.data
    layer=mesh.color_attributes.new(name="Baked light", type="FLOAT_COLOR", domain="POINT")
    mesh.color_attributes.active_color = layer
    rng=RNG
    tint=rng.uniform(.87,1.08)
    mat=mesh.materials[0]
    if mat in (GLASS,VEIN,VEIN_ROOT):
        return
    for index,vertex in enumerate(mesh.vertices):
        p=obj.matrix_world@vertex.co
        x,depth,h=p.x,-p.y,p.z
        occlusion = 1.0
        if mat != FLOOR:
            occlusion *= .72 + min(.28, max(.0,h)*.25)
        quiet = max(0.0, min(1.0, (-depth - 1.75) / 4.5))
        if mat == SHAFT_STONE:
            quiet = 1.0
        warm_shadow = (.29,.255,.22)
        cool_shadow = (.13,.23,.24)
        base = [(warm_shadow[c]+(cool_shadow[c]-warm_shadow[c])*quiet)*occlusion for c in range(3)]
        for lx,lz,lh,col,strength in LIGHTS:
            d2=(x-lx)**2+(depth-lz)**2+(h-lh)**2
            fall=.84/(1.0+d2*1.34)
            for c in range(3):
                base[c]+=fall*strength*col[c]
        for c in range(3):
            base[c]=min(1,base[c]*tint*(.99,.95,.89)[c])
        layer.data[index].color=(*base,1)


# Apply the light to the meshes in the source file too so the art remains editable.
bpy.context.view_layer.update()
for obj in list(scene.objects):
    if obj.type != "MESH":
        continue
    assign_uv(obj)
    if obj.data.materials[0] not in (GLASS,VEIN,VEIN_ROOT):
        paint_light(obj)
for workspace in bpy.data.workspaces:
    for screen in workspace.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.region_3d.view_location=(0,0,.6)
                area.spaces.active.region_3d.view_distance=15
                area.spaces.active.shading.color_type="MATERIAL"
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"vaktrom.blend"), compress=True)

# Batch export by material to keep the draw-call cost low in both renderers.
for mat in list(bpy.data.materials):
    objects=[obj for obj in scene.objects if obj.type=="MESH" and obj.parent is None and obj.data.materials[0]==mat]
    if not objects:
        continue
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.convert(target="MESH")
    if len(objects)>1:
        bpy.ops.object.join()
    obj=bpy.context.object
    obj.name=mat.name
    obj.modifiers.new("Export triangles", "TRIANGULATE")
bpy.ops.export_scene.gltf(
    filepath=str(HERE.parent/"models"/"vaktrom.glb"), export_format="GLB",
    export_vertex_color="ACTIVE", export_animations=False, export_apply=True, export_tangents=True,
)
