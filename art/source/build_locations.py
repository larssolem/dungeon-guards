"""Build the ten location models and editable Blender scenes from the game layouts."""
import json
import math
import random
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

import bpy
from mathutils import Matrix, Vector
from mathutils.geometry import delaunay_2d_cdt

SOURCE = Path(__file__).resolve().parent
sys.path.insert(0, str(SOURCE))
from share_location_textures import share_textures
ROOT = SOURCE.parent.parent
UP = Vector((0, 0, 1))
TAU = math.tau


def xyz(x=0, z=0, h=0):
    return Vector((x, -z, h))


def flat(point):
    return Vector((point[0], point[2]))


def normal(a, b):
    delta = (b - a).normalized()
    return Vector((-delta.y, delta.x))


def ellipse(center, radius_x, radius_z, sides=14, phase=0):
    return [center + Vector((math.cos(i * TAU / sides + phase) * radius_x,
                             math.sin(i * TAU / sides + phase) * radius_z)) for i in range(sides)]


def strip(points, width):
    banks = [[], []]
    normals = [normal(a, b) for a, b in zip(points, points[1:])]
    for i, point in enumerate(points):
        before, after = normals[max(0, i-1)], normals[min(i, len(normals)-1)]
        mid = (before + after).normalized()
        offset = mid * width / max(.62, mid.dot(after))
        banks[0].append(point - offset)
        banks[1].append(point + offset)
    return banks[0] + banks[1][::-1]


def soften_turns(points):
    curved = [points[0]]
    for a,b in zip(points,points[1:]):
        curved.extend((a.lerp(b,.18),a.lerp(b,.82)))
    return curved + [points[-1]]


def distance_to_segment(point, a, b):
    delta = b - a
    factor = min(1, max(0, (point - a).dot(delta) / delta.length_squared))
    return (point - a - delta * factor).length


def triangulate(outlines, sample_step=0, walls=False):
    """Return the union of the supplied polygon footprints and its exposed edges."""
    points, constraints = [], []
    for outline in outlines:
        ring = []
        for a, b in zip(outline, outline[1:] + outline[:1]):
            spans = max(1, math.ceil((b-a).length / .65))
            for i in range(spans):
                ring.append(len(points))
                points.append(a.lerp(b, i / spans))
        constraints.append(ring)
    if sample_step:
        x0, x1 = min(p.x for p in points), max(p.x for p in points)
        z0, z1 = min(p.y for p in points), max(p.y for p in points)
        for i in range(math.ceil((x1-x0) / sample_step)):
            for j in range(math.ceil((z1-z0) / sample_step)):
                points.append(Vector((x0 + i*sample_step, z0 + j*sample_step)))
    points, _, faces, _, _, origins = delaunay_2d_cdt(points, [], constraints, 0, .00001)
    used, boundary = [], set()
    for face, inside in zip(faces, origins):
        if not inside:
            continue
        used.append(tuple(reversed(face)))
        if walls:
            for a, b in zip(face, face[1:] + face[:1]):
                if (b, a) in boundary:
                    boundary.remove((b, a))
                else:
                    boundary.add((a, b))
    rings = []
    links = dict(boundary)
    while links:
        first = min(links)
        ring = [points[first]]
        node = links.pop(first)
        while node != first:
            if (points[node] - ring[-1]).length > .20:
                ring.append(points[node])
            node = links.pop(node)
        rings.append(ring)
    return points, used, rings


def rgb(value):
    def linear(n):
        return n / 12.92 if n < .04045 else ((n + .055) / 1.055) ** 2.4
    return tuple(linear(int(value.lstrip("#")[i:i+2],16) / 255) for i in (0,2,4))


class Scene:
    def __init__(self, location):
        self.location = location
        self.rng = random.Random(location["id"])
        self.parts = {}
        self.materials = {}
        self.groups = {}
        self.group = ""
        self.canopy_count = 0
        self.rooms = {name: flat(point) for name,point in location["rooms"].items()}
        self.paths = []
        for edge, steps in location["turns"].items():
            a, b = edge.split("-")
            route = [self.rooms[a], *map(flat,steps), self.rooms[b]]
            self.paths.append([point for i,point in enumerate(route) if not i or point != route[i-1]])
        self.segments = [(a,b) for path in self.paths for a,b in zip(path,path[1:])]
        self.define_materials()

    def define_materials(self):
        ground, wall, soft, accent = self.location["colors"]
        self.material("Earth", ground, .91, None if self.location["kind"] == "forest" else "rock_face_04")
        self.material("Trail", soft if self.location["kind"] == "cave" else "#9b8563", .87)
        self.material("Rock", wall, .86, "rock_face_04")
        self.material("Strata", soft, .85)
        self.material("Stone", "#a8997f", .80, "stone_floor")
        self.material("Timber", "#927358", .80, "wood_planks")
        self.material("Bark", "#573e2f", .94)
        self.material("Iron", "#687177", .63)
        self.material("Water", "#426c71", .29)
        self.material("Ripples", "#6c9291", .55)
        self.material("Shallows", "#496a60", .65)
        self.material("Peat", "#59483a", .94, "rock_face_04")
        self.material("Sedge", "#79845b", .95)
        self.material("SedgeDark", "#494c35", .94)
        self.material("ReedHeads", "#766044", .88)
        self.material("Accent", accent, .42, emission=.42)
        self.material("Brass", "#b78442", .48)
        self.material("Fire", "#ffa44b", .41, emission=.82)
        self.material("Ember", "#f9df9a", .46, emission=1.1)
        self.material("Canvas", wall if self.location["kind"] == "house" else "#a48d63", .94)
        self.material("Dark", "#292a2c", .89)
        self.material("Parchment", "#dec28e", .81)
        self.material("Leaves", soft, .93)
        self.material("LeavesDark", ground, .93)
        self.material("LeavesLight", accent, .93)

    def material(self, name, color, rough, tex=None, emission=0):
        material = bpy.data.materials.new(name)
        material.use_nodes = True
        color = (*rgb(color), 1)
        material.diffuse_color = color
        shader = material.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = color
        shader.inputs["Roughness"].default_value = rough
        if tex:
            path = SOURCE / "materials" / (tex + "_diff.jpg")
            image = bpy.data.images.get(path.stem)
            if image is None:
                source = bpy.data.images.load(str(path))
                source.scale(384,384)
                with TemporaryDirectory(prefix="gruvevakten-texture-") as directory:
                    png = Path(directory) / (path.stem + ".png")
                    source.file_format = "PNG"
                    source.save(filepath=str(png))
                    bpy.data.images.remove(source)
                    image = bpy.data.images.load(str(png))
                    image.name = path.stem
                    image.pack()
            texture = material.node_tree.nodes.new("ShaderNodeTexImage")
            texture.image = image
            material.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])
        if emission:
            shader.inputs["Emission Color"].default_value = color
            shader.inputs["Emission Strength"].default_value = emission
        self.materials[name] = material

    def mesh(self, material, vertices, faces, tint=1.0):
        out_vertices, out_faces, shades = self.parts.setdefault((self.group, material), ([], [], []))
        start = len(out_vertices)
        out_vertices.extend(vertices)
        out_faces.extend(tuple(start+i for i in face) for face in faces)
        shades.extend([tint] * len(vertices))

    def box(self, material, at, size, angle=0, tint=None):
        half = Vector(size)*.5
        rotate = Matrix.Rotation(-angle, 3, "Z")
        points = [at + rotate @ Vector((x*half.x,y*half.y,z*half.z))
                  for z in (-1,1) for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))]
        self.mesh(material,points,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],
                  self.rng.uniform(.77,1.06) if tint is None else tint)

    def limb(self, material, a, b, base, tip, sides=7, irregular=.10):
        axis = (b-a).normalized()
        u = axis.cross(Vector((1,0,0)) if abs(axis.x)<.92 else Vector((0,1,0))).normalized()
        v = axis.cross(u)
        points = []
        radii = [self.rng.uniform(1-irregular,1+irregular) for i in range(sides)]
        for center, radius in ((a,base),(b,tip)):
            for i in range(sides):
                angle = i*TAU/sides
                points.append(center + radius*radii[i]*(u*math.cos(angle)+v*math.sin(angle)))
        faces = [(i,(i+1)%sides,(i+1)%sides+sides,i+sides) for i in range(sides)]
        faces += [tuple(reversed(range(sides))),tuple(range(sides,sides*2))]
        self.mesh(material, points, faces, self.rng.uniform(.76,1.1))

    def shard(self, material, at, radius, height, sides=7, width=1):
        phase = self.rng.random()*TAU
        points = [at + xyz(0,0,-height*.09)]
        for elevation, scale in ((.18,.85),(.50,1.0),(.79,.62)):
            for i in range(sides):
                angle = phase+i*TAU/sides
                r = radius*scale*self.rng.uniform(.74,1.22)
                points.append(at + xyz(r*math.cos(angle)+elevation*radius*.15,
                                       r*math.sin(angle)*width,elevation*height))
        points.append(at + xyz(radius*.24, radius*.08,height))
        faces = [(0,1+i,1+(i+1)%sides) for i in range(sides)]
        for row in range(2):
            for i in range(sides):
                a=1+row*sides+i
                b=1+row*sides+(i+1)%sides
                faces.extend([(a,a+sides,b),(b,a+sides,b+sides)])
        faces += [(1+2*sides+i,len(points)-1,1+2*sides+(i+1)%sides) for i in range(sides)]
        self.mesh(material, points, faces, self.rng.uniform(.74,1.12))

    def plane(self, material, outlines, height, sample_step=0, walls=False):
        points, faces, rings = triangulate(outlines, sample_step, walls)
        used = sorted({i for face in faces for i in face})
        remap = {old:new for new,old in enumerate(used)}
        vertices = [xyz(points[i].x,points[i].y,height(points[i]) if callable(height) else height) for i in used]
        self.mesh(material,vertices,[tuple(remap[i] for i in face) for face in faces])
        return rings

    def marker(self, name, position):
        obj = bpy.data.objects.new(name, None)
        bpy.context.scene.collection.objects.link(obj)
        obj.location = position
        return obj

    def distance(self, point):
        return min(distance_to_segment(point,a,b) for a,b in self.segments)

    def light(self, point, cool=False):
        self.marker("LightCool" if cool else "LightWarm",point)

    def lamp(self, point, short=False):
        height = .72 if short else 1.27
        self.limb("Timber",point,point+UP*(height+.24),.068,.048,6)
        tip = point+xyz(0,.12,height)
        self.box("Fire",tip,(.12,.12,.16))
        for h in (-.105,.108):
            self.box("Iron",tip+UP*h,(.17,.17,.047))
        for x in (-.060,.060):
            for z in (-.060,.060):
                self.limb("Iron",tip+xyz(x,z,-.10),tip+xyz(x,z,.11),.011,.011,5)
        self.light(tip+UP*.035)

    def crate(self, at, size=.48):
        self.box("Timber",at+UP*(size*.46),(size,size*.84,size*.92))
        for h in (.08,.81):
            self.box("Brass",at+xyz(0,size*.423,size*h),(size*.92,.024,size*.09),tint=.75)
        self.limb("Timber",at+xyz(-size*.39,size*.43,size*.08),at+xyz(size*.39,size*.43,size*.83),size*.08,size*.077,4)

    def keg(self, at, scale=.58):
        for start,end,wide,narrow in ((0,.24,.30,.37),(.24,.78,.37,.37),(.78,.99,.37,.30)):
            self.limb("Timber",at+UP*(start*scale),at+UP*(end*scale),wide*scale,narrow*scale,12,0)
        for h in (.26,.73):
            self.limb("Iron",at+UP*(h*scale),at+UP*((h+.045)*scale),scale*.381,scale*.381,12,0)

    def objective(self, point):
        kind = self.location["objective"]
        if kind == "beacon":
            self.limb("Iron",point,point+UP*.90,.14,.11,8)
            self.limb("Brass",point+UP*.87,point+UP*1.04,.30,.16,10)
            self.group = "SignalLit"
            self.shard("Fire",point+UP*.97,.17,.43)
            self.shard("Ember",point+UP*.99,.085,.29)
        else:
            self.group = "Objective"
            if kind == "ledger":
                self.box("Timber",point+UP*.17,(.53,.38,.34))
                self.box("Parchment",point+UP*.365,(.30,.23,.061),.14)
                self.box("Accent",point+UP*.401,(.34,.25,.026),.14)
            elif kind == "survey":
                self.limb("Timber",point,point+UP*.79,.043,.037,6)
                for h in (.25,.40,.55,.70):
                    self.box("Parchment",point+UP*h,(.093,.09,.024))
            elif kind == "crystal":
                self.shard("Rock",point,.42,.39)
                self.shard("Accent",point+UP*.19,.19,.71,6)
            elif kind == "relic":
                self.box("Iron",point+UP*.23,(.65,.49,.42))
                self.box("Brass",point+UP*.46,(.42,.29,.059),.2)
            else:
                self.crate(point,.57)
                self.box("Parchment",point+xyz(.03,.25,.28),(.16,.022,.17))
        self.group = ""

    def build(self):
        for (group, name), (vertices, faces, shades) in self.parts.items():
            if group and group not in self.groups:
                self.groups[group] = self.marker(group,Vector())
            mesh = bpy.data.meshes.new(name)
            mesh.from_pydata(vertices,[],faces)
            mesh.update()
            obj = bpy.data.objects.new(name,mesh)
            bpy.context.scene.collection.objects.link(obj)
            obj.parent = self.groups.get(group)
            mesh.materials.append(self.materials[name])
            uv = mesh.uv_layers.new(name="Surface")
            color = mesh.color_attributes.new(name="Pigment",type="FLOAT_COLOR",domain="POINT")
            mesh.color_attributes.active_color = color
            for polygon in mesh.polygons:
                axis = max(range(3),key=lambda i: abs(polygon.normal[i]))
                u,v = ((1,2),(0,2),(0,1))[axis]
                for index in polygon.loop_indices:
                    point = mesh.vertices[mesh.loops[index].vertex_index].co
                    scale = .34 if name in ("Earth","Rock") else .56
                    uv.data[index].uv = (point[u]*scale,point[v]*scale)
            for i, shade in enumerate(shades):
                v = vertices[i]
                value = min(1.0, shade * (.86 + math.sin(v.x*.51+v.y*.34+v.z*.21)*.11))
                if name in ("Earth", "Trail", "Leaves"):
                    value *= .85 + .15 * (math.sin(v.x*1.51 + v.y*1.13)**2)
                pigment = self.materials[name].diffuse_color
                saturation = .80 if name in ("Earth","Rock","Stone","Timber") else 1.0
                color.data[i].color = (*(value * (saturation + (1-saturation)*pigment[c]) for c in range(3)),1)
        bpy.context.view_layer.update()


def cave(scene):
    loc = scene.location
    cave_type = loc["theme"]
    outlines = [strip(path, 1.08 if "quiet" in edge else 1.33) for path,edge in zip(scene.paths,loc["turns"])]
    for room, radius in (("entrance",1.55),("crossing",1.44),("quiet",1.50),("direct",2.40),("goal",2.28)):
        outlines.append(ellipse(scene.rooms[room],radius,radius*.89,11))
    if "spur" in loc:
        outlines.append(strip([Vector(p) for p in loc["spur"]],.80))
    rings = scene.plane("Earth",outlines,lambda p: -.045 + .018*math.sin(p.x*3.2)*math.cos(p.y*4),.42,walls=True)
    for ring in rings:
        vertices, faces = [], []
        for i, point in enumerate(ring):
            n = normal(ring[i-1],ring[(i+1)%len(ring)])
            height = .46 + 1.56*max(0,n.y) + .20*math.sin(i*2.13)
            if cave_type == "basalt":
                height += max(0,n.y)*.36
            for offset,h in ((.06,-.23),(.16,.14),(-.14,height*.50),(.05,height*.73),(-.15,height),
                             (-.65,height*.91),(-.88,height*.46),(-.97,-.24)):
                shift = offset + .083*math.sin(i*1.56+h*1.9)
                p = point+n*shift
                vertices.append(xyz(p.x,p.y,h))
            if i%4 == 0:
                p = point-n*.20
                scene.shard("Strata" if cave_type=="chalk" else "Rock",xyz(p.x,p.y),.21+(i%3)*.054,.38+height*.39)
        for i in range(len(ring)):
            j=(i+1)%len(ring)
            for row in range(8):
                following=(row+1)%8
                faces.append((i*8+row,j*8+row,j*8+following,i*8+following))
        scene.mesh("Rock",vertices,faces,.84)
    for i, (x,z) in enumerate(loc["sites"]):
        if cave_type=="crystal":
            for k in range(6):
                angle=k*TAU/6
                at=xyz(x+math.cos(angle)*.38,z+math.sin(angle)*.37)
                scene.shard("Accent",at,.105+scene.rng.random()*.13,.25+scene.rng.random()*.53,6)
            scene.light(xyz(x,z,.44),True)
        elif cave_type=="chalk":
            site = Vector((x,z))
            if scene.distance(site)<1.6:
                scene.plane("Water",[ellipse(site,.64,.43,12)],-.015)
            for k in range(5):
                at=xyz(x+k*.18-.40,z+.7)
                scene.shard("Strata",at,.13,.40+k*.10)
        else:
            at=xyz(x,z)
            scene.shard("Strata",at,.34,.36,5)
            scene.shard("Rock",at+xyz(.36,.17),.42,.52,6)
            scene.light(at+UP*.42)
    stage = scene.rooms["direct"]
    goal = scene.rooms["goal"]
    scene.lamp(xyz(stage.x-.48,stage.y+1.16),True)
    scene.lamp(xyz(goal.x+.71,goal.y+.92),True)
    if cave_type=="basalt":
        for i in range(6):
            scene.crate(xyz(stage.x-1.62+(i%3)*.46,stage.y+1.38),.39)
        for x in (.93,1.23,1.50):
            scene.shard("Iron",xyz(goal.x+x,goal.y-.67),.38,.73,6)
    if cave_type=="chalk":
        quiet=scene.rooms["quiet"]
        scene.plane("Water",[ellipse(quiet,.95,1.07,13)],-.019)
        for x,z in ((quiet.x-.64,quiet.y+.76),(quiet.x+.51,quiet.y+.95),(quiet.x+.88,quiet.y+.42)):
            scene.shard("Strata",xyz(x,z),.18,.64)
        scene.light(xyz(quiet.x,quiet.y+.65,.57),True)
        for i in range(5):
            scene.shard("Stone",xyz(quiet.x+(i-2)*.43,quiet.y),.35,.078,8)
    scene.objective(xyz(goal.x+.42,goal.y-.75))


def tree(scene, point, height, species):
    at=xyz(point.x,point.y,-.03)
    trunk=.12+height*.043
    bend=xyz(scene.rng.uniform(-.22,.22),scene.rng.uniform(-.22,.22),0)
    stump=at+bend*.18+UP*.32
    scene.limb("Bark",at,stump,trunk,trunk*.88,8)
    for i in range(3):
        angle=i*TAU/3
        root=xyz(math.cos(angle)*trunk*2.1,math.sin(angle)*trunk*1.95)
        scene.limb("Bark",at+root,at+UP*.27,trunk*.34,trunk*.57,5)
    scene.canopy_count += 1
    scene.group = f"Canopy{scene.canopy_count:03}"
    joint=at+bend*.45+UP*(height*.55)
    scene.limb("Bark",stump,joint,trunk*.88,trunk*.64,8)
    scene.limb("Bark",joint,at+bend+UP*height,trunk*.64,trunk*.17,8)
    if species == "pine":
        for i in range(4):
            y=height*(.39+i*.152)
            radius=height*(.30-i*.053)
            scene.shard(("LeavesDark","Leaves","Leaves","LeavesLight")[i],
                        at+bend*(i*.26)+UP*y,radius,height*.34,9)
    else:
        edge=scene.rng.random()*TAU
        for i in range(5):
            angle=edge+i*TAU/5
            length=height*scene.rng.uniform(.23,.37)
            crown=xyz(math.cos(angle)*length,math.sin(angle)*length,height*scene.rng.uniform(.68,.91))
            scene.limb("Bark",at+UP*(height*.44),at+crown,trunk*.41,trunk*.12,6)
            tint=("Leaves","LeavesDark","LeavesLight")[i%3]
            scene.shard(tint,at+crown-UP*.30,height*scene.rng.uniform(.22,.30),height*.42,8)
        scene.shard("Leaves",at+bend+UP*(height*.78),height*.35,height*.45,9)
    scene.group = ""


def tent(scene, x, z, facing=0, width=.90):
    turn = Matrix.Rotation(-facing,3,"Z")
    at=xyz(x,z)
    points=[at+turn@xyz(a,b,h) for a,b,h in
            [(-width,-.86,0),(width,-.86,0),(-width,.86,0),(width,.86,0),(0,-.90,1.26),(0,.90,1.26)]]
    scene.mesh("Canvas",points,[(2,5,4,0),(4,5,3,1),(0,1,4),(2,5,3)],.94)
    scene.limb("Timber",at+turn@xyz(0,.88,-.03),points[5]+UP*.15,.055,.044,6)
    for i in (0,1,2,3):
        tip=(points[i]-at)*1.17+at
        scene.limb("Iron",tip,points[4 if i<2 else 5],.012,.012,5)
        scene.limb("Timber",tip,tip+UP*.25,.026,.022,5)


def campfire(scene, at):
    for i in range(9):
        angle=i*TAU/9
        scene.shard("Rock",at+xyz(math.cos(angle)*.40,math.sin(angle)*.40),.13,.18)
    for i in range(3):
        angle=i*TAU/3
        a=at+xyz(math.cos(angle)*.29,math.sin(angle)*.29,.06)
        scene.limb("Bark",a,at+UP*.20,.07,.05)
    scene.shard("Fire",at+UP*.06,.23,.50,6)
    scene.shard("Ember",at+UP*.13,.10,.46,7)
    scene.light(at+UP*.33)


def peat_island(scene, center, radius_x, radius_z):
    bank = ellipse(center,radius_x,radius_z,16,.14)
    bank = [center + (point-center)*scene.rng.uniform(.87,1.09) for point in bank]
    flooded = [center+(point-center)*1.22 for point in bank]
    scene.plane("Shallows",[flooded],-.261,.42)
    points = [xyz(p.x,p.y,-.273) for p in bank]
    points += [xyz(p.x,p.y,-.047) for p in bank]
    scene.mesh("Peat",points,[(i,(i+1)%len(bank),(i+1)%len(bank)+len(bank),i+len(bank))
                              for i in range(len(bank))])
    scene.plane("Peat",[bank],-.048,.32)
    return bank


def sedges(scene, point, height):
    for blade in range(6):
        angle=blade*TAU/6+scene.rng.random()*.4
        side=xyz(math.cos(angle),math.sin(angle))
        color="Sedge" if blade%3 else "SedgeDark"
        base=xyz(point.x,point.y,-.27 if blade%3 else -.25) + side*.055
        tip=base+UP*height*scene.rng.uniform(.58,1.17)+side*.11
        scene.limb(color,base,tip,.024,.003,5)
        if blade%3==0:
            scene.limb("ReedHeads",tip-UP*.084,tip+UP*.053,.017,.019,6)


def forest(scene):
    loc=scene.location
    species=loc["theme"]
    points=list(scene.rooms.values())+[p for path in scene.paths for p in path]
    x0,x1=min(p.x for p in points)-3.2,max(p.x for p in points)+3.3
    z0,z1=min(p.y for p in points)-3.0,max(p.y for p in points)+3.35
    middle=Vector(((x0+x1)*.5,(z0+z1)*.5))
    footprint=ellipse(middle,(x1-x0)*.59,(z1-z0)*.65,22,.15)
    footprint=[p.lerp(middle,scene.rng.uniform(0,.075)) for p in footprint]
    scene.plane("Water" if species=="marsh" else "Earth",[footprint],-.27 if species=="marsh" else -.064,.68)
    if species == "marsh":
        for name, point in scene.rooms.items():
            radius=2.66 if name=="goal" else 1.40
            bank=peat_island(scene,point,radius,radius*.89)
            for index,p in enumerate(bank):
                if scene.distance(p)>.94:
                    sedges(scene,p,scene.rng.uniform(.49,.96))
                    if index%4==0:
                        scene.shard("Rock",xyz(p.x,p.y,-.23),.18+scene.rng.random()*.22,.26)
        for x,z,radius in ((-2.45,1.00,1.12),(1.92,-1.50,1.30),(5.8,.13,1.31),(11.42,2.62,.88),(11.12,-2.48,1.11)):
            center=Vector((x,z))
            bank=peat_island(scene,center,radius,radius*.68)
            for p in bank[::2]:
                if scene.distance(p)>.90:
                    sedges(scene,p,scene.rng.uniform(.49,.93))
            if scene.distance(center)>1.48:
                at=xyz(x,z,-.048)
                scene.limb("Bark",at,at+xyz(.24,-.12,1.25),.19,.09,8)
                scene.limb("Bark",at+UP*.27,at+xyz(-.49,.15,.69),.082,.028,6)
                scene.limb("Bark",at+UP*.51,at+xyz(.41,.31,.94),.061,.022,6)
        for a,b in scene.segments:
            edge=b-a
            for i in range(math.ceil(edge.length/.23)):
                part=i/math.ceil(edge.length/.23)
                p=a.lerp(b,part)
                angle=math.atan2(edge.y,edge.x)+math.pi*.5
                scene.box("Timber",xyz(p.x,p.y,-.043),(1.32, .246,.10),angle)
                if i%6==0:
                    lateral=normal(a,b)*.67
                    for side in (-1,1):
                        post=p+lateral*side
                        scene.limb("Timber",xyz(post.x,post.y,-.25),xyz(post.x,post.y,.11),.061,.051,6)
        for path in scene.paths:
            for p in path[1:-1]:
                direction=(path[-1]-path[0]).normalized()
                scene.box("Timber",xyz(p.x,p.y,-.052),(1.10,.68,.11),math.atan2(direction.y,direction.x))
        for i in range(110):
            p=Vector((scene.rng.uniform(x0,x1),scene.rng.uniform(z0,z1)))
            if scene.distance(p)>.95:
                at=xyz(p.x,p.y,-.263)
                scene.box("Ripples",at,(scene.rng.uniform(.11,.54),.012,.007),.16)
    else:
        trails=[strip(soften_turns(path),.75 if "quiet" in edge else 1.02) for path,edge in zip(scene.paths,loc["turns"])]
        for path,edge in zip(scene.paths,loc["turns"]):
            edge_width=.74 if "quiet" in edge else .98
            trails.extend(ellipse(turn,edge_width,edge_width,10) for turn in path)
        trails.append(ellipse(scene.rooms["goal"],2.1,1.7,12))
        scene.plane("Trail",trails,lambda p: -.045+.004*math.cos(p.x*4+p.y*5),.44)
        for p in footprint:
            scene.shard("Rock",xyz(p.x,p.y,-.10),.43,.33)
    camp=scene.rooms["goal"]
    for i in range(239):
        p=Vector((scene.rng.uniform(x0,x1),scene.rng.uniform(z0,z1)))
        if ((p.x-middle.x)/((x1-x0)*.56))**2+((p.y-middle.y)/((z1-z0)*.60))**2>.88:
            continue
        clearance=scene.distance(p)
        if clearance<1.18 or (p-camp).length<2.62:
            continue
        if species=="marsh":
            sedges(scene,p,scene.rng.uniform(.30,.69))
            if i%19==0:
                scene.shard("Rock",xyz(p.x,p.y,-.22),.36,.48)
        elif i%4==0:
            tree(scene,p,scene.rng.uniform(2.0,3.50),"pine" if species=="pine" else "oak")
        elif i%5==1:
            scene.shard("Rock",xyz(p.x,p.y,-.08),scene.rng.uniform(.19,.44),scene.rng.uniform(.24,.52))
        else:
            scene.shard("LeavesDark" if i%3==0 else "Leaves",xyz(p.x,p.y,-.065),.28,.27)
    if species!="marsh":
        for ox,oz in ((-.28,-2.80),(1.88,-2.28),(2.84,-1.20),(2.62,1.76),(1.21,2.48),(-.36,2.52)):
            point=camp+Vector((ox,oz))
            if scene.distance(point)>1.19:
                tree(scene,point,scene.rng.uniform(2.43,3.20),"pine" if species=="pine" else "oak")
    if "cover" in loc:
        p=flat(loc["cover"])+Vector((0,.30))
        if species=="raven":
            for index in (-1,0,1):
                scene.shard("Rock",xyz(p.x+index*.37,p.y+abs(index)*.12),.29,1.62-abs(index)*.28)
        else:
            tree(scene,p,3.02,"pine" if species=="pine" else "oak")
    for x,z in loc["sites"]:
        if species=="raven":
            scene.shard("Stone",xyz(x,z,-.06),.42,1.06)
            scene.shard("Stone",xyz(x+.4,z-.49,-.06),.31,.68)
        elif species=="marsh":
            for i in range(4):
                scene.box("Water",xyz(x+i*.14,z+math.sin(i)*.13,-.251),(.16,.037,.008))
        else:
            scene.limb("Bark",xyz(x-.48,z-.32,.19),xyz(x+.65,z+.36,.18),.22,.13)
    if species=="marsh":
        tent(scene,camp.x+1.26,camp.y-.50,.32,.67)
        scene.keg(xyz(camp.x+1.25,camp.y+.80),.55)
        scene.crate(xyz(camp.x+1.80,camp.y+.29),.40)
        scene.lamp(xyz(camp.x+.92,camp.y-1.61),True)
    else:
        tent(scene,camp.x+(2.02 if species=="autumn" else 1.42),camp.y-.39,-.40,.74)
        if species=="pine":
            tent(scene,camp.x+.54,camp.y-1.82,.24,.69)
        elif species=="raven":
            for i in range(4):
                scene.crate(xyz(camp.x+.62+i*.36,camp.y+1.32),.34)
        else:
            tent(scene,camp.x+1.65,camp.y-2.14,.8,.65)
    campfire(scene,xyz(camp.x+.83,camp.y+.85))
    scene.objective(xyz(camp.x+.15,camp.y-.77))
    if loc["quest"]["quiet_trial"]=="disarm":
        p=scene.rooms["quiet"]
        for offset in (-.62,.62):
            scene.limb("Timber",xyz(p.x,p.y+offset),xyz(p.x,p.y+offset,.42),.04,.033,6)
        scene.limb("Brass",xyz(p.x,p.y-.61,.16),xyz(p.x,p.y+.61,.16),.014,.014,5)
    if species=="marsh":
        p=scene.rooms["direct"]
        scene.box("Timber",xyz(p.x+.06,p.y+.60,.14),(1.06,.20,.13),-.24)


def house(scene):
    loc=scene.location
    theme=loc["theme"]
    levels=len(loc["stairs"])+1
    length=4.85
    rear,front=-4.12,3.14
    ground=[Vector(p) for p in [(-7.3,-5.6),(6.9,-5.55),(7.85,-2.6),(7.42,5.45),(4.0,8.25),
                                 (1.72,9.23),(-2.9,9.29),(-6.24,7.5),(-7.15,4.0)]]
    scene.plane("Earth",[ground],-.116,.47)
    scene.plane("Trail",[strip([Vector((0,z)) for z in (9,6.6,4.3,2.85)],.81)],-.064,.35)
    for x,z in ((-4.52,4.84),(4.1,5.4),(-2.98,6.38),(-5.12,1.52),(4.9,3.99)):
        scene.shard("Rock",xyz(x,z,-.10),.40,.49)
    for i in range(9):
        depth=8.48-i*.58
        for side in (-1,1):
            at=xyz(side*.35+scene.rng.uniform(-.065,.065),depth,-.042)
            scene.box("Stone",at,(.59,.52,.058),scene.rng.uniform(-.10,.10))
    for left in (-1,1):
        rails=[xyz(left*x,z,-.10) for x,z in ((1.80,7.10),(2.94,6.98),(4.15,6.65))]
        for position in rails:
            scene.box("Timber",position+UP*.28,(.134,.15,.59))
        for start,end in zip(rails,rails[1:]):
            scene.limb("Timber",start+UP*.37,end+UP*.37,.055,.048,5)

    def floor_piece(left,right,back,forward,height,material):
        if right-left>.005 and forward-back>.005:
            scene.box(material,xyz((left+right)*.5,(back+forward)*.5,height-.085),
                      (right-left,forward-back,.17))

    for index in range(levels):
        height=index*2.55
        scene.group=f"Level{index}"
        floor_mat="Stone" if index==0 or theme=="tower" else "Timber"
        if index==0:
            floor_piece(-length,length,rear,front,height,floor_mat)
            for i in range(20):
                x=-4.42+i*.46
                for z in (-3.83,2.81):
                    scene.box("Stone",xyz(x,z,.023),(.43,.44,.051))
        else:
            start,end=loc["stairs"][index-1]
            left,right=end[0]-.73,end[0]+.73
            back,forward=start[2]-.14,end[2]+.14
            floor_piece(-length,left,rear,front,height,floor_mat)
            floor_piece(right,length,rear,front,height,floor_mat)
            floor_piece(left,right,rear,back,height,floor_mat)
            floor_piece(left,right,forward,front,height,floor_mat)
            for x in (left-.077,right+.077):
                for z in (back+.18,(back+forward)*.5,forward-.18):
                    scene.limb("Timber",xyz(x,z,height),xyz(x,z,height+.49),.051,.042,5)
                scene.box("Timber",xyz(x,(back+forward)*.5,height+.49),(.079,forward-back,.085))
            if theme!="tower":
                for i in range(17):
                    x=-4.69+i*.57
                    if not left-.1<x<right+.1:
                        scene.box("Iron",xyz(x,.20,height+.005),(.012,5.68,.010),tint=.55)

        wall_mat="Stone" if theme=="tower" or index==0 else "Canvas"
        scene.box(wall_mat,xyz(0,rear-.06,height+1.11),(length*2+.19,.33,2.28))
        scene.box(wall_mat,xyz(length+.02,-.39,height+.94),(.25,7.36,1.90))
        scene.box(wall_mat,xyz(-length-.025,-.36,height+.34),(.31,7.32,.69))
        for side in (-1,1):
            for z in (-3.82,-.46,2.83):
                x=side*length
                scene.box("Timber" if theme!="tower" else "Stone",xyz(x,z,height+.66),(.32,.29,1.38))
            if theme!="tower":
                scene.box("Timber",xyz(side*length,-.34,height+.72),(.28,7.02,.14))
        if theme=="tower":
            for row in range(5):
                for col in range(15):
                    x=-4.52+col*.63+(row%2)*.09
                    scene.box("Strata",xyz(x,rear+.14,height+.21+row*.39),
                              (.57,.085,.32),tint=scene.rng.uniform(.68,1.0))
        elif index:
            for x in (-3.70,-2.0,2.0,3.7):
                scene.box("Timber",xyz(x,rear+.17,height+.96),(.15,.19,1.89))
            scene.box("Timber",xyz(0,rear+.18,height+1.78),(9.2,.18,.20))
        if index==0:
            for side in (-1,1):
                scene.box("Stone",xyz(side*2.80,front+.035,height+.31),(4.02,.26,.64))
            scene.lamp(xyz(-4.12,-1.56,.04))
            scene.lamp(xyz(4.10,.49,.02),True)
        else:
            scene.box(wall_mat,xyz(0,front+.035,height+.30),(9.65,.25,.61))
            scene.lamp(xyz(4.10,-2.09,height),True)
        for x in (-3.67,3.62):
            scene.box("Dark",xyz(x,rear+.132,height+1.19),(.60,.026,.83))
            scene.box("Accent" if theme=="inn" else "Fire",
                      xyz(x,rear+.154,height+1.16),(.39,.027,.57),tint=.72)
            for z in (-.25,.24):
                scene.box("Timber",xyz(x+z,rear+.198,height+1.19),(.08,.12,.82))
            for h in (.83,1.54):
                scene.box("Timber",xyz(x,rear+.194,height+h),(.61,.12,.09))

    for index,(a,b) in enumerate(loc["stairs"]):
        scene.group=f"Level{index}"
        x,base,start=a
        _,height,end=b
        scene.box("Stone" if theme=="tower" else "Timber",xyz(x,end+.087,height-.063),(1.43,.27,.126))
        count=15
        step=(end-start)/count
        for tread in range(count):
            top=base+(height-base)*(tread+.5)/count
            scene.box("Stone" if theme=="tower" else "Timber",
                      xyz(x,start+(tread+.5)*step,(base+top)*.5-.035),
                      (1.29,step+.022,top-base+.07))
            scene.box("Iron",xyz(x,start+tread*step+.027,top), (1.20,.046,.018))
        for side in (-1,1):
            hx=x+side*.65
            scene.limb("Timber",xyz(hx,start,base+.68),xyz(hx,end,height+.68),.048,.041,6)
            for t in (.0,.33,.66,1.0):
                node=xyz(hx,start+t*(end-start),base+t*(height-base))
                scene.limb("Timber",node,node+UP*.68,.047,.044,6)

    scene.group="Facade"
    for index in range(levels):
        height=index*2.55
        for side in (-1,1):
            material="Stone" if theme=="tower" else ("Canvas" if index else "Timber")
            scene.box(material,xyz(side*(2.83 if index==0 else 2.45),front+.02,height+1.26),
                      (3.99 if index==0 else 4.82,.32,2.54))
            scene.box("Timber",xyz(side*4.64,front+.23,height+1.28),(.21,.25,2.52))
            x=side*2.70
            scene.box("Dark",xyz(x,front+.23,height+1.40),(.88,.16,.86))
            scene.box("Accent",xyz(x,front+.33,height+1.40),(.68,.03,.68))
            for shift in (-.31,.0,.31):
                scene.box("Timber",xyz(x+shift,front+.36,height+1.42),(.058,.052,.72))
            for h in (1.04,1.44,1.79):
                scene.box("Timber",xyz(x,front+.40,height+h),(.78,.10,.065))
        scene.box("Stone" if theme=="tower" else "Timber",xyz(0,front+.20,height+2.43),(9.87,.32,.26))
        scene.box("Stone" if theme=="tower" else "Canvas",xyz(0,front+.04,height+2.20),(1.69,.28,.48))
    roof_y=levels*2.55
    if theme=="tower":
        face_xs=(-4.65,4.65)
        for x in face_xs:
            scene.box("Stone",xyz(x,-.4,roof_y),(.54,7.4,.31))
            for z in (-3.82,-2.24,-.63,1.15,2.82):
                scene.box("Strata",xyz(x,z,roof_y+.42),(.54,.78,.64))
        for z in (rear,front):
            scene.box("Stone",xyz(0,z,roof_y),(9.79,.56,.31))
            for x in (-3.53,-1.82,0,1.82,3.53):
                scene.box("Strata",xyz(x,z,roof_y+.44),(.83,.55,.66))
    else:
        roof = "Rock" if theme=="mill" else "Canvas"
        for front_side in (-1,1):
            side=front_side
            for j in range(9):
                for i in range(16):
                    x=-4.75+i*.619+(j%2)*.12
                    z=-.48+side*(.20+j*.47)
                    h=roof_y+1.50-j*.173
                    a=xyz(x-.315,z-side*.34,h+.08)
                    b=xyz(x+.315,z-side*.34,h+.08)
                    c=xyz(x+.315,z+side*.32,h-.13)
                    d=xyz(x-.315,z+side*.32,h-.13)
                    scene.mesh(roof,[a,b,c,d],[(0,1,2,3) if side==-1 else (3,2,1,0)],
                               scene.rng.uniform(.62,1.0))
        scene.box("Timber",xyz(0,-.48,roof_y+1.52),(9.95,.22,.15))
        scene.box("Stone",xyz(3.40,-2.44,roof_y+.71),(.63,.74,2.0))
        scene.box("Strata",xyz(3.40,-2.44,roof_y+1.75),(.77,.85,.18))
        for x in (-4.87,4.87):
            scene.mesh("Canvas",[xyz(x,-4.32,roof_y-.03),xyz(x,3.45,roof_y-.03),xyz(x,-.48,roof_y+1.46)],
                       [(0,1,2) if x<0 else (2,1,0)])
    scene.group=""
    for x in (-.83,.83):
        scene.box("Timber" if theme!="tower" else "Stone",xyz(x,front+.15,1.03),(.19,.27,2.10))
    scene.box("Timber",xyz(0,front+.18,2.07),(1.89,.31,.21))
    scene.box("Stone",xyz(0,front+.19,.008),(1.68,.52,.045))
    scene.lamp(xyz(1.42,4.20,-.10))
    scene.lamp(xyz(-1.42,4.20,-.10),True)

    if theme=="mill":
        scene.plane("Water",[ellipse(Vector((6.1,-.74)),1.13,3.40,18)],-.077)
        c=xyz(5.45,.20,1.37)
        scene.limb("Timber",c-Vector((.71,0,0)),c+Vector((.63,0,0)),.20,.16,9)
        for i in range(14):
            a=i*TAU/14
            tip=c+xyz(0,math.cos(a)*1.34,math.sin(a)*1.34)
            next=c+xyz(0,math.cos(a+TAU/14)*1.34,math.sin(a+TAU/14)*1.34)
            scene.limb("Timber",c,tip,.062,.056,6)
            scene.limb("Timber",tip,next,.085,.085,6)
            scene.box("Timber",tip,(.41,.30,.16))
        scene.group="Level0"
        scene.limb("Stone",xyz(2.65,-1.92,.34),xyz(2.65,-1.92,.73),.56,.56,14,0)
        scene.limb("Timber",xyz(2.65,-1.92,.67),xyz(2.65,-1.92,1.10),.09,.075)
        scene.crate(xyz(2.9,-1.51),.51)
    elif theme=="inn":
        scene.box("Timber",xyz(2.2,3.68,1.81),(.11,1.04,.12))
        scene.box("Accent",xyz(2.20,4.00,1.48),(.08,.45,.53))
        scene.group="Level0"
        for x,z in ((-3.30,.59),(4.22,-1.63),(2.62,1.86)):
            scene.box("Timber",xyz(x,z,.54),(.94,.70,.091))
            for ox,oz in ((-.38,-.23),(.38,.23),(-.38,.23),(.38,-.23)):
                scene.box("Timber",xyz(x+ox,z+oz,.27),(.10,.10,.54))
            scene.keg(xyz(x,z+.61),.37)
        p=scene.rooms["quiet"]
        for x in (-.53,.53):
            scene.limb("Timber",xyz(p.x+x,p.y+.25),xyz(p.x+x,p.y+.25,.30),.033,.027,5)
        scene.limb("Brass",xyz(p.x-.51,p.y+.25,.145),xyz(p.x+.51,p.y+.25,.145),.010,.010,5)
    else:
        scene.shard("Rock",xyz(-2.93,5.84),.50,.44)
        scene.limb("Timber",xyz(2.9,4.67),xyz(2.9,4.67,1.54),.065,.058,7)
        scene.box("Canvas",xyz(2.87,4.49,1.22),(.075,.46,.48))
    scene.group=f"Level{levels-1}"
    if theme=="mill":
        for x,z in ((3.8,-2.38),(3.94,-1.78),(3.81,-1.18),(-3.36,-3.35)):
            scene.keg(xyz(x,z,2.55),.64)
    if theme=="tower":
        scene.box("Timber",xyz(-3.70,-2.00,5.47),(.62,1.27,.11))
        scene.box("Parchment",xyz(-3.71,-1.98,5.54),(.40,.55,.028),-.12)
        for z in (-2.44,-1.56):
            scene.box("Timber",xyz(-3.70,z,5.28),(.47,.11,.31))
    for x,z in ((-4.05,-3.43),(-3.36,-3.45),(3.70,-3.36),(3.94,.08),(-4.05,.42)):
        if x>0 or loc["stairs"][-1][0][0]>0 or z < -3.2:
            scene.crate(xyz(x,z, (levels-1)*2.55),.42)
    if theme=="inn":
        for x in (-3.77,3.64):
            h=(levels-1)*2.55
            scene.box("Timber",xyz(x,-2.60,h+.24),(.83,1.52,.40))
            scene.box("Canvas",xyz(x,-2.66,h+.48),(.75,1.40,.16))
            scene.box("Parchment",xyz(x,-3.18,h+.59),(.66,.35,.143))
    scene.group=f"Level{levels-1}" if loc["objective"] == "beacon" else ""
    end=loc["rooms"]["goal"]
    scene.objective(xyz(end[0]+.45,end[2]-.77,end[1]))


def build(location):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=Scene(location)
    {"cave":cave,"forest":forest,"house":house}[location["kind"]](scene)
    scene.build()
    for workspace in bpy.data.workspaces:
        for screen in workspace.screens:
            for area in screen.areas:
                if area.type=="VIEW_3D":
                    area.spaces.active.region_3d.view_distance=26
                    area.spaces.active.shading.color_type="MATERIAL"
    raw=SOURCE / "locations"
    models=ROOT / "art/models/locations"
    raw.mkdir(exist_ok=True)
    models.mkdir(exist_ok=True)
    name=location["id"]
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(raw / (name+".blend")),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(models / (name+".glb")),export_format="GLB",
                              export_vertex_color="ACTIVE",export_animations=False,export_apply=True,export_image_format="AUTO")
    share_textures(models / (name+".glb"))


if __name__ == "__main__":
    wanted=set(sys.argv[sys.argv.index("--")+1:]) if "--" in sys.argv else set()
    for entry in json.loads((ROOT / "game/locations.json").read_text()):
        if not wanted or entry["id"] in wanted:
            build(entry)
