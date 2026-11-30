"""Rig de controle do Miguel para animar no Blender.

Entrada: glb exportado pelo jogo (godot-3d/tools/exportar_miguel_blender.gd):
malha, pesos e esqueleto IDÊNTICOS ao jogo (nomes do perfil humanoide do
Godot), com clipes já retargetados para o corpo dele.

O esqueleto de deformação NÃO é editado (mesmo repouso, nomes e hierarquia do
jogo). Por cima dele entram ossos de controle (não deformam, não são exportados):
  CTRL_mao.L/R      alvo de IK do braço + rotação da mão
  POLO_cotovelo.L/R direção do cotovelo
  CTRL_pe.L/R       alvo de IK da perna + rotação do pé
  POLO_joelho.L/R   direção do joelho
Tronco, pescoço, cabeça e dedos ficam em FK (rotação direta dos ossos).

Uso:
  blender -b --python rig_miguel.py -- montar <entrada.glb> <saida.blend>
  blender -b --python rig_miguel.py -- exportar <entrada.blend> <saida.glb> [acao]
  blender -b --python rig_miguel.py -- poses <entrada.blend> <pasta_png>
"""
import bpy, sys, math
from mathutils import Vector, Matrix

LADOS = (("L", "Left", 1), ("R", "Right", -1))   # Blender: frente = -Y, esquerda do Miguel = +X
CTRL = "Controles"
DEF = "Deformacao"


def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30


def armadura():
    return bpy.data.objects["MiguelRig"]


def colecao_ossos(arm, nome):
    c = arm.data.collections.get(nome)
    return c or arm.data.collections.new(nome)


def montar(entrada, saida):
    limpar()
    bpy.ops.import_scene.gltf(filepath=entrada)
    # Restos do exportador do Godot que não fazem parte do personagem.
    for o in list(bpy.data.objects):
        if o.type == 'EMPTY' and o.name.startswith("_Physical") or o.name == "Icosphere":
            bpy.data.objects.remove(o)
    arm = armadura()
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm.data.edit_bones
    cdef = colecao_ossos(arm, DEF)
    cctl = colecao_ossos(arm, CTRL)
    for b in eb:
        cdef.assign(b)

    def novo(nome, cabeca, cauda, rolo=0.0):
        b = eb.new(nome)
        b.head, b.tail, b.roll = cabeca, cauda, rolo
        b.use_deform = False
        b.parent = None
        cctl.assign(b)
        return b

    for s, lado, sx in LADOS:
        ua, la, ha = eb[lado + "UpperArm"], eb[lado + "LowerArm"], eb[lado + "Hand"]
        ul, ll, ft = eb[lado + "UpperLeg"], eb[lado + "LowerLeg"], eb[lado + "Foot"]
        novo("CTRL_mao." + s, ha.head.copy(), ha.tail.copy(), ha.roll)
        novo("CTRL_pe." + s, ft.head.copy(), ft.tail.copy(), ft.roll)
        # Polos: atrás do cotovelo (+Y) e à frente do joelho (-Y), 40 cm.
        cot = la.head.copy()
        novo("POLO_cotovelo." + s, cot + Vector((0, .40, 0)), cot + Vector((0, .45, 0)))
        jo = ll.head.copy()
        novo("POLO_joelho." + s, jo + Vector((0, -.40, 0)), jo + Vector((0, -.45, 0)))
    bpy.ops.object.mode_set(mode='POSE')
    pb = arm.pose.bones
    for s, lado, sx in LADOS:
        for cadeia, alvo, polo, ponta in (("Arm", "CTRL_mao.", "POLO_cotovelo.", "Hand"),
                                           ("Leg", "CTRL_pe.", "POLO_joelho.", "Foot")):
            baixo = pb[lado + "Lower" + cadeia]
            c = baixo.constraints.new('IK')
            c.name = "IK"
            c.target, c.subtarget = arm, alvo + s
            c.pole_target, c.pole_subtarget = arm, polo + s
            c.chain_count = 2
            c.pole_angle = 0.0
            r = pb[lado + ponta].constraints.new('COPY_ROTATION')
            r.name = "Rot"
            r.target, r.subtarget = arm, alvo + s
            # Troca FK/IK: propriedade "ik" no controle (0 = clipe original).
            ctl = pb[alvo + s]
            if "ik" not in ctl:
                ctl["ik"] = 0.0
                ctl.id_properties_ui("ik").update(min=0.0, max=1.0, description="0 = FK (clipe original), 1 = IK pelo controle")
            for con in (c, r):
                fc = con.driver_add("influence"); d = fc.driver; d.type = 'AVERAGE'
                v = d.variables.new(); v.name = "ik"; v.type = 'SINGLE_PROP'
                v.targets[0].id = arm; v.targets[0].data_path = 'pose.bones["%s"]["ik"]' % (alvo + s)
    # Controles visíveis e fáceis de pegar.
    for b in pb:
        if b.name.startswith(("CTRL_", "POLO_")):
            b.custom_shape = None
    arm.data.display_type = 'STICK'
    bpy.ops.object.mode_set(mode='OBJECT')
    acoes = list(bpy.data.actions)
    calibrar_polos(arm, acoes)
    # Cada ação do jogo passa a ter os controles casados quadro a quadro.
    for act in acoes:
        casar_controles(arm, act)
    bpy.ops.wm.save_as_mainfile(filepath=saida)
    print("MONTADO", saida, "acoes", [a.name for a in bpy.data.actions])


CADEIAS = []
for _s, _lado, _sx in LADOS:
    CADEIAS.append((_s, _lado + "UpperArm", _lado + "LowerArm", _lado + "Hand", "CTRL_mao." + _s, "POLO_cotovelo." + _s))
    CADEIAS.append((_s, _lado + "UpperLeg", _lado + "LowerLeg", _lado + "Foot", "CTRL_pe." + _s, "POLO_joelho." + _s))


_polo_anterior = {}
def _alvos_fk(pb, cima, baixo, ponta):
    """Matriz do controle (= ponta) e posição do polo no plano de dobra.
    Membro quase reto: o plano é indefinido; mantém a direção anterior."""
    A, B, C = pb[cima].head, pb[baixo].head, pb[ponta].head
    eixo = C - A
    proj = A + eixo * ((B - A).dot(eixo) / max(1e-6, eixo.length_squared))
    d = B - proj
    if d.length < .025:
        d = _polo_anterior.get(baixo) or (Vector((0, .1, 0)) if "Arm" in cima else Vector((0, -.1, 0)))
    d = d.normalized()
    _polo_anterior[baixo] = d.copy()
    return pb[ponta].matrix.copy(), B + d * .40


def _por_controles(pb, ctrl, polo, mctrl, ppolo):
    pb[ctrl].matrix = mctrl
    p = pb[polo]
    p.matrix = Matrix.Translation(ppolo) @ p.bone.matrix_local.to_quaternion().to_matrix().to_4x4()
    bpy.context.view_layer.update()


def calibrar_polos(arm, acoes=None):
    """pole_angle de cada membro pelo que o animador espera: a partir do
    repouso, dobrando o membro (pé sobe 25 cm; mão sobe 15 cm e vai 10 cm à
    frente), o joelho/cotovelo anda NA DIREÇÃO do polo. Maximiza o cosseno
    entre o deslocamento do joelho/cotovelo e a direção do polo.
    (No repouso o membro é quase reto e o solucionador trata o polo de outro
    jeito: calibrar ali deixava o joelho direito ir 21 cm para dentro.)"""
    pb = arm.pose.bones
    inv3 = arm.matrix_world.inverted().to_3x3()
    guardada = arm.animation_data.action if arm.animation_data else None
    if arm.animation_data: arm.animation_data.action = None
    def zera():
        for p in pb:
            p.location = (0, 0, 0); p.rotation_quaternion = (1, 0, 0, 0)
        bpy.context.view_layer.update()
    for s, cima, baixo, ponta, ctrl, polo in CADEIAS:
        braco = "Arm" in cima
        zera()
        K0 = pb[baixo].head.copy()
        dir_polo = (pb[polo].head - K0).normalized()
        dobra = Vector((0, -.10, .15)) if braco else Vector((0, 0, .25))
        c = pb[baixo].constraints["IK"]
        pb[ctrl]["ik"] = 1.0
        m = pb[ctrl].matrix.copy(); m.translation += inv3 @ dobra; pb[ctrl].matrix = m
        def nota(g):
            c.pole_angle = g
            bpy.context.view_layer.update()
            d = pb[baixo].head - K0
            return d.normalized().dot(dir_polo) if d.length > 1e-5 else -1
        best, v = 0.0, nota(0.0)
        for passo, n in ((math.radians(3), 60), (math.radians(.2), 15), (math.radians(.02), 10)):
            base = best
            for k in range(-n, n + 1):
                g = base + k * passo
                x = nota(g)
                if x > v: best, v = g, x
        c.pole_angle = best
        nota(best)
        desloc = pb[baixo].head - K0
        pb[ctrl]["ik"] = 0.0
        print("POLO %s angulo=%.2f alinhamento com o polo=%.4f deslocamento=%s" % (baixo, math.degrees(best), v, tuple(round(x, 3) for x in desloc)))
    zera()
    if arm.animation_data: arm.animation_data.action = guardada


def _influencia(arm, v):
    """Liga/desliga o IK dos quatro membros (pela propriedade da troca FK/IK)."""
    for s, cima, baixo, ponta, ctrl, polo in CADEIAS:
        arm.pose.bones[ctrl]["ik"] = float(v)
    arm.update_tag()
    bpy.context.view_layer.update()


def _ajustar_polo(pb, cad, ppolo, ref):
    """Gira o polo em torno do eixo raiz->ponta até o cotovelo/joelho cair
    no lugar do clipe original (o clipe tem torção que muda por quadro)."""
    s, cima, baixo, ponta, ctrl, polo = cad
    A = pb[cima].head.copy(); C = pb[ctrl].head.copy()
    eixo = (C - A).normalized()
    def erro(th):
        q = Matrix.Rotation(th, 4, eixo)
        pp = A + q.to_3x3() @ (ppolo - A)
        p = pb[polo]
        p.matrix = Matrix.Translation(pp) @ p.bone.matrix_local.to_quaternion().to_matrix().to_4x4()
        bpy.context.view_layer.update()
        return (pb[baixo].head - ref).length
    best, e = 0.0, erro(0.0)
    if e < .002: return
    for passo, n in ((math.radians(4), 45), (math.radians(.5), 8), (math.radians(.06), 8)):
        base = best
        for k in range(-n, n + 1):
            th = base + k * passo
            v = erro(th)
            if v < e: best, e = th, v
    erro(best)


def casar_controles(arm, act):
    """Coloca os controles sobre a pose FK de cada quadro e grava as chaves,
    para que o clipe com IK ligado reproduza o original. Depois mede."""
    sc = bpy.context.scene
    arm.animation_data.action = act
    f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
    pb = arm.pose.bones
    fk = {}
    _polo_anterior.clear()
    for f in range(f0, f1 + 1):
        _influencia(arm, 0)
        sc.frame_set(f)
        alvo = {}
        for s, cima, baixo, ponta, ctrl, polo in CADEIAS:
            alvo[(ctrl, polo)] = _alvos_fk(pb, cima, baixo, ponta)
            fk[(f, baixo)] = pb[baixo].head.copy(); fk[(f, ponta)] = pb[ponta].head.copy()
            fk[(f, ponta, "q")] = pb[ponta].matrix.to_quaternion()
            for n in (cima, baixo): fk[(f, n, "q")] = pb[n].matrix.to_quaternion()
        _influencia(arm, 1)
        for (ctrl, polo), (mctrl, ppolo) in alvo.items():
            _por_controles(pb, ctrl, polo, mctrl, ppolo)
            cad = [c for c in CADEIAS if c[4] == ctrl][0]
            _ajustar_polo(pb, cad, ppolo, fk[(f, cad[2])])
            for n in (ctrl, polo):
                pb[n].keyframe_insert("location", frame=f)
                pb[n].keyframe_insert("rotation_quaternion", frame=f)
    # O FK original continua no clipe (ik=0 reproduz o jogo exatamente).
    # Medida do salto se o IK for ligado em cada quadro:
    pior_pos, pior_rot, onde = 0.0, 0.0, ""
    pior_tor, onde_tor = 0.0, ""
    _influencia(arm, 1)
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        for s, cima, baixo, ponta, ctrl, polo in CADEIAS:
            for n in (baixo, ponta):
                e = (pb[n].head - fk[(f, n)]).length
                if e > pior_pos: pior_pos, onde = e, "%s f%d" % (n, f)
            r = math.degrees(pb[ponta].matrix.to_quaternion().rotation_difference(fk[(f, ponta, "q")]).angle); r = min(r, 360 - r)
            pior_rot = max(pior_rot, r)
            for n in (cima, baixo):
                t = math.degrees(pb[n].matrix.to_quaternion().rotation_difference(fk[(f, n, "q")]).angle); t = min(t, 360 - t)
                if t > pior_tor: pior_tor, onde_tor = t, "%s f%d" % (n, f)
    _influencia(arm, 0)
    print("CASADO %s quadros %d-%d | salto ao ligar IK: posicao=%.4f m (%s) mao/pe=%.2f° torcao de osso=%.1f° (%s)" % (act.name, f0, f1, pior_pos, onde, pior_rot, pior_tor, onde_tor))


def assar(arm, act):
    """Grava a pose final (com IK) nos ossos de deformação, quadro a quadro."""
    sc = bpy.context.scene
    arm.animation_data.action = act
    f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='POSE')
    bpy.ops.pose.select_all(action='DESELECT')
    for pb in arm.pose.bones:
        # Blender 5 moveu a seleção para o PoseBone; até o 4.x fica no Bone.
        (pb if hasattr(pb, "select") else pb.bone).select = pb.bone.use_deform
    bpy.ops.nla.bake(frame_start=f0, frame_end=f1, only_selected=True, visual_keying=True,
                     clear_constraints=False, use_current_action=False, bake_types={'POSE'})
    novo = arm.animation_data.action
    novo.name = act.name.replace("_MiguelRig", "") + "_assado"
    bpy.ops.object.mode_set(mode='OBJECT')
    return novo


def exportar(entrada, saida, nome_acao=None):
    bpy.ops.wm.open_mainfile(filepath=entrada)
    bpy.context.scene.render.fps = 30
    arm = armadura()
    acoes = [a for a in bpy.data.actions if not a.name.endswith("_assado")]
    if nome_acao:
        acoes = [a for a in acoes if a.name.startswith(nome_acao)]
    assadas = []
    for act in acoes:
        assadas.append(assar(arm, act))
    for b in arm.pose.bones:
        for c in list(b.constraints):
            b.constraints.remove(c)
    # Só as ações assadas vão para o glb; ossos de controle ficam de fora.
    for a in list(bpy.data.actions):
        if a not in assadas:
            bpy.data.actions.remove(a)
    arm.animation_data.action = assadas[0]
    bpy.ops.export_scene.gltf(filepath=saida, export_format='GLB', export_def_bones=True,
                              export_animations=True, export_animation_mode='ACTIONS',
                              export_force_sampling=True, export_frame_step=1,
                              export_anim_single_armature=True, export_optimize_animation_size=False)
    print("EXPORTADO", saida, [a.name for a in assadas])


def poses(entrada, pasta):
    """Poses de aceitação (skill blender-character-workflow): neutra, alcance,
    dobra extrema de cotovelo e joelho, torção do tronco. Frente e perfil."""
    import os
    bpy.ops.wm.open_mainfile(filepath=entrada)
    sc = bpy.context.scene
    arm = armadura()
    arm.animation_data.action = None
    pb = arm.pose.bones
    for p in pb:
        p.location = (0, 0, 0); p.rotation_quaternion = (1, 0, 0, 0)
    mw = arm.matrix_world

    def reset():
        for p in pb:
            p.location = (0, 0, 0); p.rotation_quaternion = (1, 0, 0, 0)
        _influencia(arm, 1)

    def mover(nome, delta_mundo):
        p = pb[nome]
        m = p.matrix.copy()
        m.translation = m.translation + mw.inverted().to_3x3() @ Vector(delta_mundo)
        p.matrix = m
        bpy.context.view_layer.update()

    def girar(nome, eixo, graus):
        p = pb[nome]
        p.rotation_quaternion = p.rotation_quaternion @ Matrix.Rotation(math.radians(graus), 4, eixo).to_quaternion()
        bpy.context.view_layer.update()

    def medir():
        out = {}
        for s, lado, sx in LADOS:
            for a, b, c in ((lado + "UpperArm", lado + "LowerArm", lado + "Hand"),
                            (lado + "UpperLeg", lado + "LowerLeg", lado + "Foot")):
                u = pb[b].head - pb[a].head; f = pb[c].head - pb[b].head
                out[b] = round(math.degrees(u.angle(f)), 1)
        alvo_m = (mw @ pb["CTRL_mao.L"].head - mw @ pb["LeftHand"].head).length
        alvo_p = (mw @ pb["CTRL_pe.L"].head - mw @ pb["LeftFoot"].head).length
        out["erro_mao"] = round(alvo_m, 4); out["erro_pe"] = round(alvo_p, 4)
        return out

    os.makedirs(pasta, exist_ok=True)
    malha = [o for o in bpy.data.objects if o.type == 'MESH'][0]
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam)
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = 2.0
    sc.camera = cam
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'TEXTURE'
    sc.render.resolution_x, sc.render.resolution_y = 480, 600
    centro = Vector((0, 0, .85))

    def foto(nome):
        for vista, pos in (("frente", (0, -4, .85)), ("perfil", (4, 0, .85))):
            cam.location = pos
            cam.rotation_euler = (centro - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
            sc.render.filepath = os.path.join(pasta, "%s_%s.png" % (nome, vista))
            bpy.ops.render.render(write_still=True)

    testes = []
    reset(); testes.append(("neutra", medir())); foto("neutra")
    # Alcance: mão esquerda à frente na altura do ombro (perto do limite).
    reset(); ombro = mw @ pb["LeftUpperArm"].head; mao = mw @ pb["LeftHand"].head
    comp = (mw @ pb["LeftLowerArm"].head - ombro).length + (mao - mw @ pb["LeftLowerArm"].head).length
    alvo = ombro + Vector((0.04, -.85 * comp, 0)); mover("CTRL_mao.L", alvo - mao)
    testes.append(("alcance", medir())); foto("alcance")
    # Dobra extrema do cotovelo: mão no ombro.
    reset(); mover("CTRL_mao.L", (mw @ pb["LeftUpperArm"].head + Vector((0, -.08, -.02))) - (mw @ pb["LeftHand"].head))
    testes.append(("cotovelo", medir())); foto("cotovelo")
    # Agachamento: quadril desce 30 cm, pés plantados (joelhos dobram pelo IK).
    reset(); girar("Hips", 'X', 0); pb["Hips"].location = pb["Hips"].location
    m = pb["Hips"].matrix.copy(); m.translation += mw.inverted().to_3x3() @ Vector((0, .05, -.30)); pb["Hips"].matrix = m
    bpy.context.view_layer.update(); testes.append(("agachar", medir())); foto("agachar")
    # Torção do tronco 35° (FK), braços acompanham pelo ombro.
    reset()
    for n in ("Spine", "Chest", "UpperChest"):
        girar(n, 'Y', 12)
    testes.append(("torcao", medir())); foto("torcao")
    for nome, m in testes:
        print("POSE", nome, m)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    if a[0] == "montar": montar(a[1], a[2])
    elif a[0] == "exportar": exportar(a[1], a[2], a[3] if len(a) > 3 else None)
    elif a[0] == "poses": poses(a[1], a[2])
