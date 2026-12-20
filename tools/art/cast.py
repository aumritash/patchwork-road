"""Blender 4.3: blender -b -t 3 -P tools/art/cast.py, after build.mjs.
The existing actor controls the neck, eyes, jaw and arm poses in Godot.
Bake the new pieces and the original base meshes into one skinned GLB per role.
"""
import bpy, sys
from mathutils import Vector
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
    if '--' in sys.argv and who not in sys.argv[sys.argv.index('--')+1:]: continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts,mats=[],{}
    dot,kid,w=who=='dot',who=='wren',who=='wally'
    ink,brass,cream,leather='2c1d21','edb34f','f2d4a1','603332'
    # Head, eyes and hair share the speech mesh's coordinate system in Godot.
    neck=xyz(0,.554,-.037)
    joint,origin='Chest',Vector()
    base('workwear')
    # Folded scarves, seams, zip teeth, stitched patches, tools and fasteners.
    for s in (-1,1):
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
