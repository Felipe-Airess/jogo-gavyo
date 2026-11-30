"""Proposta das salas de aula (29/11) com os riscados do Felipe. Só desenho.
Regra dos riscados: branco = quadro, vermelho = porta (só fica porta onde ele marcou de vermelho),
pontinhos = carteira com cadeira, fileiras das pontas encostadas na parede.
Uso: python3 12-salas-de-aula.py <pasta>  -> salas-de-aula.svg"""
import os, sys
AQUI = os.path.dirname(os.path.abspath(__file__))
MAPA = os.path.join(AQUI, "../../../godot-3d/capitulo1/mapa")
OUT = sys.argv[1]

def grade(nome):
    t = open(os.path.join(MAPA, nome), encoding="utf-8").read().split("\n")
    i = [k for k, l in enumerate(t) if l.startswith("---")][0] + 1
    g = t[i:]; w = max(len(l) for l in g)
    return [l.ljust(w + 2) for l in g] + [" " * (w + 2)] * 3

def interior(g, letra):
    """Células da sala (flood a partir da letra, parando em parede/porta)."""
    alvo = [(c, r) for r, l in enumerate(g) for c, x in enumerate(l) if x == letra][0]
    vistos = {alvo}; fila = [alvo]
    while fila:
        c, r = fila.pop()
        for dc, dr in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (c + dc, r + dr)
            if n in vistos: continue
            if g[n[1]][n[0]] in "#-DWOGP ": continue
            vistos.add(n); fila.append(n)
    cs = [v[0] for v in vistos]; rs = [v[1] for v in vistos]
    return min(cs), min(rs), max(cs), max(rs)

T = grade("terreo.txt"); S = grade("superior.txt")
# [nº, nome, grade, letra, parede do quadro, quadro (início, fim em m na parede),
#  portas [(parede, início em célula)] — cada porta tem 2 células]
SALAS = [
    # Riscado 2 (29/11): preto apaga porta; quadro de tamanho padrão (QUADRO m), centrado onde ele marcou.
    ("01", "1 Contabilidade", T, "B", "N", 65.5, [("N", 68)]),
    ("02", "1 Enfermagem", T, "u", "N", 56.5, [("N", 59)]),
    ("03", "2 Contabilidade", T, "d", "N", 33.5, [("E", 21)]),
    ("04", "2 Enfermagem", T, "e", "N", 33.5, [("E", 31)]),
    ("05", "2 Informática", T, "b", "E", 8.0, [("S", 18)]),
    ("06", "3 Contabilidade", T, "a", "E", 8.0, [("S", 10)]),
    ("07", "3 Enfermagem (1º andar)", S, "a", "E", 8.0, [("S", 10)]),
    ("08", "3 Informática (1º andar)", S, "b", "E", 8.0, [("S", 18)]),
]
FALHAS = []
QUADRO = 3.6   # largura padrão do quadro (m)
PX = 52; LARG = 640; ALT = 560
s = ['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" font-family="Helvetica"><rect width="100%%" height="100%%" fill="white"/>' % (LARG * 4, ALT * 2 + 90)]
s.append('<text x="30" y="40" font-size="28" font-weight="bold">Salas de aula · proposta com os seus riscados (29/11)</text>')
s.append('<text x="30" y="70" font-size="17" fill="#444">branco com borda = quadro · marrom = mesa do professor · quadradinhos = carteira com cadeira (virada para o quadro) · vermelho = porta · 1 quadrinho da grade = 1 m</text>')
for k, (num, nome, g, letra, pq, quadro, portas) in enumerate(SALAS):
    c0, r0, c1, r1 = interior(g, letra); print(nome, c0, r0, c1, r1)
    x0, y0, x1, y1 = c0 - .4, r0 - .4, c1 + 1.4, r1 + 1.4          # faces internas das paredes (m)
    ox = (k % 4) * LARG + 60; oy = (k // 4) * ALT + 140
    esc = min(PX, (LARG - 120) / (x1 - x0 + .6), (ALT - 120) / (y1 - y0 + .6))
    X = lambda x: ox + (x - x0 + .3) * esc
    Y = lambda y: oy + (y - y0 + .3) * esc
    s.append('<text x="%d" y="%d" font-size="20" font-weight="bold">%s · %s</text>' % (ox, oy - 22, num, nome))
    s.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#efece4" stroke="#222" stroke-width="%.1f"/>' % (X(x0), Y(y0), (x1 - x0) * esc, (y1 - y0) * esc, .2 * esc))
    for c in range(int(x0) + 1, int(x1) + 1):
        s.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#000" stroke-opacity=".08"/>' % (X(c), Y(y0), X(c), Y(y1)))
    for r in range(int(y0) + 1, int(y1) + 1):
        s.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#000" stroke-opacity=".08"/>' % (X(x0), Y(r), X(x1), Y(r)))
    # Portas (2 células) na parede indicada.
    for parede, ini in portas:
        if parede in "NS":
            y = y0 if parede == "N" else y1
            s.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#d32f2f" stroke-width="%.1f"/>' % (X(ini + .1), Y(y), X(ini + 1.9), Y(y), .28 * esc))
        else:
            x = x1 if parede == "E" else x0
            s.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#d32f2f" stroke-width="%.1f"/>' % (X(x), Y(ini + .1), X(x), Y(ini + 1.9), .28 * esc))
    erros = []
    def confere(nome, *rets):
        """Carteira e cadeira inteiras dentro da sala (nada atravessa parede)."""
        for rx, ry, w, h in rets:
            if rx < x0 - 1e-6 or ry < y0 - 1e-6 or rx + w > x1 + 1e-6 or ry + h > y1 + 1e-6: erros.append((rx, ry))
    segs = []
    for parede, ini in portas:
        if parede == "N": segs.append(((ini, y0), (ini + 2, y0)))
        elif parede == "S": segs.append(((ini, y1), (ini + 2, y1)))
        elif parede == "E": segs.append(((x1, ini), (x1, ini + 2)))
        else: segs.append(((x0, ini), (x0, ini + 2)))
    def livre(cx, cy):
        """Carteira não fica na frente da porta (1,1 m de passagem)."""
        for (ax, ay), (bx, by) in segs:
            px = min(max(cx, min(ax, bx)), max(ax, bx)); py = min(max(cy, min(ay, by)), max(ay, by))
            if ((cx - px) ** 2 + (cy - py) ** 2) ** .5 < 1.1: return False
        return True
    # Quadro, mesa do professor e carteiras viradas para o quadro.
    a, b = quadro - QUADRO / 2, quadro + QUADRO / 2
    if pq == "N":
        s.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="white" stroke="#333" stroke-width="2"/>' % (X(a), Y(y0) - .06 * esc, (b - a) * esc, .16 * esc))
        meio = (a + b) / 2
        s.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#8a5a2b"/>' % (X(meio - .6), Y(y0 + .55), 1.2 * esc, .6 * esc))
        frente = y0 + 2.0; fundo = y1
        cols = max(1, int((x1 - x0 - .6) / 1.25) + 1); fil = max(1, int((fundo - frente - .5) / 1.1) + 1)
        for i in range(cols):
            cx = x0 + .3 + (x1 - x0 - .6) * (i / max(1, cols - 1))
            for j in range(fil):
                cy = fundo - .62 - (fundo - frente - .9) * (j / max(1, fil - 1))
                if not livre(cx, cy): continue
                confere(nome, (cx - .3, cy - .25, .6, .45), (cx - .18, cy + .22, .36, .14))
                s.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#d9c3a0" stroke="#7a5c33"/>' % (X(cx - .3), Y(cy - .25), .6 * esc, .45 * esc))
                s.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#2e7d5b"/>' % (X(cx - .18), Y(cy + .22), .36 * esc, .14 * esc))
    else:
        s.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="white" stroke="#333" stroke-width="2"/>' % (X(x1) - .1 * esc, Y(a), .16 * esc, (b - a) * esc))
        meio = (a + b) / 2
        s.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#8a5a2b"/>' % (X(x1 - 1.15), Y(meio - .6), .6 * esc, 1.2 * esc))
        frente = x1 - 2.0; fundo = x0
        fil = max(1, int((y1 - y0 - .6) / 1.25) + 1); cols = max(1, int((frente - fundo - .5) / 1.1) + 1)
        for j in range(fil):
            cy = y0 + .3 + (y1 - y0 - .6) * (j / max(1, fil - 1))
            for i in range(cols):
                cx = fundo + .62 + (frente - fundo - .9) * (i / max(1, cols - 1))
                if not livre(cx, cy): continue
                confere(nome, (cx - .25, cy - .3, .45, .6), (cx - .38, cy - .18, .14, .36))
                s.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#d9c3a0" stroke="#7a5c33"/>' % (X(cx - .25), Y(cy - .3), .45 * esc, .6 * esc))
                s.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#2e7d5b"/>' % (X(cx - .38), Y(cy - .18), .14 * esc, .36 * esc))
    print(nome, 'fora da sala:', len(erros)); FALHAS.extend(erros)
    s.append('<text x="%d" y="%d" font-size="14" fill="#555">%.1f m × %.1f m</text>' % (ox, Y(y1) + 26, x1 - x0, y1 - y0))
s.append("</svg>")
open(os.path.join(OUT, "salas-de-aula.svg"), "w", encoding="utf-8").write("".join(s))
print("ok" if not FALHAS else "FALHOU: móveis fora da sala")
if FALHAS: sys.exit(1)
