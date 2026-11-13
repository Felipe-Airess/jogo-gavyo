"""Variação da corrida do Miguel (13/11): tronco menos caído e braços que
bombeiam em oposição às pernas. Edição offline no rig; o original não muda.
blender -b rig.blend --python editar.py -- saida.blend"""
import bpy,sys,math
from mathutils import Matrix,Vector
saida=sys.argv[sys.argv.index('--')+1]
sc=bpy.context.scene
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
orig=bpy.data.actions['Sprint_MiguelRig']
nova=orig.copy(); nova.name='SprintB_MiguelRig'
arm.animation_data.action=orig
pb=arm.pose.bones
def frente():
    v=pb['LeftFoot'].tail-pb['LeftFoot'].head; v.z=0; return v.normalized()
sc.frame_set(0); bpy.context.view_layer.update()
f=frente(); lado=Vector((-f.y,f.x,0))
f0,f1=int(orig.frame_range[0]),int(orig.frame_range[1])
# 1) sinal das pernas no original: pé à frente do quadril (-1..1)
sinal={'L':[],'R':[]}
for fr in range(f0,f1+1):
    sc.frame_set(fr); bpy.context.view_layer.update()
    for s,n in [('L','LeftFoot'),('R','RightFoot')]: sinal[s].append((pb[n].head-pb['Hips'].head).dot(f))
for s in sinal:
    m=max(abs(x) for x in sinal[s]); mid=(max(sinal[s])+min(sinal[s]))/2; amp=(max(sinal[s])-min(sinal[s]))/2
    sinal[s]=[(x-mid)/amp for x in sinal[s]]
def girar(nome,eixo,graus):
    b=pb[nome]; h=b.head.copy()
    b.matrix=Matrix.Translation(h)@Matrix.Rotation(math.radians(graus),4,eixo)@Matrix.Translation(-h)@b.matrix
    bpy.context.view_layer.update()
# sinal de rotação em torno de `lado` que leva algo pendurado para a frente
teste=(Matrix.Rotation(math.radians(10),4,lado)@Vector((0,0,-1,0))).xyz.dot(f)
sg=1 if teste>0 else -1
ossos=['Spine','Chest','UpperChest','Neck','LeftUpperArm','LeftLowerArm','RightUpperArm','RightLowerArm']
# Pose original de cada osso em cada quadro (o tronco não tem chave no clipe:
# sem isto a edição de um quadro vazaria para o seguinte).
base=[]
for fr in range(f0,f1+1):
    sc.frame_set(fr); bpy.context.view_layer.update()
    base.append({n:pb[n].rotation_quaternion.copy() for n in ossos})
arm.animation_data.action=nova
for i,fr in enumerate(range(f0,f1+1)):
    sc.frame_set(fr)
    for n in ossos: pb[n].rotation_quaternion=base[i][n]
    bpy.context.view_layer.update()
    # tronco: endireita ~17° (era ~45° caído) e devolve um pouco no pescoço
    girar('Spine',lado,-sg*-8); girar('Chest',lado,-sg*-6); girar('UpperChest',lado,-sg*-3); girar('Neck',lado,-sg*5)
    for s,osso,perna in [('R','Right','L'),('L','Left','R')]:
        k=sinal[perna][i]                      # braço acompanha a perna oposta
        girar(osso+'UpperArm',lado,sg*(34*k-6))       # balanço frente/trás
        girar(osso+'UpperArm',f,(1 if s=='R' else -1)*-9)   # cotovelo mais junto do corpo
        girar(osso+'LowerArm',lado,sg*(28+22*k))      # cotovelo fecha mais na frente
    for n in ossos: pb[n].keyframe_insert('rotation_quaternion',frame=fr)
# ciclo fechado: último quadro = primeiro
print('EDITADO',nova.name,'frente',tuple(round(x,2) for x in f),'sg',sg)
arm.animation_data.action=nova
bpy.ops.wm.save_as_mainfile(filepath=saida)
