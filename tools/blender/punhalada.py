"""Refaz o golpe de 15_cultista_punhal.fbx (Uthana) segundo
docs/PADRAO-ANIMACAO-MORTE.md. Mantém pernas e a subida das mãos (f1-f52).

Uso: blender -b --python punhalada.py -- <entrada.fbx> <saida.fbx> [FRENTE ALTURA FLEXAO]

Fases (30 fps; frente do Manny = -Y):
  f52-f55  mãos no alto (do próprio clipe)
  f50-f61  tronco flexiona (spine_01..03) — começa ANTES dos braços (cadeia cinética)
  f55-f63  descida rápida das duas mãos juntas até o contato (0,27 s)
  f63-f68  empurra (2 cm) — contato
  f68-f84  tronco estende e as mãos puxam o punhal de volta ao próprio peito
  f84-fim  segura no peito respirando (oscilação leve, nunca parado)

O jogo descarta o deslocamento horizontal do quadril; por isso o alvo é
relativo ao quadril só no plano e a cadeia usa rotação da coluna.
IK de dois ossos analítico: os ossos do FBX são tocos (a ponta não encosta
no filho), então o IK do Blender miraria o lugar errado.
"""
import bpy, sys, math
from mathutils import Vector, Matrix

a = sys.argv[sys.argv.index("--") + 1:]
ENT, SAI = a[0], a[1]
FRENTE = float(a[2]) if len(a) > 2 else .40   # m à frente do quadril no contato
ALTURA = float(a[3]) if len(a) > 3 else 1.12  # m do chão no contato
FLEXAO = float(a[4]) if len(a) > 4 else 22.0  # graus somados em spine_01..03

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=ENT)
sc = bpy.context.scene
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
act = arm.animation_data.action
F0, F1 = int(act.frame_range[0]), int(act.frame_range[1])
mw = arm.matrix_world
inv = mw.inverted()
dl = bpy.context.view_layer


def P(n):
    return mw @ arm.pose.bones[n].head


def suave(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)


def curva_flexao(f):
    """Graus de flexão do tronco (positivo = para a frente)."""
    if f < 50: return 0.0
    if f <= 61: return FLEXAO * suave((f - 50) / 11.0)
    if f <= 68: return FLEXAO + 2.0 * suave((f - 61) / 7.0)          # empurra
    if f <= 84: return (FLEXAO + 2.0) - (FLEXAO + 6.0) * suave((f - 68) / 16.0)  # estende (-4°)
    return -4.0 + 4.0 * suave((f - 84) / 16.0) + 1.2 * math.sin((f - 84) / 30.0 * 2 * math.pi * .8)


def gira_mundo(pb, R, centro):
    W = mw @ pb.matrix
    W2 = Matrix.Translation(centro) @ R @ Matrix.Translation(-centro) @ W
    pb.matrix = inv @ W2
    dl.update()


def gira_para(pb, de, para):
    """Gira o osso o mínimo para levar o vetor 'de' a 'para' (mundo)."""
    q = de.rotation_difference(para)
    gira_mundo(pb, q.to_matrix().to_4x4(), mw @ pb.head)


# Quadril no plano e mãos no alto, antes de qualquer edição.
pelvis = {}
for f in range(F0, F1 + 1):
    sc.frame_set(f)
    p = P("pelvis")
    pelvis[f] = Vector((p.x, p.y, 0))
sc.frame_set(52)
alto = {s: P("hand_" + s) - pelvis[52] for s in "rl"}


def alvo_mao(f, s, lado, peito_cultista):
    base = pelvis[f]
    inicio = base + alto[s]
    contato = base + Vector((.05 * lado, -FRENTE, ALTURA))
    empurra = contato + Vector((0, -.02, -.03))
    puxado = peito_cultista + Vector((.06 * lado, -.20, -.08))
    if f <= 55: return inicio, 0.0
    if f <= 63:
        k = suave((f - 55) / 8.0)
        meio = (inicio + contato) * .5 + Vector((0, -.16, .08))   # arco à frente da cabeça
        return (1 - k) ** 2 * inicio + 2 * (1 - k) * k * meio + k * k * contato, k
    if f <= 68: return contato.lerp(empurra, suave((f - 63) / 5.0)), 1.0
    if f <= 84: return empurra.lerp(puxado, suave((f - 68) / 16.0)), 1.0
    resp = Vector((0, 0, .012 * math.sin((f - 84) / 30.0 * 2 * math.pi * .8)))
    return puxado + resp, 1.0


ESPINHA = ("spine_01", "spine_02", "spine_03")
BRACOS = ("upperarm_r", "lowerarm_r", "upperarm_l", "lowerarm_l")
for n in ESPINHA + BRACOS:
    arm.pose.bones[n].rotation_mode = 'QUATERNION'

relatorio = []
for f in range(48, F1 + 1):
    sc.frame_set(f)
    # 1) Tronco: flexão distribuída, eixo lateral do corpo (X do mundo).
    graus = curva_flexao(f)
    for n in ESPINHA:
        pb = arm.pose.bones[n]
        R = Matrix.Rotation(math.radians(graus / len(ESPINHA)), 4, 'X')
        gira_mundo(pb, R, mw @ pb.head)
        pb.keyframe_insert("rotation_quaternion", frame=f)
    peito = P("spine_05")
    # 2) Braços: IK de dois ossos até o alvo, a partir dos ombros já movidos.
    for s, lado in (("r", -1), ("l", 1)):
        up = arm.pose.bones["upperarm_" + s]
        lo = arm.pose.bones["lowerarm_" + s]
        ha = arm.pose.bones["hand_" + s]
        S, E, H = P("upperarm_" + s), P("lowerarm_" + s), P("hand_" + s)
        T, w = alvo_mao(f, s, lado, peito)
        T = H.lerp(T, w)
        L1, L2 = (E - S).length, (H - E).length
        d = T - S
        dist = min(d.length, (L1 + L2) * .96)   # nunca trava o cotovelo
        d.normalize()
        dica = (E + Vector((.30 * lado, .25, -.30))) - S   # cotovelo para fora e para baixo
        n = (dica - d * dica.dot(d)).normalized()
        cosA = (L1 * L1 + dist * dist - L2 * L2) / (2 * L1 * dist)
        A = math.acos(max(-1, min(1, cosA)))
        E2 = S + (d * math.cos(A) + n * math.sin(A)) * L1
        T2 = S + d * dist
        gira_para(up, E - S, E2 - S)
        gira_para(lo, P("hand_" + s) - P("lowerarm_" + s), T2 - P("lowerarm_" + s))
        up.keyframe_insert("rotation_quaternion", frame=f)
        lo.keyframe_insert("rotation_quaternion", frame=f)

# Relatório no clipe final.
for f in (50, 55, 58, 61, 63, 66, 70, 78, 86, 100, 118):
    sc.frame_set(f)
    linha = []
    for s in "rl":
        u = P("lowerarm_" + s) - P("upperarm_" + s)
        fa = P("hand_" + s) - P("lowerarm_" + s)
        rel = P("hand_" + s) - pelvis[f]
        linha.append("%s frente=%.2f alt=%.2f cot=%.0f" % (s, -rel.y, P("hand_" + s).z, math.degrees(u.angle(fa))))
    juntas = (P("hand_r") - P("hand_l")).length
    print("QUADRO", f, "flex=%.0f" % curva_flexao(f), " | ".join(linha), "maos=%.2f" % juntas)

sc.frame_start = F0
sc.frame_end = F1
bpy.ops.export_scene.fbx(filepath=SAI, use_selection=False, object_types={'ARMATURE'},
                         add_leaf_bones=False, bake_anim=True, bake_anim_use_all_actions=False,
                         bake_anim_use_nla_strips=False, bake_anim_simplify_factor=0.0,
                         apply_unit_scale=True)
print("SALVO", SAI)
