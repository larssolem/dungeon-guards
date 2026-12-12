"""Rebuild 40 skinned adventurers with blender -b -noaudio --python art/source/build_party.py."""
from pathlib import Path
from math import sin, cos, pi, radians
import sys
import bpy
sys.dont_write_bytecode=True
from contextlib import contextmanager
from mathutils import Vector

sys.path.insert(0,str(Path(__file__).parent))
import build_models as m
import build_combat_rigs as rig

OUT = m.MODEL_DIR / "party"
OUT.mkdir(exist_ok=True)
bpy.context.scene.render.fps=30
# Hip, shoulder, crown, shoulder width, torso depth, bone thickness, head width.
LINEAGES = {
    "woodland": (.997,1.567,1.92,.87,.91,.85,.94,"dcac84","6b3925"),
    "highland": (.89,1.462,1.85,1.19,1.18,1.17,1.10,"cb906a","5a281c"),
    "harbor": (.873,1.399,1.76,.99,1.,.98,1.,"b27350","281d21"),
    "underfolk": (.671,1.139,1.50,1.09,1.23,1.13,1.12,"977e7e","d2d6df"),
    "marshfolk": (.941,1.451,1.83,1.,.96,1.01,.98,"a48259","1c302e"),
}
CLASSES = {
    "skald":("842653","f2bc54"),"alchemist":("145455","eb8741"),
    "rogue":("125358","3da892"),"fighter":("354565","bf392f"),
    "warden":("203c60","cf993d"),"medic":("79253d","e7cba4"),
    "runecaster":("43316d","a382e7"),"ranger":("2d5737","82b354"),
}
steel=m.palette("Silvered steel","91adc2",.45,.32)
gilt=m.palette("Gilded edges","e5b462",.4,.34)
iron=m.palette("Blue steel","374c66",.45,.33)
cloth=m.palette("Undershirt","d8b990")
raven=m.palette("Lashes","1e1517")
lip=m.palette("Lip","954e45")
leaf=m.palette("Patina","3d916d")
crystal=m.palette("Moonstone","54e2ec",.14,.24,.73)
silk=m.palette("Light linen","e4dec4")
fur=m.palette("Warm sheepskin","b7895a")
rune=m.palette("Amethyst","c994ff",.1,.35,.45)
rig.JOINTS.update({"ShinL":"calf.L","ShinR":"calf.R","WristL":"fore.L","WristR":"fore.R","HeadJoint":"head","Drape":"drape"})


def surface(vertices,faces,color,joint):
    mesh=bpy.data.meshes.new("Surface")
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    for poly in mesh.polygons:
        poly.use_smooth=True
    obj=bpy.data.objects.new("Sculpt",mesh)
    col.objects.link(obj)
    obj.parent=joint
    obj.data.materials.append(color)
    return obj


def loft(rows, color, joint, x=0, n=16):
    # Rows specify the actual horizontal cross sections of the body in rest pose.
    verts=[]
    for z,w,d,y in rows:
        for j in range(n):
            a=j*2*pi/n
            verts.append((x+w*cos(a),y+d*sin(a),z))
    faces=[(j+i*n,(j+1)%n+i*n,(j+1)%n+(i+1)*n,j+(i+1)*n)
           for i in range(len(rows)-1) for j in range(n)]
    faces += [tuple(reversed(range(n))),tuple(range(len(verts)-n,len(verts)))]
    return surface(verts,faces,color,joint)


def oval(p,sz,color,joint,tilt=0,detail=2):
    obj=m.facet("Form",p,sz,color,col,joint,detail)
    obj.rotation_euler.y=tilt
    for poly in obj.data.polygons:
        poly.use_smooth=True
    return obj


def link(a,b,r,color,joint,r2=None,n=10):
    return m.tube("Edge",a,b,r,color,col,joint,tip=r2,vertices=n)


# Each part is bound in exactly the same rest pose as the base mesh. Godot
# toggles complete pieces on a single skeleton, never shared materials.
@contextmanager
def part(name):
    start=len(col.objects)
    yield
    for obj in list(col.objects)[start:]:
        if obj.type=="MESH":
            obj["part"]=name


def face():
    # Jaw, cheeks, temples, hairline and crown share a single rounded surface.
    z=top-.153
    xw=.106*head
    loft([(z-.128,.036*head,.042,-.043),(z-.107,.074*head,.085,-.016),
          (z-.067,.092*head,.096,-.017),(z-.025,xw,.105,-.013),
          (z+.012,xw*.97,.101,-.008),(z+.052,xw,.108,-.006),
          (z+.099,xw*.91,.094,.008),(z+.13,xw*.67,.071,.011),
          (z+.147,xw*.26,.039,.008)],skin,skull,n=24)
    loft([(z-.053,.014,.01,-.121),(z-.042,.021,.021,-.129),
          (z-.026,.014,.018,-.12),(z+.021,.008,.009,-.106)],skin,skull,n=10)
    oval((0,-.113,z-.075),(.032,.009,.009),lip,skull)
    oval((0,-.12,z-.071),(.031,.003,.0027),raven,skull)
    brow=hair if origin!="underfolk" else iron
    for sign in [-1,1]:
        eye=sign*.043*head
        oval((eye,-.105,z+.001),(.024,.009,.0108),m.ivory,skull,sign*-.12)
        oval((eye,-.113,z+.002),(.009,.004,.010),leaf if origin=="woodland" else raven,skull)
        # A dark pupil, lower lid and a pin-light remain legible in portraits.
        oval((eye,-.116,z+.002),(.005,.003,.007),raven,skull,detail=1)
        link((eye-.017*sign,-.11,z-.007),(eye+.02*sign,-.108,z-.005),.0027,lip,skull,.001)
        oval((eye-.002,-.119,z+.006),(.003,.002,.003),silk,skull,detail=1)
        link((eye-.023*sign,-.112,z+.009),(eye+.024*sign,-.108,z+.015),.003,raven,skull,.001)
        link((eye-.025*sign,-.116,z+.027),(eye+.029*sign,-.105,z+.035),.008,brow,skull,.003)
        oval((sign*xw,-.001,z-.018),(.023,.022,.041),skin,skull)
        if origin in ["harbor","underfolk","highland"]:
            oval((sign*(xw+.008),-.018,z-.049),(.011,.01,.015),gilt,skull,detail=1)
        if origin in ["harbor","marshfolk"]:
            for j in range(3):
                oval((sign*(.043+.011*j),-.109+.005*j,z-.021+.003*(j%2)),(.0025,.0025,.003),hair,skull,detail=1)
        if origin in ["woodland","marshfolk"]:
            length=.205 if origin=="woodland" else .162
            link((sign*xw,-.01,z-.018),(sign*length,.03,z+.062),.035,skin,skull,.001)
            link((sign*xw,-.032,z-.012),(sign*(length-.022),.008,z+.049),.016,lip,skull,.001)
            oval((sign*(xw+.012),-.021,z-.052),(.008,.008,.018),gilt,skull)
        oval((sign*xw*.91,.025,z+.014),(.024,.086,.098),hair,skull)
    if key not in ["fighter","warden"]:
        oval((0,.03,z+.074),(xw*1.1,.119,.093),hair,skull)
    oval((0,.087,z-.006),(xw,.061,.139),hair,skull)
    for j in (range(-4,5) if key not in ["fighter","warden"] else []):
        x=j*.023*head
        oval((x,-.052+.0019*j*j,z+.115-.003*j*j),(.034,.061,.049),hair,skull,.37)
    if (origin in ["underfolk","highland"] and key!="warden") or key=="runecaster":
        beard=.079 if origin=="highland" else .128
        for j in range(-4,5):
            x=j*.019*head
            high=z-.102+.0031*j*j
            low=high-beard*(1.-abs(j)*.145)
            link((x,-.095+.0026*j*j,high+.022),(x*.54,-.107,low),.03,hair,skull,.006)
        for k in [-1,1]:
            oval((.035*k,-.114,z-.063),(.039,.019,.014),hair,skull,k*.29)
    elif key in ["medic","ranger"]:
        for side in [-1,1]:
            for i in range(7):
                oval((side*(.103+sin(i*1.7)*.009),.036-.018*i,z-.064-i*.029),
                     (.026,.029,.037),hair,skull)
            oval((side*.104,-.083,z-.249),(.022,.023,.021),gilt,skull)
    if key in ["warden","fighter"]:
        helm=iron if key=="warden" else steel
        loft([(z+.033,xw+.025,.143,0),(z+.065,xw+.026,.146,0),
              (z+.112,xw+.017,.13,.006),(z+.164,.079,.092,.012),
              (z+.186,.019,.033,.016)],helm,skull)
        loft([(z+.031,xw+.032,.15,0),(z+.051,xw+.03,.15,0)],gilt,skull)
        for side in [-1,1]:
            oval((side*xw,-.035,z-.027),(.026,.074,.089),helm,skull,side*.103)
            if key=="warden":
                link((side*xw,-.02,z+.069),(side*.192,.039,z+.202),.035,gilt,skull,.002)
        if key=="fighter":
            for j in range(8):
                oval((0,.017*j-.029,z+.189+.039*sin(j*.57)),(.043,.049,.034),accent,skull)
    elif key in ["rogue","ranger"]:
        # Open hood wraps around the face rather than covering the eyes.
        verts=[]
        for h,w,d,f in [(-.149,.14,.143,.85),(-.056,.142,.158,.75),(.069,.148,.17,.68),
                           (.123,.139,.16,.44),(.168,.106,.138,.22),(.213,.037,.086,.0)]:
            for j in range(25):
                a=f+(2*pi-2*f)*j/24
                verts.append((sin(a)*w*head,.016-cos(a)*d+max(h-.12,0)*1.05,z+h))
        # Close the crown, visible from the elevated combat camera.
        faces=[(i,i+1,i+26,i+25) for i in range(125) if i%25!=24]
        peak=len(verts)
        verts.append((0,.192,z+.237))
        faces.extend((i,i+1,peak) for i in range(125,149))
        surface(verts,faces,coat,skull).modifiers.new("Lining","SOLIDIFY").thickness=.008
        for row in range(5):
            for j in [0,24]:
                link(verts[row*25+j],verts[(row+1)*25+j],.008,accent,skull)
        if key=="rogue":
            oval((0,-.058,z-.102),(.124,.086,.059),coat,skull)
        else:
            link((.119,0,z+.075),(.176,.11,z+.231),.026,m.ember,skull,.002)
    elif key=="skald":
        loft([(z+.060,.164*head,.175,-.013),(z+.073,.192*head,.185,-.014),
              (z+.089,.154*head,.158,-.007),(z+.164,.118*head,.113,.015),
              (z+.182,.067,.056,.021)],coat,skull)
        loft([(z+.077,.165*head,.165,-.012),(z+.106,.149*head,.149,-.006)],accent,skull)
        for i in range(3):
            oval((.126+i*.021,-.074,z+.147-i*.013),(.021,.013,.104),silk if i==0 else accent,skull,.49+i*.19)
        oval((.097,-.141,z+.084),(.024,.015,.024),crystal,skull)
    elif key=="alchemist":
        loft([(z+.048,.127*head,.137,-.002),(z+.092,.132*head,.138,0)],m.leather,skull)
        for sign in [-1,1]:
            x=sign*.057*head
            link((x,-.113,z+.076),(x,-.153,z+.076),.051,accent,skull,n=20)
            link((x,-.153,z+.076),(x,-.161,z+.076),.039,iron,skull,n=20)
            oval((x,-.159,z+.076),(.032,.012,.032),crystal,skull)
            oval((x-.012,-.170,z+.086),(.008,.004,.009),silk,skull)
        oval((0,.096,z+.131),(.082,.080,.074),hair,skull)
    else:
        loft([(z+.048,.12*head,.133,-.004),(z+.081,.116*head,.134,0)],gilt if key=="runecaster" else silk,skull)
        oval((0,-.141,z+.068),(.018,.011,.025),crystal if key=="runecaster" else coat,skull)
        if key=="runecaster":
            for k in [-1,1]:
                link((k*.089,-.074,z+.066),(k*.116,.018,z+.213),.021,gilt,skull,.001)
        else:
            oval((0,.123,z+.078),(.075,.084,.087),hair,skull)


def torso():
    length=shoulder-hip
    plate=key in ["fighter","warden"]
    outer=coat
    loft([(shoulder-.032,.083,.079,0),(top-.213,.064,.066,0)],skin,root)
    loft([(hip-.081,.159*w,.106*d,0),(hip+.06,.152*w,.109*d,.009),
          (hip+.18,.128*w,.096*d,.006),(shoulder-.217,.149*w,.113*d,0),
          (shoulder-.116,.186*w,.135*d,-.015),(shoulder-.044,.204*w,.11*d,0),
          (shoulder+.006,.171*w,.092*d,.009),(shoulder+.057,.078*w,.075*d,0)],outer,root,n=24)
    hem=hip-(.427 if key in ["medic","runecaster"] else .173)
    loft([(hem,.217*w,.167*d,0),(hip-.035,.18*w,.13*d,0),(hip+.105,.141*w,.106*d,0)],coat,root)
    loft([(hem,.222*w,.171*d,0),(hem+.025,.218*w,.169*d,0)],accent,root)
    loft([(hip+.053,.163*w,.126*d,0),(hip+.129,.151*w,.119*d,0)],m.leather,root)
    oval((0,-.129*d,hip+.09),(.048,.019,.04),gilt,root)
    oval((0,-.144*d,hip+.09),(.026,.01,.023),iron,root)
    oval((-.148*w,-.075,hip+.03),(.062,.048,.082),m.oak,root)
    neck=shoulder+.028
    loft([(neck-.061,.146,.114,0),(neck-.016,.128,.107,-.006),(neck+.03,.105,.09,0)],accent,root)
    for side in [-1,1]:
        link((side*.131*w,-.087,shoulder-.008),(0,-.164*d,shoulder-.151),.013,gilt,root)
    oval((0,-.17*d,shoulder-.153),(.029,.018,.036),gilt,root)
    oval((0,-.184*d,shoulder-.153),(.017,.013,.024),crystal,root)
    cape=m.empty("Drape",(0,0,0),col,root)
    # Broad folds and a different hemline for each silhouette at game scale.
    drop,flare={"fighter":(.34,.13),"warden":(.32,.155),"rogue":(.125,.135),
                "medic":(.14,.104),"runecaster":(.49,.175),"ranger":(.21,.16),"skald":(.44,.193),"alchemist":(.32,.145)}[key]
    def drape(t,u):
        cut=.115*u*u
        if key=="rogue":
            cut+=.12*u+.15*max(0,1-abs(u)*5)
        if key=="ranger":
            cut+=.115*abs(sin(u*2*pi))
        trail={"rogue":.56,"warden":.42,"medic":.23,"fighter":.39}.get(key,.39)
        fold=cos(3*pi*u+.65*t)
        return Vector((u*(.177*w+flare*t)+.074*t*t,
                       .111*d+trail*t**1.35+(.016+.033*t)*fold-.075*u*u,
                       shoulder+.012-t*(length+drop-cut+.021*fold)))
    steps=[0,.17,.33,.49,.68,.82,.88,.963,1.]
    verts=[drape(t,j/12-1) for t in steps for j in range(25)]
    # A mantle replaces the ordinary class cape instead of covering it.
    for mantle in [False, True]:
        with part("Armor_mantle" if mantle else "Cape"):
            fabric = [Vector((v.x*1.13,v.y+.034,v.z-.055)) for v in verts] if mantle else verts
            cape_mesh=surface(fabric,[(i,i+1,i+26,i+25) for i in range(200) if i%25!=24],
                              leaf if mantle else (accent if plate and key=="fighter" else coat),cape)
            cape_mesh.data.materials.append(gilt if mantle or plate or key=="rogue" else accent)
            for poly in cape_mesh.data.polygons:
                poly.material_index=int(poly.index//24 in [5,7] or poly.index%24 in [0,23])
            cape_mesh.modifiers.new("Lining","SOLIDIFY").thickness=.018
            if mantle:
                loft([(neck-.095,.211*w,.169*d,0),(neck-.048,.213*w,.146*d,0),
                      (neck+.018,.144*w,.124*d,0),(neck+.054,.097,.108,0)],leaf,root)
                for k in [-1,1]:
                    oval((k*.102*w,-.144*d,neck-.076),(.029,.02,.029),gilt,root,detail=1)
                for j in range(-4,5):
                    tip=fabric[-13+2*j]
                    link(tip,tip+Vector((0,.012,-.067)),.015,gilt,cape,.005,6)
            elif key in ["fighter","warden","runecaster","rogue"]:
                for k in [-1,1]:
                    for b in [-1,1]:
                        pts=[drape(.51+b*.175*(1-i/5),k*.36*i/5)+Vector((0,.012,0)) for i in range(6)]
                        for a,end in zip(pts,pts[1:]):
                            link(a,end,.017,rune if key=="runecaster" else gilt,cape)
    with part("Armor_lined"):
        for i in range(4):
            z=hip+.129+(shoulder-hip-.184)*i/4
            size=.149+.016*i
            loft([(z,size*w,.13*d,-.008),(z+.014,(size+.009)*w,.149*d,-.009),
                  (z+(shoulder-hip-.18)/4,size*w,.143*d,-.007)],fur,root)
            oval((0,-.16*d,z+.025),(.015,.01,.014),gilt,root,detail=1)
    with part("Armor_leather"):
        loft([(hip+.122,.159*w,.128*d,0),(hip+.19,.153*w,.111*d,0),
              (shoulder-.123,.202*w,.154*d,-.011),(shoulder-.045,.201*w,.12*d,0)],m.leather,root)
        for k in [-1,1]:
            link((k*.164*w,-.087*d,shoulder-.056),(0,-.175*d,shoulder-.178),.022,m.oak,root)
            link((0,-.175*d,shoulder-.178),(k*.127*w,-.078*d,hip+.125),.019,m.oak,root)
        oval((0,-.18*d,shoulder-.178),(.033,.012,.033),gilt,root,detail=1)
    with part("Armor_mail"):
        loft([(hip+.125,.169*w,.135*d,0),(hip+.186,.153*w,.124*d,0),
              (shoulder-.119,.201*w,.152*d,-.013),(shoulder-.041,.205*w,.122*d,0)],iron,root)
        for j in range(4):
            z=hip+.163+j*(length-.225)/4
            for k in [-1,1]:
                link((k*(.14+.011*j)*w,-.074*d,z+.032),(0,-(.133+.013*j)*d,z),.016,steel,root)
        for i in range(12):
            a=i*pi/6
            oval((.172*w*sin(a),.128*d*cos(a),hip-.035),(.04*w,.038*d,.095),iron,root,detail=1)
    if key=="fighter":
        for j in range(15):
            a=(j-7)*.23
            oval((.203*w*sin(a),.217*cos(a),shoulder+.02-.045*abs(sin(a))),
                 (.101,.117,.103),fur,root,a,1)
            link((.20*w*sin(a),.241*cos(a),shoulder+.065),
                 (.25*w*sin(a),.34*cos(a),shoulder-.084-.028*sin(j*2)),
                 .072,cloth if j%3 else fur,root,.005,6)
    elif key=="warden":
        for j in range(9):
            oval((.065+(-1)**j*.021,.155+.014*j,top-.182-j*.043),
                 (.057,.058,.067),hair,skull,(-1)**j*.48,1)
        oval((.061,.276,top-.56),(.041,.041,.029),gilt,skull)
    elif key=="runecaster":
        for k in [-1,1]:
            link((0,.123,shoulder-.09),(k*.254,.082,shoulder+.19),.096,coat,root,.015,6)
            link((0,.185,shoulder-.086),(k*.254,.099,shoulder+.19),.014,accent,root,.006)
        oval((0,.273,shoulder-.346),(.044,.032,.075),rune,cape,detail=1)
    elif key=="ranger":
        with part("Kit_hunter_bow"):
            link((-.15,.34,hip+.026),(.195,.255,shoulder+.012),.09,m.oak,root,.108)
            link((.176,.261,shoulder-.022),(.195,.255,shoulder+.012),.111,gilt,root)
            for j in range(4):
                x=.24+j*.025
                link((.17,.215+j*.029,shoulder),(x,.215+j*.029,shoulder+.21),.012,m.oak,root)
                link((x-.039,.215+j*.029,shoulder+.129),(x,.215+j*.029,shoulder+.21),.026,silk,root,.015,4)
    if key not in ["fighter","warden"]:
        # Tailored vest seams and a slung leather baldric.
        for k in [-1,1]:
            pts=[(k*.074*w,-.095*d,hip+.11),(k*.077*w,-.083*d,hip+.17),
                 (k*.102*w,-.096*d,shoulder-.215),(k*.123*w,-.118*d,shoulder-.11)]
            for a,b in zip(pts,pts[1:]):
                link(a,b,.006,accent,root)
        strap=[(-.153*w,-.071*d,hip+.094),(-.092*w,-.098*d,hip+.171),
               (0,-.133*d,shoulder-.183),(.091*w,-.134*d,shoulder-.104),(.151*w,-.071*d,shoulder-.004)]
        for a,b in zip(strap,strap[1:]):
            link(a,b,.023,m.leather,root)
        oval((.092*w,-.155*d,shoulder-.104),(.028,.011,.028),gilt,root)
    if key=="medic":
        loft([(shoulder-.06,.2,.152,0),(shoulder+.025,.166,.14,0),
              (shoulder+.079,.127,.12,0)],silk,root)
    if key in ["medic","alchemist"]:
        with part("Kit_treatment_kit"):
            link((.18,.114,shoulder),(-.147,.33,hip+.065),.037,m.leather,root)
            z=hip+.082
            loft([(z-.13,.165,.076,.349),(z-.09,.207,.10,.349),
                  (z+.103,.205,.101,.349),(z+.149,.175,.075,.349)],silk,root,-.098,8)
            for k in [-1,1]:
                link((-.098+k*.137,.426,z-.11),(-.098+k*.137,.426,z+.115),.018,m.oak,root)
            oval((-.098,.456,z),(.043,.015,.08),leaf,root,.56,1)


def limbs(side):
    plate=key in ["fighter","warden"]
    prefix,suffix=("Left","L") if side<0 else ("Right","R")
    x=side*.097*w
    knee=hip*.525
    leg=m.empty(prefix+"Leg",(0,0,0),col,root)
    shin=m.empty("Shin"+suffix,(0,0,0),col,root)
    rig.BONES["leg."+suffix]=((x,0,hip),(x,0,hip+.14),"root")
    rig.BONES["calf."+suffix]=((x,-.024,knee),(x,-.024,knee+.15),"leg."+suffix)
    loft([(knee-.03,.056*r,.062*r,-.022),(knee+.103,.069*r,.078*r,-.015),
          (hip-.194,.083*r,.097*r,0),(hip-.038,.094*r,.107*r,.01),
          (hip+.037,.091*r,.098*r,0)],m.charcoal,leg,x)
    loft([(.09,.043*r,.056*r,0),(.177,.047*r,.054*r,.004),(.32*hip,.062*r,.078*r,.016),
          (knee-.071,.068*r,.077*r,0),(knee+.025,.059*r,.064*r,-.025)],m.leather,shin,x)
    oval((x,-.063,knee),(.062*r,.04,.075),steel if plate else m.oak,shin)
    boot=m.empty("Boot"+suffix,(0,0,0),col,root)
    rig.JOINTS["Boot"+suffix]="foot."+suffix
    rig.BONES["foot."+suffix]=((x,0,.107),(x,0,.18),"calf."+suffix)
    loft([(.019,.076*r,.161,-.064),(.052,.078*r,.162,-.061),(.096,.074*r,.15,-.051),
          (.164,.057*r,.07,0)],m.leather,boot,x)
    loft([(.006,.078*r,.17,-.066),(.034,.08*r,.17,-.066)],m.sole,boot,x)
    for z in [knee-.099,.139]:
        loft([(z,.067*r,.078*r,0),(z+.027,.072*r,.084*r,0)],gilt if plate else m.oak,shin,x)
    if plate:
        for i in range(10):
            a=i*pi/5
            link((x+.072*r*cos(a),.083*r*sin(a)-.016,knee+.051),
                 (x+.084*r*cos(a),.1*r*sin(a)-.016,knee-.045-.023*cos(i*4)),
                 .049,fur if key=="fighter" else silk,shin,.005,6)
        oval((x,-.057,.326*hip),(.054*r,.038,.154*r),iron,shin)
    x=side*.203*w
    elbow=shoulder-(shoulder-hip)*.52
    hand=hip-.088
    arm=m.empty(prefix+"Arm",(0,0,0),col,root)
    wrist=m.empty("Wrist"+suffix,(0,0,0),col,root)
    rig.BONES["arm."+suffix]=((x,0,shoulder),(x,0,shoulder+.15),"body")
    rig.BONES["fore."+suffix]=((x,0,elbow),(x,0,elbow+.14),"arm."+suffix)
    loft([(elbow-.027,.049*r,.053*r,0),(elbow+.062,.058*r,.071*r,0),
          (shoulder-.105,.077*r,.079*r,0),(shoulder-.049,.081*r,.082*r,0),
          (shoulder+.027,.042*r,.055*r,0)],coat,arm,x)
    oval((x,-.008,elbow),(.052*r,.062*r,.063*r),coat,arm)
    oval((x,-.009,shoulder-.044),(.083*r,.094*r,.072*r),coat,arm)
    with part("Armor_lined"):
        loft([(elbow-.04,.074*r,.08*r,0),(elbow+.01,.085*r,.089*r,0),
              (elbow+.075,.073*r,.082*r,0)],fur,arm,x)
    for mail in [False,True]:
        with part("Armor_mail" if mail else "Armor_leather"):
            for j in range(2 if mail else 1):
                h=shoulder-.052-j*.052
                width=(.125-j*.008)*r if mail else .106*r
                loft([(h-.018,width,.12*r,0),(h+.04,width*.92,.112*r,0),
                      (h+.088,width*.51,.066*r,0),(h+.096,width*.15,.023*r,0)],steel if mail else m.oak,arm,x)
                loft([(h-.025,width*1.02,.123*r,0),(h-.007,width*1.03,.125*r,0)],gilt if mail else m.leather,arm,x)
                oval((x+side*width,-.027,h+.005),(.015,.02,.02),gilt,arm,detail=1)
    loft([(hand+.058,.034*r,.04*r,-.071),(hand+.127,.043*r,.051*r,-.057),
          (elbow-.098,.062*r,.07*r,-.017),(elbow-.046,.063*r,.068*r,0),
          (elbow+.022,.052*r,.057*r,0)],iron if plate else m.leather,wrist,x)
    for z,y,rad in [(elbow-.084,-.013,.066),(hand+.096,-.062,.046)]:
        loft([(z,rad*r,rad*r+.007,y),(z+.021,rad*r,rad*r+.008,y)],gilt,wrist,x)
    oval((x,-.077,hand+.018),(.045*r,.05*r,.076*r),m.leather,wrist)
    for j in range(4):
        oval((x,-.112,hand-.017+j*.017),(.04*r,.031*r,.014*r),m.oak,wrist,detail=1)
    oval((x-side*.034,-.107,hand+.031),(.02,.033,.038),m.oak,wrist)
    if key in ["warden","fighter"] and side<0:
        with part("Kit_shield_sword" if key=="warden" else "Kit_sword"):
            size=1 if key=="warden" else .68
            center=Vector((x-.143,-.146,hand+.139))
            normal=Vector((-.954,-.3,0))
            across=Vector((-.3,.954,0))
            up=Vector((0,0,1))
            link((x,-.077,hand),center,.041,m.leather,wrist)
            link(center,center+.067*normal,.445*size,gilt,wrist,n=32)
            front=center+.084*normal
            link(center+.064*normal,front,.397*size,coat,wrist,n=32)
            for j in range(12):
                a=pi*j/6
                oval(center+.068*normal+.422*size*(across*cos(a)+up*sin(a)),(.017,)*3,steel,wrist,detail=1)
            for k in [-1,1]:
                for b in [-1,1]:
                    link(front+k*.172*size*across,front+b*.227*size*up,.026,gilt,wrist)
            oval(front,(.064,.06,.077),gilt,wrist,detail=1)
    if key=="skald" and side>0:
        with part("Kit_lyre"):
            y=-.174
            oval((x,y,hand+.022),(.143,.045,.066),m.oak,wrist)
            for sign in [-1,1]:
                a=(x+sign*.105,y,hand+.037)
                b=(x+sign*.152,y,hand+.162)
                c=(x+sign*.118,y,hand+.303)
                link(a,b,.025,gilt,wrist)
                link(b,c,.025,gilt,wrist,.015)
                oval(c,(.024,)*3,accent,wrist)
            link((x-.127,y,hand+.269),(x+.127,y,hand+.269),.013,m.oak,wrist)
            for i in range(-3,4):
                link((x+i*.023,y,hand+.064),(x+i*.028,y,hand+.269),.004,silk,wrist)
    if key=="alchemist" and side>0:
        with part("Kit_flask"):
            oval((x,-.156,hand-.082),(.075,.072,.081),crystal if side>0 else m.ember,wrist)
            link((x,-.154,hand-.108),(x,-.154,hand+.034),.029,gilt,wrist)
            link((x,-.154,hand+.034),(x,-.154,hand+.061),.021,m.oak,wrist)
            link((x,-.156,hand-.089),(x,-.156,hand-.073),.078,accent,wrist,n=16)
    if key in ["ranger","skald"] and side<0:
        # The bow can turn in its grip. Only the string centre follows the
        # drawing hand, so the two endpoints stay seated on the limbs.
        rig.BONES["bow"]=((x,-.119,hand),(x,-.119,hand+.12),"fore.L")
        rig.BONES["nock"]=((x,.032,hand),(x,.032,hand+.09),"bow")
        rig.JOINTS["BowGrip"]="bow"
        bow=m.empty("BowGrip",(0,0,0),col,root)
        with part("Kit_hunter_bow"):
            radius=min(.55,hand-.12)
            for k in [-1,1]:
                points=[(x,-.119+.151*t*t,hand+k*t*radius) for t in [i/10 for i in range(11)]]
                for i,(a,b) in enumerate(zip(points,points[1:])):
                    link(a,b,.021-i*.0012,gilt if i in [1,8] else m.oak,bow)
                string=link((x,.032,hand+k*radius),(x,.032,hand),.005,m.ivory,bow)
                string["string"]=True
    if key in ["runecaster","medic","skald"] and side>0:
        with part("Kit_rune_staff"):
            link((x,-.139,.159),(x,-.139,top-.155),.024,m.oak,wrist)
            for k in [-1,1]:
                link((x,-.139,top-.31),(x+k*.089,-.139,top-.103),.027,gilt,wrist,.006)
            oval((x,-.139,top-.127),(.058,.058,.093),crystal,wrist,detail=1)
    if side<0:
        return
    if key=="rogue":
        with part("Kit_lock_kit"):
            oval((-.18*w,-.088,hip+.03),(.069,.057,.103),m.leather,root)
            for i in [-1,0,1]:
                a=Vector((-.18*w+i*.022,-.136,hip+.032))
                b=a+Vector((.028*i,-.014,.161))
                link(a,b,.008,steel,root)
                link(b,b+Vector((.022,0,.008)),.009,gilt,root)
    if key in ["fighter","warden"]:
        blades=["sword" if key=="fighter" else "shield_sword","balanced_sword","heavy_sword"]
    else:
        blades=["dagger"]
        if key in ["medic","rogue","ranger"]:
            blades.append("heavy_dagger")
        if key in ["medic","alchemist"]:
            blades.append("treatment_kit")
        if key=="rogue":
            blades.append("lock_kit")
    for kit in blades:
        with part("Kit_"+kit):
            heavy=kit.startswith("heavy")
            long=kit.endswith("sword")
            width=(.055 if long else .039)*(1.43 if heavy else 1.)
            length=(.568 if long else .315)+(.067 if heavy else 0)
            guard=Vector((x,-.15,hand-.109))
            point=guard+Vector((0,-.42*length,-min(length*.92,hand-.18)))
            link((x,-.092,hand+.069),guard,.024,m.leather,wrist)
            oval((x,-.092,hand+.069),(.031,)*3,crystal if kit=="balanced_sword" else gilt,wrist,detail=1)
            for sign in [-1,1]:
                link(guard,guard+Vector((sign*width*2.1,-.016,-.024)),.023,gilt,wrist,.012)
            base=guard.lerp(point,.12)
            mid=guard.lerp(point,.72 if heavy else .5)
            link(guard,base,width*.62,iron,wrist,width,4)
            link(base,mid,width,steel,wrist,width*(1.03 if heavy else .7),4)
            link(mid,point,width*(1.03 if heavy else .7),steel,wrist,0,4)
            oval(guard,(.026,.033,.025),rune if heavy else crystal,wrist,detail=1)


def clips(armature):
    store=armature.animation_data_create()
    for name,frames in {"idle":[0,20,40],"walk":[0,3,6,9,12,15,18,21,24],
                        "strike":[0,6,11,15,27],"recoil":[0,5,16,21],"fall":[0,8,21,33]}.items():
        act=bpy.data.actions.new(name)
        store.action=act
        for frame in frames:
            t=frame/frames[-1]
            walk=name=="walk"
            swing=sin(t*2*pi+.5*pi) if walk else 0
            hit={0:0,6:-.4,11:1,15:.8,27:0}.get(frame,0) if name=="strike" else 0
            hurt=sin(pi*t) if name=="recoil" else 0
            fall=min(1.,t*1.6) if name=="fall" else 0
            lean={"rogue":23,"fighter":11,"warden":12,"ranger":10}.get(key,5)
            pose={"root":(-85*fall,0,-8*fall),"body":(lean+hit*13-hurt*24,6*swing+hit*18,0),
                  "head":(-lean-hit*9,5*cos(t*2*pi)-10*hit,0),
                  "drape":(-13-10*abs(swing)-hit*12+3*sin(t*pi*2),0,2*swing)}
            for k,suffix in [(-1,"L"),(1,"R")]:
                carrying=key in ["runecaster","medic","ranger","skald","alchemist"]
                reach=(48 if carrying else -76)*hit if k==1 else -18*hit
                guard=key=="warden" and k==-1
                ready={"rogue":-k*17+16,"fighter":11,"medic":8,"warden":-19 if guard else 7}.get(key,4)
                pose["arm."+suffix]=(k*18*swing+reach+ready,0,k*(11+abs(hit)*12))
                pose["fore."+suffix]=(-35-8*abs(swing)-10*(k==-1)-6*hit,0,0)
                pose["leg."+suffix]=(k*swing*27-7+k*(5 if walk else 17)+hit*k*9,0,k*8)
                pose["calf."+suffix]=(7+max(0,k*sin(t*2*pi))*41 if walk else 14,0,0)
                # Counter-rotate the ankle so both soles rest on the floor
                # when braced, allowing the toe to roll over during a stride.
                thigh=pose["leg."+suffix]
                calf=pose["calf."+suffix]
                pitch=-(thigh[0]+calf[0])*(.48 if walk else 1.)
                pose["foot."+suffix]=(pitch,0,-thigh[2])
            lift=.027*abs(swing)+.008*(1-cos(t*2*pi))+.14*fall-(0 if walk else .05*hip)
            rig.pose(armature,frame+1,pose,lift)
        slot=store.action_slot
        store.action=None
        track=store.nla_tracks.new()
        track.name=name
        strip=track.strips.new(name,1,act)
        strip.action_slot=slot
        track.mute=True
    for track in store.nla_tracks:
        track.mute=False


def build():
    global col,root,skull
    col=bpy.data.collections.new("Party")
    bpy.context.scene.collection.children.link(col)
    root=m.empty("Base",(0,0,0),col)
    skull=m.empty("HeadJoint",(0,0,0),col,root)
    for bone in ["bow","nock"]:
        rig.BONES.pop(bone,None)
    rig.BONES["body"]=((0,0,hip),(0,0,shoulder),"root")
    rig.BONES["head"]=((0,0,top-.261),(0,0,top-.05),"body")
    rig.BONES["drape"]=((0,.09,shoulder),(0,.09,shoulder+.19),"body")
    # Scale all face, hair and helmet pieces around a common pivot.
    skull.scale=(1.24,1.24,1.19)
    skull.location.z=-.19*(top-.153)
    face()
    torso()
    for side in [-1,1]:
        limbs(side)
    pieces=[x for x in col.objects if x.type=="MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for obj in pieces:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=pieces[0]
    bpy.ops.object.convert(target="MESH")
    armature=rig.bind(col,key)
    groups={}
    for obj in pieces:
        if obj.get("string"):
            center=[v.index for v in obj.data.vertices if abs((obj.matrix_world@v.co).z-(hip-.088))<.01]
            assert center
            obj.vertex_groups["bow"].remove(center)
            obj.vertex_groups.new(name="nock").add(center,1.0,"REPLACE")
        groups.setdefault(obj.get("part","Adventurer"),[]).append(obj)
    bpy.ops.object.select_all(action="DESELECT")
    for name,objects in groups.items():
        for obj in objects:
            obj.select_set(True)
        obj=objects[0]
        bpy.context.view_layer.objects.active=obj
        if len(objects)>1:
            bpy.ops.object.join()
        obj.name=name
        obj.select_set(False)
    for obj in col.objects:
        obj.select_set(True)
    clips(armature)
    armature.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(key+"_"+origin+".glb")),export_format="GLB",
        use_selection=True,export_animation_mode="NLA_TRACKS",export_force_sampling=True,export_apply=True)
    for obj in list(col.objects):
        bpy.data.objects.remove(obj,do_unlink=True)
    bpy.data.collections.remove(col)
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act)


requested=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
for origin, (hip,shoulder,top,w,d,r,head,tone,hue) in LINEAGES.items():
    skin=m.palette("Complexion "+origin,tone)
    hair=m.palette("Hair "+origin,hue)
    for key, (base,edge) in CLASSES.items():
        if requested and key not in requested:
            continue
        mass={"skald":1.18,"alchemist":1.23,"fighter":1.42,"warden":1.32,"rogue":1.16,"medic":1.22,
              "runecaster":1.21,"ranger":1.19}[key]
        w,d,r=[dim*mass for dim in LINEAGES[origin][3:6]]
        coat=m.palette("Cloth "+key,base)
        accent=m.palette("Trim "+key,edge)
        build()
