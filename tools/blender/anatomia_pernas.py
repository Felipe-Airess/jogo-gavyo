"""Limites anatômicos das pernas, medidos nos ossos de deformação.

Tudo é medido como rotação em relação ao repouso. No repouso o personagem está
em pé olhando -Y; o joelho é uma dobradiça em torno do eixo lateral +X e
dobrar leva o pé para trás (+Y).
"""
import math
from mathutils import Vector, Quaternion, Matrix

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
# (mínimo, máximo) em graus
LIMITES = {
    "joelho_flexao": (0, 150),     # negativo = joelho dobrando ao contrário
    "joelho_torcao": (-20, 20),
    "joelho_lateral": (0, 15),
    "quadril_torcao": (-45, 45),
    "quadril_extensao": (0, 35),   # coxa para trás da linha da bacia
    "quadril_abertura": (-30, 55),
    "tornozelo_flexao": (-35, 60), # + = ponta do pé para baixo
    "tornozelo_torcao": (-30, 30),
    "tornozelo_lateral": (0, 30),
}


def delta(corpo, osso):
    """Rotação do osso em relação ao repouso, em espaço do mundo."""
    return corpo.pb[osso].matrix.to_quaternion() @ corpo.repouso[osso].to_quaternion().inverted()


def torcao(q, eixo):
    """Separa q em (balanço, torção em graus em torno de 'eixo')."""
    v = Vector((q.x, q.y, q.z)); p = eixo * v.dot(eixo)
    t = Quaternion((q.w, p.x, p.y, p.z))
    if t.magnitude < 1e-9: return q, 0.0
    t.normalize()
    a = 2 * math.atan2(Vector((t.x, t.y, t.z)).dot(eixo), t.w)
    a = (a + math.pi) % (2 * math.pi) - math.pi
    return q @ t.inverted(), math.degrees(a)


def vetor_rotacao(q):
    if q.w < 0: q = -q
    ang = q.angle
    return q.axis * math.degrees(ang) if ang > 1e-6 else Vector((0, 0, 0))


def repouso_dir(corpo, a, b):
    return (corpo.repouso[b].translation - corpo.repouso[a].translation).normalized()


def eixo_dobradica(eixo_osso):
    """Eixo do joelho no repouso: o lateral, perpendicular ao osso."""
    return (X - eixo_osso * X.dot(eixo_osso)).normalized()


def medir_perna(corpo, lado):
    o = "Left" if lado == "L" else "Right"; sx = 1 if lado == "L" else -1
    dh, dt = delta(corpo, "Hips"), delta(corpo, o + "UpperLeg")
    ds, dp = delta(corpo, o + "LowerLeg"), delta(corpo, o + "Foot")
    eixo_coxa = repouso_dir(corpo, o + "UpperLeg", o + "LowerLeg")
    eixo_canela = repouso_dir(corpo, o + "LowerLeg", o + "Foot")
    r = {}
    # quadril: coxa em relação à bacia
    h = dh.inverted() @ dt
    _, tw = torcao(h, eixo_coxa); r["quadril_torcao"] = tw * sx
    v = h @ eixo_coxa
    frente = math.degrees(math.atan2(-v.y, -v.z))      # + = flexão
    r["quadril_extensao"] = max(0.0, -frente) if abs(frente) < 150 else 0.0
    r["quadril_abertura"] = math.degrees(math.asin(max(-1, min(1, v.x * sx))))
    # joelho
    k = dt.inverted() @ ds
    bal, tw = torcao(k, eixo_canela); r["joelho_torcao"] = tw
    rv = vetor_rotacao(bal)
    eh = eixo_dobradica(eixo_canela)
    # flexão com sinal pela geometria (inclui os poucos graus do repouso)
    hinge = dt @ X
    a = corpo.p(o + "LowerLeg") - corpo.p(o + "UpperLeg"); b = corpo.p(o + "Foot") - corpo.p(o + "LowerLeg")
    flex = math.degrees(a.angle(b))
    r["joelho_flexao"] = flex if a.cross(b).dot(hinge) > 0 or flex < 8 else -flex
    r["joelho_lateral"] = (rv - eh * rv.dot(eh)).length
    # tornozelo
    t = ds.inverted() @ dp
    bal, tw = torcao(t, eixo_canela); r["tornozelo_torcao"] = tw
    rv = vetor_rotacao(bal)
    r["tornozelo_flexao"] = rv.dot(eh)
    r["tornozelo_lateral"] = (rv - eh * rv.dot(eh)).length
    return r


def fora(r):
    return {k: round(v) for k, v in r.items() if not LIMITES[k][0] - .5 <= v <= LIMITES[k][1] + .5}


# ---- solução da perna -------------------------------------------------------
def _base(a, n):
    a = a.normalized(); n = (n - a * n.dot(a)).normalized()
    return Matrix((a, n, a.cross(n))).transposed()


def _excesso(v, lo, hi, folga=4.0):
    return max(0.0, lo + folga - v) + max(0.0, v - (hi - folga))


def _pe_limitado(rs, desejado, eixo_canela):
    """Rotação do pé mais próxima da desejada que o tornozelo permite."""
    a = rs.inverted() @ desejado
    bal, tw = torcao(a, eixo_canela)
    eh = eixo_dobradica(eixo_canela)
    rv = vetor_rotacao(bal)
    flex = rv.dot(eh); lat = rv - eh * flex
    nflex = min(54.0, max(-30.0, flex)); ntw = min(26.0, max(-26.0, tw))
    nlat = lat * min(1.0, 26.0 / max(1e-6, lat.length))
    novo = eh * nflex + nlat
    q = Quaternion(novo.normalized(), math.radians(novo.length)) if novo.length > 1e-5 else Quaternion()
    sobra = abs(flex - nflex) + abs(tw - ntw) + (lat - nlat).length
    return rs @ q @ Quaternion(eixo_canela, math.radians(ntw)), sobra


def resolver_perna(corpo, lado, tornozelo, dica_joelho, pe_desejado, joelho_min_z=.0, k_fixo=None, tabela=None):
    """Rotações (em relação ao repouso) de coxa, canela e pé que levam o
    tornozelo ao alvo com o joelho como dobradiça (nunca ao contrário). O único
    grau livre, o giro do joelho em volta da linha quadril-tornozelo, é
    escolhido dentro dos limites do quadril e do tornozelo."""
    o = "Left" if lado == "L" else "Right"; sx = 1 if lado == "L" else -1
    P = corpo.p(o + "UpperLeg")
    L1 = (corpo.p(o + "LowerLeg") - P).length
    L2 = (corpo.p(o + "Foot") - corpo.p(o + "LowerLeg")).length
    t0 = repouso_dir(corpo, o + "UpperLeg", o + "LowerLeg"); s0 = repouso_dir(corpo, o + "LowerLeg", o + "Foot")
    d = Vector(tornozelo) - P
    dist = lambda fx: math.sqrt(L1 * L1 + L2 * L2 + 2 * L1 * L2 * math.cos(math.radians(fx)))
    D = min(dist(9), max(dist(138), d.length)); u = d.normalized()
    x = (L1 * L1 - L2 * L2 + D * D) / (2 * D); y = math.sqrt(max(0.0, L1 * L1 - x * x))
    kh = Vector(dica_joelho) - P; kh = kh - u * kh.dot(u)
    if kh.length < 1e-4: kh = u.orthogonal()
    kh.normalize()
    dh = delta(corpo, "Hips")
    melhor = None
    if k_fixo is not None:                      # giro já escolhido para a sequência
        k_fixo = (k_fixo - u * k_fixo.dot(u)).normalized()
        candidatos = [(0, k_fixo)]
    else:
        candidatos = [(g, Quaternion(u, math.radians(g)) @ kh) for g in range(-180, 180, 3)]
    for g, k in candidatos:
        K = P + u * x + k * y
        t = (K - P).normalized(); sv = (P + u * D - K).normalized()
        n = t.cross(sv).normalized()
        rt = (_base(t, n) @ _base(t0, eixo_dobradica(t0)).transposed()).to_quaternion()
        rs = (_base(sv, n) @ _base(s0, eixo_dobradica(s0)).transposed()).to_quaternion()
        h = dh.inverted() @ rt
        _, tw = torcao(h, t0); v = h @ t0
        frente = math.degrees(math.atan2(-v.y, -v.z))
        extensao = max(0.0, -frente) if abs(frente) < 150 else 0.0
        abertura = math.degrees(math.asin(max(-1, min(1, v.x * sx))))
        quadril = (_excesso(tw * sx, -45, 45) ** 2 + _excesso(extensao, -9, 35) ** 2 + _excesso(abertura, -30, 55) ** 2)
        chao = max(0.0, joelho_min_z - K.z) * 100          # cm
        rf, sobra = _pe_limitado(rs, pe_desejado, s0)
        custo = 25 * quadril + 40 * chao ** 2 + .15 * sobra ** 2 + .02 * g * g * .5
        if tabela is not None: tabela.append((custo, k.copy()))
        if melhor is None or custo < melhor[0]:
            melhor = (custo, rt, rs, rf, k)
    return melhor[1], melhor[2], melhor[3], melhor[4]


def trajetoria_joelho(tabelas, maximo=14.0, peso=1.5):
    """Escolhe o giro do joelho de TODOS os quadros juntos (Viterbi): menor custo
    anatômico somado, sem nunca girar mais que 'maximo' graus por quadro. Resolver
    quadro a quadro deixava o joelho pular de lado (90° em um quadro).
    tabelas: lista por quadro de [(custo, k)] ou None (perna ainda no clipe)."""
    import numpy as np
    saida = [None] * len(tabelas)
    quadros = [i for i, t in enumerate(tabelas) if t]
    if not quadros: return saida
    ks = [np.array([list(k) for _, k in tabelas[i]]) for i in quadros]
    cs = [np.array([c for c, _ in tabelas[i]]) for i in quadros]
    acum, volta = cs[0], []
    for j in range(1, len(quadros)):
        ang = np.degrees(np.arccos(np.clip(ks[j] @ ks[j - 1].T, -1, 1)))
        passo = peso * ang ** 2 + np.where(ang > maximo, 1e4 * (ang - maximo) ** 2, 0)
        total = passo + acum[None, :]
        volta.append(total.argmin(1)); acum = cs[j] + total.min(1)
    i = int(acum.argmin())
    for j in range(len(quadros) - 1, -1, -1):
        saida[quadros[j]] = tabelas[quadros[j]][i][1]
        if j: i = int(volta[j - 1][i])
    # alisa o resultado (tira o serrilhado de 3° da amostragem)
    for _ in range(3):
        novo = list(saida)
        for a, b, c in zip(quadros, quadros[1:], quadros[2:]):
            novo[b] = (saida[a] + saida[b] * 2 + saida[c]).normalized()
        saida = novo
    return saida


# ---- pele ------------------------------------------------------------------
def arestas_por_regiao(corpo):
    idx = {g.index: g.name for g in corpo.malha.vertex_groups}
    dom = [idx[max(v.groups, key=lambda g: g.weight).group] if v.groups else "" for v in corpo.malha.data.vertices]
    reg = {}
    for e in corpo.malha.data.edges:
        a, b = e.vertices
        for o in ("Left", "Right"):
            nomes = {o + "UpperLeg", o + "LowerLeg", o + "Foot"}
            if dom[a] in nomes or dom[b] in nomes:
                reg.setdefault(o + "Perna", []).append((a, b))
    return reg


def pele(vs, base, regioes):
    """Percentil 99 do esticamento e do esmagamento das arestas de cada perna."""
    out = {}
    for nome, es in regioes.items():
        rz = []
        for a, b in es:
            l0 = (base[a] - base[b]).length
            if l0 > 1e-4: rz.append((vs[a] - vs[b]).length / l0)
        rz.sort()
        n = len(rz)
        out[nome] = (round(rz[int(n * .99)], 2), round(1 / max(1e-3, rz[int(n * .01)]), 2))
    return out
