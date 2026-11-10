import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from comum import *
import bpy
destino=sys.argv[-1]
# Medidas do jogo (escola_grade.gd/locker): 1,0 x 1,0 x 2,15 m; frente em -Y no
# Blender (vira +Z no Godot); porta com dobradiça em x=-0,5, y=-0,48.
def materiais():
    return (mat("metal_cinza",(.40,.43,.44),.55,.35), mat("metal_escuro",(.10,.10,.11),.7,.4),
            mat("interior",(.16,.17,.17),.9,.1), mat("fresta",(.02,.02,.02),1))
def corpo():
    limpar(); cinza,escuro,dentro,fresta=materiais()
    caixa("fundo",(1.0,.1,2.15),(0,.45,1.075),cinza,.01)
    for s in (-1,1): caixa("lateral",(.08,1.0,2.15),(s*.5,0,1.075),cinza,.01)
    caixa("topo",(1.06,1.04,.08),(0,0,2.15),cinza,.012)
    caixa("rodape",(.98,.96,.08),(0,0,.04),escuro)
    caixa("interior",(.84,.02,2.0),(0,.39,1.08),dentro)
    caixa("prateleira",(.84,.4,.02),(0,.18,1.85),dentro)
    caixa("cabide",(.8,.02,.02),(0,.1,1.75),escuro)
    # Moldura da abertura (batente escuro, fino).
    for s in (-1,1): caixa("batente",(.03,.03,2.07),(s*.47,-.48,1.075),escuro)
    caixa("batente_topo",(.96,.03,.03),(0,-.48,2.1),escuro)
    # Ventilação lateral.
    for s in (-1,1):
        for i in range(5): caixa("vent_lado",(.012,.5,.014),(s*.545,0,1.95-i*.04),fresta)
    return juntar("armario_esconderijo_corpo")
def porta():
    limpar(); cinza,escuro,dentro,fresta=materiais()
    # Origem na dobradiça; folha vai de x=0 a x=1 (para +X), frente em -Y.
    caixa("folha",(.98,.04,2.07),(.5,0,1.08),cinza,.008)
    caixa("folha_dentro",(.9,.005,2.0),(.5,.022,1.08),dentro)
    for i in range(6): caixa("vent",(.5,.014,.014),(.5,-.022,1.95-i*.035),fresta)
    for i in range(6): caixa("vent_baixo",(.5,.014,.014),(.5,-.022,.35-i*.035),fresta)
    caixa("puxador",(.03,.035,.2),(.88,-.04,1.1),escuro,.006)
    caixa("argola",(.012,.03,.045),(.93,-.035,1.25),escuro)
    caixa("etiqueta",(.14,.006,.07),(.5,-.023,1.55),escuro)
    for z in (.3,1.08,1.85): cilindro("dobradica",.012,.12,(.01,-.02,z),escuro)
    return juntar("armario_esconderijo_porta")
o=corpo(); info(o); exportar(os.path.join(destino,"armario_esconderijo_corpo.glb"))
p=porta(); info(p); exportar(os.path.join(destino,"armario_esconderijo_porta.glb"))
# Prévia montada: corpo + porta entreaberta.
limpar()
bpy.ops.import_scene.gltf(filepath=os.path.join(destino,"armario_esconderijo_corpo.glb"))
bpy.ops.import_scene.gltf(filepath=os.path.join(destino,"armario_esconderijo_porta.glb"))
pt=[o for o in bpy.data.objects if "porta" in o.name][0]
pt.location=(-.5,-.48,0); pt.rotation_mode='XYZ'; pt.rotation_euler=(0,0,math.radians(-55))
render_vistas(os.path.join(os.path.dirname(__file__),"r_esconderijo"),1.05,4.2)
