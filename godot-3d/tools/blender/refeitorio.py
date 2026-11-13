"""GAVIÃO — refeitório. Blender 4.5 LTS, 1 unidade = 1 m.
blender -b --python refeitorio.py -- --planta planta.json --out pasta [--render]
X leste, Y norte (= -Z Godot), Z cima. Origem Godot (21,0,-23).
Foto histórica só para arquitetura: Felipe confirmou pintura verde, duas
fileiras de mesas verdes e cadeiras escolares verdes soltas, sem pilhas.
"""
import bpy, math, json, random, sys, argparse, subprocess
from pathlib import Path
from mathutils import Vector
import bmesh
import numpy as np

ap=argparse.ArgumentParser();ap.add_argument('--planta',required=True);ap.add_argument('--out',required=True);ap.add_argument('--render',action='store_true');a=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
OUT=Path(a.out).resolve();OUT.mkdir(parents=True,exist_ok=True);data=json.loads(Path(a.planta).read_text(encoding='utf-8-sig'));grid=data['grades'][0]['linhas']
random.seed(20261111)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for c in list(bpy.data.collections):bpy.data.collections.remove(c)
COL={}
for name in ['01_ARQUITETURA','02_MOBILIARIO','03_SOFA','04_REVISAO','KIT_Coluna','KIT_VigaBeiral','KIT_MesaCadeiras','KIT_Cadeira','KIT_Carrinho','KIT_PassaPrato','KIT_Luminaria','KIT_Sofa']:
 c=bpy.data.collections.new(name);bpy.context.scene.collection.children.link(c);COL[name]=c
ACTIVE='01_ARQUITETURA'; GROUP=None
def texture_material(name,base,kind,rough=.85,metal=0):
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*base,1)
 nodes=m.node_tree.nodes;bs=nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=rough;bs.inputs['Metallic'].default_value=metal
 n=256;rng=np.random.default_rng(sum(ord(c) for c in name));yy,xx=np.mgrid[0:n,0:n];noise=rng.uniform(-.018,.018,(n,n));shade=np.ones((n,n))
 if kind=='tile':
  grout=(xx%32<1)|(yy%32<1);shade[grout]=.80
  shade-=.025*np.exp(-((yy%32-30)/2)**2)
 elif kind=='paint':
  shade-=.09*(np.sin(xx*.022+1.3)*np.cos(yy*.013)>.55)
  shade-=.06*(np.sin(xx*.15+np.cos(yy*.04))>.985)*(yy/n)
 elif kind=='floor':
  spots=rng.uniform(0,1,(n,n));shade[spots<.06]=.65;shade[spots>.94]=1.17
 elif kind=='green':
  shade-=.07*(np.cos(xx*.03)*np.sin(yy*.07)>.7)
  shade[rng.uniform(0,1,(n,n))<.008]=.72
 arr=np.ones((n,n,4),np.float32)
 for j,v in enumerate(base):arr[:,:,j]=np.clip(v*shade+noise,0,1)
 img=bpy.data.images.new(name+'_256',width=n,height=n);img.pixels.foreach_set(arr.ravel());img.pack()
 tx=nodes.new('ShaderNodeTexImage');tx.image=img;tx.interpolation='Closest'
 vc=nodes.new('ShaderNodeVertexColor');vc.layer_name='Color'
 mul=nodes.new('ShaderNodeMixRGB');mul.blend_type='MULTIPLY';mul.inputs[0].default_value=1
 m.node_tree.links.new(tx.outputs['Color'],mul.inputs[1]);m.node_tree.links.new(vc.outputs['Color'],mul.inputs[2]);m.node_tree.links.new(mul.outputs[0],bs.inputs['Base Color'])
 return m
M={
 # 13/11/2026 (acabamento, etapa 2): "verde em tudo" virou quatro valores
 # distintos, puxados das fotos (parede verde-limão clara, azulejo branco,
 # mesas turquesa na foto 3info2024). Ferragem dos móveis deixa de ser verde.
 'parede':texture_material('REF_Pintura_verde_atual',(.42,.56,.30),'paint'),
 'tile':texture_material('REF_Azulejo_branco_20cm',(.73,.74,.68),'tile',.65),
 'cimento':texture_material('REF_Granilite_concreto',(.50,.49,.45),'floor'),
 'teto':texture_material('REF_Teto_cal_envelhecida',(.74,.72,.63),'paint'),
 'ferro':texture_material('REF_Ferro_grafite',(.115,.12,.125),'plain',.6,.45),
 'pa':texture_material('REF_Ventilador_bege',(.62,.58,.47),'plain',.7),
 'aco':texture_material('REF_Aco_verde_gasto',(.10,.24,.15),'green',.65,.35),
 'verde':texture_material('REF_Mesas_cadeiras_verdes',(.13,.36,.25),'green',.62),
 'tampo':texture_material('REF_Mesa_tampo_turquesa',(.20,.52,.47),'green',.55),
 'luz':texture_material('REF_Tubo_luz',(.91,.92,.81),'plain',.4),
 'sofa':texture_material('REF_Sofa_preto',(.045,.047,.044),'plain',.93),
}
bs=M['luz'].node_tree.nodes.get('Principled BSDF');bs.inputs['Emission Color'].default_value=(.82,.88,.74,1);bs.inputs['Emission Strength'].default_value=.8
def white_color(o):
 if o.type!='MESH':return
 if not o.data.color_attributes.get('Color'):
  ca=o.data.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='CORNER')
  for d in ca.data:d.color=(1,1,1,1)
def uv(o,scale=4):
 if o.type!='MESH':return
 o.data.update();layer=o.data.uv_layers.active or o.data.uv_layers.new()
 for p in o.data.polygons:
  normal=p.normal;axis=max(range(3),key=lambda i:abs(normal[i]));axes=[i for i in range(3) if i!=axis]
  for li in p.loop_indices:
   v=o.data.vertices[o.data.loops[li].vertex_index].co;layer.data[li].uv=(v[axes[0]]/scale,v[axes[1]]/scale)
 white_color(o)
def adopt(o,name,mat=None):
 o.name=name
 for c in list(o.users_collection):c.objects.unlink(o)
 COL[ACTIVE].objects.link(o)
 if GROUP is not None:o.parent=GROUP
 if mat:o.data.materials.append(mat)
 return o
def box(name,p,s,mat,bevel=.006):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=adopt(bpy.context.object,name,mat);o.dimensions=s;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);uv(o,1.6 if mat==M['tile'] else 4)
 if bevel:
  mod=o.modifiers.new('Arestas','BEVEL');mod.width=bevel;mod.segments=1
  mod=o.modifiers.new('Normais','WEIGHTED_NORMAL');mod.keep_sharp=True
 return o
def open_x_ends(o):
 # Peças lineares modulares: pontas abertas para a junção com o módulo
 # seguinte, evitando faces internas coincidentes nos encontros.
 bm=bmesh.new();bm.from_mesh(o.data)
 bmesh.ops.delete(bm,geom=[f for f in bm.faces if abs(f.normal.x)>.99],context='FACES')
 bm.to_mesh(o.data);bm.free();uv(o)
 return o
def cyl(name,p,r,h,mat,n=10,r2=None):
 bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r if r2 is None else r2,depth=h,location=p);o=adopt(bpy.context.object,name,mat);uv(o);return o
def rod(name,p,q,r,mat,n=8):
 p,q=Vector(p),Vector(q);o=cyl(name,(p+q)*.5,r,(q-p).length,mat,n);o.rotation_euler=(q-p).to_track_quat('Z','Y').to_euler();return o
def profile(name,points,depth,mat):
 # Perfil X/Z extrudado no Y, com faces fechadas e normais recalculadas.
 vs=[(x,y,z) for y in [-depth/2,depth/2] for x,z in points];n=len(points);faces=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]
 for i in range(n):j=(i+1)%n;faces.append((i,j,j+n,i+n))
 me=bpy.data.meshes.new(name);me.from_pydata(vs,[],faces);me.update();o=adopt(bpy.data.objects.new(name,me),name,mat)
 bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free();uv(o);return o
def new_group(name):
 o=bpy.data.objects.new(name,None);COL[ACTIVE].objects.link(o);return o
def gp(c,r):return (c+.5-74,-(r+.5-13))
def instance(kit,name,pos,angle=0,collection='01_ARQUITETURA'):
 global ACTIVE,GROUP
 ACTIVE=collection;GROUP=None;root=new_group(name);root.location=pos;root.rotation_euler.z=angle
 for source in COL[kit].objects:
  if source.parent is not None:continue
  obj=source.copy();obj.data=source.data;COL[ACTIVE].objects.link(obj);obj.parent=root;obj.name=name+'_'+source.name
 return root

# 1. Pilar: a colisão original da célula C mede 40×40 cm.
ACTIVE='KIT_Coluna'
box('Coluna_rodape',(0,0,.055),(.40,.40,.11),M['cimento'],.004)
box('Coluna_azulejo',(0,0,.75),(.40,.40,1.28),M['tile'],.004)
box('Coluna_encontro',(0,0,1.405),(.414,.414,.03),M['tile'],.003)
box('Coluna_pintura',(0,0,2.325),(.40,.40,1.81),M['parede'],.004)
box('Coluna_capitel',(0,0,3.315),(.43,.43,.17),M['parede'],.005)

# 2. Viga/beiral de módulo 3 m, calha e telhas só na borda, como na foto.
ACTIVE='KIT_VigaBeiral'
open_x_ends(box('Viga_modulo',(0,0,.16),(3.0,.42,.32),M['parede'],.008))
open_x_ends(box('Beiral_pingadeira',(0,-.21,.31),(3.0,.74,.075),M['cimento'],.007))
open_x_ends(box('Calha_fundo',(0,-.58,.33),(3,.12,.04),M['aco'],.003))
open_x_ends(box('Calha_borda',(0,-.64,.383),(3,.025,.134),M['aco'],.003))
for i in range(20):
 o=profile('Telha_ondulada',[(-.075,0),(-.035,.025),(.035,.025),(.075,0),(.075,.018),(.035,.043),(-.035,.043),(-.075,.018)],.62,M['cimento']);o.location=(-1.425+i*.15,-.20,.35)
# Refletor preso à viga; não acrescenta OmniLight ao jogo.
box('Refletor_suporte',(0,-.23,.03),(.11,.11,.18),M['aco'])
o=box('Refletor_caixa',(0,-.32,.04),(.32,.18,.23),M['aco'],.018);o.rotation_euler.x=.23
o=box('Refletor_vidro',(0,-.416,.055),(.27,.012,.17),M['luz'],.003);o.rotation_euler.x=.23

# 3. Cadeira escolar brasileira, solta, verde, sem prancheta e sem pilha.
ACTIVE='KIT_Cadeira'
box('Cadeira_assento',(0,0,.448),(.43,.43,.045),M['verde'],.012)
for x in [-.177,.177]:
 rod('Cadeira_pe_frente',(x*1.12,-.185,.018),(x,-.15,.43),.018,M['ferro'])
 rod('Cadeira_pe_tras',(x*1.15,.20,.018),(x,.16,.43),.018,M['ferro'])
 rod('Cadeira_quadro',(x,-.17,.415),(x,.18,.415),.017,M['ferro'])
 rod('Cadeira_encosto_tubo',(x,.17,.40),(x,.205,.85),.017,M['ferro'])
 for yy in [-.185,.20]:cyl('Cadeira_ponteira',(x*1.12,yy,.018),.022,.036,M['ferro'],8)
rod('Cadeira_travessa',(-.177,.18,.28),(.177,.18,.28),.014,M['ferro'])
# Curva discreta e duas nervuras; não é uma caixa fazendo a cadeira inteira.
o=profile('Cadeira_encosto',[(-.205,.635),(-.215,.81),(-.17,.865),(.17,.865),(.215,.81),(.205,.635)],.034,M['verde']);o.location.y=.20
for xx in [-.145,.145]:cyl('Cadeira_rebite',(xx,.178,.71),.007,.012,M['cimento'],8).rotation_euler.x=math.pi/2

# 4. Mesa verde comprida: medidas do grupo % 4×2 m; cadeiras cabem no grupo.
ACTIVE='KIT_MesaCadeiras'
box('Mesa_tampo',(0,0,.758),(3.80,1.00,.044),M['tampo'],.018)
box('Mesa_borda',(0,0,.725),(3.84,1.04,.022),M['ferro'],.006)
for xx in [-1.48,1.48]:
 for yy in [-.36,.36]:box('Mesa_pe',(xx,yy,.36),(.045,.045,.72),M['ferro'],.004)
 rod('Mesa_travessa',(xx,-.37,.19),(xx,.37,.19),.018,M['ferro'])
rod('Mesa_longarina',(-1.48,0,.63),(1.48,0,.63),.022,M['ferro'])
box('Mesa_reparo_tampo',(-1.15,.16,.782),(.21,.18,.003),M['ferro'],.001)

# 5. Carrinho da referência arquitetônica, medidas 0,78×0,66 m.
ACTIVE='KIT_Carrinho'
for zz in [.19,.74]:
 box('Carrinho_bandeja',(0,0,zz),(.73,.56,.025),M['ferro'],.009)
 for yy in [-.28,.28]:box('Carrinho_borda',(0,yy,zz+.03),(.71,.02,.075),M['ferro'],.003)
 for xx in [-.365,.365]:box('Carrinho_borda',(xx,0,zz+.03),(.02,.56,.075),M['ferro'],.003)
for xx in [-.31,.31]:
 for yy in [-.23,.23]:
  rod('Carrinho_montante',(xx,yy,.13),(xx,yy,.75),.014,M['ferro'])
  o=cyl('Carrinho_roda',(xx,yy,.07),.068,.035,M['cimento'],12);o.rotation_euler.x=math.pi/2
for yy in [-.23,.23]:rod('Carrinho_puxador_perna',(-.31,yy,.74),(-.31,yy,1.03),.014,M['ferro'])
rod('Carrinho_puxador',(-.31,-.23,1.03),(-.31,.23,1.03),.014,M['ferro'])

# 6. Balcão 4 m com grade de enrolar parcialmente recolhida.
ACTIVE='KIT_PassaPrato'
box('PP_peitoril',(0,0,.485),(4,.20,.97),M['tile'],.003)
box('PP_balcao',(0,-.06,.985),(4.10,.52,.055),M['tile'],.01)
for xx in [-2.01,2.01]:box('PP_batente',(xx,0,1.63),(.09,.25,1.30),M['aco'],.005)
box('PP_verga',(0,0,2.775),(4.12,.20,.95),M['tile'],.004)
box('PP_faixa_externa',(0,-.112,2.79),(4.12,.025,.92),M['parede'],.003)
box('PP_caixa_enrolar',(0,-.06,2.34),(4.05,.25,.22),M['aco'],.009)
for k in range(7):box('PP_lamina',(0,-.078,2.24-k*.055),(3.96,.025,.049),M['aco'],.003)
box('PP_barra_inferior',(0,-.078,1.88),(3.98,.035,.035),M['aco'],.004)
for xx in [-1.25,1.25]:
 rod('PP_base_puxador',(xx,-.080,1.91),(xx,-.115,1.91),.012,M['aco'])
 rod('PP_puxador',(xx,-.103,1.91),(xx,-.16,1.85),.009,M['aco'])

# 7. Luminária tubular reaproveita a construção da salinha.
ACTIVE='KIT_Luminaria'
box('Luminaria_refletor',(0,0,0),(1.28,.32,.085),M['tile'],.014)
for yy in [-.09,.09]:rod('Luminaria_tubo',(-.55,yy,-.065),(.55,yy,-.065),.022,M['luz'],12)
for xx in [-.57,.57]:box('Luminaria_soquete',(xx,0,-.045),(.055,.27,.065),M['tile'],.004)
box('Luminaria_fixacao',(0,0,.085),(.18,.12,.12),M['aco'],.004)

# Sofá preservado em papel/escala; visual próprio substitui o Kenney.
ACTIVE='KIT_Sofa'
box('Sofa_base',(0,0,.24),(1.98,.84,.30),M['sofa'],.055)
box('Sofa_encosto',(0,.34,.64),(1.96,.20,.66),M['sofa'],.065)
for xx in [-.90,.90]:box('Sofa_braco',(xx,-.01,.48),(.20,.82,.39),M['sofa'],.055)
for xx in [-.53,0,.53]:box('Sofa_almofada',(xx,-.07,.43),(.50,.61,.16),M['sofa'],.035)
for xx in [-.79,.79]:
 for yy in [-.27,.27]:box('Sofa_pe',(xx,yy,.075),(.07,.07,.15),M['aco'],.004)

# Coleções KIT são fontes editáveis e os GLBs unitários reutilizáveis.
def export(path,obs):
 bpy.ops.object.select_all(action='DESELECT')
 for o in obs:o.hide_set(False);o.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_extras=True,export_cameras=False,export_lights=False)
for name in [n for n in COL if n.startswith('KIT_')]:
 export(OUT/(name.lower()+'.glb'),list(COL[name].objects))

# Composição derivada da grade real. Nenhum colisor é exportado.
ACTIVE='01_ARQUITETURA';GROUP=None
for r,row in enumerate(grid):
 for c,ch in enumerate(row):
  if 74<=c<=94 and 13<=r<=35 and ch=='C':
   x,y=gp(c,r);instance('KIT_Coluna',f'Coluna_{c}_{r}',(x,y,0))
for r in [16,19,22,25,28,31,34]:
 x,y=gp(77,r);instance('KIT_VigaBeiral',f'VigaBorda_{r}',(x,y,3.0),-math.pi/2)
ACTIVE='01_ARQUITETURA';GROUP=None
# Laje alinhada; cobertura só no salão, sem reescrever o andar superior.
box('Teto_laje',(12.21,-12.11,3.33),(18.32,20.98,.04),M['cimento'],0)
# Face de baixo em malha de 0,5 m com manchas de infiltração nas cores de
# vértice (SUPOSIÇÃO: não há foto do teto por dentro).
txs=np.linspace(3.05,21.37,37);tys=np.linspace(-22.60,-1.62,43);tv=[(float(x),float(y),3.25) for y in tys for x in txs];tf=[]
for j in range(len(tys)-1):
 for i in range(len(txs)-1):
  k=j*len(txs)+i;tf.append((k,k+len(txs),k+1+len(txs),k+1))
tme=bpy.data.meshes.new('Teto_malha');tme.from_pydata(tv,[],tf);tme.update();teto=adopt(bpy.data.objects.new('Teto_cal_manchado',tme),'Teto_cal_manchado',M['teto']);uv(teto,scale=2)
rng_t=np.random.default_rng(1311);manchas=[(rng_t.uniform(4,20),rng_t.uniform(-21,-3),rng_t.uniform(.7,1.9),rng_t.uniform(.10,.24)) for _ in range(11)]+[(3.4,-9.0,2.2,.26),(3.6,-17.5,1.8,.22),(20.6,-20.5,1.6,.24)]
tca=tme.color_attributes['Color']
for poly in tme.polygons:
 for li in poly.loop_indices:
  v=tme.vertices[tme.loops[li].vertex_index].co;s=1.0
  for mx,my,mr,mf in manchas:s-=mf*math.exp(-((v.x-mx)**2+(v.y-my)**2)/(mr*mr))
  s=max(.58,s);tca.data[li].color=(s,s*.985,s*.93,1)
for r in [16,22,28,34]:
 x,y=gp(86,r);box(f'Viga_transversal_{r}',(12.20,y,3.095),(18.30,.24,.31),M['parede'],.008)
for c in [80,83,86,89,92]:box('Nervura_longitudinal',(c-74,-12.0,3.19),(.14,20.7,.12),M['teto'],.006)
for r in [19,25,31]:box('Nervura_transversal',(12.20,-(r+.5-13),3.19),(18.30,.14,.12),M['teto'],.006)
# Eletroduto aparente ligando as luminárias (coluna 86/88 e ramal leste).
lamps=[(c,r) for r,row in enumerate(grid) for c,ch in enumerate(row) if ch=='L' and 77<=c<=94 and 15<=r<=34]
for c,r in lamps:
 if r in [19,25,31]:continue   # luminária presa na própria nervura
 x,y=gp(c,r);rod('Eletroduto_descida',(x,y,3.19),(x,y,3.244),.012,M['ferro'],6)
 rod('Eletroduto_ramal',(x+.05,y,3.232),(21.36,y,3.232),.011,M['ferro'],6)
 box('Eletroduto_caixa',(x,y,3.222),(.10,.10,.05),M['ferro'],.004)
rod('Eletroduto_tronco',(21.355,-21.5,3.232),(21.355,-3.0,3.232),.014,M['ferro'],6)
# Ventiladores de teto parados (SUPOSIÇÃO: comuns em refeitório escolar do
# Ceará; sem foto). Longe das luminárias, sobre os corredores entre mesas.
for i,(c,r,ang) in enumerate([(84,26,.4),(91,29,1.3),(88,20,2.1),(79,20,.9)]):
 x,y=gp(c,r);rod(f'Ventilador_{i}_haste',(x,y,2.93),(x,y,3.21),.014,M['ferro'],8);cyl(f'Ventilador_{i}_motor',(x,y,2.90),.105,.11,M['pa'],12);cyl(f'Ventilador_{i}_canopla',(x,y,3.222),.06,.05,M['pa'],10)
 for k in range(3):
  a2=ang+k*math.tau/3;o=box(f'Ventilador_{i}_pa',(x+math.cos(a2)*.37,y+math.sin(a2)*.37,2.885),(.62,.13,.012),M['pa'],.004);o.rotation_euler=(.10,0,a2)
# Piso em grade de vértices, com oclusão/sujeira de contato assada em cores.
xs=np.linspace(3.05,21.38,39);ys=np.linspace(-22.601,-1.62,44);verts=[(float(x),float(y),.003) for y in ys for x in xs];faces=[]
for j in range(len(ys)-1):
 for i in range(len(xs)-1):
  k=j*len(xs)+i;faces.append((k,k+1,k+1+len(xs),k+len(xs)))
me=bpy.data.meshes.new('Piso_malha_AO');me.from_pydata(verts,[],faces);me.update();floor=adopt(bpy.data.objects.new('Piso_granilite_AO',me),'Piso_granilite_AO',M['cimento']);uv(floor,scale=1)
ca=me.color_attributes['Color']
for poly in me.polygons:
 for li in poly.loop_indices:
  v=me.vertices[me.loops[li].vertex_index].co;c=v.x+74;r=13-v.y
  shade=.97
  for row in [21,24,27,30]:
   for col in [80,87]:
    dx=max(col-c,0,c-(col+4));dy=max(row-r,0,r-(row+2));dist=math.hypot(dx,dy)
    shade=min(shade,.69+.28*min(1,dist/.75))
  for row in [16,19,22,25,28,31,34]:
   for col in [77,92]:shade=min(shade,.66+.31*min(1,math.hypot(c-(col+.5),r-(row+.5))/.8))
  # Bolsão discreto perto do posto 6, continuidade com a sombra das mesas.
  shade-=.09*math.exp(-((c-88.5)**2/5+(r-32.0)**2/1.3))
  ca.data[li].color=(shade,shade,shade,1)
# Juntas de dilatação finas, não uma grade de azulejos gigantes.
for c in [80,86,92]:box('Piso_junta',(c-74,-12.0,.0045),(.004,20.7,.003),M['aco'],0)
for r in [20,27,34]:box('Piso_junta',(12.2,-(r-13),.0045),(18.3,.004,.003),M['aco'],0)

# Parede norte compartilhada: somente acabamento voltado ao salão.
for c in range(77,95):
 ch=grid[14][c];x,y=gp(c,14)
 if ch=='#':
  box('Norte_azulejo',(x,y-.111,.70),(1.0,.022,1.4),M['tile'],.002)
  box('Norte_verde',(x,y-.111,2.325),(1.0,.022,1.85),M['parede'],.002)
  box('Norte_rodape',(x,y-.13,.06),(1.0,.04,.12),M['cimento'],.002)
 elif ch=='W':
  box('Norte_peitoril',(x,y-.111,.5),(1.0,.022,1),M['tile'],.002)
  box('Norte_verga',(x,y-.111,2.675),(1.0,.022,1.15),M['parede'],.002)
 elif ch=='D':box('Norte_verga_porta',(x,y-.111,2.775),(1.0,.022,.95),M['parede'],.002)
# Leste: faces internas das salas vizinhas, portas funcionais intactas.
for r in range(15,35):
 ch=grid[r][95];x=21.39;y=-(r+.5-13)
 if ch=='#':
  box('Leste_azulejo',(x,y,.70),(.022,1.0,1.4),M['tile'],.002)
  box('Leste_verde',(x,y,2.325),(.022,1.0,1.85),M['parede'],.002)
  box('Leste_rodape',(x-.018,y,.06),(.04,1.0,.12),M['cimento'],.002)
 elif ch=='D':box('Leste_verga',(x,y,2.775),(.022,1.0,.95),M['parede'],.002)
for r in [16,20,25,31]:
 if grid[r][95]!='D':continue
 y=-(r+1-13)
 for sign in [-1,1]:box('Leste_guarnicao',(21.34,y+sign*.815,1.15),(.10,.06,2.30),M['aco'],.004)
 box('Leste_guarnicao_cima',(21.34,y,2.30),(.10,1.69,.06),M['aco'],.004)
# Parede norte da cozinha, lado interno preserva o azulejo branco.
for c in range(81,95):
 ch=grid[35][c];x,y=gp(c,35)
 if ch=='#':
  width=.60 if c==81 else 1.0; xx=x+.2 if c==81 else x
  box('Cozinha_parede_norte',(xx,y,1.625),(width,.20,3.25),M['tile'],.002)
  box('Cozinha_pintura_salao',(xx,y+.112,2.325),(width,.022,1.85),M['parede'],.002)
 elif ch=='D':box('Cozinha_verga_porta',(x,y,2.775),(1,.20,.95),M['tile'],.002)
box('Cozinha_fecho_leste',(21.20,-22.5,1.625),(.40,.20,3.25),M['tile'],.002)
box('Cozinha_fecho_leste_verde',(21.20,-22.388,2.325),(.40,.022,1.85),M['parede'],.002)
instance('KIT_PassaPrato','PassaPrato',(85-74,-(35.5-13),0),math.pi)
# Batente da cozinha, sem invadir o vão livre de 1.56 m.
ACTIVE='01_ARQUITETURA';GROUP=None
for xx in [89-74-.815,89-74+.815]:box('Cozinha_guarnicao',(xx,-22.36,1.15),(.06,.10,2.30),M['aco'],.004)
box('Cozinha_guarnicao_cima',(15,-22.36,2.30),(1.69,.10,.06),M['aco'],.004)
# Plataforma: desenha somente faces expostas da união de células _, inclusive
# suporte do sofá, sem os cubos individuais sobrepostos do protótipo.
stage={(c,r) for r in range(13,36) for c in range(74,95) if grid[r][c]=='_' or (84<=c<86 and r==16 and grid[r][c]=='%')}
vs=[];fs=[]
def face(coords):
 k=len(vs);vs.extend(coords);fs.append(tuple(range(k,k+len(coords))))
for c,r in stage:
 x0=c-74;x1=x0+1;y0=-(r-13);y1=y0-1
 face([(x0,y1,1.4),(x1,y1,1.4),(x1,y0,1.4),(x0,y0,1.4)])
 for dc,dr,coords in [(1,0,[(x1,y1,0),(x1,y0,0),(x1,y0,1.4),(x1,y1,1.4)]),(-1,0,[(x0,y0,0),(x0,y1,0),(x0,y1,1.4),(x0,y0,1.4)]),(0,1,[(x0,y1,0),(x1,y1,0),(x1,y1,1.4),(x0,y1,1.4)]),(0,-1,[(x1,y0,0),(x0,y0,0),(x0,y0,1.4),(x1,y0,1.4)])]:
  if (c+dc,r+dr) not in stage:face(coords)
me=bpy.data.meshes.new('Palco_superficie');me.from_pydata(vs,[],fs);me.update();ob=adopt(bpy.data.objects.new('Palco_base',me),'Palco_base',M['cimento']);bm=bmesh.new();bm.from_mesh(me);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free();uv(ob)
box('Palco_frente_verde',(11,-5.018,.66),(10.0,.025,1.22),M['parede'],.004)
box('Palco_borda_frontal',(11,-5.025,1.405),(10.04,.10,.04),M['tile'],.004)
for xx,sg in [(16.012,1),(5.988,-1)]:
 box('Palco_lateral_azulejo',(xx,-4.0,.70),(.025,2.0,1.16),M['tile'],.003)
 box('Palco_lateral_rodape',(xx+sg*.008,-4.0,.06),(.04,2.012,.12),M['cimento'],.002)
 box('Palco_borda_lateral',(xx+sg*.012,-4.0,1.405),(.10,2.04,.04),M['tile'],.004)
for k in range(5):
 h=1.4*(k+1)/6;xx=80+k+.5-74
 box('Palco_degrau_traseiro',(xx,-2.5,h/2),(1,1,h),M['cimento'],.002)
 box('Palco_faixa_degrau',(xx-.49,-2.5,h+.004),(.02,.98,.008),M['tile'],.001)
# Corpo das duas luminárias L; luzes existentes continuam no jogo.
for c,r in lamps:
 x,y=gp(c,r);instance('KIT_Luminaria',f'Luminaria_{c}_{r}',(x,y,3.10))

# Mobiliário: duas fileiras no ritmo anterior. A disposição das cadeiras é
# deliberada, com lugares vazios e algumas fora de esquadro, dentro dos %.
table_rects=[(c,r,4,2) for r in [21,24,27,30] for c in [80,87]]
chair_places=[(-1.35,-.70),(-.45,-.70),(.45,-.70),(1.35,-.70),(-1.35,.70),(-.45,.70),(.45,.70),(1.35,.70)]
missing=[{1,6},{3,4,6},{0,7},{2,5},{0,3,7},{1,4},{2,6,7},{0,5}]
for i,(c,r,w,d) in enumerate(table_rects):
 center=(c+w/2-74,-(r+d/2-13),0)
 group=instance('KIT_MesaCadeiras',f'Mesa_{i}',center,collection='02_MOBILIARIO')
 for j,(xx,yy) in enumerate(chair_places):
  if j in missing[i]:continue
  chair=instance('KIT_Cadeira',f'Mesa_{i}_Cadeira_{j}',(center[0]+xx,center[1]+yy,0),math.pi if yy<0 else 0,collection='02_MOBILIARIO')
  chair.parent=group;chair.location=(xx,yy+(.035 if (i,j) in [(1,0),(4,2),(6,4)] else 0),0)
  chair.rotation_euler.z+=math.radians([0,-3,2,0,4,-2,1,0][(i+j)%8])
x,y=gp(81,33);instance('KIT_Carrinho','Carrinho',(x,y,0),math.radians(-4),collection='02_MOBILIARIO')
# Sofá separado, ligado à mesma âncora e interação do capítulo.
instance('KIT_Sofa','Sofa_palco',(11,-3.5,1.4),collection='03_SOFA')

# Cada coleção unitária é mantida oculta para não duplicar a composição.
for n in [n for n in COL if n.startswith('KIT_')]:
 for o in COL[n].objects:o.hide_render=True;o.hide_set(True)
for name in ['01_ARQUITETURA','02_MOBILIARIO','03_SOFA']:
 export(OUT/({'01_ARQUITETURA':'refeitorio_arquitetura.glb','02_MOBILIARIO':'refeitorio_mobiliario.glb','03_SOFA':'refeitorio_sofa_revisao.glb'}[name]),list(COL[name].all_objects))

scene=bpy.context.scene;scene.unit_settings.system='METRIC';scene.unit_settings.scale_length=1
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_x=1120;scene.render.resolution_y=760;scene.render.resolution_percentage=100
scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.62,.65,.68,1);scene.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.40
scene.view_settings.view_transform='AgX'
ACTIVE='04_REVISAO';GROUP=None
def light(name,pos,power,size,target):
 d=bpy.data.lights.new(name,'AREA');d.energy=power;d.shape='DISK';d.size=size;o=bpy.data.objects.new(name,d);COL[ACTIVE].objects.link(o);o.location=pos;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
for i,(xx,yy) in enumerate([(6,-6),(17,-6),(6,-17),(17,-17)]):light(f'Revisao_neutra_{i}',(xx,yy,2.6),900,5,(xx,yy,0))
light('Revisao_patio',(1,-10,5),1800,9,(12,-10,1))
views=[('01_geral',(21.0,-5.8,2.1),(10.5,-15,1.1),24),('02_da_salinha',(21.2,-4,1.6),(12,-15,1.2),22),('03_borda_patio',(-5,-11,1.6),(16,-12,1.8),24),('04_passa_prato',(6.5,-21.5,1.6),(13,-22.5,1.65),28),('05_palco',(12,-13,1.6),(11,-3.5,1.6),27),('06_superior',(12,-12,30),(12,-12,0),30)]
for name,pos,target,lens in views:
 d=bpy.data.cameras.new(name);o=bpy.data.objects.new(name,d);COL[ACTIVE].objects.link(o);o.location=pos;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler();d.lens=lens
 if name=='06_superior':d.type='ORTHO';d.ortho_scale=33
scene.camera=bpy.data.objects['01_geral'];bpy.ops.object.select_all(action='DESELECT');bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'gaviao_refeitorio.blend'))
manifest={'blender':bpy.app.version_string,'origin_godot':[21,0,-23],'palette':'verde e branco; informacao atual de Felipe prevalece sobre foto historica','table_rects':table_rects,'chair_instances':sum(8-len(v) for v in missing),'columns':[(c,r) for r,row in enumerate(grid) for c,ch in enumerate(row) if ch=='C' and 74<=c<=94 and 13<=r<=35],'collision_exported':False}
(OUT/'manifesto.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False),encoding='utf-8')
if a.render:
 # Um processo por vista e a ausência de alterações desnecessárias de
 # visibilidade evitam a falha de acesso observada neste Blender/Windows.
 for name,pos,target,lens in views:
  subprocess.run([bpy.app.binary_path,'-b',str(OUT/'gaviao_refeitorio.blend'),'--python',str(Path(__file__).with_name('refeitorio_render.py')),'--','--out',str(OUT),'--view',name],check=True)
print('REFEITORIO_BUILD_OK',json.dumps(manifest,ensure_ascii=False))
