import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from comum import *
import bmesh, random
destino=sys.argv[-1]
random.seed(7)
def carne_bloco(nome,tam,pos,m,seed):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1,location=pos)
    o=bpy.context.active_object; o.name="GEO-"+nome
    random.seed(seed)
    for v in o.data.vertices:
        v.co.x*=tam[0]*(0.8+random.random()*.4); v.co.y*=tam[1]*(0.8+random.random()*.4); v.co.z*=tam[2]*(0.7+random.random()*.5)
    o.data.materials.append(m)
    return o
# ---- tábua com carne e sangue (origem no centro, base no tampo da mesa)
limpar()
madeira=mat("tabua",(.42,.28,.16),.85)
carne=mat("carne",(.42,.07,.07),.6)
gordura=mat("gordura",(.70,.60,.50),.7)
osso=mat("osso",(.82,.78,.68),.6)
sangue=mat("sangue",(.22,.02,.02),.25)
caixa("tabua",(.62,.40,.035),(0,0,.0175),madeira,.006)
carne_bloco("carne1",(.17,.11,.07),(-.06,.02,.08),carne,1)
carne_bloco("carne2",(.09,.07,.05),(.17,-.06,.06),carne,2)
carne_bloco("gordura",(.08,.05,.03),(-.12,.07,.12),gordura,3)
cilindro("osso",.018,.26,(.02,.03,.1),osso,rot=(0,math.radians(90),math.radians(20)),v=8)
for (x,y,s) in [(.0,.0,.30),(.22,.10,.12),(-.25,-.12,.09)]:
    bpy.ops.mesh.primitive_cylinder_add(vertices=10,radius=s,depth=.004,location=(x,y,.037))
    o=bpy.context.active_object; o.name="GEO-sangue"; o.scale.y=.6; bpy.ops.object.transform_apply(scale=True); o.data.materials.append(sangue)
# poça de sangue escorrendo pela borda
bpy.ops.mesh.primitive_cylinder_add(vertices=10,radius=.12,depth=.003,location=(.28,-.17,-.001))
o=bpy.context.active_object; o.data.materials.append(sangue)
t=juntar("cozinha_tabua"); info(t); exportar(os.path.join(destino,"cozinha_tabua.glb"))
render_vistas(os.path.join(os.path.dirname(__file__),"r_tabua"),.05,1.2)
# ---- cutelo (origem no cabo, lâmina para +Y no Blender = -Z no Godot? usado na mão)
limpar()
lamina=mat("lamina",(.55,.56,.58),.35,.8)
cabo=mat("cabo",(.10,.07,.05),.8)
caixa("cabo",(.03,.11,.025),(0,0,0),cabo,.006)
caixa("lamina",(.008,.17,.10),(0,.135,-.035),lamina,.002)
caixa("ferrugem",(.009,.04,.035),(0,.19,-.07),mat("sangue_seco",(.25,.03,.03),.4))
c=juntar("cutelo"); info(c); exportar(os.path.join(destino,"cutelo.glb"))
