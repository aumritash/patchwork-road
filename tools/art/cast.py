"""Blender 4.3: blender -b -t 3 -P tools/art/cast.py, after build.mjs.
The existing actor controls the neck, eyes, jaw and arm poses in Godot.
Bake the new pieces and the original base meshes into one skinned GLB per role.
"""
import bpy, math, random
from mathutils import Vector, Matrix
from pathlib import Path
root = Path.cwd() / 'assets/models'
def xyz(x,y,z): return Vector((x,-z,y))
def material(hexcode):
    if hexcode not in mats:
        m = bpy.data.materials.new(hexcode)
        m.diffuse_color = [((int(hexcode[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)] + [1]
        m.roughness = .81
        mats[hexcode]=m
    return mats[hexcode]

def part(obj,c):
    if c: obj.data.materials.append(material(c))
    obj.location += origin
    weights=obj.vertex_groups.new(name=joint)
    weights.add(list(range(len(obj.data.vertices))),1,'REPLACE')
    parts.append(obj)
    return obj

def oval(p,r,c,tilt=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,location=xyz(*p))
    o=bpy.context.object
    o.scale=(r[0],r[2],r[1])
    o.rotation_euler.y=-tilt
    return part(o,c)

def rod(a,b,r,c,end=None):
    x,y=xyz(*a),xyz(*b)
    bpy.ops.mesh.primitive_cone_add(vertices=8,radius1=r,radius2=r if end is None else end,depth=(y-x).length,location=(x+y)*.5)
    o=bpy.context.object
    o.rotation_mode='QUATERNION'
    o.rotation_quaternion=(y-x).to_track_quat('Z','Y')
    return part(o,c)

def thread(pts,r,c):
    for a,b in zip(pts,pts[1:]): rod(a,b,r,c)

def block(p,d,c):
    bpy.ops.mesh.primitive_cube_add(size=1,location=xyz(*p))
    o=bpy.context.object
    o.scale=(d[0],d[2],d[1])
    return part(o,c)

def base(suffix):
    bpy.ops.import_scene.gltf(filepath=str(root/(who+'_'+suffix+'.glb')))
    for o in bpy.context.selected_objects:
        if o.type=='MESH': part(o,None)

for who in ('dot','wren','wally'):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts,mats=[],{}
    rng=random.Random(17)
    dot,kid,w=who=='dot',who=='wren',who=='wally'
    ink,brass,cream,leather='2c1d21','edb34f','f2d4a1','603332'
    dark='683322' if dot else '9c4b38'
    neck=xyz(0,.554,-.037)
    joint,origin='Neck',neck
    base('head')
    if w:
        oval((0,-.002,-.085),(.083,.041,.061),'9c836c')
        for i in range(32):
            a=-1.46+i*.094
            x=.098*math.sin(a)
            z=-.054-.098*math.cos(a)
            y=.006+.036*abs(math.sin(a))**2
            oval((x,y-.011,z+.004),(.014,.023+rng.random()*.008,.012),rng.choice(['ac9880','b4a08a','9e8773']),-.38*a)
    if kid:
        oval((0,.228,.024),(.15,.084,.141),'47231f')
        for i in range(17):
            a=-1.54+i*.19
            x=.13*math.sin(a)
            z=-.112*math.cos(a)
            oval((x,.233,z),(.03,.049,.035),'47221f',-.52)
            oval((x,.102,.093+.018*math.cos(5*a)),(.038,.156,.046),'361f20',.22*a)

    for s in (-1,1):
        # Lower lids, upper lashes, cheek creases, nostrils and asymmetrical lips.
        thread([(s*.032,.118,-.143),(s*.048,.132,-.142),(s*.067,.132,-.137),(s*.083,.124,-.125)],.0023,ink)
        thread([(s*.034,.114,-.143),(s*.055,.108,-.14),(s*.079,.115,-.125)],.0019,dark)
        oval((s*.014,.075,-.182),(.005,.003,.003),dark)
        rod((0,.039,-.153),(s*.04,.034+s*.002,-.146),.0045,'793535',.002)
        if not kid:
            for i in range(3):
                rod((s*.082,.114+i*.006,-.121),(s*.106,.103+i*.01,-.093),.0017,dark,.0005)
        if dot:
            for i in range(12):
                a=i*.19
                oval((s*(.127+.014*math.sin(i)),.196+.073*math.sin(a),.074+.073*math.cos(a)),(.026,.031,.032),rng.choice([ink,'281b20','42272a']))
            for i in range(4):
                rod((s*.134,.182,-.036+i*.009),(s*.139,.108+i*.009,-.062+i*.007),.006,ink,.001)
            for i in range(3):
                rod((s*.072-.036+i*.012,.248-i*.004,-.149),(s*.072-.027+i*.012,.241-i*.004,-.149),.0016,cream)
        if w:
            for j in range(13):
                x=(.07+.003*j)*s
                oval((x,.034-.002*j,-.102+.003*j),(.014,.028,.021),'97806b',-.4*s)
            thread([(s*.074,.153,-.165),(s*.055,.142,-.166),(s*.061,.129,-.167),(s*.042,.12,-.168)],.0012,cream)
        if kid:
            for i in range(8):
                x=(.11+.004*i)*s
                rod((x,.21,-.075+i*.016),(x*.95,.023-rng.random()*.087,-.096+i*.02),.014,rng.choice(['532824','331e21','793e2b']),.001)
            for i in range(4):
                rod((.199*s,.09,.014-i*.01),(.199*s,.128,.014-i*.01),.002,brass)
    oval((0,.024,-.151),(.03,.004,.004),'a55149')
    if dot:
        for i in range(23):
            a=i*math.tau/23
            oval((.087*math.cos(a),.238+.079*math.sin(a),.163+.033*math.cos(3*a)),(.036,.046,.038),rng.choice([ink,'3b2424','251d21']))
        for i in range(2):
            rod((-.11,.065+i*.009,-.098),(-.074,.059+i*.009,-.131),.003,'502d24',.001)
    if kid:
        for i in range(9):
            x=(i-4)*.022
            rod((x+.03,.253,-.122),(x-.024,.153+.025*math.sin(i*5),-.158+x*x*2),.018,'562c25',.001)
    joint,origin='Chest',Vector()
    base('workwear')
    # Folded scarves, seams, zip teeth, stitched patches, tools and fasteners.
    for s in (-1,1):
        for j in range(3):
            pts=[(s*.155,.506-j*.013,-.076),(s*.109,.465-j*.014,-.151),(.034*s,.453-j*.019,-.18),(0,.439-j*.021,-.182)]
            thread(pts,.014,(['78423a','b66d53','783b37'] if w else ['125555','277472','195e63'])[j])
        for i in range(9):
            y=.223+i*.014
            x=s*(.196-.005*i)
            rod((x,y,-.107),(x-.002*s,y+.007,-.109),.0019,cream)
    if dot:
        for i in range(3):
            rod((.105+i*.022,.287,-.17),(.112+i*.022,.39+i*.018,-.174),.007,[brass,'686262',cream][i])
        block((.127,.303,-.18),(.097,.068,.018),'513d31')
        block((.127,.323,-.192),(.105,.017,.007),'947756')
        for i in range(7):
            block((-.06,.27+.016*i,-.184),(.014,.006,.008),brass)
    if kid:
        oval((0,.223,.163),(.226,.253,.123),'744334')
        block((0,.224,.268),(.325,.23,.075),'88563b')
        block((0,.278,.313),(.34,.048,.021),leather)
        for s in (-1,1): block((s*.12,.228,.322),(.026,.053,.024),brass)
        thread([(-.138,.52,-.108),(-.187,.404,-.163),(-.167,.28,-.169),(-.133,.28,-.171),(-.121,.21,-.197)],.004,ink)
    if w:
        for i in range(4):
            for s in (-1,1):
                x=s*(.128+i*.026)
                rod((x,.30,-.229+x*x*1.5),(x,.057,-.196+x*x*1.44),.003,'c47960')
        oval((.101,.394,-.183),(.051,.02,.007),cream)
        for i in range(4): block((.079+.014*i,.394,-.191),(.007,.018,.003),leather)
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts: o.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.object.join()
    mesh=bpy.context.object
    mesh.name=who+'_costume'
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    bpy.ops.object.armature_add(enter_editmode=True)
    arm=bpy.context.object
    arm.name=who+'_rig'
    chest=arm.data.edit_bones[0]
    chest.name='Chest'
    chest.head=(0,0,0)
    chest.tail=(0,0,.5)
    bone=arm.data.edit_bones.new('Neck')
    bone.head=neck
    bone.tail=neck+Vector((0,0,.22))
    bone.parent=chest
    bpy.ops.object.mode_set(mode='OBJECT')
    mesh.parent=arm
    mesh.modifiers.new('Joints','ARMATURE').object=arm
    bpy.ops.export_scene.gltf(filepath=str(root/(who+'_rig.glb')),export_format='GLB',export_animations=False,export_yup=True)
