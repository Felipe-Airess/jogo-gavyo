"""GAVIÃO: depósito esportivo, metros; Blender 4.5 LTS, sem assets externos.
Execute blender -b --python build_deposito.py -- --out DIRETORIO [--render].
Eixos de autoria: X leste, Y norte (=-Z Godot), Z cima. Origem mundo (45,0,-19).
"""
import bpy, math, random, json, sys, argparse
from pathlib import Path
from mathutils import Vector

ap=argparse.ArgumentParser(); ap.add_argument('--out',required=True); ap.add_argument('--render',action='store_true'); ap.add_argument('--locker-source')
args=ap.parse_args(sys.argv[sys.argv.index('--')+1:]); OUT=Path(args.out).resolve(); OUT.mkdir(parents=True,exist_ok=True)
random.seed(1138)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
for c in list(bpy.data.collections):
 if c.name!='Collection': bpy.data.collections.remove(c)
base=bpy.data.collections.get('Collection'); base.name='00_ESTRUTURA_BASE_REFERENCIA'
COL={'00_ESTRUTURA_BASE_REFERENCIA':base}
for name in ['01_ARQUITETURA','02_MOBILIARIO','03_EQUIPAMENTOS','04_PORTA_MOVEL','05_REVISAO']:
 c=bpy.data.collections.new(name); bpy.context.scene.collection.children.link(c); COL[name]=c
ACTIVE='01_ARQUITETURA'
def link(obj,name,mat=None):
 obj.name=name
 for c in list(obj.users_collection): c.objects.unlink(obj)
 COL[ACTIVE].objects.link(obj)
 if mat: obj.data.materials.append(mat)
 return obj
def material(name,color,rough=.8,metal=0):
 m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.use_nodes=True
 bs=m.node_tree.nodes.get('Principled BSDF'); bs.inputs['Base Color'].default_value=(*color,1); bs.inputs['Roughness'].default_value=rough; bs.inputs['Metallic'].default_value=metal
 return m
def textured(name,color,kind,n=256):
 m=material(name,color); img=bpy.data.images.new(name+'_256',width=n,height=n)
 px=[]
 for y in range(n):
  for x in range(n):
   noise=random.uniform(-.025,.025); cc=[max(0,min(1,v+noise)) for v in color]
   if kind=='granilite':
    p=random.random()
    if p<.105: cc=[v*random.uniform(.48,.68) for v in color]
    elif p>.91: cc=[min(1,v+.19) for v in color]
   elif kind=='wood':
    f=.04*math.sin(x*.27+math.sin(y*.035)*1.5)+.012*math.sin(x*1.6)
    cc=[max(.01,v+f) for v in cc]
   elif kind=='plaster':
    f=.018*math.sin(x*.04)*math.cos(y*.035)
    cc=[max(.01,v+f) for v in cc]
   px.extend((*cc,1))
 img.pixels.foreach_set(px); img.pack()
 bs=m.node_tree.nodes.get('Principled BSDF'); tx=m.node_tree.nodes.new('ShaderNodeTexImage'); tx.image=img; tx.interpolation='Closest'; tx.extension='REPEAT'
 m.node_tree.links.new(tx.outputs['Color'],bs.inputs['Base Color'])
 return m
M={
 'reboco':textured('Reboco_cal_quente',(.72,.69,.61),'plaster'),
 'verde':textured('Pintura_verde_escola_gasta',(.23,.34,.28),'plaster'),
 'piso':textured('Granilite_cinza_agregado',(.43,.435,.41),'granilite'),
 'madeira':textured('Banco_madeira_envernizada',(.31,.16,.075),'wood'),
 'metal':material('Aco_cinza_esverdeado',(.26,.32,.29),.62,.28),
 'aresta':material('Metal_desgastado',(.36,.37,.33),.68,.35),
 'escuro':material('Borracha_e_fendas',(.045,.052,.046)),
 'rodape':material('Rodape_cimento',(.19,.21,.19)),
 'teto':textured('Teto_cal_sujo',(.62,.61,.56),'plaster'),
 'papel':material('Papel_amarelado',(.75,.71,.57)),
 'tinta':material('Tinta_grafite',(.12,.16,.13)),
 'laranja':material('Cone_laranja_fosco',(.66,.19,.055)),
 'branco':material('Faixa_branca_envelhecida',(.79,.77,.67)),
 'bola':material('Couro_bola_ocre',(.51,.25,.065)),
 'azul':material('Vinil_azul_desbotado',(.075,.19,.29)),
 'vermelho':material('Vinil_vermelho_desbotado',(.37,.075,.055)),
 'caixa':textured('Papelao_pardo',(.42,.30,.17),'plaster'),
 'fita':material('Fita_adesiva_velha',(.51,.41,.26)),
 'rede':material('Corda_algodao',(.58,.56,.43)),
 'ferrugem':material('Oxidacao_discreta',(.24,.12,.055)),
 'luz':material('Difusor_fluorescente',(.91,.91,.80)),
}
bs=M['luz'].node_tree.nodes.get('Principled BSDF'); bs.inputs['Emission Color'].default_value=(.85,.90,.77,1); bs.inputs['Emission Strength'].default_value=.65
def uv_meters(o):
 if o.type!='MESH': return
 uv=o.data.uv_layers.active or o.data.uv_layers.new()
 for p in o.data.polygons:
  axis=max(range(3),key=lambda a:abs(p.normal[a])); axes=[i for i in range(3) if i!=axis]
  for li in p.loop_indices:
   v=o.data.vertices[o.data.loops[li].vertex_index].co
   uv.data[li].uv=(v[axes[0]],v[axes[1]])
def box(name,pos,size,mat,bevel=.006):
 bpy.ops.mesh.primitive_cube_add(size=1,location=pos); o=link(bpy.context.object,name,mat); o.dimensions=size
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); uv_meters(o)
 if bevel:
  b=o.modifiers.new('Arestas_com_luz','BEVEL'); b.width=bevel; b.segments=1
  b=o.modifiers.new('Normais','WEIGHTED_NORMAL'); b.keep_sharp=True; b.weight=40
 return o
def cylinder(name,pos,r,depth,mat,vertices=12,r2=None):
 bpy.ops.mesh.primitive_cone_add(vertices=vertices,radius1=r,radius2=r if r2 is None else r2,depth=depth,location=pos)
 o=link(bpy.context.object,name,mat); uv_meters(o); return o
def rod(name,a,b,r,mat,vertices=8):
 a,b=Vector(a),Vector(b); o=cylinder(name,(a+b)*.5,r,(b-a).length,mat,vertices); o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler(); return o
def line(name,pts,r,mat):
 cu=bpy.data.curves.new(name,'CURVE'); cu.dimensions='3D'; cu.resolution_u=1; cu.bevel_depth=r; cu.bevel_resolution=0
 sp=cu.splines.new('POLY'); sp.points.add(len(pts)-1)
 for p,co in zip(sp.points,pts): p.co=(*co,1)
 o=bpy.data.objects.new(name,cu); COL[ACTIVE].objects.link(o); o.data.materials.append(mat)
 bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.convert(target='MESH'); o.select_set(False); return o
def text(name,body,pos,size,mat,rot=(math.pi/2,0,0)):
 cu=bpy.data.curves.new(name,'FONT'); cu.body=body; cu.size=size; cu.extrude=.0003; cu.space_character=1.12; cu.align_x='CENTER'
 o=bpy.data.objects.new(name,cu); COL[ACTIVE].objects.link(o); o.location=pos; o.rotation_euler=rot; cu.materials.append(mat)
 bpy.context.view_layer.objects.active=o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.convert(target='MESH'); o.select_set(False); return o

# Estrutura de 20 cm da planta, editável no .blend. No jogo continua sendo a
# estrutura original; exportar só o acabamento evita duplicar a parede.
ACTIVE='00_ESTRUTURA_BASE_REFERENCIA'
for name,pos,size in [('Norte',(0,2.5,1.7),(5.2,.2,3.4)),('Sul',(0,-2.5,1.7),(5.2,.2,3.4)),('Leste',(2.5,0,1.7),(.2,5.0,3.4)),('OesteN',(-2.5,1.64,1.7),(.2,1.72,3.4)),('OesteS',(-2.5,-1.64,1.7),(.2,1.72,3.4)),('Verga',(-2.5,0,2.85),(.2,1.56,1.1))]:
 box('Base_'+name,pos,size,M['reboco'],0)
ACTIVE='01_ARQUITETURA'
# Paredes internas com espessura, barrado, junta, rodapé e cornija.
# As faces externas originais continuam no jogo; estas peles fecham o interior.
segments=[('N',(0,2.39),4.80,0),('S',(0,-2.39),4.80,0),('E',(2.39,0),4.80,math.pi/2),('Wn',(-2.39,1.59),1.62,math.pi/2),('Ws',(-2.39,-1.59),1.62,math.pi/2)]
for name,(x,y),length,angle in segments:
 for suffix,z,h,depth,mat in [('Pintura',.61,1.22,.020,M['verde']),('Reboco',2.285,2.13,.020,M['reboco']),('Rodape',.065,.13,.045,M['rodape']),('Arremate',1.235,.032,.034,M['aresta']),('Cornija',3.18,.09,.095,M['teto'])]:
  o=box(name+'_'+suffix,(x,y,z),(length,depth,h),mat,.003); o.rotation_euler.z=angle
# Verga real 2.3 m, sem mudar o vão 1.56 m.
box('Oeste_verga',(-2.39,0,2.825),(.02,1.56,1.05),M['reboco'])
for yy in [-.8125,.8125]:
 box('Batente_lateral',(-2.365,yy,1.15),(.11,.065,2.30),M['metal'],.008)
 box('Guarnicao_interna',(-2.335,yy*1.035,1.17),(.055,.055,2.34),M['verde'])
box('Batente_verga',(-2.365,0,2.30),(.11,1.67,.07),M['metal'])
box('Soleira_granilite',(-2.41,0,.007),(.20,1.56,.014),M['rodape'],.002)
box('Piso_espessura',(0,0,-.073),(4.8,4.8,.146),M['piso'],0)
for xx in [-1.20,1.20]: box('Junta_latão_piso',(xx,0,.0018),(.004,4.8,.003),M['aresta'],0)
box('Junta_transversal_piso',(0,.82,.0018),(4.8,.004,.003),M['aresta'],0)
box('Teto_laje',(0,0,3.30),(4.8,4.8,.10),M['teto'],.003)
for yy in [-1.7,1.7]: box('Nervura_teto',(0,yy,3.205),(4.72,.13,.09),M['teto'],.009)
# Instalação elétrica aparente, fixações e luminária fluorescente dupla.
rod('Eletroduto_teto',(-2.32,.5,3.19),(0,.5,3.19),.012,M['aresta'])
rod('Eletroduto_descida',(-2.355,.98,2.25),(-2.355,.98,3.19),.011,M['aresta'])
box('Caixa_eletrica',(-2.34,.98,2.28),(.07,.10,.13),M['metal'])
box('Luminaria_refletor',(0,.5,3.12),(1.28,.32,.085),M['branco'],.015)
for yy in [.41,.59]: cylinder_obj=rod('Tubo_fluorescente',(-.55,yy,3.055),(.55,yy,3.055),.022,M['luz'],12)
for xx in [-.57,.57]: box('Soquete',(xx,.5,3.06),(.055,.27,.065),M['branco'])
# Ventilação passiva interna sem abrir um novo portal na planta.
box('Grelha_ventilacao_moldura',(2.355,.65,2.72),(.07,.70,.34),M['aresta'])
box('Grelha_fundo',(2.31,.65,2.72),(.012,.61,.25),M['escuro'],0)
for z in [2.62,2.67,2.72,2.77,2.82]:
 o=box('Grelha_aleta',(2.29,.65,z),(.04,.60,.018),M['metal'],.001); o.rotation_euler.y=.28
# Gola do duto jogável existente: a grade fica 52 cm à frente da parede.
# A posição original da grade e o acesso rastejando não mudam.
for xx in [-.565,.565]: box('Duto_baixo_lateral',(xx,-2.14,.45),(.035,.52,.76),M['metal'])
box('Duto_baixo_tampa',(0,-2.14,.835),(1.165,.52,.035),M['metal'])
box('Duto_baixo_base',(0,-2.14,.065),(1.165,.52,.035),M['rodape'])
# Desgaste localizado em pontos de contato, sem ruído espalhado uniformemente.
for xx,yy,zz,sx,sz in [(-1.8,2.375,.63,.32,.018),(-.5,2.375,1.0,.12,.012),(1.2,-2.375,.44,.24,.016),(.85,-2.375,.47,.18,.01)]:
 box('Marca_de_uso',(xx,yy,zz),(sx,.001,sz),M['rodape'],0)

# Sujeira localizada (11/11): infiltração no teto, ferrugem da grelha,
# soleira encardida e mãos perto da maçaneta. Placas finas, sem colisão.
M['mancha']=material('Infiltracao_amarelada',(.46,.40,.27))
M['encardido']=material('Encardido_de_uso',(.30,.30,.26))
for nome,pos,size in [('Infiltracao_teto',(1.75,1.70,3.247),(.95,.70,.002)),('Infiltracao_teto_borda',(1.90,1.95,3.246),(.55,.40,.002)),
  ('Infiltracao_parede',(2.368,1.75,2.95),(.001,.80,.36))]:
 box(nome,pos,size,M['mancha'],0)
M['escorrido']=material('Escorrido_de_ferrugem',(.30,.22,.15))
for dy,h,w in [(-.21,.30,.010),(-.04,.18,.007),(.17,.38,.012),(.26,.12,.006)]:
 box('Ferrugem_escorrida',(2.369,.65+dy,2.55-h/2),(.001,w,h),M['escorrido'],0)
box('Soleira_encardida',(-2.25,0,.0025),(.42,1.40,.002),M['encardido'],0)
for dy,dz in [(-.55,1.08),(-.62,1.18),(-.49,1.02)]:
 box('Marca_de_mao',(-2.368,dy,dz),(.001,.10,.07),M['encardido'],0)
box('Rodape_lascado',(-1.0,-2.36,.07),(.30,.002,.06),M['ferrugem'],0)

ACTIVE='02_MOBILIARIO'
def shelf(prefix,x,y,w=1.8):
 d=.53; h=1.94
 for xx in [x-w/2+.025,x+w/2-.025]:
  for yy in [y-d/2+.025,y+d/2-.025]:
   box(prefix+'_montante',(xx,yy,h/2),(.035,.035,h),M['metal'],.003)
   box(prefix+'_sapata',(xx,yy,.025),(.065,.065,.05),M['escuro'])
   for z in [.22,.56,.90,1.24,1.58,1.88]:
    box(prefix+'_furo',(xx,yy-.019,z),(.009,.002,.018),M['escuro'],0)
 for z in [.18,.72,1.26,1.80]:
  box(prefix+'_prateleira',(x,y,z),(w,d,.027),M['metal'],.004)
  box(prefix+'_borda_dobrada',(x,y-d/2,z-.024),(w,.018,.07),M['metal'],.002)
 rod(prefix+'_contravento',(x-w/2,y+d/2,.30),(x+w/2,y+d/2,1.72),.009,M['aresta'])
 rod(prefix+'_contravento',(x+w/2,y+d/2,.30),(x-w/2,y+d/2,1.72),.009,M['aresta'])
 return [x,y,w,d]
shelf('Estante_bolas',-.65,2.025,2.20)
# Estante menor leste/sul: posição fora da área inicial de movimentação.
group_before=set(bpy.data.objects)
shelf('Estante_treino',0,0,1.56)
for o in set(bpy.data.objects)-group_before:
 xx,yy,zz=o.location; o.location=(2.025+yy,-.95-xx,zz); o.rotation_euler.z-=math.pi/2
# Banco de tábuas com perfil de aço, pés e travessas.
for yy in [-2.05,-2.23]: box('Banco_tabua',(-1.45,yy,.455),(1.45,.16,.065),M['madeira'],.014)
for xx in [-2.0,-.9]:
 for yy in [-2.0,-2.26]: box('Banco_pe',(xx,yy,.215),(.04,.04,.43),M['metal'])
 rod('Banco_travessa',(xx,-2.29,.395),(xx,-1.98,.395),.02,M['metal'])
rod('Banco_amarração',(-2.0,-2.14,.19),(-.9,-2.14,.19),.014,M['aresta'])
# Painel de cortiça e inventário preso por tachinhas; texto funcional.
box('Quadro_moldura',(-.65,2.345,2.38),(1.28,.055,.55),M['madeira'])
box('Quadro_cortica',(-.65,2.307,2.38),(1.20,.025,.47),M['caixa'])
box('Inventario_papel',(-.65,2.287,2.38),(.45,.005,.36),M['papel'],0)
text('Titulo_inventario','ED. FISICA',(-.65,2.279,2.49),.047,M['tinta'])
for z in [2.43,2.39,2.35,2.31]: box('Linhas_inventario',(-.66,2.278,z),(.30,.002,.003),M['tinta'],0)
for xx in [-.84,-.46]: cylinder('Tachinha',(xx,2.279,2.53),.009,.008,M['vermelho'],8).rotation_euler.x=math.pi/2
# Ganchos com coletes de treino, bainhas e dobras assimétricas.
for i,xx in enumerate([.65,1.03]):
 rod('Gancho_haste',(xx,-2.34,1.56),(xx,-2.22,1.56),.009,M['aresta'])
 rod('Gancho_ponta',(xx,-2.22,1.56),(xx,-2.22,1.61),.009,M['aresta'])
 verts=[(-.18,0,0),(.18,0,0),(.20,0,.35),(.105,0,.45),(.055,0,.39),(-.055,0,.39),(-.105,0,.45),(-.20,0,.35)]
 verts=[(x+xx,-2.285+(.024 if j%2 else 0),z+1.06) for j,(x,y,z) in enumerate(verts)]
 me=bpy.data.meshes.new('Colete_recorte'); me.from_pydata(verts,[],[list(range(8))]); o=bpy.data.objects.new('Colete_treino',me); COL[ACTIVE].objects.link(o); o.data.materials.append(M['azul'] if i else M['vermelho'])
 sol=o.modifiers.new('Tecido_espessura','SOLIDIFY'); sol.thickness=.008
 line('Colete_costura',[(xx-.17,-2.315,1.09),(xx+.17,-2.315,1.09)],.003,M['branco'])

ACTIVE='03_EQUIPAMENTOS'
def ball(name,pos,r=.115,kind='basket'):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=r,location=pos); o=link(bpy.context.object,name,M['bola'] if kind=='basket' else M['branco']); uv_meters(o)
 if kind=='basket':
  for axis in range(3):
   pts=[]
   for k in range(49):
    a=k*math.tau/48; v=[0,0,0]; v[(axis+1)%3]=math.sin(a)*(r+.001); v[(axis+2)%3]=math.cos(a)*(r+.001); pts.append(tuple(pos[j]+v[j] for j in range(3)))
   line(name+'_costura',pts,.0021,M['escuro'])
 else:
  # Gomos hexagonais reais projetados sobre esfera, em seis orientações.
  for axis in range(3):
   for sign in [-1,1]:
    center=Vector([sign*(r+.001) if j==axis else 0 for j in range(3)]); vs=[]
    for k in range(5):
     v=center.copy(); v[(axis+1)%3]=math.cos(k*math.tau/5)*r*.40; v[(axis+2)%3]=math.sin(k*math.tau/5)*r*.40; v.normalize(); vs.append(tuple(Vector(pos)+v*(r+.0018)))
    me=bpy.data.meshes.new('Gomo'); me.from_pydata(vs,[],[list(range(5))]); ob=bpy.data.objects.new(name+'_gomo',me); COL[ACTIVE].objects.link(ob); me.materials.append(M['escuro'])
 return o
# Desgaste e bagunça (11/11): bolas fora de fila, uma largada na prateleira de baixo.
for x,y,z,k in [(-1.42,1.96,.86,'futebol'),(-1.13,2.05,.86,'futebol'),(-.83,1.97,.86,'basket'),(-.24,2.04,1.40,'futebol'),(.20,1.99,.31,'basket')]: ball('Bola_'+k,(x,y,z),kind=k)
# Cordão baixo impede as bolas de rolarem da prateleira.
rod('Contencao_bolas',(-1.69,1.78,.80),(.39,1.78,.80),.007,M['aresta'])
def girar_grupo(antes,ang,pivo):
 from mathutils import Matrix
 R=Matrix.Rotation(ang,4,'Z'); pv=Vector(pivo)
 for o in set(bpy.data.objects)-antes:
  o.location=pv+(R@(o.location-pv)); o.rotation_euler.z+=ang
def carton_torto(name,pos,size,ang,etiqueta=None):
 antes=set(bpy.data.objects); carton(name,pos,size)
 if etiqueta: text(*etiqueta)
 girar_grupo(antes,ang,(pos[0],pos[1],0))
def carton(name,pos,size):
 x,y,z=pos; w,d,h=size
 o=box(name,(x,y,z+h/2),(w,d,h),M['caixa'],.009)
 box(name+'_tampa',(x,y,z+h+.003),(w+.008,d+.008,.013),M['caixa'],.002)
 box(name+'_fita',(x,y,z+h+.011),(.065,d+.012,.003),M['fita'],0)
 box(name+'_etiqueta',(x,y-d/2-.002,z+h*.52),(w*.50,.003,h*.32),M['papel'],0)
 return o
carton_torto('Caixa_redes',(-1.20,2.02,.195),(.62,.43,.34),.07,('Etiqueta_redes','REDES',(-1.2,1.799,.36),.047,M['tinta']))
carton_torto('Caixa_jogos',(-.36,2.05,.195),(.60,.44,.30),-.11,('Etiqueta_jogos','JOGOS',(-.36,1.825,.34),.042,M['tinta']))
carton_torto('Caixa_arquivo',(-1.26,2.0,1.815),(.55,.43,.28),-.05)
carton_torto('Caixa_bamboles_acessorios',(-.50,2.03,1.815),(.56,.40,.25),.14)
# Tampa entreaberta: a caixa de acessórios foi remexida.
for o in bpy.data.objects:
 if o.name.startswith('Caixa_bamboles_acessorios_tampa'): o.location.z+=.035; o.location.y-=.05; o.rotation_euler.x=-.32
for i in range(4):
 x,y,z=2.03+[0,.022,-.012,.03][i],-1.36+[0,-.018,.014,.006][i],.195+i*.055
 box('Cone_base',(x,y,z+.018),(.28,.28,.035),M['laranja'],.015)
 cylinder('Cone_empilhado',(x,y,z+.14),.115,.24,M['laranja'],12,.025)
 cylinder('Cone_faixa',(x,y,z+.17),.067,.036,M['branco'],12,.054)
antes=set(bpy.data.objects)
cylinder('Cone_tombado',(0,0,0),.115,.24,M['laranja'],12,.025); cylinder('Cone_tombado_faixa',(0,0,.03),.067,.036,M['branco'],12,.054)
for o in set(bpy.data.objects)-antes:
 o.rotation_euler=(math.pi/2,0,.5); o.location=Vector((2.0,-.42,1.94))+Vector((o.location.x,-o.location.z,o.location.y))
# Colchonetes dobrados sobre a segunda estante.
for i in range(3):
 o=box('Colchonete',(2.03+[0,.03,-.02][i],-.75+[0,-.04,.03][i],.75+i*.07),(.42,.63,.058),M['azul'] if i!=1 else M['vermelho'],.022); o.rotation_euler.z=[0,.09,-.06][i]
 box('Colchonete_costura',(1.813,-.75,.75+i*.07),(.003,.56,.014),M['aresta'],.001)
# Rede dobrada: trama geométrica pequena, apoiada e sem transparência cara.
box('Rede_dobrada_volume',(-1.22,2.03,1.31),(.58,.38,.07),M['rede'],.016)
for i in range(12):
 xx=-1.49+i*.048; line('Rede_trama',[(xx,1.84,1.35),(xx,2.21,1.35)],.003,M['escuro'])
for j in range(8):
 yy=1.84+j*.05; line('Rede_trama',[(-1.49,yy,1.352),(-.94,yy,1.352)],.003,M['escuro'])
# Bambolês num suporte na parede sul, afastados do banco e do spawn.
for i in range(3):
 pts=[(1.42+math.cos(k*math.tau/40)*.34,-2.32+i*.018,1.05+math.sin(k*math.tau/40)*.34) for k in range(41)]
 line('Bambole',pts,.012,M[['azul','laranja','branco'][i]])
rod('Suporte_bamboles',(1.42,-2.36,1.38),(1.42,-2.23,1.38),.012,M['aresta'])
# Caixa baixa isolada sob o banco, sem obstruir os pés de Miguel.
carton('Caixa_sob_banco',(-1.45,-2.13,.006),(.54,.33,.23))

# Folha separada, pivô na dobradiça: eixos locais idênticos a door.gd.
ACTIVE='04_PORTA_MOVEL'
# Modelo local Godot: X de 0 a 1.50, Y vertical, Z profundidade.
# Aqui Blender X é largura, Z altura, Y=-profundidade.
box('Porta_folha',(.73,0,1.15),(1.46,.07,2.30),M['verde'],.012)
for face in [-1,1]:
 for xx in [.08,1.38]: box('Porta_montante',(xx,face*.041,1.15),(.095,.018,2.24),M['metal'])
 for zz in [.10,.90,2.20]: box('Porta_travessa',(.73,face*.042,zz),(1.26,.017,.09),M['metal'])
 box('Porta_painel_inferior',(.73,face*.041,.49),(1.18,.012,.62),M['metal'],.003)
 box('Porta_espelho_fechadura',(1.27,face*.057,1.04),(.07,.022,.20),M['aresta'])
 rod('Porta_macaneta',(1.27,face*.065,1.10),(1.14,face*.09,1.10),.016,M['aresta'])
 cylinder('Porta_cilindro',(1.27,face*.067,.999),.013,.013,M['escuro'],10).rotation_euler.x=math.pi/2
for zz in [.20,1.10,2.03]: cylinder('Porta_dobradica',(0,0,zz),.023,.12,M['aresta'])

# Exportação de nós editáveis; runtime faz batch só das peças estáticas.
def export(filename,names):
 bpy.ops.object.select_all(action='DESELECT')
 for cn in names:
  for o in COL[cn].objects: o.hide_set(False); o.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(OUT/filename),export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_cameras=False,export_lights=False,export_materials='EXPORT',export_extras=True)
export('deposito_arquitetura.glb',['01_ARQUITETURA'])
export('deposito_mobiliario.glb',['02_MOBILIARIO','03_EQUIPAMENTOS'])
export('deposito_porta.glb',['04_PORTA_MOVEL'])
# Porta de revisão colocada no vão; exportada anteriormente no pivô local.
for o in COL['04_PORTA_MOVEL'].objects:
 xx,yy,zz=o.location; o.location=(-2.46+yy,.75-xx,zz); o.rotation_euler.z-=math.pi/2
# Armário original só como referência na revisão; não é reexportado.
ACTIVE='05_REVISAO'
# Réplica de revisão da grade original; runtime preserva o nó ventilacao.gd.
box('REFERENCIA_grade_fundo',(0,-1.88,.45),(.9,.04,.6),M['escuro'],0)
for xx in [-.36,-.24,-.12,0,.12,.24,.36]: box('REFERENCIA_grade_barra',(xx,-1.85,.45),(.03,.03,.56),M['aresta'],.002)
for xx in [-.5,.5]: box('REFERENCIA_grade_borda',(xx,-1.86,.45),(.06,.05,.72),M['aresta'])
for zz in [.12,.78]: box('REFERENCIA_grade_borda',(0,-1.86,zz),(1.0,.05,.06),M['aresta'])
if args.locker_source:
 for filename,offset in [('armario_esconderijo_corpo.glb',(0,0,0)),('armario_esconderijo_porta.glb',(-.5,-.48,0))]:
  before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=str(Path(args.locker_source)/filename)); imported=set(bpy.data.objects)-before
  holder=bpy.data.objects.new('REFERENCIA_armario_original',None); COL[ACTIVE].objects.link(holder)
  for o in imported:
   for c in list(o.users_collection): c.objects.unlink(o)
   COL[ACTIVE].objects.link(o)
   if o.parent is None: o.parent=holder; o.location+=Vector(offset)
  holder.location=(1.85,1.5,0); holder.rotation_euler.z=-math.pi/2
scene=bpy.context.scene; scene.unit_settings.system='METRIC'; scene.unit_settings.scale_length=1
scene.render.engine='CYCLES'; scene.cycles.samples=20; scene.cycles.use_denoising=True
scene.render.resolution_x=1120; scene.render.resolution_y=800; scene.render.resolution_percentage=100
scene.world.color=(.22,.22,.22); scene.world.use_nodes=True; scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.58,.61,.65,1); scene.world.node_tree.nodes['Background'].inputs[1].default_value=.35
scene.view_settings.view_transform='AgX'
def area(name,pos,power,size,target):
 data=bpy.data.lights.new(name,'AREA'); data.energy=power; data.shape='DISK'; data.size=size; ob=bpy.data.objects.new(name,data); COL['05_REVISAO'].objects.link(ob); ob.location=pos; ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
area('Revisao_luz_neutra',(0,.4,2.98),240,2.4,(0,0,0)); area('Revisao_preenchimento',(-1.8,-1.3,2.6),90,2.0,(1,1,1))
camdata=bpy.data.cameras.new('Revisao_camera'); cam=bpy.data.objects.new('Revisao_camera',camdata); COL['05_REVISAO'].objects.link(cam); scene.camera=cam
views=[('01_geral',(-2.12,-2.08,2.17),(.2,.65,1.15),22),('02_spawn',(-.5,-.5,1.61),(-2.4,0,1.40),20),('03_porta',(-2.30,.0,1.65),(1.0,.25,1.35),20),('04_diagonal',(1.25,-1.75,2.20),(-.7,1.5,1.35),21),('05_superior',(0,0,9),(0,0,0),30)]
# O .blend abre no enquadramento geral e contém todos os componentes e câmeras.
for name,pos,target,lens in views:
 data=bpy.data.cameras.new(name); ob=bpy.data.objects.new(name,data); COL['05_REVISAO'].objects.link(ob); ob.location=pos; ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler(); data.lens=lens
 if name=='05_superior': data.type='ORTHO'; data.ortho_scale=7.8
 if name=='01_geral': scene.camera=ob
bpy.ops.object.select_all(action='DESELECT'); bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'gaviao_deposito_esportes.blend'))
stats={'objects':sum(len(COL[n].objects) for n in COL if n not in ['05_REVISAO','00_ESTRUTURA_BASE_REFERENCIA']),'mesh_objects':sum(o.type=='MESH' for n in COL if n not in ['05_REVISAO','00_ESTRUTURA_BASE_REFERENCIA'] for o in COL[n].objects),'interior_m':[4.8,4.8],'wall_thickness_m':.2,'wall_height_m':3.4,'ceiling_underside_m':3.25,'origin_godot':[45,0,-19],'spawn_godot':[44.5,0,-18.5],'seed':1138,'blender':bpy.app.version_string}
(OUT/'manifesto.json').write_text(json.dumps(stats,indent=2),encoding='utf-8')
if args.render:
 for name,pos,target,lens in views:
  scene.camera=bpy.data.objects[name]
  for o in COL['01_ARQUITETURA'].objects:
   o.hide_render=(name=='05_superior' and (o.name.startswith(('Teto','Nervura','Luminaria','Tubo','Soquete','Eletroduto_teto'))))
  scene.render.filepath=str(OUT/(name+'.png')); bpy.ops.render.render(write_still=True)
print('DEPOSITO_BUILD_OK',json.dumps(stats))
