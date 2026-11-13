"""GAVIÃO — cozinha (arte sobre a planta cinza de 12/11). Blender 4.x, 1 un = 1 m.
blender -b --python cozinha.py -- --out pasta
X leste, Y norte (= -Z Godot), Z cima. Origem Godot (21,0,-23), igual ao
refeitório: célula (c,r) ocupa x de c-74 a c-73 e y de -(r-13) a -(r-12).

Sem foto da cozinha real: TUDO aqui é SUPOSIÇÃO de cozinha de escola pública
(inox, fogão industrial, panelas de alumínio), como já dizia o ESPACO.md.
Só arte: cada móvel cabe nas células % da grade, que continuam sendo a
colisão. O que passa de 0,90 m fica colado na parede ou acima da cabeça.
Paredes, piso, teto e portas do jogo não são refeitos aqui (só a folha da
porta da câmara fria e o revestimento dela).
"""
import bpy, math, sys, argparse, json
from pathlib import Path
from mathutils import Vector

ap=argparse.ArgumentParser();ap.add_argument('--out',required=True);a=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
OUT=Path(a.out).resolve();OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for c in list(bpy.data.collections):bpy.data.collections.remove(c)
COL={}
for name in ['01_MOVEIS','02_PORTA_CAMARA']:
 c=bpy.data.collections.new(name);bpy.context.scene.collection.children.link(c);COL[name]=c
ACTIVE='01_MOVEIS';GROUP=None

def mat(name,cor,rough=.6,metal=0.0,emis=None):
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*cor,1)
 bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*cor,1)
 bs.inputs['Roughness'].default_value=rough;bs.inputs['Metallic'].default_value=metal
 if emis:bs.inputs['Emission Color'].default_value=(*emis,1);bs.inputs['Emission Strength'].default_value=1.0
 return m
M={
 'inox':mat('COZ_Inox_escovado',(.60,.62,.63),.55,.35),
 'inox_escuro':mat('COZ_Inox_sombra',(.34,.36,.38),.6,.3),
 'aluminio':mat('COZ_Aluminio_panela',(.72,.71,.68),.55,.35),
 'ferro':mat('COZ_Ferro_fundido',(.055,.055,.06),.8,.3),
 'esmalte':mat('COZ_Esmalte_grafite',(.17,.18,.19),.55,.2),
 'painel':mat('COZ_Painel_camara_branco',(.80,.83,.84),.5,.1),
 'borracha':mat('COZ_Borracha_preta',(.05,.05,.055),.9),
 'balde':mat('COZ_Plastico_azul',(.12,.30,.58),.6),
 'tabua':mat('COZ_Polietileno_branco',(.86,.85,.80),.7),
 'bandeja':mat('COZ_Bandeja_laranja',(.80,.42,.16),.6),
 'gas':mat('COZ_Botijao_cinza',(.42,.45,.48),.5,.3),
 'aviso':mat('COZ_Fita_amarela',(.85,.68,.12),.6),
}

def adopt(o,name,m=None):
 o.name=name
 for c in list(o.users_collection):c.objects.unlink(o)
 COL[ACTIVE].objects.link(o)
 if GROUP is not None:o.parent=GROUP
 if m:o.data.materials.append(m)
 return o
def box(name,p,s,m,bevel=.006):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=adopt(bpy.context.object,name,m);o.dimensions=s
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if bevel:
  mod=o.modifiers.new('Arestas','BEVEL');mod.width=min(bevel,min(s)*.3);mod.segments=1
  mod=o.modifiers.new('Normais','WEIGHTED_NORMAL');mod.keep_sharp=True
 return o
def cyl(name,p,r,h,m,n=12,r2=None):
 bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r if r2 is None else r2,depth=h,location=p);o=adopt(bpy.context.object,name,m)
 # Lateral lisa, tampas planas (senão a panela vira um prisma facetado).
 for poly in o.data.polygons:poly.use_smooth=True
 o.data.use_auto_smooth=True;o.data.auto_smooth_angle=math.radians(50)
 return o
def rod(name,p,q,r,m,n=8):
 p,q=Vector(p),Vector(q);o=cyl(name,(p+q)*.5,r,(q-p).length,m,n);o.rotation_euler=(q-p).to_track_quat('Z','Y').to_euler();return o
def group(name):
 global GROUP
 GROUP=None;o=bpy.data.objects.new(name,None);COL[ACTIVE].objects.link(o);GROUP=o;return o

TOPO=.90   # altura da bancada = topo do bloco % (itens do jogo pousam aqui)
def panela(nome,x,y,z,r,h,alcas=True,tampa=False):
 cyl(nome+'_corpo',(x,y,z+h/2),r,h,M['aluminio'],14)
 cyl(nome+'_fundo_escuro',(x,y,z+h-.004),r*.93,.006,M['inox_escuro'],14)
 if tampa:
  cyl(nome+'_tampa',(x,y,z+h+.008),r*1.03,.024,M['aluminio'],14,r*.85);cyl(nome+'_pegador',(x,y,z+h+.032),.02,.03,M['ferro'],8)
 if alcas:
  for s in [-1,1]:box(nome+'_alca',(x+s*(r+.022),y,z+h*.78),(.05,.07,.018),M['aluminio'],.004)
def mesa_inox(nome,x0,x1,y_frente,y_parede,prateleira=True,rodape_parede=True):
 """Bancada de x0 a x1; y_frente é a borda livre, y_parede o lado da parede (ou a outra borda)."""
 cx=(x0+x1)/2;cy=(y_frente+y_parede)/2;w=x1-x0;d=abs(y_parede-y_frente)
 box(nome+'_tampo',(cx,cy,TOPO-.02),(w,d,.04),M['inox'],.008)
 box(nome+'_saia',(cx,cy,TOPO-.075),(w-.06,d-.06,.07),M['inox_escuro'],.004)
 sy=1 if y_parede>y_frente else -1
 for xx in [x0+.07,cx,x1-.07] if w>2.5 else [x0+.07,x1-.07]:
  for yy in [y_frente+sy*.07,y_frente+sy*(min(d,.96)-.07)]:
   box(nome+'_pe',(xx,yy,.02+(TOPO-.13)/2),(.045,.045,TOPO-.13),M['inox'],.004)
   cyl(nome+'_sapata',(xx,yy,.0125),.032,.025,M['borracha'],8)
 if prateleira:box(nome+'_prateleira',(cx,y_frente+sy*min(d,.96)/2,.24),(w-.10,min(d,.96)-.10,.025),M['inox'],.005)
 if rodape_parede:box(nome+'_espelho',(cx,y_parede-sy*.012,TOPO+.06),(w,.024,.12),M['inox'],.004)

# ---------------------------------------------------------------- bancadas da
# faixa da frente (linha de distribuição), parede sul em y=-27,40.
for i,(c0,itens) in enumerate([(82,'bandejas'),(90,'cubas')]):
 x0=c0-74+.02;x1=x0+3.96
 group(f'Bancada_{i}')
 mesa_inox(f'Bancada_{i}',x0,x1,-26.02,-27.39)
 if itens=='bandejas':
  for k in range(7):box(f'Bancada_{i}_bandeja',(x0+.55,-26.55,TOPO+.009+k*.019),(.46,.34,.02),M['bandeja'],.006).rotation_euler.z=.04*((k*37)%5-2)
  for k in range(4):box(f'Bancada_{i}_bandeja_b',(x0+1.25,-26.60,TOPO+.009+k*.019),(.46,.34,.02),M['bandeja'],.006).rotation_euler.z=.05*((k*53)%5-2)
  panela(f'Bancada_{i}_caldeirao',x0+2.6,-26.75,TOPO,.24,.30,tampa=True)
  for k in range(3):cyl(f'Bancada_{i}_copos',(x0+3.35+k*.11,-26.45,TOPO+.07),.04,.14,M['aluminio'],10)
  panela(f'Bancada_{i}_baixo',x0+1.0,-26.5,.2525,.26,.24)
 else:
  # Três cubas de servir embutidas (banho-maria frio, vazio).
  for k in range(3):
   xx=x0+.75+k*.95
   box(f'Bancada_{i}_cuba_borda',(xx,-26.55,TOPO+.006),(.60,.44,.012),M['inox_escuro'],.004)
   box(f'Bancada_{i}_cuba_fundo',(xx,-26.55,TOPO+.013),(.52,.36,.004),M['ferro'],0)
  box(f'Bancada_{i}_tabua',(x0+3.45,-26.5,TOPO+.012),(.50,.34,.022),M['tabua'],.006).rotation_euler.z=.12
  box(f'Bancada_{i}_caixa_baixo',(x0+2.9,-26.5,.4025),(.55,.40,.30),M['balde'],.02)
  panela(f'Bancada_{i}_baixo',x0+1.1,-26.5,.2525,.22,.22,tampa=True)

# ------------------------------------------------------------------- ilha
# Mesa de preparo central (96–99 × 39). O topo fica livre: a tábua, a carne e
# o cutelo do jogo pousam aqui a 0,90 m.
group('Ilha')
mesa_inox('Ilha',22.02,25.98,-26.02,-26.98,rodape_parede=False)
panela('Ilha_caldeirao_baixo',22.7,-26.5,.2525,.27,.34,tampa=True)
panela('Ilha_panela_baixo',23.5,-26.5,.2525,.20,.20)
box('Ilha_caixa_baixo',(25.2,-26.5,.3775),(.60,.42,.25),M['bandeja'],.02)
box('Ilha_pano',(25.55,-26.40,TOPO+.006),(.34,.24,.012),M['tabua'],.004).rotation_euler.z=.3

# ------------------------------------------------------------------ fogão
# Dois fogões industriais de 6 bocas (101–104 × 36), parede norte em y=-22,60.
# A chave do jogo fica no gancho sobre o fogão em (102,36).
group('Fogao')
for k in range(2):
 x0=27.02+k*1.99;cx=x0+.985
 box(f'Fogao_{k}_corpo',(cx,-23.47,.44),(1.95,.96,.82),M['esmalte'],.012)
 box(f'Fogao_{k}_mesa',(cx,-23.47,.875),(1.97,.98,.05),M['inox'],.008)
 for xx in [x0+.09,x0+1.88]:
  for yy in [-23.89,-23.05]:box(f'Fogao_{k}_pe',(xx,yy,.02),(.07,.07,.04),M['borracha'],.004)
 for j in range(3):
  for l in range(2):
   bx=x0+.35+j*.64;by=-23.74+l*.46
   cyl(f'Fogao_{k}_queimador',(bx,by,.905),.085,.014,M['ferro'],12)
   for ang in range(4):
    o=box(f'Fogao_{k}_grelha',(bx,by,.918),(.27,.022,.02),M['ferro'],.003);o.rotation_euler.z=ang*math.pi/4
 # Frente: forno com puxador e botões.
 box(f'Fogao_{k}_porta_forno',(cx,-23.955,.36),(1.50,.02,.50),M['inox_escuro'],.006)
 rod(f'Fogao_{k}_puxador',(cx-.6,-23.985,.58),(cx+.6,-23.985,.58),.014,M['inox'])
 for s in [-.6,.6]:rod(f'Fogao_{k}_puxador_base',(cx+s,-23.96,.58),(cx+s,-23.985,.58),.01,M['inox'])
 for j in range(6):cyl(f'Fogao_{k}_botao',(x0+.30+j*.27,-23.965,.775),.026,.03,M['ferro'],10).rotation_euler.x=math.pi/2
# Fecho entre o fogão e a parede (vão de 40 cm atrás das células) + espelho.
box('Fogao_fecho_parede',(29.0,-22.81,.875),(3.96,.41,.05),M['inox'],.006)
box('Fogao_espelho',(29.0,-22.615,1.20),(3.96,.02,.60),M['inox'],.004)
# Panelas em cima (ficam fora do gancho da chave em x=28,5).
panela('Fogao_caldeirao',29.95,-23.28,.925,.25,.34,tampa=True)
panela('Fogao_panela',27.38,-23.26,.925,.19,.20)
panela('Fogao_frigideira',30.6,-23.74,.925,.17,.055,alcas=False)
rod('Fogao_frigideira_cabo',(30.76,-23.74,.955),(30.96,-23.70,.965),.012,M['ferro'])

# Coifa acima da cabeça (2,00–2,55 m) com duto até o teto.
group('Coifa')
box('Coifa_caixa',(29.0,-23.14,2.40),(3.90,1.06,.30),M['inox'],.012)
o=box('Coifa_saia',(29.0,-23.20,2.14),(3.96,1.18,.22),M['inox'],.01)
box('Coifa_filtro',(29.0,-23.20,2.035),(3.60,.86,.02),M['inox_escuro'],.004)
for k in range(9):box('Coifa_lamela',(27.4+k*.4,-23.20,2.018),(.03,.84,.03),M['inox'],.002)
box('Coifa_duto',(29.0,-22.95,2.92),(.55,.55,.76),M['inox'],.008)
for s in [-1.7,1.7]:rod('Coifa_tirante',(29.0+s,-22.64,2.55),(29.0+s,-22.64,3.25),.01,M['inox_escuro'],6)

# ---------------------------------------------------------------- panelas
# Estante baixa (96 × 41–42), parede oeste em x=21,60; trilho de parede acima.
group('Panelas')
for zz in [.12,.50,.875]:box('Panelas_prateleira',(22.30,-29.0,zz),(1.36,1.94,.03),M['inox'],.005)
for xx in [21.66,22.94]:
 for yy in [-28.07,-29.0,-29.93]:box('Panelas_montante',(xx,yy,.45),(.04,.04,.90),M['inox'],.004)
panela('Panelas_caldeirao_a',22.42,-28.50,.89,.30,.40,tampa=True)
panela('Panelas_caldeirao_b',22.42,-29.42,.89,.26,.32)
panela('Panelas_media_a',22.35,-28.45,.515,.24,.26)
panela('Panelas_media_b',22.40,-29.05,.515,.20,.20,tampa=True)
panela('Panelas_media_c',22.38,-29.60,.515,.22,.24)
panela('Panelas_baixa_a',22.35,-28.55,.135,.28,.30)
panela('Panelas_baixa_b',22.40,-29.45,.135,.25,.28,tampa=True)
group('PanelasParede')
rod('PanelasParede_trilho',(21.66,-28.15,1.95),(21.66,-29.85,1.95),.014,M['inox'])
for yy in [-28.2,-29.8]:rod('PanelasParede_suporte',(21.615,yy,1.95),(21.66,yy,1.95),.012,M['inox'])
for k,(r,cabo) in enumerate([(.15,.20),(.12,.18),(.17,.22),(.10,.26),(.13,.18)]):
 yy=-28.35+k*.33
 rod('PanelasParede_gancho',(21.66,yy,1.95),(21.675,yy,1.88),.006,M['inox_escuro'],6)
 rod('PanelasParede_cabo',(21.675,yy,1.88),(21.675,yy,1.88-cabo),.011,M['ferro'])
 o=cyl('PanelasParede_frigideira',(21.69,yy,1.88-cabo-r+.025),r,.035,M['aluminio'] if k%2 else M['ferro'],14);o.rotation_euler.y=math.pi/2

# -------------------------------------------------------------------- pia
# Pia grande de duas cubas (96–99 × 44), parede sul em y=-32,40.
group('Pia')
x0,x1=22.02,25.98
box('Pia_tampo_frente',(24.0,-31.08,TOPO-.02),(3.96,.12,.04),M['inox'],.006)
box('Pia_tampo_fundo',(24.0,-32.15,TOPO-.02),(3.96,.48,.04),M['inox'],.006)
for xx,w in [(22.07,.10),(24.0,.16),(25.93,.10)]:box('Pia_tampo_travessa',(xx,-31.52,TOPO-.02),(w,.78,.04),M['inox'],.004)
for cx in [23.04,24.96]:
 w=1.76
 box('Pia_cuba_fundo',(cx,-31.52,TOPO-.362),(w-.03,.75,.02),M['inox_escuro'],.004)
 for xx in [cx-w/2+.01,cx+w/2-.01]:box('Pia_cuba_lado',(xx,-31.52,TOPO-.20),(.02,.78,.34),M['inox_escuro'],.003)
 for yy in [-31.145,-31.895]:box('Pia_cuba_frente',(cx,yy,TOPO-.203),(w-.03,.02,.332),M['inox_escuro'],.003)
 cyl('Pia_ralo',(cx,-31.52,TOPO-.348),.045,.006,M['ferro'],10)
 # Torneira de parede em pescoço de ganso.
 rod('Pia_torneira_base',(cx,-32.385,1.22),(cx,-32.28,1.22),.022,M['inox'])
 rod('Pia_torneira_haste',(cx,-32.28,1.22),(cx,-32.28,1.42),.016,M['inox'])
 rod('Pia_torneira_bico',(cx,-32.28,1.42),(cx,-31.98,1.36),.016,M['inox'])
 rod('Pia_torneira_ponta',(cx,-31.98,1.36),(cx,-31.98,1.29),.016,M['inox'])
 for s in [-1,1]:rod('Pia_registro',(cx+s*.16,-32.385,1.22),(cx+s*.16,-32.31,1.22),.028,M['inox_escuro'],8)
box('Pia_espelho',(24.0,-32.388,1.08),(3.96,.02,.38),M['inox'],.004)
box('Pia_saia_frente',(24.0,-31.035,TOPO-.20),(3.96,.02,.34),M['inox'],.004)
for xx in [22.09,24.0,25.91]:
 for yy in [-31.09,-31.91]:
  box('Pia_pe',(xx,yy,.02+(TOPO-.40)/2),(.045,.045,TOPO-.40),M['inox'],.004);cyl('Pia_sapata',(xx,yy,.0125),.032,.025,M['borracha'],8)
rod('Pia_sifao',(23.04,-31.52,.52),(23.04,-32.38,.40),.03,M['inox_escuro'],8)
rod('Pia_sifao_b',(24.96,-31.52,.52),(24.96,-32.38,.40),.03,M['inox_escuro'],8)
cyl('Pia_balde',(25.45,-31.5,.15),.16,.30,M['balde'],12,.19)
panela('Pia_panela_suja',24.96,-31.55,TOPO-.35,.24,.22)
box('Pia_escorredor',(22.6,-32.12,TOPO+.03),(.62,.40,.06),M['inox_escuro'],.004)

# ------------------------------------------------------------ câmara fria
# Revestimento de painel frigorífico por FORA (faces que a cozinha vê) e
# evaporador por dentro. As paredes e a colisão são as da grade.
group('CamaraFria')
# Face oeste da parede 101 × 41–44 (parede em x=27,40); o vão da porta
# (linhas 42–43) vai de y=-29,22 a -30,78.
for y0,y1 in [(-28.40,-29.21),(-30.79,-32.40)]:
 box('Camara_painel_oeste',((27.385),(y0+y1)/2,1.702),(.022,abs(y1-y0),3.396),M['painel'],.003)
box('Camara_painel_verga',(27.385,-30.0,2.89),(.022,1.58,1.02),M['painel'],.003)
# Face norte da parede 41 × 101–105 (parede em y=-28,40).
box('Camara_painel_norte',(29.4,-28.385,1.702),(4.0,.022,3.396),M['painel'],.003)
for xx in [28.0,29.0,30.0,31.0]:box('Camara_junta',(xx,-28.37,1.70),(.035,.012,3.38),M['inox'],.002)
for yy in [-28.75,-31.2,-31.9]:box('Camara_junta_oeste',(27.37,yy,1.70),(.012,.035,3.38),M['inox'],.002)
box('Camara_rodape_norte',(29.4,-28.36,.103),(4.0,.03,.20),M['inox'],.003)
for y0,y1 in [(-28.40,-29.21),(-30.79,-32.40)]:box('Camara_rodape_oeste',(27.36,(y0+y1)/2-.02*(1 if y0>-29 else -1),.103),(.03,abs(y1-y0)-.06,.20),M['inox'],.003)
# Batente reforçado do vão e termômetro/painel de controle ao lado.
for yy in [-29.19,-30.81]:box('Camara_batente',(27.37,yy,1.151),(.06,.07,2.298),M['inox'],.004)
box('Camara_batente_cima',(27.368,-30.0,2.337),(.066,1.75,.074),M['inox'],.004)
box('Camara_controle',(27.36,-28.95,1.50),(.03,.20,.28),M['esmalte'],.006)
box('Camara_controle_visor',(27.343,-28.95,1.55),(.006,.12,.06),M['aviso'],.001)
# Interior: evaporador no alto da parede leste, com dois ventiladores.
box('Camara_evaporador',(31.10,-30.5,2.75),(.50,1.50,.42),M['painel'],.012)
for yy in [-30.9,-30.1]:
 o=cyl('Camara_evap_grade',(30.845,yy,2.75),.17,.02,M['inox_escuro'],14);o.rotation_euler.y=math.pi/2
 o=cyl('Camara_evap_miolo',(30.835,yy,2.75),.05,.03,M['ferro'],8);o.rotation_euler.y=math.pi/2
rod('Camara_evap_tubo',(31.10,-29.75,2.75),(31.10,-29.42,2.75),.02,M['inox_escuro'],8)

# ------------------------------------------------------ porta da câmara
# Folha no pivô local (dobradiça na origem, abre no +X), como a da salinha:
# 1,46 × 2,30 m. Painel frigorífico com alavanca grande e borracha de vedação.
ACTIVE='02_PORTA_CAMARA';GROUP=None
box('PortaCamara_folha',(.73,0,1.15),(1.46,.09,2.30),M['painel'],.014)
for face in [-1,1]:
 box('PortaCamara_moldura_a',(.73,face*.047,2.24),(1.40,.012,.07),M['inox'],.003)
 box('PortaCamara_moldura_b',(.73,face*.047,.06),(1.40,.012,.10),M['inox'],.003)
 for xx in [.045,1.415]:box('PortaCamara_moldura_v',(xx,face*.047,1.15),(.07,.012,2.24),M['inox'],.003)
 box('PortaCamara_chapa_chute',(.73,face*.048,.32),(1.26,.01,.40),M['inox'],.003)
 box('PortaCamara_alavanca_base',(1.27,face*.055,1.10),(.09,.03,.30),M['inox_escuro'],.006)
 rod('PortaCamara_alavanca',(1.27,face*.085,1.20),(1.02,face*.105,1.02),.02,M['inox'])
 cyl('PortaCamara_alavanca_ponta',(1.02,face*.105,1.02),.03,.05,M['borracha'],8)
box('PortaCamara_vedacao',(.73,0,1.15),(1.50,.03,2.33),M['borracha'],.004)
for zz in [.25,1.15,2.05]:
 cyl('PortaCamara_dobradica',(0,0,zz),.03,.16,M['inox_escuro'],10)

import bmesh
for o in bpy.data.objects:
 if o.type!='MESH':continue
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
 bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
 bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
def export(path,obs):
 bpy.ops.object.select_all(action='DESELECT')
 for o in obs:o.hide_set(False);o.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_extras=True,export_cameras=False,export_lights=False)
export(OUT/'cozinha_moveis.glb',list(COL['01_MOVEIS'].all_objects))
export(OUT/'cozinha_porta_camara.glb',list(COL['02_PORTA_CAMARA'].all_objects))
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'gaviao_cozinha.blend'))
tris=0
for o in bpy.data.objects:
 if o.type=='MESH':
  dg=bpy.context.evaluated_depsgraph_get();me=o.evaluated_get(dg).to_mesh();me.calc_loop_triangles();tris+=len(me.loop_triangles)
manifest={'blender':bpy.app.version_string,'origin_godot':[21,0,-23],'grupos':[o.name for o in COL['01_MOVEIS'].objects if o.type=='EMPTY'],'triangulos':tris,'referencia':'SUPOSICAO: sem foto da cozinha real'}
(OUT/'manifesto.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False),encoding='utf-8')
print('COZINHA_BUILD_OK',json.dumps(manifest,ensure_ascii=False))
