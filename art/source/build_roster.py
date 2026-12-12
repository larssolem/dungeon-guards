"""Build the party and bestiary. Run blender -b -noaudio --python art/source/build_roster.py."""
from pathlib import Path
import sys
from math import radians, pi, sin, cos
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import build_models as m
import build_combat_rigs as rig

bpy.context.scene.render.fps = 30
rig.HEAD_PARTS += ("Cowl", "Crown", "Mask", "Hair", "Ear", "Plume", "Horn", "Hat", "Hood")
OUT = m.MODEL_DIR / "roster"
OUT.mkdir(exist_ok=True)
# Pass species after -- to regenerate only the affected models.
selected = set(sys.argv[sys.argv.index("--")+1:]) if "--" in sys.argv else set()
gold = m.palette("Sun gold", "f3be65", .28, .36)
night = m.palette("Night blue", "192339")
silver = m.palette("Moon silver", "b9d3e3", .28, .36)
ivory = m.palette("Linen", "ffefd0")
berry = m.palette("Oxblood", "9e3052")
scarlet = m.palette("Scarlet", "ef5140")
jade = m.palette("Verdigris", "138375")
verdant = m.palette("Spruce", "34634c")
leaves = m.palette("Spring", "a3c853")
azure = m.palette("Lapis", "384ba4")
purple = m.palette("Violet", "613e93")
amethyst = m.palette("Amethyst", "ad75e3")
cyan = m.palette("Glow ice", "53e5ff", glow=1.5)
fire = m.palette("Cinder", "ff7626", glow=1.8)
aqua = m.palette("Spirit", "5cffbb", glow=1.2)
fur = m.palette("Gold fur", "b36836")
bluegray = m.palette("Midnight fur", "435170")
plum = m.palette("Cave purple", "594575")
black = m.palette("Ink", "15101f")
iron = m.palette("Iron", "425572", .33, .49)


def gem(pt, radius, color, parent=None, name="Gem", detail=2):
    return m.facet(name,pt,radius,color,col,parent or root,detail)


def box(pt,size,color,angle=(0,0,0),parent=None,name="Trim",bevel=.009):
    return m.block(name,pt,size,color,col,parent or root,angle=angle,bevel=bevel)


def rod(a,b,r,color,tip=None,parent=None,name="Band",sides=8):
    return m.tube(name,a,b,r,color,col,parent or root,tip=tip,vertices=sides)


def mantle(cloth, trim):
    # Wind-swept pleats, woven borders and a split hem.
    points, faces = [], []
    steps = [0,.09,.41,.72,.865,.912,.96,1.]
    for t in steps:
        for j in range(15):
            u=(j-7)/7
            fold=cos(j*pi*.5)
            points.append((u*(.216+.132*t),.13+.24*t**1.4+.04*fold-.087*u*u,
                           1.196-t*(.815-.148*abs(u)+.046*fold)))
    for i in range(len(steps)-1):
        for j in range(14):
            n=i*15+j
            faces.append((n,n+1,n+16,n+15))
    mesh=bpy.data.meshes.new("Pleated mantle")
    mesh.from_pydata(points,[],faces)
    obj=bpy.data.objects.new("Cape",mesh)
    col.objects.link(obj)
    obj.parent=root
    for color in (cloth,trim):
        mesh.materials.append(color)
    for face in mesh.polygons:
        face.material_index=int(face.index//14 in [4,6] or face.index%14 in [0,13])
    obj.modifiers.new("Lining","SOLIDIFY").thickness=.017
    for a in [-1,1]:
        for b in [-1,1]:
            rod((0,.335,.816+b*.173),(a*.109,.328,.816),.019,trim)
    gem((0,.337,.816),(.055,.024,.085),gold,detail=1)


def portrait_detail(key,plate,main,trim,light,left,right):
    for k,arm in [(-1,left),(1,right)]:
        # Inlaid fasteners, wrist bindings and articulated trim on each shoulder.
        for i in range(3):
            gem((.026*k+(i-1)*.071,-.141,-.067),(.016,.021,.016),gold,arm,detail=1)
        rod((.03*k,-.043,-.288),(.03*k,-.043,-.248),.093,trim,.096,arm)
        gem((.165*k,-.166,.703),(.022,.018,.022),gold,detail=1)
        if plate:
            rod((.034*k,0,.047),(.034*k,0,.065),.18,gold,.171,arm)
            for j in range(3):
                box((k*(.091+.027*j),-.25,1.317),(.014,.019,.064),black,(0,-k*16,0),name="Helmet vent")
            box((k*.091,-.288,1.431),(.175,.03,.022),gold,(0,-k*12,0),name="Helmet ridge")
        if key in ["ranger","runecaster","medic"]:
            hair={"ranger":fur,"runecaster":silver,"medic":m.leather}[key]
            gem((k*.166,-.144,1.296),(.07,.088,.136),hair,name="Hair")
            gem((k*.079,-.282,1.394),(.014,.01,.016),ivory,name="Mask glint")
            box((k*.084,-.259,1.432),(.079,.014,.013),m.leather,(0,-k*7,0),name="Mask brow")
            gem((k*.118,-.237,1.331),(.033,.018,.018),m.pink,name="Mask cheek")
            if key=="ranger":
                rod((k*.16,-.09,1.33),(k*.341,-.05,1.477),.063,m.light_skin,0,name="Ear")
            if key=="medic":
                for j in range(4):
                    gem((k*.212,-.153,1.252-.055*j),(.051,.062,.058),hair,name="Hair braid")
                gem((k*.212,-.155,1.057),(.047,.051,.038),gold,name="Hair bead")
        if key=="rogue":
            rod((k*.039,-.228,1.477),(k*.165,-.19,1.413),.017,m.sage,name="Hood seam")
            rod((k*.165,-.19,1.413),(k*.192,-.15,1.272),.018,m.sage,name="Hood seam")
        if key in ["bandit","revenant","hexer"]:
            gem((k*.079,-.286,1.386),(.019,.012,.019),fire,name="Mask glare")
            rod((k*.127,-.235,1.342),(k*.099,-.241,1.226),.029,ivory,.006,name="Mask fang")
        if key=="hexer":
            rod((k*.196,-.064,1.5),(k*.351,-.038,1.817),.074,berry,0,name="Hat horn")
        if key=="runecaster":
            gem((k*.078,-.191,1.259),(.091,.081,.089),silver,name="Hair beard")
    if key=="runecaster":
        rod((0,-.197,1.319),(0,-.27,1.073),.129,silver,.031,name="Hair beard")
    if key in ["fighter","warden","guard","revenant"]:
        for i in range(3):
            box((0,-.198,.81+i*.076),(.34+i*.039,.063,.049),silver if key=="fighter" else iron)
        box((0,-.241,.923),(.116,.03,.116),gold,(0,45,0))
        gem((0,-.263,.923),(.051,.016,.051),light,detail=1)
    if key=="guard":
        for k in [-1,1]:
            rod((k*.101,.09,1.414),(k*.111,.239,1.712),.059,berry,0,name="Plume")


def person(key):
    plate = key in ["warden","fighter","guard","revenant"]
    main, trim, hood, light = {
        "fighter":(iron,scarlet,silver,ivory), "warden":(night,gold,iron,cyan),
        "guard":(m.rust,berry,iron,fire), "revenant":(black,plum,night,fire),
        "rogue":(night,jade,m.deep_teal,aqua), "runecaster":(azure,amethyst,night,cyan),
        "ranger":(verdant,leaves,verdant,ivory), "medic":(berry,ivory,ivory,aqua),
        "bandit":(m.leather,scarlet,m.rust,fire), "hexer":(plum,purple,black,fire),
    }[key]
    m.humanoid(col, root, "fighter" if plate else "rogue")
    arms = {a.name.split(".")[0]:a for a in root.children}
    right,left = arms["RightArm"],arms["LeftArm"]
    for obj in list(col.objects):
        if obj.type!="MESH":
            continue
        if obj.name.startswith(("Pointed hood","Face under","Glint beneath","Scarf","Cloak","Lockpicks",
                                "Helmet","Brow plate","Nasal guard","Cheek guard","Shield","Nose","Head","Hood shadow",
                                "Right eye","Left eye")) or (key in ["runecaster","medic","ranger","hexer"]
                                and obj.name.startswith(("Wrapped","Cross guard","Faceted"))):
            bpy.data.objects.remove(obj,do_unlink=True)
        elif "shoulder" in obj.name or "Tabard" in obj.name:
            obj.data.materials[0]=trim
        elif "coat" in obj.name or "sleeve" in obj.name or "Chest armor" in obj.name:
            obj.data.materials[0]=main
    portrait_detail(key,plate,main,trim,light,left,right)
    mantle(main if key not in ["fighter","rogue","guard"] else trim, gold if plate else trim)
    for k,arm in [(-1,left),(1,right)]:
        rod((.023*k,0,-.12),(.023*k,0,-.045),.167,gold if plate else trim,.152,arm)
        if plate:
            gem((k*.032,0,.017),(.185,.195,.135),hood,arm)
            rod((0,-.04,-.32),(0,-.04,-.285),.103,gold,.106,arm)
        box((k*.118,-.094,.31),(.15,.07,.177),iron if plate else main)
    gem((0,-.01,1.38),(.252,.22,.265),hood,name="Cowl")
    mask = plate or key in ["rogue","hexer","bandit"]
    gem((0,-.142,1.365),(.197,.127,.171),night if mask else m.light_skin,name="Mask")
    for k in [-1,1]:
        box((k*.086,-.264,1.382),(.072,.023,.032 if mask else .056),light if mask else black,
            (0,-k*12,k*12),name="Mask eye")
        if not mask:
            gem((k*.121,-.217,1.46),(.071,.053,.079),fur,name="Hair")
        if plate:
            box((k*.168,-.179,1.34),(.082,.118,.238),hood,(0,-12*k,0),name="Helmet guard")
    rod((0,-.015,1.16),(0,-.015,1.255),.246,trim,.221,name="Collar")
    box((0,-.231,1.14),(.103,.052,.103),gold,(0,45,0))
    gem((0,-.268,1.14),(.045,.024,.045),light)
    if plate:
        box((0,-.214,1.469),(.403,.134,.075),gold if key!="guard" else berry,name="Helmet rim")
        box((0,-.275,1.349),(.053,.065,.18),hood,name="Helmet ridge")
        for k in [-1,1]:
            if key in ["warden","revenant"]:
                rod((k*.191,0,1.484),(k*.338,0,1.599),.083,gold,.056,name="Horn")
                rod((k*.338,0,1.599),(k*.36,.028,1.766),.057,ivory,0,name="Horn")
        if key in ["fighter","guard"]:
            for i in range(6):
                gem((0,-.09+i*.061,1.64+.084*sin(i*.73)),(.069,.092,.114),trim,name="Plume")
        if key in ["fighter","warden"]:
            radius = .36 if key=="warden" else .266
            rod((-.08,-.16,-.2),(-.08,-.228,-.2),radius,gold,parent=left,sides=10)
            rod((-.08,-.225,-.2),(-.08,-.246,-.2),radius-.039,main,parent=left,sides=10)
            box((-.08,-.259,-.2),(.216,.025,.216),trim,(0,45,0),left)
            gem((-.08,-.289,-.2),(.073,.051,.073),light,left)
        if key=="revenant":
            for k in [-1,1]:
                rod((k*.3,0,1.16),(k*.42,.06,1.44),.105,iron,0)
    elif key in ["runecaster","hexer"]:
        rod((0,0,1.493),(0,0,1.545),.364,main,.396,name="Hat brim",sides=12)
        rod((0,0,1.54),(.015,.049,1.807),.253,main,.116,name="Hat crown")
        rod((.015,.049,1.8),(.202,.16,1.91),.124,main,0,name="Hat tip")
        rod((0,0,1.546),(0,.011,1.608),.264,gold,.24,name="Hat band")
        gem((0,-.259,1.59),(.069,.054,.088),light,name="Hat jewel",detail=1)
        rod((.075,-.12,-.94),(.075,-.12,.44),.04,m.oak,parent=right)
        for k in [-1,1]:
            rod((.075,-.12,.29),(.075+k*.124,-.12,.569),.053,gold,0,right)
        gem((.075,-.12,.542),(.095,.093,.158),light,right,detail=1)
    elif key=="medic":
        box((0,-.075,1.498),(.457,.386,.133),ivory,name="Hat band")
        for w,h in [(.144,.039),(.039,.113)]:
            box((0,-.275,1.5),(w,.021,h),berry,name="Hat emblem")
        box((0,.287,.91),(.492,.236,.413),m.oak,bevel=.05)
        for w,h in [(.192,.052),(.052,.192)]:
            box((0,.409,.91),(w,.032,h),ivory)
        gem((.04,-.099,-.438),(.125,.115,.127),aqua,right)
        rod((.04,-.099,-.37),(.04,-.099,-.232),.066,gold,.048,right)
    else:
        if key=="ranger":
            for k in [-1,1]:
                rod((-.065,-.145,-.24),(-.065,-.313,-.24+k*.34),.031,fur,.038,left)
                rod((-.065,-.313,-.24+k*.34),(-.065,-.118,-.24+k*.58),.04,gold,.014,left)
            rod((-.065,-.118,-.82),(-.065,-.118,.34),.008,ivory,parent=left)
            rod((.221,0,1.49),(.387,.171,1.83),.067,scarlet,0,name="Hat feather")
            rod((-.17,.326,.645),(.249,.311,1.223),.12,m.oak,.135)
            for i in range(3):
                rod((.22,.28+i*.06,1.19),(.355,.28+i*.06,1.405),.027,ivory)
        else:
            box((0,-.199,1.287),(.327,.164,.09),trim,(0,6,0),name="Mask wrap")
            rod((0,.058,1.459),(0,.343,1.61),.186,hood,.026,name="Hood peak")
            box((0,-.22,1.516),(.094,.04,.094),gold,(0,45,0),name="Hood clasp")
            if key=="rogue":
                m.blade(col,left,(-.032,-.094,-.347),.29)


def export(key, animated):
    global col, root
    if selected and key not in selected:
        return
    col = bpy.data.collections.new(key)
    bpy.context.scene.collection.children.link(col)
    root = m.empty(key,(0,0,0),col)
    if animated:
        person(key)
    else:
        creature(key)
        polish_creature(key)
    pieces = [x for x in col.objects if x.type=="MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for obj in pieces:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=pieces[0]
    bpy.ops.object.convert(target="MESH")
    if animated:
        armature=rig.bind(col,key)
        rig.clips(armature,key in ["runecaster","hexer"])
        for track in armature.animation_data.nla_tracks:
            track.mute=False
    # A single skinned mesh keeps draw calls low even in the larger encounters.
    bpy.ops.object.select_all(action="DESELECT")
    if animated:
        groups = {None:pieces}
    else:
        groups = {}
        for obj in pieces:
            groups.setdefault(obj.get("joint"),[]).append(obj)
    for joint, meshes in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in meshes:
            obj.select_set(True)
        bpy.context.view_layer.objects.active=meshes[0]
        bpy.ops.object.join()
        if joint:
            part = bpy.context.view_layer.objects.active
            pivot = m.empty(joint,pivots[joint],col,root)
            part.parent=pivot
            part.location-=Vector(pivots[joint])
    for obj in col.objects:
        obj.select_set(True)
    if animated:
        armature.select_set(True)
    else:
        root.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(key+".glb")),export_format="GLB",use_selection=True,
        export_animation_mode="NLA_TRACKS",export_animations=animated,export_force_sampling=True,export_apply=True)
    for obj in list(col.objects):
        bpy.data.objects.remove(obj,do_unlink=True)
    bpy.data.collections.remove(col)
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)


for character in ["bandit","guard","revenant","hexer"]:
    export(character,True)


def build_wing(k):
    # Continuous, bowed membrane stretched between articulated fingers.
    shoulder=Vector((.163*k,0,1.12))
    wrist=Vector((.531*k,-.08,1.485))
    tips=[Vector((k*x,y,z)) for x,y,z in [(.151,.007,.78),(.375,.171,.598),
          (.589,.198,.718),(.822,.171,.823),(1.055,.13,1.18)]]
    vertices,faces=[],[]
    for i,(a,b) in enumerate(zip(tips,tips[1:])):
        for j in range(7):
            t=j/6
            edge=a.lerp(b,t)+Vector((0,.061,.104))*sin(t*pi)
            root_point=wrist if i else shoulder.lerp(wrist,t)
            for h in range(5):
                v=h/4
                vertices.append(root_point.lerp(edge,v)+Vector((0,.081,0))*sin(v*pi)*sin(t*pi))
                if j*h:
                    n=len(vertices)-1
                    faces.append((n-6,n-5,n,n-1))
    mesh=bpy.data.meshes.new("Wing membrane")
    mesh.from_pydata(vertices,[],faces)
    obj=bpy.data.objects.new("Wing membrane",mesh)
    col.objects.link(obj)
    obj.parent=root
    mesh.materials.append(berry)
    obj.modifiers.new("Membrane thickness","SOLIDIFY").thickness=.009
    rod(shoulder,wrist,.071,plum,.048)
    rod(wrist,wrist+Vector((k*.057,0,.099)),.037,ivory,0)
    for f,tip in enumerate(tips[1:]):
        rod(wrist,tip,.044 if f==3 else .026,plum,.007)


def creature(key):
    if key=="cave_rat":
        m.rat(col,root)
        for i in range(4):
            rod((0,-.21+i*.13,.48),(0,-.07+i*.12,.77-i*.04),.097,plum,0)
        for k in [-1,1]:
            for j in range(3):
                rod((k*.07,-.66,.23),(k*.31,-.76+j*.087,.16+j*.053),.012,ivory,.002)
        return
    if key in ["wolf","boar"]:
        wolf = key=="wolf"
        coat = bluegray if wolf else fur
        ruff = silver if wolf else m.leather
        gem((0,0,.52),(.348,.583,.39),coat)
        gem((0,-.302,.646),(.415,.39,.438),ruff)
        gem((0,-.553,.665),(.331,.32,.298),coat)
        gem((0,-.758,.576),(.203,.289,.143),ivory if wolf else m.oak)
        gem((0,-.967,.59),(.132,.103,.087) if wolf else (.177,.08,.131),black)
        rod((0,.338,.56),(0,.78,.813),.164,coat,.105 if wolf else .03)
        if wolf:
            rod((0,.78,.813),(0,1.041,.701),.107,ivory,0)
        else:
            for i in range(6):
                rod((0,-.3+.119*i,.756),(0,-.12+.135*i,1.21-.05*i),.121,black,0)
        for k in [-1,1]:
            rod((k*.18,-.49,.84),(k*.309,-.441,1.19 if wolf else 1.03),.13,coat,0)
            gem((k*.173,-.791,.733),(.057,.042,.049),cyan if wolf else fire)
            if not wolf:
                rod((k*.167,-.818,.461),(k*.318,-.921,.69),.083,ivory,0)
            for i,y in enumerate([-.31,.29]):
                start=len(col.objects)
                rod((k*.228,y,.118),(k*.213,y,.539),.076,coat,.143)
                gem((k*.225,y-.05,.084),(.109,.154,.094),ruff)
                hinge(start,k,(k*.213,y,.539),i)
            for i in range(3):
                rod((k*.24,-.37,.75),(k*(.526-.05*i),-.28+i*.09,.581-.09*i),.136,ruff,0)
    elif key in ["golem","treant"]:
        tree = key=="treant"
        shell = m.oak if tree else iron
        trim = verdant if tree else bluegray
        light = aqua if tree else cyan
        gem((0,0,.781),(.521,.319,.44),shell,detail=1)
        gem((0,-.031,1.117),(.304,.283,.302),shell)
        box((0,-.292,1.122),(.4,.058,.113),black)
        box((0,-.321,.79),(.255,.074,.255),trim,(0,45,0))
        box((0,-.374,.79),(.128,.052,.128),light,(0,45,0))
        for k in [-1,1]:
            box((k*.083,-.333,1.113),(.115,.047,.04),light,(0,-k*14,0))
            start = len(col.objects)
            gem((k*.45,0,.94),(.263,.333,.265),trim,detail=1)
            rod((k*.48,0,.926),(k*.62,-.17,.497),.163,shell,.205)
            gem((k*.62,-.181,.457),(.239,.233,.255),shell,detail=1)
            rod((k*.629,-.149,.462),(k*.594,-.098,.545),.239,trim,.228)
            hinge(start,k,(k*.45,0,.94))
            rod((k*.223,0,.186),(k*.171,0,.607),.158,shell,.189)
            box((k*.24,-.084,.141),(.35,.431,.273),trim,bevel=.06)
            if tree:
                rod((k*.107,0,1.219),(k*.401,.041,1.659),.119,shell,.045)
                rod((k*.249,.041,1.431),(k*.62,0,1.509),.066,shell,.023)
                for j in range(4):
                    gem((k*(.213+.104*j),0,1.586+.112*sin(j*2.6)),(.24,.276,.177),leaves if j%2 else verdant,detail=1)
                for j in range(3):
                    rod((k*.231,-.151,.196),(k*(.035+.18*j),-.458,.038),.073,shell,0)
            else:
                for j in range(3):
                    rod((k*(.302+j*.133),0,1.03),(k*(.361+j*.177),0,1.58-.086*j),.113,cyan if j==1 else azure,0,sides=5)
    elif key in ["crab","spider"]:
        crab = key=="crab"
        shell = berry if crab else plum
        gem((0,.241,.502),(.455,.546,.361),shell)
        gem((0,-.218,.416),(.354,.379,.26),black)
        for k in [-1,1]:
            for i in range(4):
                start = len(col.objects)
                a=(k*.206,-.227+i*.152,.391)
                b=(k*(.489+.153*sin(i)),(i-1.5)*.315,.545+.145*sin(i))
                c=(k*(.735+.142*sin(i)),(i-1.5)*.468,.003)
                rod(a,b,.059,shell,.109)
                gem(b,(.102,.097,.1),gold if crab else purple,detail=1)
                bend=Vector(b).lerp(Vector(c),.42)+Vector((k*.064,0,.041))
                rod(b,bend,.104,berry if crab else plum,.073,sides=6)
                rod(bend,c,.079,black,.005,sides=6)
                hinge(start,k,a,i)
            for j in range(2):
                gem((k*(.095+.127*j),-.551+.058*j,.512),(.067-.022*j,.05,.076-.026*j),fire)
            rod((k*.15,-.504,.371),(k*.157,-.605,.256),.079,plum,.042)
            rod((k*.157,-.605,.256),(k*.088,-.597,.163),.047,ivory,.004)
            if crab:
                rod((k*.246,-.27,.384),(k*.532,-.587,.541),.111,berry)
                gem((k*.542,-.608,.55),(.199,.193,.171),scarlet)
                for j in [-1,1]:
                    rod((k*.529+j*.096,-.693,.58),(k*.519+j*.044,-.941,.612),.096,scarlet,0)
            for j in range(3):
                if crab:
                    rod((k*(.095+j*.082),.219,.71),(k*(.121+j*.141),.404,1.158-j*.099),.112,cyan if j==1 else azure,0,sides=5)
                else:
                    base=Vector((k*(.095+j*.061),.452-j*.162,.723))
                    tip=base+Vector((k*(.064+.038*j),.192,.414-.086*j))
                    neck=base.lerp(tip,.65)
                    rod(base,neck,.134,purple,.096,sides=5)
                    rod(neck,tip,.096,amethyst,.0,sides=5)
    elif key=="bat":
        gem((0,0,.91),(.262,.22,.336),plum)
        gem((0,-.128,1.128),(.273,.19,.218),black)
        for k in [-1,1]:
            rod((k*.166,-.127,1.211),(k*.249,-.11,1.581),.124,plum,0)
            gem((k*.105,-.295,1.15),(.056,.036,.052),fire)
            rod((k*.063,-.263,1.041),(k*.063,-.274,.913),.037,ivory,0)
            start = len(col.objects)
            build_wing(k)
            hinge(start, k, (.187*k,0,1.141))
    elif key=="wisp":
        gem((0,0,.924),(.396,.301,.387),jade)
        gem((0,-.145,.948),(.303,.234,.252),night)
        for k in [-1,1]:
            gem((k*.12,-.361,.97),(.062,.039,.087),aqua)
            rod((k*.137,0,1.141),(k*.306,0,1.508),.137,jade,0)
            gem((k*.477,-.069,.803),(.112,.117,.145),aqua,detail=1)
        for i in range(7):
            theta=2*pi*i/7
            rod((.23*cos(theta),.196*sin(theta),.799),(.17*cos(theta)+.131,.274*sin(theta),.19+.128*sin(theta*3)),.131,jade if i%2 else aqua,0)


    elif key in ["stag","hound","hedgehog","beaver"]:
        creature({"stag":"wolf","hound":"wolf","hedgehog":"boar","beaver":"cave_rat"}[key])
        for k in [-1,1]:
            if key=="stag":
                rod((.124*k,-.485,.84),(.375*k,-.418,1.574),.061,gold,.013)
                for j in range(3):
                    rod(((.19+.054*j)*k,-.45,1.053+j*.153),((.406+.067*j)*k,-.418,1.293+j*.15),.038,gold,0)
            elif key=="hound":
                gem((k*.287,-.281,.758),(.231,.282,.255),iron,detail=1)
                for j in range(3):
                    rod((k*.29,-.39+j*.116,.876),(k*.539,-.39+j*.116,1.074),.081,ivory,0)
            elif key=="hedgehog":
                for i in range(6):
                    for j in range(3):
                        rod((k*.106*j,i*.12-.237,.711),(k*(.193+j*.178),i*.16-.095,1.24-j*.151),.087,ivory if i%2 else fur,0)
            else:
                gem((.141*k,.615,.142),(.212,.435,.1),m.oak)
                box((k*.046,-.751,.161),(.078,.079,.137),ivory)
    elif key in ["toad","mushroom","imp","slug","snake","beetle"]:
        tone={"toad":verdant,"mushroom":ivory,"imp":berry,"slug":jade,"snake":azure,"beetle":iron}[key]
        gem((0,0,.402),(.441,.529,.395),tone)
        if key=="snake":
            for i in range(14):
                phi=i*.61
                gem((.31*cos(phi),.34*sin(phi),.15+i*.043),(.186,.186,.155),azure if i%3 else gold)
            rod((0,0,.57),(0,-.131,1.08),.203,azure)
        high=key in ["mushroom","imp","snake"]
        y,z=(-.163,1.033) if high else (-.412,.549)
        gem((0,y,z),(.368,.303,.271),tone)
        for k in [-1,1]:
            eye_z=z+(.18 if key=="toad" else .032)
            gem((k*.172,y-.232,eye_z),(.112,.092,.114),gold if key=="toad" else black)
            gem((k*.172,y-.31,eye_z),(.046,.031,.062),black if key=="toad" else fire)
            if key!="snake":
                start=len(col.objects)
                gem((k*.337,-.26,.153),(.154,.276,.139),tone)
                gem((k*.376,.179,.244),(.226,.282,.195),tone)
                hinge(start,k,(k*.287,0,.319))
            if key=="snake":
                gem((k*.279,y+.073,z-.065),(.186,.168,.339),gold)
                rod((k*.136,y-.28,z-.06),(k*.105,y-.381,z-.241),.04,ivory,0)
            if key=="imp":
                rod((k*.196,y,z+.14),(k*.336,y,z+.537),.119,gold,0)
                rod((k*.226,y,z),(k*.653,y+.083,z+.22),.14,berry,0)
                gem((k*.278,-.115,.755),(.177,.106,.219),berry)
            if key=="beetle":
                gem((k*.203,.093,.621),(.241,.528,.274),plum)
                rod((k*.211,y-.064,z),(k*.296,y-.466,z+.106),.091,gold,.06)
                rod((k*.296,y-.466,z+.106),(k*.113,y-.61,z+.126),.071,gold,0)
            if key=="slug":
                rod((k*.161,y,z+.02),(k*.237,y-.106,z+.509),.056,jade,.025)
                gem((k*.237,y-.106,z+.51),(.078,.078,.079),cyan)
                gem((0,.159,.712),(.436,.451,.433),m.oak)
                for j in range(12):
                    a=j*.516
                    gem((k*.35,.159+.223*cos(a),.7+.223*sin(a)),(.043,.083,.084),gold)
            if key=="toad":
                for j in range(4):
                    gem((k*.226,.113*j-.105,.718),(.073,.074,.07),leaves,detail=1)
        if key=="mushroom":
            rod((0,0,.313),(0,-.16,1.143),.29,ivory,.235)
            rod((0,-.14,1.126),(0,-.14,1.216),.45,ivory,.671, sides=14)
            rod((0,-.14,1.206),(0,-.14,1.558),.688,scarlet,.235,sides=14)
            for i in range(10):
                phi=i*pi/5
                gem((.467*cos(phi),-.14+.467*sin(phi),1.36),(.098,.086,.066),ivory)
    elif key in ["raven","gargoyle","drake","sprite"]:
        creature("bat" if key!="sprite" else "wisp")
        if key=="raven":
            rod((0,-.289,1.083),(0,-.716,1.034),.158,gold,0)
            for i in [-1,0,1]:
                rod((.085*i,.094,.776),(.177*i,.668,.586),.099,bluegray,.027)
        elif key=="drake":
            gem((0,-.261,.973),(.213,.304,.136),verdant)
            for j in range(4):
                rod((0,j*.103,.784),(0,.33+j*.12,1.223-j*.188),.096,leaves,0)
        elif key=="gargoyle":
            for k in [-1,1]:
                rod((k*.187,0,1.24),(k*.339,.097,1.64),.109,silver,0)
                gem((k*.27,-.18,.685),(.161,.207,.214),iron,detail=1)
        else:
            for k in [-1,1]:
                start=len(col.objects)
                for j in range(2):
                    wing=gem((k*.436,.147,.939+j*.27),(.34,.061,.143),amethyst if j else purple)
                    wing.rotation_euler.y=k*(.42-.99*j)
                hinge(start,k,(k*.186,.061,1.073))


pivots = {}


def hinge(start, side, center, index=0):
    name=("WingL" if side==-1 else "WingR")+str(index)
    pivots[name]=center
    for obj in list(col.objects)[start:]:
        obj["joint"]=name


def polish_creature(key):
    for k in [-1,1]:
        if key in ["crab","spider"]:
            for i in range(3):
                gem((k*(.16+.073*i),.024+i*.156,.813-.016*i),(.061,.089,.049),fire if key=="crab" else amethyst,detail=1)
        if key in ["wolf","boar","stag","hound","hedgehog"]:
            rod((k*.08,-.842,.817),(k*.225,-.774,.858),.033,night,.052)
            for j in range(3):
                gem((k*.226+(j-1)*.067,-.474,.061),(.034,.062,.034),ivory)
        if key in ["golem","treant"]:
            for j in range(3):
                gem((k*.631+(j-1)*.11,-.342,.438),(.058,.099,.139),m.oak if key=="treant" else iron,detail=1)
                box((k*.209,-.269,.792-j*.085),(.042,.032,.118),gold,(0,k*31,0))
        if key in ["bat","drake","raven","gargoyle"]:
            for j in range(3):
                rod((k*.131,-.093,.827),(k*.126,-.143,.572-j*.046),.061,plum,.023)
            rod((k*.137,-.227,1.225),(k*.241,-.162,1.475),.064,berry,0)
        if key in ["wisp","sprite"]:
            for j in range(5):
                a=j*pi/5
                gem((k*.467*sin(a),.016+.49*cos(a),1.221),(.037,.038,.041),aqua)
        if key in ["cave_rat","beaver"]:
            gem((k*.106,-.69,.258),(.062,.066,.061),m.warm_gray)
            gem((k*.158,-.569,.326),(.022,.022,.019),fire)


for kind in ["cave_rat","spider","wolf","boar","golem","treant","crab","bat","wisp",
             "stag","hound","hedgehog","beaver","slug","snake","imp","mushroom","toad",
             "beetle","raven","gargoyle","drake","sprite"]:
    export(kind,False)
