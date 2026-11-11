"""Cena a dois da morte por punhalada: Miguel e cultista com os rigs do jogo
(tools/blender/rig_miguel.py), posicionados e sincronizados como em
godot-3d/capitulo1/morte.gd. Mede nas MALHAS (não só nos ossos):
  - interpenetração manto x corpo do Miguel, quadro a quadro;
  - ponta da lâmina dentro do corpo do Miguel no contato;
  - mãos do Miguel em relação à ferida.

Uso:
  blender -b --python cena_punhalada.py -- montar <miguel_rig.blend> <cultista_rig.blend> <saida.blend>
  blender -b --python cena_punhalada.py -- medir <cena.blend> [pasta_png]
  blender -b --python cena_punhalada.py -- corrigir <cena.blend> <saida.blend>
  blender -b --python cena_punhalada.py -- exportar <cena.blend> <miguel.glb> <cultista.glb>
"""
import bpy, sys, math, os
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
sys.path.insert(0, os.path.dirname(__file__))
import rig_miguel as R

FPS = 30
DISTANCIA = .62          # morte.gd
CONTATO = 2.13           # morte.gd
REACAO_CLIPE = .45       # morte.gd
ATRASO = CONTATO - REACAO_CLIPE
LAMINA = .33             # comprimento do punhal no jogo (0,01 a 0,33 do cabo)
F_CONTATO = round(CONTATO * FPS)
# Altura do quadril no jogo no quadro do golpe (espaço do ator), medida por
# tests/capitulo1_morte_test.gd (linha DBG3). Refazer se o modelo mudar.
QUADRIL_JOGO = {"M": (F_CONTATO, .806), "C": (F_CONTATO, 1.025)}


def _pegar(blend, prefixo):
    """Traz armadura+malha+ações de um .blend de rig, renomeando com prefixo."""
    with bpy.data.libraries.load(blend, link=False) as (src, dst):
        dst.objects = list(src.objects)
        dst.actions = list(src.actions)
    raiz = None
    for o in dst.objects:
        if o is None: continue
        bpy.context.scene.collection.objects.link(o)
        o.name = prefixo + o.name
        if o.parent is None: raiz = o
    for a in dst.actions:
        a.name = prefixo + a.name.replace("_MiguelRig", "")
    arm = [o for o in dst.objects if o and o.type == 'ARMATURE'][0]
    malha = [o for o in dst.objects if o and o.type == 'MESH' and o.parent == arm][0]
    return raiz, arm, malha


def _frente(arm):
    """Para onde o corpo aponta: do tornozelo aos dedos dos dois pés (os dedos
    sempre apontam para a frente), em repouso e no plano."""
    mw = arm.matrix_world
    d = Vector()
    for lado in ("Left", "Right"):
        d += (mw @ arm.data.bones[lado + "Toes"].head_local) - (mw @ arm.data.bones[lado + "Foot"].head_local)
    d.z = 0
    return d.normalized()


def montar(miguel_blend, cultista_blend, saida):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = FPS
    rm, am, mm = _pegar(miguel_blend, "M_")
    rc, ac, mc = _pegar(cultista_blend, "C_")
    # Os modelos exportados do jogo olham para -Y no Blender (medido pelos pés,
    # conferido pela frente). Miguel na origem girado 180° (olhando +Y);
    # cultista a DISTANCIA à frente olhando -Y.
    # (O glTF cria os objetos em modo quatérnio: rotation_euler seria ignorado.)
    for r in (rm, rc): r.rotation_mode = 'XYZ'
    rm.location = (0, 0, 0); rm.rotation_euler = (0, 0, math.pi)
    rc.location = (0, DISTANCIA, 0); rc.rotation_euler = (0, 0, 0)
    bpy.context.view_layer.update()
    for nome, arm, rumo in (("Miguel", am, 1), ("cultista", ac, -1)):
        frente = _frente(arm)
        print("FRENTE", nome, tuple(round(x, 2) for x in frente))
        assert frente.y * rumo > .7, "%s não está de frente para o outro" % nome
    # Cultista: o clipe do golpe desde o quadro 0.
    ac.animation_data.action = bpy.data.actions["C_U_CultistaPunhal"]
    # Miguel: Idle até o ATRASO, depois a reação (NLA, como o jogo faz).
    am.animation_data.action = None
    tr = am.animation_data.nla_tracks.new(); tr.name = "morte"
    f_atraso = ATRASO * FPS
    s1 = tr.strips.new("idle", 0, bpy.data.actions["M_Idle"])
    s1.extrapolation = 'HOLD'
    s1.frame_end = f_atraso + 6   # cobre a entrada da reação (sem cair no repouso)
    tr2 = am.animation_data.nla_tracks.new(); tr2.name = "reacao"
    s2 = tr2.strips.new("reacao", int(f_atraso), bpy.data.actions["M_U_MortePunhal"])
    s2.blend_in = 4
    sc.frame_start, sc.frame_end = 0, int(f_atraso + 119)
    # O importador glTF do Blender soma a altura de repouso do quadril duas
    # vezes: o corpo deformado flutua, e cada um numa altura diferente
    # (Miguel 0,86 m, cultista 0,93 m); o ator do jogo ainda ajusta o modelo.
    # Calibra cada raiz pela altura do quadril MEDIDA NO JOGO no quadro do golpe
    # (QUADRIL_JOGO). A ida e volta não muda: as raízes não vão para o clipe.
    for raiz, arm, chave in ((rm, am, "M"), (rc, ac, "C")):
        f, alvo = QUADRIL_JOGO[chave]
        sc.frame_set(f)
        bruto = (arm.matrix_world @ arm.pose.bones["Hips"].head).z
        raiz.location.z -= bruto - alvo
        bpy.context.view_layer.update()
        print("APOIO", raiz.name, "descido %.4f m (quadril no jogo %.3f m no quadro %d)" % (bruto - alvo, alvo, f))
    _punhal(ac, am)
    bpy.ops.wm.save_as_mainfile(filepath=saida)
    print("CENA", saida, "atraso=%.2f s contato=f%d" % (ATRASO, F_CONTATO))


def _punhal(ac, am):
    """Punhal preso à mão direita do cultista, apontado (no quadro do golpe)
    da mão ao peito do Miguel — mesmo critério de morte.gd (LAMINA_LOCAL)."""
    sc = bpy.context.scene
    sc.frame_set(F_CONTATO)
    mao = ac.matrix_world @ ac.pose.bones["RightHand"].matrix
    peito = am.matrix_world @ am.pose.bones["Chest"].head
    d = (peito - mao.translation).normalized()
    me = bpy.data.meshes.new("punhal")
    w, t = .045 / 2, .014 / 2
    vs = [(x, y, z) for y in (.01, LAMINA) for x in (-w, w) for z in (-t, t)]
    fs = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    me.from_pydata(vs, [], fs)
    ob = bpy.data.objects.new("Punhal", me); sc.collection.objects.link(ob)
    ob.parent = ac; ob.parent_type = 'BONE'; ob.parent_bone = "RightHand"
    # Orientação no mundo: +Y local do punhal = d; posição = punho.
    rot = d.to_track_quat('Y', 'Z').to_matrix().to_4x4()
    alvo_mundo = Matrix.Translation(mao.translation) @ rot
    bpy.context.view_layer.update()
    ob.matrix_world = alvo_mundo
    print("PUNHAL direção no golpe", tuple(round(x, 3) for x in d))


def _bvh(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = ev.to_mesh()
    m = ob.matrix_world
    vs = [m @ v.co for v in me.vertices]
    ps = [tuple(p.vertices) for p in me.polygons]
    regiao = []
    grupos = {g.index: g.name for g in ob.vertex_groups}
    for v in ob.data.vertices:
        melhor = max(v.groups, key=lambda g: g.weight, default=None)
        regiao.append(grupos[melhor.group] if melhor else "")
    ev.to_mesh_clear()
    return BVHTree.FromPolygons(vs, ps), vs, ps, regiao


def _dentro(bvh, p, vs_count=None):
    """Ponto dentro da malha fechada? (paridade de raio em 3 direções)."""
    votos = 0
    for d in (Vector((0, 0, 1)), Vector((1, .13, .07)).normalized(), Vector((-.2, 1, .1)).normalized()):
        n, q = 0, p.copy()
        for _ in range(20):
            hit = bvh.ray_cast(q, d)
            if hit[0] is None: break
            n += 1; q = hit[0] + d * 1e-4
        votos += n % 2
    return votos >= 2


def medir(cena, pasta=None):
    bpy.ops.wm.open_mainfile(filepath=cena)
    sc = bpy.context.scene
    am = bpy.data.objects["M_MiguelRig"]; ac = bpy.data.objects["C_MiguelRig"]
    mm = [o for o in bpy.data.objects if o.type == 'MESH' and o.parent == am][0]
    mc = [o for o in bpy.data.objects if o.type == 'MESH' and o.parent == ac][0]
    pun = bpy.data.objects["Punhal"]
    fim = int(sc.frame_end)
    toque = []; pior = (0, -1, ""); prof = []
    ponta_dentro = []
    for f in range(0, fim + 1, 2):
        sc.frame_set(f)
        bm, vm, pm, reg = _bvh(mm)
        bc, vc, pc, _ = _bvh(mc)
        pares = bm.overlap(bc)
        if pares and f % 6 == 0:
            fundo = 0.0
            for a, b in pares[:400]:
                for vi in pm[a]:
                    if _dentro(bc, vm[vi]):
                        loc, nrm, idx, dist = bc.find_nearest(vm[vi])
                        if dist and dist > fundo: fundo = dist
            prof.append((f, round(fundo, 3)))
        if pares:
            regs = {}
            for a, b in pares:
                for vi in pm[a]:
                    regs[reg[vi]] = regs.get(reg[vi], 0) + 1
            top = max(regs, key=regs.get)
            toque.append((f, len(pares), top))
            if len(pares) > pior[0]: pior = (len(pares), f, top)
        ponta = pun.matrix_world @ Vector((0, LAMINA, 0))
        if abs(f - F_CONTATO) <= 10:
            ponta_dentro.append((f, _dentro(bm, ponta)))
    print("TOQUE quadros com interpenetração malha x malha: %d de %d; pior f%d (%d pares, região %s)" % (len(toque), fim // 2 + 1, pior[1], pior[0], pior[2]))
    faixas = {}
    for f, n, r in toque:
        faixas.setdefault(r, []).append(f)
    for r, fs in faixas.items():
        print("  região %s: quadros %d-%d (%d amostras)" % (r, min(fs), max(fs), len(fs)))
    print("PROFUNDIDADE (quadro, m que o Miguel entra no manto):", prof)
    print("PONTA dentro do corpo do Miguel perto do contato:", [f for f, d in ponta_dentro if d], "de", [f for f, d in ponta_dentro])
    # Mãos do Miguel x ferida (ponto de entrada da lâmina no golpe).
    sc.frame_set(F_CONTATO)
    ferida_m = (am.matrix_world @ am.pose.bones["Chest"].matrix).inverted() @ (pun.matrix_world @ Vector((0, LAMINA * .6, 0)))
    dist = []
    for f in range(F_CONTATO, F_CONTATO + 60, 6):
        sc.frame_set(f)
        fer = am.matrix_world @ am.pose.bones["Chest"].matrix @ ferida_m
        dist.append((f, round((am.matrix_world @ am.pose.bones["LeftHand"].head - fer).length, 3),
                     round((am.matrix_world @ am.pose.bones["RightHand"].head - fer).length, 3)))
    print("MAOS x FERIDA (quadro, esquerda, direita):", dist)
    if pasta: _fotos(pasta)


def _fotos(pasta):
    os.makedirs(pasta, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'TEXTURE'
    sc.render.resolution_x, sc.render.resolution_y = 480, 480
    cam = bpy.data.objects.get("cam") or bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    if cam.name not in sc.collection.objects: sc.collection.objects.link(cam)
    sc.camera = cam; cam.data.lens = 35
    centro = Vector((0, DISTANCIA * .5, 1.05))
    for f in (int(1.0 * FPS), int(1.75 * FPS), int(2.02 * FPS), F_CONTATO, F_CONTATO + 7, int(2.9 * FPS), int(3.6 * FPS), int(4.4 * FPS)):
        sc.frame_set(f)
        for vista, pos in (("lado", (4.6, DISTANCIA * .5, 1.25)), ("tres4", (-2.6, -2.2, 1.6))):
            cam.location = pos
            cam.rotation_euler = (centro - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
            sc.render.filepath = os.path.join(pasta, "f%03d_%s.png" % (f, vista))
            bpy.ops.render.render(write_still=True)


def _ferida_local(am, pun):
    """Ponto onde a lâmina entra, no espaço do osso Chest do Miguel (segue o
    tronco quando ele dobra)."""
    sc = bpy.context.scene
    sc.frame_set(F_CONTATO)
    peito = am.matrix_world @ am.pose.bones["Chest"].matrix
    return peito.inverted() @ (pun.matrix_world @ Vector((0, LAMINA * .6, 0)))


# Recuo do cultista (quadros da CENA = quadros do clipe dele): depois de puxar a
# lâmina ele recua com dois passos, pés plantados pelo IK. A raiz (o ator no
# jogo) faz a mesma curva em morte.gd (RECUO, RECUO_INICIO, RECUO_DUR).
RECUO = .45
RECUO_F = (68, 98)
PASSOS = (("R", 70, 81), ("L", 80, 92))
ALTURA_PASSO = .06


def _suave(k):
    k = max(0.0, min(1.0, k)); return k * k * (3 - 2 * k)


def recuo_em(f):
    return RECUO * _suave((f - RECUO_F[0]) / (RECUO_F[1] - RECUO_F[0]))


def recuar_cultista(sc):
    ac = bpy.data.objects["C_MiguelRig"]
    rc = ac
    while rc.parent: rc = rc.parent
    y0 = rc.location.y
    act = ac.animation_data.action
    pb = ac.pose.bones
    tras = (rc.matrix_world.to_3x3() @ Vector((0, 1, 0))).normalized()   # costas do cultista
    tras = -tras if tras.y < 0 else tras
    # Pés plantados desde o quadro 0: no clipe original ele recuava 1,1 m ao
    # erguer o punhal; o jogo descarta o quadril horizontal e os pés arrastavam.
    f_ini, f_fim = int(act.frame_range[0]), int(act.frame_range[1])
    sc.frame_set(f_ini)
    plantado = {s: ac.matrix_world @ pb["CTRL_pe." + s].head for s in ("L", "R")}
    rot_pe = {s: pb["CTRL_pe." + s].matrix.to_quaternion() for s in ("L", "R")}
    for f in range(f_ini, f_fim + 1):
        rc.location.y = y0 + recuo_em(f) * (1 if tras.y > 0 else -1)
        rc.keyframe_insert("location", index=1, frame=f)
        sc.frame_set(f)
        inv = ac.matrix_world.inverted()
        for s, a, b in PASSOS:
            u = max(0.0, min(1.0, (f - a) / (b - a)))
            # O pé descola antes de andar (sem arrastar o calcanhar) e assenta
            # antes de parar: horizontal entre 15% e 85% do passo.
            k = _suave((u - .15) / .70)
            alvo = plantado[s] + tras * RECUO * k
            alvo.z += ALTURA_PASSO * math.sin(math.pi * u)
            p = pb["CTRL_pe." + s]
            m = rot_pe[s].to_matrix().to_4x4(); m.translation = inv @ alvo; p.matrix = m
            bpy.context.view_layer.update()
            p.keyframe_insert("location", frame=f)
            p.keyframe_insert("rotation_quaternion", frame=f)
    for s in ("L", "R"):
        p = pb["CTRL_pe." + s]
        p["ik"] = 1.0; p.keyframe_insert('["ik"]', frame=f_ini)
    # Segura a pose final até o corte (o clipe acabava antes e o jogo trocava
    # de animação no meio da cena), com uma respiração leve no peito.
    sc.frame_set(f_fim)
    fim_extra = f_fim + 32
    poses = {b.name: (b.location.copy(), b.rotation_quaternion.copy()) for b in pb}
    for f in range(f_fim + 1, fim_extra + 1):
        for b in pb:
            l, q = poses[b.name]
            b.location = l; b.rotation_quaternion = q
            if b.name == "Chest":
                b.rotation_quaternion = q @ Matrix.Rotation(math.radians(1.2 * math.sin((f - f_fim) / 30 * math.pi * 1.6)), 4, 'X').to_quaternion()
            b.keyframe_insert("location", frame=f); b.keyframe_insert("rotation_quaternion", frame=f)
        rc.keyframe_insert("location", index=1, frame=f)
    print("RECUO cultista %.2f m em f%d-f%d, passos %s" % (RECUO, RECUO_F[0], RECUO_F[1], PASSOS))


# Janela das mãos na ferida, em quadros DO CLIPE U_MortePunhal (30 fps):
# a reação começa em 0,45 s (f13), mas as mãos só cobrem a ferida quando o
# cultista puxa a lâmina (antes disso o braço atravessava as mãos dele); solta ao cair.
MAOS_IN = (20, 31)   # depois que o cultista puxa a lâmina (cena f68-84)
MAOS_OUT = (84, 94)


def corrigir(cena, saida):
    bpy.ops.wm.open_mainfile(filepath=cena)
    sc = bpy.context.scene
    am = bpy.data.objects["M_MiguelRig"]
    pun = bpy.data.objects["Punhal"]
    ferida = _ferida_local(am, pun)
    act = bpy.data.actions["M_U_MortePunhal"]
    # Avalia o clipe sozinho (sem NLA) para gravar chaves nos quadros do clipe.
    am.animation_data.use_nla = False
    am.animation_data.action = act
    pb = am.pose.bones
    mw = am.matrix_world
    inv = mw.inverted()
    f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
    for f in range(f0, f1 + 1):
        if f < MAOS_IN[0] - 1 or f > MAOS_OUT[1] + 1:
            continue
        sc.frame_set(f)
        peito = mw @ pb["Chest"].matrix
        fer = peito @ ferida
        # Normal do corpo na ferida: do eixo da coluna para a ferida.
        eixo = mw @ pb["Chest"].head
        normal = (fer - eixo); normal.z *= .3; normal.normalize()
        lateral = (mw.to_3x3() @ Vector((1, 0, 0))).normalized()
        for s, desloc in (("L", Vector((0, 0, -.03)) + lateral * .045), ("R", Vector((0, 0, .02)) - lateral * .035 + normal * .03)):
            alvo = fer + normal * .06 + desloc
            p = pb["CTRL_mao." + s]
            m = p.matrix.copy(); m.translation = inv @ alvo; p.matrix = m
            bpy.context.view_layer.update()
            p.keyframe_insert("location", frame=f)
    # Troca FK/IK com rampas suaves.
    for s in ("L", "R"):
        p = pb["CTRL_mao." + s]
        for f, v in ((MAOS_IN[0], 0.0), (MAOS_IN[1], 1.0), (MAOS_OUT[0], 1.0), (MAOS_OUT[1], 0.0)):
            p["ik"] = v
            p.keyframe_insert('["ik"]', frame=f)
    am.animation_data.action = None
    am.animation_data.use_nla = True
    recuar_cultista(sc)
    bpy.ops.wm.save_as_mainfile(filepath=saida)
    print("CORRIGIDO maos na ferida, ferida local=", tuple(round(x, 3) for x in ferida))


def exportar(cena, saida_miguel, prefixo="M_", acao="M_U_MortePunhal"):
    """Grava o clipe do Miguel (com as mãos na ferida) nos ossos de deformação
    e exporta só o Miguel, no formato que tools/importar_clipe_blender.gd lê."""
    bpy.ops.wm.open_mainfile(filepath=cena)
    sc = bpy.context.scene
    am = bpy.data.objects[prefixo + "MiguelRig"]
    act = bpy.data.actions[acao]
    am.animation_data.use_nla = False
    for t in list(am.animation_data.nla_tracks):
        am.animation_data.nla_tracks.remove(t)
    am.animation_data.action = act
    assada = R.assar(am, act)
    for b in am.pose.bones:
        for c in list(b.constraints):
            b.constraints.remove(c)
    manter = set()
    o = am
    while o: manter.add(o); o = o.parent
    manter |= set(am.children_recursive)
    for o in list(bpy.data.objects):
        if o not in manter:
            bpy.data.objects.remove(o)
    for a in list(bpy.data.actions):
        if a != assada: bpy.data.actions.remove(a)
    am.animation_data.action = assada
    bpy.ops.export_scene.gltf(filepath=saida_miguel, export_format='GLB', export_def_bones=True,
                              export_animations=True, export_animation_mode='ACTIONS',
                              export_force_sampling=True, export_frame_step=1,
                              export_anim_single_armature=True, export_optimize_animation_size=False)
    print("EXPORTADO", saida_miguel, assada.name)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    if a[0] == "montar": montar(a[1], a[2], a[3])
    elif a[0] == "medir": medir(a[1], a[2] if len(a) > 2 else None)
    elif a[0] == "corrigir": corrigir(a[1], a[2])
    elif a[0] == "exportar": exportar(a[1], a[2])
    elif a[0] == "exportar_cultista": exportar(a[1], a[2], "C_", "C_U_CultistaPunhal")
