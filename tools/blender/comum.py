import bpy, bmesh, math, os, sys
from mathutils import Vector

def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def mat(nome, cor, rough=.7, metal=0.0):
    m=bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
    m.use_nodes=True
    b=m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value=(*cor,1)
    b.inputs["Roughness"].default_value=rough
    b.inputs["Metallic"].default_value=metal
    m.diffuse_color=(*cor,1)
    return m

def caixa(nome, tam, pos, m, bevel=0.0, seg=1):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    o=bpy.context.active_object; o.name="GEO-"+nome
    o.scale=tam; bpy.ops.object.transform_apply(scale=True)
    o.data.materials.append(m)
    if bevel>0:
        md=o.modifiers.new("Bevel","BEVEL"); md.width=bevel; md.segments=seg; md.limit_method='ANGLE'
    return o

def cilindro(nome, r, h, pos, m, rot=(0,0,0), v=10):
    bpy.ops.mesh.primitive_cylinder_add(vertices=v, radius=r, depth=h, location=pos, rotation=rot)
    o=bpy.context.active_object; o.name="GEO-"+nome; o.data.materials.append(m)
    return o

def juntar(nome):
    objs=[o for o in bpy.data.objects if o.type=='MESH']
    for o in objs:
        bpy.context.view_layer.objects.active=o
        for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    bpy.ops.object.join()
    o=bpy.context.active_object; o.name=nome
    bpy.ops.object.shade_flat()
    return o

def info(o):
    me=o.data
    print("TRIS", sum(len(p.vertices)-2 for p in me.polygons), "DIM", tuple(round(x,3) for x in o.dimensions))

def exportar(caminho):
    bpy.ops.export_scene.gltf(filepath=caminho, export_format='GLB', export_apply=True)

def render_vistas(saida, alvo_z, dist):
    sc=bpy.context.scene
    sc.render.engine='BLENDER_WORKBENCH'
    sc.display.shading.light='STUDIO'; sc.display.shading.color_type='MATERIAL'
    sc.display.shading.show_cavity=True; sc.display.shading.show_object_outline=True
    sc.render.resolution_x=512; sc.render.resolution_y=512
    w=bpy.data.worlds.new("w"); sc.world=w
    cam=bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera=cam
    cam.data.lens=50
    vistas=[("frente",0),("diag",35),("lado",90),("tras",180)]
    for n,ang in vistas:
        a=math.radians(ang)
        cam.location=Vector((math.sin(a)*dist,-math.cos(a)*dist,alvo_z+dist*.25))
        d=Vector((0,0,alvo_z))-cam.location
        cam.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
        sc.render.filepath=os.path.join(saida,n+".png")
        bpy.ops.render.render(write_still=True)
