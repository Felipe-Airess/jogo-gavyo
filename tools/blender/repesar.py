import bpy, sys
args=sys.argv[sys.argv.index("--")+1:]
src,blend_out=args[0],args[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=src)
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
mesh=[o for o in bpy.data.objects if o.type=='MESH'][0]
MAO=("Hand","Thumb","Index","Middle","Ring","Pinky")
def e_mao(nome): return any(k in nome for k in MAO)
originais={g.name for g in mesh.vertex_groups}
# Pesos originais das mãos (preservados).
idx={g.index:g.name for g in mesh.vertex_groups}
mao_orig={}
for v in mesh.data.vertices:
    m=sum(g.weight for g in v.groups if e_mao(idx[g.group]))
    if m>.5: mao_orig[v.index]=[(idx[g.group],g.weight) for g in v.groups]
print("vertices de mão preservados",len(mao_orig))
# Só ossos que já tinham grupo deformam (pontas *_End não ganham peso).
for b in arm.data.bones: b.use_deform=b.name in originais
# Cópia fechada para o cálculo de calor.
bpy.ops.object.select_all(action='DESELECT')
mesh.select_set(True); bpy.context.view_layer.objects.active=mesh
bpy.ops.object.duplicate()
proxy=bpy.context.active_object; proxy.name="proxy"
for md in list(proxy.modifiers): proxy.modifiers.remove(md)
proxy.vertex_groups.clear()
md=proxy.modifiers.new("remesh","REMESH"); md.mode='VOXEL'; md.voxel_size=.006
bpy.ops.object.modifier_apply(modifier="remesh")
print("proxy verts",len(proxy.data.vertices))
bpy.ops.object.select_all(action='DESELECT')
proxy.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active=arm
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
print("proxy grupos",len(proxy.vertex_groups))
# Transfere para a malha original.
mesh.vertex_groups.clear()
for g in proxy.vertex_groups: mesh.vertex_groups.new(name=g.name)
dt=mesh.modifiers.new("dt","DATA_TRANSFER"); dt.object=proxy
dt.use_vert_data=True; dt.data_types_verts={'VGROUP_WEIGHTS'}; dt.vert_mapping='POLYINTERP_NEAREST'
dt.layers_vgroup_select_src='ALL'; dt.layers_vgroup_select_dst='NAME'
bpy.ops.object.select_all(action='DESELECT'); mesh.select_set(True); bpy.context.view_layer.objects.active=mesh
bpy.ops.object.modifier_move_to_index(modifier="dt",index=0)
bpy.ops.object.modifier_apply(modifier="dt")
# Mãos: volta os pesos originais.
for vi,lst in mao_orig.items():
    for g in mesh.vertex_groups: g.remove([vi])
    for n,w in lst:
        g=mesh.vertex_groups.get(n) or mesh.vertex_groups.new(name=n)
        g.add([vi],w,'REPLACE')
# Suaviza de leve, limita a 4 e normaliza.
bpy.ops.object.mode_set(mode='WEIGHT_PAINT')
bpy.ops.object.vertex_group_smooth(group_select_mode='ALL',factor=.4,repeat=2)
bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL',limit=4)
bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL',lock_active=False)
bpy.ops.object.mode_set(mode='OBJECT')
# Volta a cópia de mãos depois da suavização (dedos não podem misturar).
for vi,lst in mao_orig.items():
    tot=sum(w for _,w in lst[:4]) or 1
    for g in mesh.vertex_groups: g.remove([vi])
    for n,w in sorted(lst,key=lambda x:-x[1])[:4]: mesh.vertex_groups[n].add([vi],w/tot,'REPLACE')
bpy.data.objects.remove(proxy)
for b in arm.data.bones: b.use_deform=True
inf=[len([g for g in v.groups if g.weight>0.001]) for v in mesh.data.vertices]
print("max inf",max(inf),"sem peso",sum(1 for i in inf if i==0))
bpy.ops.wm.save_as_mainfile(filepath=blend_out)
