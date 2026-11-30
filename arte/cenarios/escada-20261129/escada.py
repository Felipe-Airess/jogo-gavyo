"""Escada do 2º andar (pátio de química), modelada pela foto do Felipe (escada-2andar.webp)
e pelo redesenho v4 de 29/11. Blender 3.6, por script.

Forma: escada em U fechada por paredes de azulejo branco. Entra-se no lance A (desce
para o sul ao longo da parede oeste, subindo), patamar B no fundo, lance C volta para o
norte e chega ao 2º andar (3,4 m). Sem vão entre os lances: uma parede só no meio.
Teto de telha aparente com ripas; bloco de vidro no fundo do lance; cobogó no alto.

Origem: canto noroeste da caixa, no piso do térreo. +X = leste, -Y = sul (frente do Blender),
+Z = cima. Unidades em metros.

Uso: blender-bigsur -b --factory-startup --python escada.py -- <saida.blend> <saida.fbx> <previa_dir>
"""
import math
import sys

import bmesh
import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
SAIDA_BLEND = args[0] if len(args) > 0 else "/tmp/escada.blend"
SAIDA_FBX = args[1] if len(args) > 1 else "/tmp/escada.fbx"
PREVIA = args[2] if len(args) > 2 else "/tmp"

bpy.ops.wm.read_factory_settings(use_empty=True)

# ---------------------------------------------------------------- medidas
ANDAR = 3.40          # altura do 2º andar
LARGURA = 1.20        # largura útil de cada lance (foto: corredor estreito)
PAREDE = 0.15
DEGRAUS = 10          # por lance -> espelho 17 cm
PISO = 0.28           # profundidade do degrau
PATAMAR = 1.25
CHEGADA = 1.10        # trecho plano antes do 1º degrau (entrada) e no topo
ESPELHO = ANDAR / (2 * DEGRAUS)
CORRIDA = DEGRAUS * PISO
X_A = PAREDE                         # lance A: x de X_A a X_A+LARGURA
X_MEIO = X_A + LARGURA               # parede do meio
X_C = X_MEIO + PAREDE                # lance C
X_FIM = X_C + LARGURA
LARG_TOTAL = X_FIM + PAREDE
Y_INICIO = -CHEGADA                  # primeiro degrau
Y_PATAMAR = Y_INICIO - CORRIDA
Y_FUNDO = Y_PATAMAR - PATAMAR
PE_DIREITO = ANDAR + 2.6             # telhado acima do topo da escada


def mat(nome, cor, rug=.5, metal=0.):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*cor, 1)
    p.inputs["Roughness"].default_value = rug
    p.inputs["Metallic"].default_value = metal
    m.diffuse_color = (*cor, 1)
    return m


def azulejo_mat(nome, cor, rejunte, tam):
    """Azulejo com rejunte procedural (Brick Texture), em coordenadas de objeto."""
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    n = m.node_tree.nodes
    l = m.node_tree.links
    p = n["Principled BSDF"]
    p.inputs["Roughness"].default_value = .18
    tc = n.new("ShaderNodeTexCoord")
    bt = n.new("ShaderNodeTexBrick")
    bt.offset = 0.0
    bt.inputs["Color1"].default_value = (*cor, 1)
    bt.inputs["Color2"].default_value = (*cor, 1)
    bt.inputs["Mortar"].default_value = (*rejunte, 1)
    bt.inputs["Scale"].default_value = 1.0 / tam
    bt.inputs["Mortar Size"].default_value = .012
    bt.inputs["Brick Width"].default_value = 1.0
    bt.inputs["Row Height"].default_value = 1.0
    # Projeta nas três direções: usa o maior eixo da normal.
    sep = n.new("ShaderNodeSeparateXYZ")
    l.new(tc.outputs["Object"], sep.inputs[0])
    nrm = n.new("ShaderNodeSeparateXYZ")
    l.new(tc.outputs["Normal"], nrm.inputs[0])
    absx = n.new("ShaderNodeMath"); absx.operation = "ABSOLUTE"; l.new(nrm.outputs[0], absx.inputs[0])
    absz = n.new("ShaderNodeMath"); absz.operation = "ABSOLUTE"; l.new(nrm.outputs[2], absz.inputs[0])
    # parede leste/oeste (normal em X): usa (y,z); parede norte/sul: (x,z); piso: (x,y)
    xz = n.new("ShaderNodeCombineXYZ"); l.new(sep.outputs[0], xz.inputs[0]); l.new(sep.outputs[2], xz.inputs[1])
    yz = n.new("ShaderNodeCombineXYZ"); l.new(sep.outputs[1], yz.inputs[0]); l.new(sep.outputs[2], yz.inputs[1])
    xy = n.new("ShaderNodeCombineXYZ"); l.new(sep.outputs[0], xy.inputs[0]); l.new(sep.outputs[1], xy.inputs[1])
    gx = n.new("ShaderNodeMath"); gx.operation = "GREATER_THAN"; gx.inputs[1].default_value = .7; l.new(absx.outputs[0], gx.inputs[0])
    gz = n.new("ShaderNodeMath"); gz.operation = "GREATER_THAN"; gz.inputs[1].default_value = .7; l.new(absz.outputs[0], gz.inputs[0])
    m1 = n.new("ShaderNodeMixRGB"); l.new(gx.outputs[0], m1.inputs[0]); l.new(xz.outputs[0], m1.inputs[1]); l.new(yz.outputs[0], m1.inputs[2])
    m2 = n.new("ShaderNodeMixRGB"); l.new(gz.outputs[0], m2.inputs[0]); l.new(m1.outputs[0], m2.inputs[1]); l.new(xy.outputs[0], m2.inputs[2])
    l.new(m2.outputs[0], bt.inputs["Vector"])
    l.new(bt.outputs["Color"], p.inputs["Base Color"])
    m.diffuse_color = (*cor, 1)
    return m


M = {
    "Azulejo": azulejo_mat("Azulejo", (.90, .91, .90), (.30, .31, .32), .20),
    "Piso escada": azulejo_mat("Piso escada", (.86, .86, .84), (.35, .35, .35), .30),
    "Quina": mat("Quina", (.22, .22, .22), .6),
    "Telha": mat("Telha", (.62, .20, .08), .7),
    "Madeira": mat("Madeira", (.30, .20, .13), .8),
    "Reboco": mat("Reboco", (.93, .90, .80), .9),
    "Bloco de vidro": mat("Bloco de vidro", (.92, .93, .88), .15),
    "Cobogó": mat("Cobogó", (.55, .53, .46), .9),
    "Caixilho": mat("Caixilho", (.45, .45, .43), .7),
}
PECAS = []


def ativo(o):
    for x in bpy.context.selected_objects:
        x.select_set(False)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)


def caixa(nome, x0, y0, z0, x1, y1, z1, material, bisel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2))
    o = bpy.context.active_object
    o.name = nome
    o.scale = (abs(x1 - x0), abs(y1 - y0), abs(z1 - z0))
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bisel:
        b = o.modifiers.new("b", "BEVEL"); b.width = bisel; b.segments = 2
        bpy.ops.object.modifier_apply(modifier="b")
    o.data.materials.append(M[material])
    PECAS.append(o)
    return o


def juntar(nome, objs):
    ativo(objs[0])
    for o in objs[1:]:
        o.select_set(True)
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = nome
    for x in objs[1:]:
        if x in PECAS:
            PECAS.remove(x)
    return o


# ---------------------------------------------------------------- degraus
def lance(nome, x0, y_ini, sentido, z_base):
    """Degraus maciços com focinho escuro (a quina antiderrapante da foto)."""
    partes, quinas = [], []
    for i in range(DEGRAUS):
        z = z_base + (i + 1) * ESPELHO
        ya = y_ini + sentido * i * PISO
        yb = ya + sentido * PISO
        partes.append(caixa("d", x0, min(ya, yb), z_base, x0 + LARGURA, max(ya, yb), z, "Piso escada"))
        yq = ya + sentido * .03
        quinas.append(caixa("q", x0 + .02, min(ya, yq) - .005, z - .012, x0 + LARGURA - .02, max(ya, yq) + .005, z + .004, "Quina"))
    juntar(nome, partes)
    juntar(nome + " quinas", quinas)


lance("Lance A", X_A, Y_INICIO, -1, 0.0)
caixa("Patamar", X_A, Y_FUNDO, 0.0, X_FIM, Y_PATAMAR, ANDAR / 2, "Piso escada")
lance("Lance C", X_C, Y_PATAMAR, +1, ANDAR / 2)
# Chegada no topo (laje do 2º andar sobre a entrada do lance C) e piso da entrada embaixo.
caixa("Piso entrada", X_A, Y_INICIO, -.02, X_MEIO, 0.0, 0.0, "Piso escada")
caixa("Laje chegada", X_C, Y_INICIO, ANDAR - .15, X_FIM, 0.0, ANDAR, "Piso escada")

# ---------------------------------------------------------------- paredes
paredes = [
    caixa("Parede oeste", 0, Y_FUNDO - PAREDE, 0, PAREDE, 0, PE_DIREITO, "Azulejo"),
    caixa("Parede leste", X_FIM, Y_FUNDO - PAREDE, 0, LARG_TOTAL, 0, PE_DIREITO, "Azulejo"),
    caixa("Parede do fundo", 0, Y_FUNDO - PAREDE, 0, LARG_TOTAL, Y_FUNDO, PE_DIREITO, "Azulejo"),
    # Parede do meio, inteira (sem vão entre os lances), até a altura da chegada + guarda.
    caixa("Parede do meio", X_MEIO, Y_PATAMAR, 0, X_C, 0, ANDAR + 1.1, "Azulejo"),
]
# Parede da frente: sobre a entrada do lance A há verga; sobre o lance C fica a laje.
paredes.append(caixa("Verga entrada", 0, -.01, 2.2, X_MEIO, PAREDE * 0 + .14, ANDAR, "Reboco"))
juntar("Paredes", paredes)

# Bloco de vidro no alto do fundo (a "janela" clara da foto): 4 painéis.
vidros = []
for i in range(4):
    x0 = .25 + i * (LARG_TOTAL - .5) / 4
    vidros.append(caixa("v", x0 + .03, Y_FUNDO - .02, ANDAR + .55, x0 + (LARG_TOTAL - .5) / 4 - .03, Y_FUNDO + .05, ANDAR + 1.45, "Bloco de vidro"))
juntar("Bloco de vidro", vidros)
# Moldura escura em volta dos painéis (os montantes da foto).
caixa("Caixilho", .22, Y_FUNDO - .01, ANDAR + .5, LARG_TOTAL - .22, Y_FUNDO + .035, ANDAR + 1.5, "Caixilho")
_bv = M["Bloco de vidro"].node_tree.nodes["Principled BSDF"]
_bv.inputs["Emission"].default_value = (1, .96, .86, 1)
_bv.inputs["Emission Strength"].default_value = 2.5
# Cobogó vertical no alto da parede oeste: na foto (subindo o lance A, olhando o fundo)
# fica na parede da direita.
cob = []
for i in range(9):
    y0 = Y_FUNDO + .25 + i * .42
    cob.append(caixa("c", PAREDE - .02, y0, ANDAR + .2, PAREDE + .06, y0 + .34, ANDAR + 2.2, "Cobogó"))
juntar("Cobogó", cob)

# ---------------------------------------------------------------- telhado aparente
caixa("Telhado", -.1, Y_FUNDO - .3, PE_DIREITO, LARG_TOTAL + .1, .3, PE_DIREITO + .05, "Telha")
ripas = [caixa("r", -.1, y - .025, PE_DIREITO - .06, LARG_TOTAL + .1, y + .025, PE_DIREITO - .01, "Madeira")
         for y in [Y_FUNDO + k * .33 for k in range(int((-Y_FUNDO) / .33) + 1)]]
ripas += [caixa("t", x - .04, Y_FUNDO - .3, PE_DIREITO - .14, x + .04, .3, PE_DIREITO - .06, "Madeira")
          for x in (.35, LARG_TOTAL / 2, LARG_TOTAL - .35)]
juntar("Ripas", ripas)

# Telhas onduladas: canaletas ao longo de X para dar o relevo da foto.
telhas = [caixa("tt", x, Y_FUNDO - .3, PE_DIREITO + .05, x + .09, .3, PE_DIREITO + .09, "Telha")
          for x in [k * .2 for k in range(int(LARG_TOTAL / .2) + 1)]]
juntar("Telhas", telhas)

# ---------------------------------------------------------------- limpeza, salvar, exportar
for o in PECAS:
    ativo(o)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=1e-4)
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.uv.cube_project(cube_size=1.0)
    bpy.ops.object.mode_set(mode="OBJECT")

bpy.ops.wm.save_as_mainfile(filepath=SAIDA_BLEND)
for o in bpy.data.objects:
    o.select_set(o in PECAS)
bpy.ops.export_scene.fbx(filepath=SAIDA_FBX, use_selection=True, object_types={"MESH"},
                         apply_unit_scale=True, apply_scale_options="FBX_SCALE_ALL",
                         axis_forward="-Z", axis_up="Y", bake_space_transform=True, add_leaf_bones=False)
print("ESCADA pecas=%d largura=%.2f fundo=%.2f tris=%d" % (len(PECAS), LARG_TOTAL, -Y_FUNDO + PAREDE,
      sum(len(p.vertices) - 2 for o in PECAS for p in o.data.polygons)))

# ---------------------------------------------------------------- prévias (Cycles CPU)
c = bpy.context.scene
c.render.engine = "CYCLES"
c.cycles.device = "CPU"
c.cycles.samples = 48
c.cycles.use_denoising = True
c.render.threads_mode = "FIXED"
c.render.threads = 2
c.world = bpy.data.worlds.new("w")
c.world.use_nodes = True
c.world.node_tree.nodes["Background"].inputs[0].default_value = (.75, .78, .82, 1)
c.world.node_tree.nodes["Background"].inputs[1].default_value = .6
# Luz de dia entrando pelo bloco de vidro e pelo cobogó.
sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "AREA"))
sol.data.energy = 250; sol.data.size = 2.0; sol.data.color = (1, .92, .8)
sol.location = (LARG_TOTAL / 2, Y_FUNDO + .8, ANDAR + 1.0)
sol.rotation_euler = (math.radians(-70), 0, 0)
c.collection.objects.link(sol)
lamp = bpy.data.objects.new("lamp", bpy.data.lights.new("lamp", "POINT"))
lamp.data.energy = 60; lamp.location = (X_C + LARGURA / 2, -1.0, ANDAR + 1.5)
c.collection.objects.link(lamp)

c.view_settings.view_transform = "Filmic"
c.view_settings.look = "Medium High Contrast"
c.view_settings.exposure = -0.3

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
c.collection.objects.link(cam)
c.camera = cam


def foto(nome, de, para, lente=18, w=720, h=960, orto=0.0):
    cam.data.type = "ORTHO" if orto else "PERSP"
    cam.data.ortho_scale = orto or 1.0
    cam.location = Vector(de)
    cam.rotation_euler = (Vector(para) - Vector(de)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lente
    c.render.resolution_x, c.render.resolution_y = w, h
    c.render.filepath = PREVIA + "/" + nome + ".png"
    bpy.ops.render.render(write_still=True)


# 1) Como a foto: no pé do lance A, olhando para cima, o bloco de vidro do fundo.
foto("01-como-a-foto", (X_A + LARGURA / 2, Y_INICIO + .5, 1.2),
     (X_A + LARGURA / 2, Y_FUNDO, ANDAR + 1.2), lente=14)
# 2) Entrada do térreo, de fora, olhando o lance A.
foto("02-entrada-terreo", (X_A + LARGURA / 2, .9, 1.6), (X_A + LARGURA / 2, Y_FUNDO, 1.0), lente=16)
# 3) Corte de cima (sem telhado) para ver o U.
for nome in ("Telhado", "Ripas", "Telhas"):
    bpy.data.objects[nome].hide_render = True
for nome in ("Bloco de vidro", "Cobogó", "Caixilho"):
    bpy.data.objects[nome].hide_render = True
yc = (Y_FUNDO - PAREDE) / 2
foto("03-planta-corte", (LARG_TOTAL / 2 + .001, yc, 12.0), (LARG_TOTAL / 2, yc, 0.0), w=720, h=960, orto=6.2)
