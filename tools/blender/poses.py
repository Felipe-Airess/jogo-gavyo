import bpy, sys, math, os
from mathutils import Vector, Euler
args=sys.argv[sys.argv.index("--")+1:]
src,saida=args[0],args[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
if src.endswith(".fbx"): bpy.ops.import_scene.fbx(filepath=src)
else: bpy.ops.wm.open_mainfile(filepath=src)
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
mesh=[o for o in bpy.data.objects if o.type=='MESH'][0]
P="mixamorig:"
POSES={
 "neutro":{},
 "bracos_frente":{"LeftArm":(0,0,-75),"RightArm":(0,0,75),"LeftForeArm":(0,0,-0),"LeftShoulder":(0,0,0),"RightForeArm":(0,0,0)},
 "bracos_cima":{"LeftArm":(0,0,-150),"RightArm":(0,0,150)},
 "cotovelo":{"LeftForeArm":(0,0,-110),"RightForeArm":(0,0,110),"LeftArm":(0,0,-30),"RightArm":(0,0,30)},
 "agachado":{"LeftUpLeg":(-100,0,0),"RightUpLeg":(-100,0,0),"LeftLeg":(120,0,0),"RightLeg":(120,0,0),"Spine":(30,0,0)},
 "torcao":{"Spine":(0,40,0),"Spine1":(0,20,0),"Neck":(0,30,0)},
}
def pose(d):
    for pb in arm.pose.bones: pb.rotation_mode='XYZ'; pb.rotation_euler=(0,0,0); pb.location=(0,0,0)
    for b,r in d.items():
        pb=arm.pose.bones.get(P+b)
        if pb: pb.rotation_euler=Euler([math.radians(x) for x in r],'XYZ')
    bpy.context.view_layer.update()
sc=bpy.context.scene
sc.render.engine='BLENDER_WORKBENCH'
sc.display.shading.light='STUDIO'; sc.display.shading.color_type='TEXTURE'
sc.render.resolution_x=360; sc.render.resolution_y=480
cam=bpy.data.objects.new("cam",bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.ortho_scale=1.25
bb=[mesh.matrix_world@Vector(c) for c in mesh.bound_box]
centro=sum(bb,Vector())/8
os.makedirs(saida,exist_ok=True)
for nome,d in POSES.items():
    pose(d)
    for vista,dirv in [("f",Vector((0,-1,0))),("l",Vector((1,0,0)))]:
        cam.location=centro+dirv*3
        cam.rotation_euler=(centro-cam.location).to_track_quat('-Z','Y').to_euler()
        sc.render.filepath=os.path.join(saida,f"{nome}_{vista}.png")
        bpy.ops.render.render(write_still=True)
    # Close das juntas que mais sofrem.
    for nome_c,osso,dirv in [("ombro","LeftArm",Vector((0,-1,0))),("quadril","Hips",Vector((1,-1,0)).normalized()),("cotovelo_c","LeftForeArm",Vector((0,-1,0)))]:
        pb=arm.pose.bones[P+osso]
        alvo=arm.matrix_world@pb.head
        cam.data.ortho_scale=.32
        cam.location=alvo+dirv*2
        cam.rotation_euler=(alvo-cam.location).to_track_quat('-Z','Y').to_euler()
        sc.render.filepath=os.path.join(saida,f"{nome}_{nome_c}.png")
        bpy.ops.render.render(write_still=True)
    cam.data.ortho_scale=1.25
