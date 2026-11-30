"""Finalização "puxa pela perna": o perseguidor agarra o tornozelo direito do
Miguel em fuga, derruba e arrasta. Os dois clipes são autorados NA MESMA ORIGEM
(os dois atores ficam no mesmo ponto e com a mesma direção no jogo), então o
contato não depende de sincronizar posições por código.

Espaço do Blender: os dois olham para -Y (fuga para -Y; arrasto para +Y).
Controles por IK dos rigs de tools/blender/rig_miguel.py; o esqueleto de
deformação não é editado.

Uso (python com bpy, ou blender -b --python):
  finalizacao_puxa.py -- <miguel.blend> <pers.blend> <pasta_saida> [render]
  finalizacao_puxa.py -- exportar <pasta_saida/cena.blend> miguel|perseguidor <saida.glb>
Depois: godot --headless --path godot-3d -s tools/importar_clipe_blender.gd --
  <saida.glb> F_MiguelPuxado --quadril-do-modelo miguel --salvar
(e F_PerseguidorPuxa com --quadril-do-modelo cultista_perseguidor).
"""
import bpy, sys, os, math, json
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import anatomia_pernas
from mathutils import Vector, Matrix, Quaternion
from mathutils.bvhtree import BVHTree

FIM = 165               # 5,5 s a 30 fps
PEGA = 14               # quadro em que a mão fecha no tornozelo
# Altura mínima do osso dos dedos (a sola e a ponta ficam abaixo dele).
PISO_DEDOS = {"M_": .085, "C_": .074}
# Skeleton3D.motion_scale de cada modelo no Godot. A biblioteca guarda a posição
# do quadril dividida por ele; o glb exportado não multiplica de volta (sem isto
# o Miguel corre 0,8 m no ar). importar_clipe_blender.gd divide na volta.
MOTION_SCALE = {"M_": 0.47851551, "C_": 0.61102957}
V = lambda *a: Vector(a)
rad = math.radians


def suave(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def curva(chaves, f):
    """Interpolação cúbica monotônica (PCHIP): sem parar em cada chave e sem
    passar do valor (não afunda no chão por overshoot)."""
    xs = [k[0] for k in chaves]
    ys = np.array([k[1] for k in chaves], float)
    if ys.ndim == 1: ys = ys[:, None]
    f = min(max(f, xs[0]), xs[-1])
    n = len(xs)
    d = [(ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i]) for i in range(n - 1)]
    m = [d[0] * 0] * n
    for i in range(1, n - 1):
        for c in range(ys.shape[1]):
            if d[i - 1][c] * d[i][c] > 0:
                m[i] = m[i].copy(); m[i][c] = 2 / (1 / d[i - 1][c] + 1 / d[i][c])
    i = max(0, min(n - 2, next((j for j in range(n - 1) if f <= xs[j + 1]), n - 2)))
    h = xs[i + 1] - xs[i]; t = (f - xs[i]) / h
    r = ((2*t**3 - 3*t*t + 1) * ys[i] + (t**3 - 2*t*t + t) * h * m[i]
         + (-2*t**3 + 3*t*t) * ys[i + 1] + (t**3 - t*t) * h * m[i + 1])
    return float(r[0]) if len(r) == 1 else Vector(r.tolist())


class Corpo:
    def __init__(self, blend, prefixo, nome_acao):
        with bpy.data.libraries.load(blend, link=False) as (src, dst):
            dst.objects = list(src.objects); dst.actions = list(src.actions)
        for o in dst.objects:
            bpy.context.scene.collection.objects.link(o); o.name = prefixo + o.name
        for a in dst.actions: a.name = prefixo + a.name.replace("_MiguelRig", "")
        self.arm = [o for o in dst.objects if o.type == 'ARMATURE'][0]
        self.malha = [o for o in dst.objects if o.type == 'MESH' and o.parent == self.arm][0]
        self.pb = self.arm.pose.bones
        self.nome = nome_acao; self.prefixo = prefixo
        self.motion_scale = MOTION_SCALE[prefixo]
        ad = self.arm.animation_data or self.arm.animation_data_create()
        ad.action = None   # não limpar: os drivers da troca FK/IK moram aqui
        for t in list(ad.nla_tracks): ad.nla_tracks.remove(t)
        self.zera()
        # O esqueleto pode estar sob um nó com escala (o perseguidor está a 2,48x):
        # tudo que é posição entra e sai em metros do mundo.
        self.W = self.arm.matrix_world.copy(); self.Wi = self.W.inverted()
        assert self.W.to_quaternion().angle < 1e-3, "armadura com rotação no mundo"
        self.repouso = {b.name: b.matrix.copy() for b in self.pb}
        self.acao = None
        self.trajeto = None; self.quadro = 0
        self.tabelas = {l: [None] * (FIM + 1) for l in "LR"}
        self.q_ant = {}

    def comprimento(self, a, m, c):
        return (self.p(m) - self.p(a)).length + (self.p(c) - self.p(m)).length

    def alcance(self, raiz, alvo, minimo, maximo):
        """Mantém o alvo numa distância que não trava nem esmaga a junta."""
        d = Vector(alvo) - raiz
        L = max(minimo, min(maximo, d.length))
        return raiz + d.normalized() * L

    def zera(self):
        for p in self.pb:
            p.location = (0, 0, 0); p.scale = (1, 1, 1); p.rotation_mode = 'QUATERNION'; p.rotation_quaternion = (1, 0, 0, 0)
        self.ik_padrao()

    def ik_padrao(self):
        """Braços por IK; pernas por FK (ver anatomia_pernas.resolver_perna)."""
        for p in self.pb:
            if p.name.startswith("CTRL_"): p["ik"] = 1.0 if p.name.startswith("CTRL_mao") else 0.0
        self.arm.update_tag(); bpy.context.view_layer.update()

    def definir(self, osso, rot):
        """Orientação do osso = rot (relativa ao repouso), só por rotação local."""
        alvo = rot @ self.repouso[osso].to_quaternion()
        self.girar(osso, alvo @ self.pb[osso].matrix.to_quaternion().inverted())

    def perna(self, lado, tornozelo, dica, pe, joelho_min_z=.0, mistura=1.0):
        o = "Left" if lado == "L" else "Right"
        # pose que já está na perna (o clipe de corrida), para misturar sem torção
        antes = {n: self.pb[o + n].rotation_quaternion.copy() for n in ("UpperLeg", "LowerLeg", "Foot")}
        if mistura <= 0.0: return
        alvo = Vector(tornozelo); preso = self.prefixo == "M_" and lado == "R"
        for _ in range(6):
            fixo = self.trajeto[lado][self.quadro] if self.trajeto else None
            tab = [] if self.trajeto is None else None
            rt, rs, rf, k = anatomia_pernas.resolver_perna(self, lado, alvo, dica, pe, joelho_min_z, fixo, tab)
            if tab is not None: self.tabelas[lado][self.quadro] = tab
            for n, r in (("UpperLeg", rt), ("LowerLeg", rs), ("Foot", rf)):
                self.definir(o + n, r)
            falta = PISO_DEDOS[self.prefixo] - self.p(o + "Toes").z
            if preso or falta <= .004: break       # o tornozelo agarrado fica no trilho
            alvo.z += falta
        if mistura < 1.0:
            for n, q in antes.items():
                self.pb[o + n].rotation_quaternion = q.slerp(self.pb[o + n].rotation_quaternion, mistura)
            bpy.context.view_layer.update()

    def dedos_no_chao(self, lado, maximo=60.0):
        """Calcanhar erguido: os dedos dobram para assentar, em vez de espetar o piso."""
        o = "Left" if lado == "L" else "Right"
        if self.p(o + "Toes").z > .16: return
        pe = anatomia_pernas.delta(self, o + "Foot")
        plano = Quaternion((0, 0, 1), pe.to_euler().z)
        falta = pe.rotation_difference(plano)
        ang = math.degrees(falta.angle); ang = min(ang, 360 - ang)
        self.definir(o + "Toes", pe.slerp(plano, min(1.0, maximo / max(1e-3, ang))))

    def p(self, osso): return self.W @ self.pb[osso].head

    def pos_de(self, osso): return self.W @ self.pb[osso].matrix.translation

    def mat(self, pos, quat): return Matrix.LocRotScale(self.Wi @ Vector(pos), quat, None)

    def por(self, osso, pos, rot):
        """rot: rotação em espaço do mundo aplicada sobre o repouso do osso."""
        base = self.repouso[osso].to_quaternion()
        self.pb[osso].matrix = self.mat(pos, rot @ base)
        bpy.context.view_layer.update()

    def girar(self, osso, rot):
        """Gira o osso (e filhos) em torno da própria cabeça, eixos do mundo.
        Só a rotação local muda: atribuir a matriz criava escala nos dedos."""
        p = self.pb[osso]; q = p.matrix.to_quaternion()
        p.rotation_quaternion = (p.rotation_quaternion @ (q.inverted() @ rot @ q)).normalized()
        bpy.context.view_layer.update()

    def polo(self, nome, pos):
        self.pb[nome].matrix = self.mat(pos, self.repouso[nome].to_quaternion())
        bpy.context.view_layer.update()

    def mao(self, lado, pos, dedos, palma):
        """lado 'L'/'R'. dedos = direção punho->dedos; palma = normal da palma."""
        osso = ("Left" if lado == 'L' else "Right")
        r = self.repouso
        d0 = (r[osso + "MiddleProximal"].translation - r[osso + "Hand"].translation).normalized()
        n0 = Vector((-1 if lado == 'L' else 1, 0, 0))
        def base(d, n):
            d = d.normalized(); n = (n - d * n.dot(d)).normalized()
            return Matrix((d, n, d.cross(n))).transposed()
        q = (base(Vector(dedos), Vector(palma)) @ base(d0, n0).transposed()).to_quaternion()
        self.por("CTRL_mao." + lado, pos, q)

    def fechar_mao(self, lado, graus, dedos, palma):
        osso = "Left" if lado == 'L' else "Right"
        eixo = Vector(dedos).normalized().cross(Vector(palma).normalized())
        if eixo.length < 1e-3: return
        eixo.normalize()
        for dedo in ("Index", "Middle", "Ring", "Little"):
            for parte in ("Proximal", "Intermediate", "Distal"):
                n = osso + dedo + parte
                if n in self.pb: self.girar(n, Quaternion(eixo, rad(graus)))

    def gravar(self, f):
        for p in self.pb:
            if p.name.startswith(("CTRL_", "POLO_")):
                canais = ("location", "rotation_quaternion")
            elif p.name == "Hips": canais = ("location", "rotation_quaternion")
            else: canais = ("rotation_quaternion",)
            q = p.rotation_quaternion.copy()
            ant = self.q_ant.get(p.name)
            if ant is not None and q.dot(ant) < 0: p.rotation_quaternion = -q
            self.q_ant[p.name] = p.rotation_quaternion.copy()
            for c in canais: p.keyframe_insert(c, frame=f)


def Rx(g): return Quaternion((1, 0, 0), rad(g))   # + = inclina para a frente (-Y)
def Ry(g): return Quaternion((0, 1, 0), rad(g))   # inclinação lateral
def Rz(g): return Quaternion((0, 0, 1), rad(g))   # giro; + olha para +X


def amostrar_corrida(m, acao, quadro):
    """Pose do Sprint do jogo (controles já casados com o FK) num quadro."""
    m.zera()
    m.arm.animation_data.action = acao
    if hasattr(m.arm.animation_data, "action_slot") and m.arm.animation_data.action_slot is None:
        m.arm.animation_data.action_slot = acao.slots[0]
    bpy.context.scene.frame_set(int(quadro) % 20)
    bpy.context.view_layer.update()
    # quadril em metros reais; o corpo inteiro (e os controles casados) desce junto
    cru = m.pb["Hips"].matrix.translation.copy()
    delta = m.W.to_3x3() @ (cru * (m.motion_scale - 1.0))
    s = {"base": {p.name: (p.location.copy(), p.rotation_quaternion.copy()) for p in m.pb},
         "delta": delta,
         "pos": {n: m.p(n) + delta for n in ("Hips", "LeftFoot", "RightFoot", "LeftHand", "RightHand")}}
    m.arm.animation_data.action = None
    return s


def aplicar_base(m, s, desloc):
    for n, (l, q) in s["base"].items():
        m.pb[n].location = l; m.pb[n].rotation_quaternion = q
    m.ik_padrao()
    alvos = [n for n in s["base"] if n.startswith(("CTRL_", "POLO_"))] + ["Hips"]
    desloc = Vector(desloc) + s["delta"]
    for n in alvos:
        mt = m.pb[n].matrix.copy(); mt.translation += m.Wi.to_3x3() @ desloc; m.pb[n].matrix = mt
        bpy.context.view_layer.update()


# ----------------------------------------------------------------- MIGUEL ----
VEL_CORRIDA = 3.0       # m/s antes do agarrão


def y_corrida(f): return 0.75 - VEL_CORRIDA * f / 30.0


def arrasto(f):
    """Quanto o tornozelo já foi puxado para +Y: um tranco por passo da criatura."""
    return curva([(0, 0), (58, 0), (62, .02), (68, .27), (76, .33), (84, .38), (92, .72),
                  (100, .80), (108, .86), (116, 1.22), (124, 1.30), (132, 1.37),
                  (140, 1.76), (148, 1.84), (156, 2.14), (165, 2.30)], f)


class Miguel:
    def __init__(self, corpo):
        self.c = corpo
        self.sprint = bpy.data.actions["M_Sprint_ombro"]
        # Fase do Sprint em que a perna direita está esticada atrás no quadro da pegada.
        melhor = max(range(20), key=lambda ph: (lambda s: s["pos"]["RightFoot"].y - 2.5 * abs(s["pos"]["RightFoot"].z - .28))
                     (amostrar_corrida(corpo, self.sprint, PEGA + ph)))
        self.fase = melhor
        s = amostrar_corrida(corpo, self.sprint, PEGA + melhor)
        self.G = s["pos"]["RightFoot"] + V(0, y_corrida(PEGA), 0)   # ponto da pegada
        self.plantas = {}   # mãos presas no chão
        self.antes = {}
        self.guardado = {}

    def tornozelo(self, f):
        """Trajetória do tornozelo agarrado (é ele que a criatura segura)."""
        g = self.G
        z = curva([(PEGA, g.z), (20, .30), (31, .20), (40, .21), (56, .34), (66, .60), (100, .56), (140, .60), (165, .58)], f)
        x = curva([(PEGA, g.x), (31, -.17), (70, -.14), (165, -.15)], f)
        y = g.y + curva([(PEGA, 0), (17, -.07), (22, -.04), (31, .02), (48, .02), (56, .06)], min(f, 56)) + arrasto(f)
        return V(x, y, z)

    def pose(self, f):
        c = self.c
        if f < PEGA:
            s = amostrar_corrida(c, self.sprint, f + self.fase)
            aplicar_base(c, s, V(0, y_corrida(f), 0))
            return
        T = self.tornozelo(f)
        # Quadril: queda para a frente com a perna presa; depois arrastado atrás do tornozelo.
        q14 = V(0, y_corrida(PEGA), 0) + amostrar_corrida(c, self.sprint, PEGA + self.fase)["pos"]["Hips"]
        dist = curva([(PEGA, T.y - q14.y), (19, .62), (25, .60), (31, .60), (48, .59), (58, .56), (68, .55), (165, .55)], f)
        hz = curva([(PEGA, q14.z), (17, .78), (21, .62), (25, .43), (29, .25), (31, .175), (34, .21), (38, .18),
                    (50, .19), (58, .20), (66, .19), (165, .19)], f)
        hx = curva([(PEGA, q14.x), (25, -.01), (50, .02), (68, -.02), (92, .03), (116, -.03), (140, .03), (165, 0)], f)
        H = V(hx, T.y - dist, hz)
        pitch = curva([(PEGA, 18), (18, 34), (22, 52), (26, 68), (31, 88), (36, 82), (44, 78), (52, 76), (62, 86), (165, 86)], f)
        # Torce o quadril para a direita quando olha para trás.
        rolar = curva([(PEGA, 0), (36, 0), (48, 16), (58, 20), (66, 4), (96, -8), (118, 12), (140, -6), (165, 8)], f)
        giro = curva([(PEGA, 0), (44, 0), (54, -10), (66, 2), (96, 8), (118, -9), (140, 6), (165, -4)], f)
        if f < PEGA + 6:
            s = amostrar_corrida(c, self.sprint, f + self.fase)
            aplicar_base(c, s, V(0, y_corrida(f), 0))
            w = suave(PEGA - 1, PEGA + 6, f)
            qb = c.pb["Hips"].matrix.to_quaternion()
            qa = (Rz(giro) @ Ry(rolar) @ Rx(pitch)) @ c.repouso["Hips"].to_quaternion()
            H = c.p("Hips").lerp(H, w)
            c.pb["Hips"].matrix = c.mat(H, qb.slerp(qa, w))
            bpy.context.view_layer.update()
            for n in ("Spine", "Chest", "UpperChest", "Neck", "Head"):
                c.pb[n].rotation_quaternion = c.pb[n].rotation_quaternion.slerp(Quaternion(), w)
            bpy.context.view_layer.update()
        else:
            c.zera()
            c.por("Hips", H, Rz(giro) @ Ry(rolar) @ Rx(pitch))
        raiz = c.p("RightUpperLeg"); d = T - raiz
        if f >= PEGA and d.length > .640 - .015 * suave(PEGA, PEGA + 3, f):
            m = c.pb["Hips"].matrix.copy()
            m.translation += c.Wi.to_3x3() @ (d.normalized() * (d.length - (.640 - .015 * suave(PEGA, PEGA + 3, f))))
            c.pb["Hips"].matrix = m; bpy.context.view_layer.update()
            H = c.p("Hips")
        # Tronco e cabeça (negativo = arqueia para trás, rosto longe do chão).
        arco = curva([(PEGA, 0), (22, -4), (29, -6), (31, 2), (36, -9), (46, -13), (58, -10), (68, -5), (100, -9), (130, -4), (165, -7)], f)
        torce = curva([(PEGA, 0), (38, 0), (50, -22), (60, -26), (68, 0), (98, 10), (122, -18), (136, -20), (150, 0), (165, 4)], f)
        for n in ("Spine", "Chest", "UpperChest"):
            eixo = c.pb[n].matrix.to_quaternion() @ Vector((0, 1, 0))   # ao longo do tronco
            c.girar(n, Quaternion(eixo.normalized(), rad(torce / 3)))
            c.girar(n, Rx(arco))
        nuca = curva([(PEGA, 0), (20, -8), (28, -26), (31, -14), (36, -32), (50, -24), (70, -26), (130, -22), (165, -20)], f)
        olha = curva([(PEGA, 0), (40, 0), (50, -48), (62, -52), (70, 0), (112, 0), (124, -46), (140, -50), (152, -6), (165, 0)], f)
        for n in ("Neck", "Head"):
            c.girar(n, Rx(nuca)); c.girar(n, Rz(olha / 2))
        # Perna direita (presa): tornozelo no trilho; joelho para baixo quando deitado.
        pitch_pe = curva([(PEGA, 55), (22, 75), (31, 110), (165, 112)], f)
        self.pe("R", T, Rz(0) @ Rx(pitch_pe), H, f)
        # Perna esquerda: tenta o passo, joelho bate, empurra, chuta, se arrasta.
        # Perna livre: poses sempre medidas a partir do próprio quadril
        # (atrás = +Y, para o lado da cabeça = -Y).
        if True:
            rel = curva([
                (14, (.15, -.14, .30)),
                (19, (.15, -.08, .24)),
                (23, (.15, .16, .25)),
                (28, (.20, .42, .30)),     # joelho bate e fica para trás
                (33, (.19, .61, .14)),     # estendida, de bruços
                (39, (.24, .46, .36)),     # dobra procurando apoio
                (45, (.22, .59, .17)),     # empurra o chão
                (51, (.17, .45, .39)),     # recolhe: calcanhar sobe
                (55, (.11, .60, .34)),     # coice na direção da mão
                (58, (.18, .47, .38)),     # volta
                (64, (.21, .59, .17)),
                (72, (.21, .61, .14)),     # solto no tranco
                (82, (.24, .47, .35)),     # puxa o joelho para frear
                (89, (.23, .57, .21)),     # finca
                (96, (.19, .62, .14)),     # escorrega
                (105, (.16, .45, .39)),    # esperneia
                (112, (.22, .59, .18)),
                (120, (.24, .46, .36)),
                (128, (.20, .61, .15)),
                (137, (.16, .46, .38)),
                (145, (.24, .50, .31)),
                (153, (.21, .60, .16)),
                (165, (.20, .59, .18))], f)
            livre = V(rel.x, H.y + rel.y, rel.z)
        pp = curva([(PEGA + 6, 20), (26, 60), (33, 110), (46, 95), (55, 60), (70, 105), (165, 105)], f)
        self.pe("L", livre, Rx(pp), H, f)
        self.maos(f)

    def pe(self, lado, alvo, rot, H, f, mistura=1.0):
        c = self.c; sx = 1 if lado == 'L' else -1
        o = "Left" if lado == 'L' else "Right"
        # Dica do joelho: à frente na corrida; no chão (um pouco aberto) deitado.
        baixo = suave(PEGA + 8, 31, f)
        meio = (c.p(o + "UpperLeg") + Vector(alvo)) / 2
        dica = (meio + V(sx * .05, -.55, .05)).lerp(meio + V(sx * (.22 if lado == 'L' else .08), -.10, -.55), baixo)
        mistura = min(mistura, suave(PEGA - 1, PEGA + 5, f))
        c.perna(lado, Vector(alvo), dica, rot, .095 if f >= 28 else .0, mistura)

    def maos(self, f):
        """Mãos no chão: presas no mesmo ponto; se o corpo é puxado além do
        alcance, escorregam arranhando; levantam para agarrar de novo em
        quadros marcados (nunca as duas juntas)."""
        c = self.c
        TROCAS = {"L": [38, 52, 70, 86, 101, 119, 135, 151], "R": [45, 77, 93, 110, 127, 143, 158]}
        ALCANCE, DUR = .43, 6
        for lado, sx in (("L", 1), ("R", -1)):
            nome = "Left" if lado == 'L' else "Right"
            om = c.p(nome + "UpperArm")
            dedos = V(sx * .18, -1, -.05); palma = V(0, -.05, -1)
            def adiante():
                return V(om.x + sx * .13, om.y - .22, .06)
            if f < 26:
                alvo = V(om.x + sx * .09, om.y - curva([(PEGA, .20), (20, .27), (26, .24)], f),
                         om.z - curva([(PEGA, .22), (20, .18), (26, .30)], f))
                alvo.z = max(alvo.z, .06)
                ctl, pol = "CTRL_mao." + lado, "POLO_cotovelo." + lado
                if f < PEGA + 6:           # aqui o corpo ainda está no clipe de corrida
                    self.guardado[lado] = (c.pos_de(ctl) - om, c.pb[ctl].matrix.to_quaternion(), c.pos_de(pol) - om)
                g = self.guardado[lado]
                corrida = (om + g[0], g[1], om + g[2])
                c.mao(lado, c.alcance(om, alvo, .20, .45), dedos, palma)
                w = suave(PEGA - 1, 26, f)
                if w < 1:                      # sai da pose de corrida aos poucos
                    c.pb[ctl].matrix = c.mat(corrida[0].lerp(c.pos_de(ctl), w), corrida[1].slerp(c.pb[ctl].matrix.to_quaternion(), w))
                    bpy.context.view_layer.update()
                    cot = (om + c.pos_de(ctl)) / 2 + V(sx * .50, .10, .12)
                    c.polo(pol, corrida[2].lerp(cot, w))
                    if f == 25: self.antes[lado] = c.pos_de(ctl).copy()
                    continue
                trocando = True
            else:
                if lado not in self.plantas:
                    antes = c.pos_de("CTRL_mao." + lado) if f > 26 else self.antes[lado]
                    self.plantas[lado] = {"p": antes.copy(), "ini": 26, "de": antes.copy()}
                e = self.plantas[lado]
                if f in TROCAS[lado]:
                    e["ini"] = f; e["de"] = e["p"].copy()
                trocando = f < e["ini"] + DUR
                if trocando:
                    t = (f - e["ini"] + 1) / DUR
                    e["p"] = e["de"].lerp(adiante(), suave(0, 1, t))
                    alvo = e["p"] + V(0, 0, math.sin(math.pi * min(1, t)) * .10)
                else:
                    d = e["p"] - om
                    plano = V(d.x, d.y, 0); folga = math.sqrt(max(.01, ALCANCE ** 2 - (om.z - e["p"].z) ** 2))
                    if plano.length > folga:                      # arrasta a mão pelo chão
                        plano = plano.normalized() * folga
                        e["p"] = V(om.x + plano.x, om.y + plano.y, e["p"].z)
                    alvo = e["p"]
                c.mao(lado, c.alcance(om, alvo, .20, .45), dedos, palma)
            if f == 25: self.antes[lado] = c.pos_de("CTRL_mao." + lado).copy()
            if not trocando:
                c.fechar_mao(lado, 18, dedos, palma)
            cot = (om + c.pos_de("CTRL_mao." + lado)) / 2 + V(sx * .50, .10, .12)
            c.polo("POLO_cotovelo." + lado, cot)


# ------------------------------------------------------------- PERSEGUIDOR ----
def passos(f, plano, inicial, altura):
    """Pé preso no chão entre passos. plano: [(f_ini, f_fim, destino)]."""
    atual = Vector(inicial)
    for a, b, dest in plano:
        dest = Vector(dest)
        if f >= b: atual = dest; continue
        if f > a:
            t = (f - a) / (b - a)
            return atual.lerp(dest, suave(0, 1, t)) + V(0, 0, math.sin(math.pi * t) * altura), math.sin(math.pi * t)
        break
    return atual, 0.0


class Perseguidor:
    def __init__(self, corpo, miguel):
        self.c = corpo; self.m = miguel
        g = miguel.G
        self.y0 = g.y

    def pose(self, f, tornozelo_real):
        """Se o braço fosse travar (>0,84 m do ombro ao punho), o quadril se
        aproxima só o necessário e o corpo é posado de novo."""
        self.ajuste = Vector(); self.curvar = 0.0
        for _ in range(8):
            self._pose(f, tornozelo_real, self.ajuste)
            if f < PEGA or self.sobra.length < .003: break
            # de pé, o quadril quase não desce: quem alcança é o tronco
            desce = 1.0 - .55 * suave(10, 20, f) - .30 * suave(52, 68, f)
            self.ajuste += V(self.sobra.x, self.sobra.y, self.sobra.z * desce)
            self.curvar += self.sobra.length * 110 * suave(10, 20, f)

    def _pose(self, f, tornozelo_real, ajuste):
        c = self.c; g = self.y0
        c.zera()
        # Quadril: investida, meio ajoelhado na pegada, levanta curvado e recua.
        hy = g + curva([(0, 2.45), (6, 1.70), (11, 1.10), (PEGA, .80), (19, .76), (31, .80), (46, .85), (56, .90),
                        (68, 1.26), (76, 1.33), (84, 1.41), (92, 1.72), (100, 1.81), (108, 1.88), (116, 2.22),
                        (124, 2.30), (132, 2.38), (140, 2.75), (148, 2.84), (156, 3.13), (165, 3.28)], f)
        hz = curva([(0, 1.43), (5, 1.28), (10, 1.05), (PEGA, .96), (22, .94), (31, .94), (44, .97), (54, 1.02),
                    (62, 1.08), (68, 1.17), (76, 1.12), (84, 1.19), (92, 1.12), (100, 1.19), (108, 1.12),
                    (116, 1.19), (124, 1.12), (132, 1.19), (140, 1.12), (148, 1.20), (156, 1.14), (165, 1.20)], f)
        hx = curva([(0, 0), (12, .03), (31, .04), (66, .02), (84, .07), (100, -.06), (116, .07), (132, -.06), (148, .06), (165, 0)], f)
        pitch = curva([(0, 24), (6, 34), (11, 52), (PEGA, 64), (22, 66), (31, 63), (50, 58), (55, 48), (60, 56), (68, 52),
                       (76, 64), (84, 58), (92, 50), (100, 65), (108, 58), (116, 50), (124, 64), (132, 57),
                       (140, 49), (148, 62), (165, 44)], f)
        giro = curva([(0, 0), (PEGA, 8), (50, 6), (68, 10), (92, -2), (116, 10), (140, -2), (165, 4)], f)
        pitch = min(88.0, pitch + 14 * suave(52, 68, f) + self.curvar)
        c.por("Hips", V(hx, hy, hz) + ajuste, Rz(giro) @ Rx(pitch * .55))
        for n in ("Spine", "Chest", "UpperChest"):
            c.girar(n, Rx(pitch * .15))
        # Cabeça encara o Miguel; inclina de lado quando ele olha para trás.
        nuca = curva([(0, -18), (PEGA, -26), (46, -22), (68, -14), (140, -12), (156, -24), (165, -28)], f)
        lado_c = curva([(0, 0), (40, 0), (52, 22), (66, 8), (122, 6), (132, 26), (150, 24), (165, 8)], f)
        c.girar("Neck", Rx(nuca * .5)); c.girar("Head", Rx(nuca * .5)); c.girar("Head", Ry(lado_c))
        # Pés (z do tornozelo em repouso = .165).
        pr, lev_r = passos(f, [(0, 10, (-.22, g + .34, .17)), (57, 68, (-.26, g + .88, .17)), (84, 95, (-.24, g + 1.36, .17)),
                               (108, 119, (-.25, g + 1.86, .17)), (132, 143, (-.24, g + 2.38, .17)), (153, 163, (-.23, g + 2.86, .17))],
                            (-.20, g + 2.05, .17), .20)
        pl, lev_l = passos(f, [(4, 14, (.30, g + 1.84, .17)), 
                              
                               (96, 107, (.29, g + 2.30, .17)), (120, 131, (.30, g + 2.82, .17)), (144, 154, (.29, g + 3.34, .17))],
                            (.20, g + 2.80, .30), .22)
        apoio_ponta = suave(8, PEGA, f) * (1 - suave(50, 60, f))   # passada baixa: calcanhar só um pouco erguido
        for lado, pos, lev, sx in (("R", pr, lev_r, -1), ("L", pl, lev_l, 1)):
            ponta = lev * -12 + (apoio_ponta * 14 if lado == 'L' else 0)
            coxa = c.p(("Left" if sx > 0 else "Right") + "UpperLeg")
            meio = (coxa + pos) / 2
            frente = meio + V(sx * .30, -.90, .05)
            if lado == 'L': frente = frente.lerp(meio + V(.45, -.90, -.15), apoio_ponta)
            c.perna(lado, pos, frente, Rx(ponta), .07)
            c.dedos_no_chao(lado)
        self.mao_agarra(f, tornozelo_real)
        self.mao_livre(f)

    def mao_agarra(self, f, T):
        c = self.c
        self.braco = c.comprimento("RightUpperArm", "RightLowerArm", "RightHand")
        om = c.p("RightUpperArm")
        dedos = V(.92, -.25, -.30).normalized()      # atravessa o tornozelo
        palma = V(.15, -.25, -.95).normalized()      # palma por cima
        palma = (palma - dedos * palma.dot(dedos)).normalized()
        # Punho tal que o centro da palma encoste no tornozelo.
        punho = T - dedos * .085 - palma * .068
        if f < PEGA:
            # Alcance antecipado: a mão vem aberta, de cima e de trás.
            w = suave(2, PEGA, f)
            solto = om + V(-.26, -.16, -.50)
            punho = solto.lerp(punho + V(0, .10, .13) * (1 - suave(10, PEGA, f)), w)
        if f < PEGA:                                  # alcançando: nunca trava o braço
            punho = c.alcance(om, punho, .35 * self.braco, .975 * self.braco)
        d = punho - om
        self.sobra = d.normalized() * max(0.0, d.length - .955 * self.braco)
        c.mao("R", punho, dedos, palma)
        fecha = suave(PEGA - 1, PEGA + 2, f)
        c.fechar_mao("R", -10 + 56 * fecha, dedos, palma)
        c.polo("POLO_cotovelo.R", (om + punho) / 2 + V(-.80, .35, .10))
        self.erro_alcance = (c.p("RightHand") - punho).length

    def mao_livre(self, f):
        """Mão esquerda: sempre relativa ao ombro (não esmaga o braço)."""
        c = self.c
        om = c.p("LeftUpperArm")
        rel = curva([(0, (.14, -.42, -.50)), (8, (.30, -.30, -.40)), (PEGA, (.42, -.05, -.55)), (22, (.30, -.34, -.58)),
                     (46, (.28, -.30, -.60)), (54, (.38, -.42, -.30)), (62, (.30, -.12, -.68)), (76, (.36, -.20, -.62)),
                     (92, (.28, .02, -.72)), (108, (.38, -.22, -.60)), (124, (.28, .00, -.72)), (140, (.38, -.20, -.62)),
                     (156, (.30, -.30, -.55)), (165, (.24, -.38, -.50))], f)
        alvo = om + rel
        dedos = V(.15, -.45, -.88).normalized(); palma = V(-.9, -.3, -.1)
        c.mao("L", alvo, dedos, palma)
        c.fechar_mao("L", 16, dedos, palma)
        c.polo("POLO_cotovelo.L", (om + alvo) / 2 + V(.70, .55, .10))


# ------------------------------------------------------------------ MEDIDAS ----
def malha_mundo(corpo):
    dg = bpy.context.evaluated_depsgraph_get()
    ob = corpo.malha.evaluated_get(dg); me = ob.to_mesh()
    mw = ob.matrix_world
    vs = [mw @ v.co for v in me.vertices]
    me.calc_loop_triangles()
    tris = [tuple(t.vertices) for t in me.loop_triangles]
    ob.to_mesh_clear()
    return vs, tris


def grupos(corpo):
    idx = {g.index: g.name for g in corpo.malha.vertex_groups}
    return [idx[max(v.groups, key=lambda g: g.weight).group] if v.groups else "" for v in corpo.malha.data.vertices]


def dentro(pontos, quais, bvh, minimo=.025):
    """Vértices de um corpo dentro do outro (lado de dentro da face mais próxima,
    confirmado por paridade de raios)."""
    achados = []
    for i in quais:
        p = pontos[i]
        q, n, _, d = bvh.find_nearest(p, .20)
        if q is None or d < minimo or (p - q).dot(n) >= 0: continue
        votos = 0
        for dr in (V(.31, .12, .94), V(-.88, .41, .23), V(.17, -.97, .15)):
            o = p.copy(); cont = 0
            for _k in range(40):
                h = bvh.ray_cast(o, dr)
                if h[0] is None: break
                cont += 1; o = h[0] + dr * 1e-4
            votos += cont % 2
        if votos >= 2: achados.append((i, d))
    return achados


def dist_segmentos(a, b, c, d):
    melhor = 9
    for i in range(21):
        p = a.lerp(b, i / 20)
        v = d - c; t = max(0, min(1, (p - c).dot(v) / max(1e-9, v.length_squared)))
        melhor = min(melhor, (p - (c + v * t)).length)
    return melhor


def medir(f, M, C, gm, gc):
    vm, tm = malha_mundo(M); vc, tc = malha_mundo(C)
    bm = BVHTree.FromPolygons(vm, tm); bc = BVHTree.FromPolygons(vc, tc)
    torn = M.p("RightFoot"); punho = C.p("RightHand")
    pega = f >= PEGA - 2
    def fora_pega_m(i):
        return not (pega and gm[i] in ("RightFoot", "RightLowerLeg", "RightToes") and (vm[i] - torn).length < .24)
    def fora_pega_c(i):
        return not (pega and gc[i].startswith("Right") and ("Hand" in gc[i] or "LowerArm" in gc[i] or any(k in gc[i] for k in ("Index", "Middle", "Ring", "Little", "Thumb"))) and (vc[i] - torn).length < .26)
    a = dentro(vm, [i for i in range(len(vm)) if fora_pega_m(i)], bc)
    b = dentro(vc, [i for i in range(len(vc)) if fora_pega_c(i)], bm)
    def resumo(l, g):
        if not l: return (0, 0.0, "")
        pior = max(l, key=lambda x: x[1])
        return (len(l), round(pior[1], 3), g[pior[0]])
    chao_m = min(range(len(vm)), key=lambda i: vm[i].z); chao_c = min(range(len(vc)), key=lambda i: vc[i].z)
    def flex(c, a_, b_, d_):
        u = c.p(b_) - c.p(a_); w = c.p(d_) - c.p(b_)
        return math.degrees(u.angle(w))
    centro = M.p("RightFoot")
    palma = (C.p("RightHand") + C.p("RightMiddleProximal")) / 2
    alvo_err = {}
    for nome, cp in (("M", M), ("C", C)):
        for l, lado in (("L", "Left"), ("R", "Right")):
            alvo_err[nome + lado + "mao"] = (cp.p(lado + "Hand") - cp.pos_de("CTRL_mao." + l)).length
    juntas = {}
    for nome, cp in (("M", M), ("C", C)):
        for l in ("Left", "Right"):
            juntas[nome + l + "cotovelo"] = flex(cp, l + "UpperArm", l + "LowerArm", l + "Hand")
            juntas[nome + l + "joelho"] = flex(cp, l + "UpperLeg", l + "LowerLeg", l + "Foot")
    return {"f": f, "M_em_C": resumo(a, gm), "C_em_M": resumo(b, gc),
            "chao_M": (round(vm[chao_m].z, 3), gm[chao_m]), "chao_C": (round(vc[chao_c].z, 3), gc[chao_c]),
            "palma_tornozelo": round((palma - centro).length, 3),
            "pernas_M": round(dist_segmentos(M.p("LeftLowerLeg"), M.p("LeftFoot"), M.p("RightLowerLeg"), M.p("RightFoot")), 3),
            "pernas_C": round(dist_segmentos(C.p("LeftLowerLeg"), C.p("LeftFoot"), C.p("RightLowerLeg"), C.p("RightFoot")), 3),
            "alvo": {k: round(v, 3) for k, v in alvo_err.items()},
            "juntas": {k: round(v) for k, v in juntas.items()},
            "pos": {n + o: tuple(round(x, 3) for x in cp.p(o)) for n, cp in (("M_", M), ("C_", C)) for o in ("LeftFoot", "RightFoot", "LeftHand", "RightHand", "Hips")}}


# ------------------------------------------------------------------- CENA ----
AJUSTES = []


def montar(mb, cb):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30
    M = Corpo(mb, "M_", "F_MiguelPuxado"); C = Corpo(cb, "C_", "F_PerseguidorPuxa")
    mig = Miguel(M); per = Perseguidor(C, mig)
    chaves = {}
    for corpo in (M, C):
        corpo.acao = bpy.data.actions.new(corpo.nome)
    # 1ª passada: custo de cada giro de joelho em todos os quadros.
    for f in range(FIM + 1):
        M.quadro = C.quadro = f
        mig.pose(f)
        per.pose(f, M.p("RightFoot"))
    for corpo in (M, C):
        corpo.trajeto = {l: anatomia_pernas.trajetoria_joelho(corpo.tabelas[l]) for l in "LR"}
    mig = Miguel(M); per = Perseguidor(C, mig); AJUSTES.clear()
    # 2ª passada: posa com a trajetória escolhida e grava.
    for f in range(FIM + 1):
        M.quadro = C.quadro = f
        mig.pose(f)
        per.pose(f, M.p("RightFoot")); AJUSTES.append(round(per.ajuste.length, 3))
        # grava em ações próprias depois de posar os dois
        for corpo in (M, C):
            estado = {p.name: (p.location.copy(), p.rotation_quaternion.copy()) for p in corpo.pb}
            chaves.setdefault(corpo.nome, []).append(estado)
    # Braços do Miguel na passagem corrida -> queda: alisa os controles (só antes
    # de as mãos tocarem o chão no quadro 26; depois elas ficam plantadas).
    for n in ("CTRL_mao.L", "CTRL_mao.R", "POLO_cotovelo.L", "POLO_cotovelo.R"):
        for _ in range(3):
            antes = [chaves[M.nome][i][n] for i in range(FIM + 1)]
            for i in range(PEGA + 2, 26):
                (la, qa), (lb, qb), (lc, qc) = antes[i - 1], antes[i], antes[i + 1]
                if qa.dot(qb) < 0: qa = -qa
                if qc.dot(qb) < 0: qc = -qc
                chaves[M.nome][i][n] = ((la + lb * 2 + lc) / 4, Quaternion([(qa[k] + 2 * qb[k] + qc[k]) / 4 for k in range(4)]).normalized())
    for corpo in (M, C):
        corpo.arm.animation_data.action = corpo.acao
        for f, estado in enumerate(chaves[corpo.nome]):
            for n, (l, q) in estado.items():
                corpo.pb[n].location = l; corpo.pb[n].rotation_quaternion = q
            corpo.gravar(f)
    sc = bpy.context.scene; sc.frame_start = 0; sc.frame_end = FIM
    return M, C, mig


def renderizar(pasta, M, C, quadros, vista):
    sc = bpy.context.scene
    cam = sc.camera
    if cam is None:
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
        bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, 0))
        chao = bpy.context.object; mat = bpy.data.materials.new("chao"); mat.diffuse_color = (.22, .22, .24, 1); chao.data.materials.append(mat)
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'TEXTURE'
    sc.render.resolution_x, sc.render.resolution_y = 640, 420
    for f in quadros:
        sc.frame_set(f)
        alvo = (M.p("Hips") + C.p("Hips")) / 2; alvo.z = .75
        pos = alvo + (V(4.6, 0, .35) if vista == "lado" else V(-2.9, -2.6, 1.5))
        cam.location = pos; cam.data.lens = 52
        cam.rotation_euler = (alvo - pos).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(pasta, "%s_%03d.png" % (vista, f))
        bpy.ops.render.render(write_still=True)


def exportar(cena, qual, saida):
    """Assa o IK nos ossos de deformação de UM dos corpos e exporta o glb."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import rig_miguel
    bpy.ops.wm.open_mainfile(filepath=cena)
    pre, nome = (("M_", "F_MiguelPuxado") if qual == "miguel" else ("C_", "F_PerseguidorPuxa"))
    arm = bpy.data.objects[pre + "MiguelRig"]
    for o in list(bpy.data.objects):
        if not o.name.startswith(pre): bpy.data.objects.remove(o)
    act = bpy.data.actions[nome]
    for o in bpy.data.objects: o.select_set(False)
    arm.select_set(True); bpy.context.view_layer.objects.active = arm
    assado = rig_miguel.assar(arm, act)
    for pb in arm.pose.bones:
        for c in list(pb.constraints): pb.constraints.remove(c)
    for x in list(bpy.data.actions):
        if x != assado: bpy.data.actions.remove(x)
    arm.animation_data.action = assado
    bpy.ops.export_scene.gltf(filepath=saida, export_format='GLB', export_def_bones=True,
                              export_animations=True, export_animation_mode='ACTIONS',
                              export_force_sampling=True, export_frame_step=1,
                              export_anim_single_armature=True, export_optimize_animation_size=False)
    print("EXPORTADO", saida, assado.name)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    if a[0] == "exportar":
        exportar(a[1], a[2], a[3]); sys.exit(0)
    mb, cb, saida = a[:3]; os.makedirs(saida, exist_ok=True)
    M, C, mig = montar(mb, cb)
    print("AJUSTE do quadril: max", max(AJUSTES), "nos quadros", [i for i, v in enumerate(AJUSTES) if v > .12][:30])
    print("PEGADA fase", mig.fase, "G", tuple(round(x, 3) for x in mig.G))
    gm, gc = grupos(M), grupos(C)
    dados = []
    for f in range(FIM + 1):
        bpy.context.scene.frame_set(f); bpy.context.view_layer.update()
        r = medir(f, M, C, gm, gc); dados.append(r)
    json.dump(dados, open(os.path.join(saida, "medidas.json"), "w"))
    if "render" in a:
        qs = [0, 9, 14, 18, 22, 26, 31, 38, 48, 55, 62, 68, 82, 96, 112, 128, 146, 165]
        for vista in ("lado", "tres4"):
            renderizar(saida, M, C, qs, vista)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(saida, "cena.blend"))
    print("PRONTO")
