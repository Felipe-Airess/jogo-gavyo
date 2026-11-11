"""Refaz a descida dos braços de 15_cultista_punhal.fbx (Uthana) como uma
punhalada de duas mãos no peito da vítima. Mantém o resto do clipe.
Uso: blender -b --python punhalada.py -- <entrada.fbx> <saida.fbx>
Medido no clipe original: o cultista ergue as mãos acima da cabeça (f25-f55)
e depois só as baixa rente ao corpo; não há estocada. Aqui:
  f52-f55  mãos no alto (do próprio clipe)
  f55-f63  descida para a frente até o peito (IK, influência 0->1)
  f63-f78  segura no golpe
  f78-f98  recolhe e devolve ao clipe (influência 1->0)
Frente do Manny = -Y. Alvo relativo ao quadril SÓ no plano (o jogo descarta
o deslocamento horizontal do quadril).
"""
import bpy,sys
from mathutils import Vector
a=sys.argv[sys.argv.index("--")+1:]
ENT,SAI=a[0],a[1]
FRENTE=float(a[2]) if len(a)>2 else .42   # m à frente do quadril
ALTURA=float(a[3]) if len(a)>3 else 1.12  # m do chão (peito da vítima)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=ENT)
sc=bpy.context.scene
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
act=arm.animation_data.action
F0,F1=int(act.frame_range[0]),int(act.frame_range[1])
mw=arm.matrix_world
def pos(n): return mw@arm.pose.bones[n].head
# Trajetória do quadril (só plano) por quadro.
pelvis={}
for f in range(F0,F1+1):
  sc.frame_set(f); p=pos("pelvis"); pelvis[f]=Vector((p.x,p.y,0))
sc.frame_set(52); alto={s:pos("hand_"+s).copy() for s in "rl"}
# Ombro, para conferir alcance.
def vazio(n):
  e=bpy.data.objects.new(n,None); sc.collection.objects.link(e); return e
alvos={}; polos={}
for s,lado in (("r",-1),("l",1)):
  t=vazio("alvo_"+s); pl=vazio("polo_"+s); alvos[s]=t; polos[s]=pl
  for f in range(F0,F1+1):
    base=pelvis[f]
    contato=base+Vector((.05*lado,-FRENTE,ALTURA))
    inicio=base+Vector((alto[s].x-pelvis[52].x,alto[s].y-pelvis[52].y,alto[s].z))
    if f<=55: p=inicio
    elif f<=63:
      k=(f-55)/8.0; k=k*k*(3-2*k)
      # arco: passa à frente da cabeça antes de descer
      meio=(inicio+contato)*.5+Vector((0,-.18,.10))
      p=(1-k)**2*inicio+2*(1-k)*k*meio+k*k*contato
    elif f<=78:
      k=(f-63)/15.0; p=contato+Vector((0,.03*k,-.03*k))   # empurra e torce leve
    else:
      p=contato+Vector((0,.03,-.03))+Vector((0,.12,-.10))*min(1,(f-78)/20.0)
    t.location=p; t.keyframe_insert("location",frame=f)
    sc.frame_set(f)
    cot=pos("lowerarm_"+s)
    pl.location=cot+Vector((.35*lado,.25,-.35)); pl.keyframe_insert("location",frame=f)
# IK de dois ossos analítico: os ossos do FBX são tocos (a ponta não encosta
# no filho), então o IK do Blender mira o lugar errado. Aqui o comprimento é
# ombro->cotovelo->punho medido pelas cabeças, e cada osso só gira o mínimo
# para apontar ao novo filho (mantém a torção do clipe).
import math
from mathutils import Matrix
def influencia(f):
  if f<=55: return 0.0
  if f<=63: k=(f-55)/8.0; return k*k*(3-2*k)
  if f<=78: return 1.0
  if f<=98: k=1-(f-78)/20.0; return k*k*(3-2*k)
  return 0.0
inv=mw.inverted()
def gira(pb,de,para):
  q=de.rotation_difference(para)
  m=pb.matrix.copy(); t=m.translation.copy()
  r=q.to_matrix().to_4x4()@Matrix.Translation(-t)@m
  pb.matrix=Matrix.Translation(t)@r
  bpy.context.view_layer.update()
dl=bpy.context.view_layer
for pbn in ("upperarm_r","lowerarm_r","upperarm_l","lowerarm_l"):
  arm.pose.bones[pbn].rotation_mode='QUATERNION'
for f in range(54,100):
  sc.frame_set(f); w=influencia(f)
  for s,lado in (("r",-1),("l",1)):
    up=arm.pose.bones["upperarm_"+s]; lo=arm.pose.bones["lowerarm_"+s]; ha=arm.pose.bones["hand_"+s]
    S=up.head.copy(); E=lo.head.copy(); H=ha.head.copy()
    T_mundo=alvos[s].matrix_world.translation if False else None
    sc.frame_set(f)
    T=inv@alvos[s].location if w>0 else H
    T=H.lerp(T,w)
    L1=(E-S).length; L2=(H-E).length
    d=T-S; dist=min(d.length,(L1+L2)*.97); d.normalize()
    # dobra: cotovelo para fora e para baixo/trás
    dica=(inv@(mw@E+Vector((.35*lado,.25,-.35))))-S
    n=(dica-d*dica.dot(d)).normalized()
    cosA=(L1*L1+dist*dist-L2*L2)/(2*L1*dist); A=math.acos(max(-1,min(1,cosA)))
    E2=S+(d*math.cos(A)+n*math.sin(A))*L1
    T2=S+d*dist
    gira(up,E-S,E2-S)
    E_now=lo.head.copy(); H_now=ha.head.copy()
    gira(lo,H_now-E_now,T2-E_now)
    up.keyframe_insert("rotation_quaternion",frame=f); lo.keyframe_insert("rotation_quaternion",frame=f)
for e in list(alvos.values())+list(polos.values()): bpy.data.objects.remove(e)
# Relatório: mão x alvo, cotovelo.
import math
for f in (52,56,60,63,70,78,88,98):
  sc.frame_set(f)
  r=[]
  for s in "rl":
    u=(pos("lowerarm_"+s)-pos("upperarm_"+s)); fa=(pos("hand_"+s)-pos("lowerarm_"+s))
    flex=math.degrees(u.angle(fa))
    h=pos("hand_"+s); rel=h-pelvis[f]
    r.append("%s frente=%.2f alt=%.2f cot=%.0f"%(s,-rel.y,h.z,flex))
  print("QUADRO",f," | ".join(r))
sc.frame_start=F0; sc.frame_end=F1
bpy.ops.export_scene.fbx(filepath=SAI,use_selection=False,object_types={'ARMATURE'},
  add_leaf_bones=False,bake_anim=True,bake_anim_use_all_actions=False,
  bake_anim_use_nla_strips=False,bake_anim_simplify_factor=0.0,apply_unit_scale=True)
print("SALVO",SAI)
