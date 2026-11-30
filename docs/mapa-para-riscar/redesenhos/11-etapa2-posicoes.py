"""Etapa 2 (29/11): posições propostas sobre o mapa que já está no jogo. Só desenho.
Uso: python3 11-etapa2-posicoes.py <pasta>   -> etapa2.svg"""
import os, sys
AQUI = os.path.dirname(os.path.abspath(__file__))
MAPA = os.path.join(AQUI, "../../../godot-3d/capitulo1/mapa/terreo.txt")
OUT = sys.argv[1]
txt = open(MAPA, encoding="utf-8").read().split("\n")
i = [k for k, l in enumerate(txt) if l.startswith("---")][0] + 1
g = txt[i:]
W = 108; g = [l.ljust(W) for l in g] + [" " * W] * 6
K = 16; MX, MY = 40, 90; C0, R0, C1, R1 = 2, 0, 104, 86
X = lambda c: MX + (c - C0) * K
Y = lambda r: MY + (r - R0) * K
COR = {".": "#efece4", ";": "#d7d4ca", ",": "#c4c3be", ":": "#4f8a6c", "_": "#cdb68c"}
s = []
def ret(c, r, w, h, cor, extra=""): s.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" %s/>' % (X(c), Y(r), w * K, h * K, cor, extra))
def txt_(c, r, t, tam=13, cor="#111", anc="middle"):
    s.append('<text x="%.1f" y="%.1f" font-size="%d" font-weight="bold" fill="%s" text-anchor="%s" stroke="white" stroke-width="3" paint-order="stroke">%s</text>' % (X(c), Y(r), tam, cor, anc, t))
def bola(c, r, t, cor, tam=11):
    s.append('<circle cx="%.1f" cy="%.1f" r="%d" fill="%s" stroke="white" stroke-width="2"/><text x="%.1f" y="%.1f" font-size="%d" font-weight="bold" fill="white" text-anchor="middle">%s</text>' % (X(c), Y(r), tam, cor, X(c), Y(r) + 4.5, 12, t))

for r in range(R0, R1):
    for c in range(C0, C1):
        v = g[r][c]
        if v == " ": continue
        if v == "#": ret(c, r, 1, 1, "#2b2b2b"); continue
        viz = [g[r][c + 1], g[r][c - 1], g[r + 1][c], g[r - 1][c]]
        f = v if v in COR else next((x for x in viz if x in COR), ".")
        ret(c, r, 1, 1, COR[f])
        if v == "D": ret(c + .15, r + .15, .7, .7, "#8a5a2b")
        elif v in "OP": ret(c + .15, r + .15, .7, .7, "#e9d8b0")
        elif v == "W": ret(c, r + .3, 1, .4, "#7fb2d9")
        elif v == "G": ret(c + .1, r + .1, .8, .8, "none", 'stroke="#1d6b33" stroke-width="3" stroke-dasharray="3 2"')
        elif v == "%": ret(c + .15, r + .15, .7, .7, "#9a9a9a")
        elif v in "v^": ret(c, r + .45, 1, .1, "#777")

# Rua fora do portão 1 (proposta): onde o Miguel cai depois de pular.
ret(70, 80.2, 19, 4, "#b0b3b8"); txt_(79, 83, "rua · fora da escola (onde ele cai depois de pular)", 12, "#111")

# Rota do Miguel (proposta).
rota = [(97.5, 17.5), (90, 18), (78, 18), (62, 30), (54.5, 33), (54.5, 41.5), (39, 41.5), (39, 27), (39, 12), (30, 9), (21.5, 12.5),
        (15, 13), (15, 16)]
s.append('<polyline points="%s" fill="none" stroke="#c2185b" stroke-width="5" stroke-dasharray="11 7" opacity=".85"/>' % " ".join("%.1f,%.1f" % (X(a), Y(b)) for a, b in rota))
fuga = [(21.5, 12.5), (30, 9), (39, 12), (39, 41.5), (54.5, 41.5), (54.5, 33), (65, 30), (78.5, 36), (78.5, 61), (78.5, 79), (78.5, 82)]
s.append('<polyline points="%s" fill="none" stroke="#e65100" stroke-width="4" stroke-dasharray="4 6"/>' % " ".join("%.1f,%.1f" % (X(a), Y(b)) for a, b in fuga))

# Postos atuais e o novo.
postos = {"1": (38, 41), "2": (39, 25), "3": (45, 9), "4": (44, 22), "5": (72, 34), "7": (12, 38), "8": (44, 15)}
for k, (c, r) in postos.items(): bola(c + .5, r + .5, k, "#455a64")
bola(64.5, 42.5, "6", "#d32f2f", 13); txt_(64.5, 44.9, "posto 6 (novo)", 11, "#d32f2f")

# Esconderijos: os que ficam (marrom) e os novos/movidos (vermelho).
fica = [(46, 10), (45, 12), (36, 15), (99, 15), (38, 22), (28, 28), (67, 34), (5, 36)]
for c, r in fica: ret(c + .1, r + .1, .8, .8, "#6d4c41")
for (c, r), t in (((38, 44), "armário (movido)"), ((69, 41), "armário (pilha de metal)")):
    ret(c + .05, r + .05, .9, .9, "#d32f2f"); txt_(c + .5, r - .3, t, 10, "#d32f2f")

# Cobertura (objetos reais da escola), proposta.
for r in range(18, 34, 3): ret(54.65, r + .3, .55, .55, "#111")              # pilares da varanda
for c in range(57, 76, 3): ret(c + .3, 16.65, .55, .55, "#111")
txt_(56.2, 25.5, "pilares da varanda", 11, "#111", "start")
for r in (17.5, 24, 29.5, 35): ret(44.9, r, .9, 2.5, "#1565c0", 'opacity=".75"')   # bicicletário encostado na parede, fora dos postos
txt_(47.5, 19.5, "bicicletário", 11, "#1565c0", "start")
ret(52.95, 36.2, .9, 1.6, "#f5f5f5", 'stroke="#555"'); txt_(51.8, 37.6, "mesas brancas empilhadas", 10, "#333", "end")
ret(47.2, 40, 1.4, .9, "#f5f5f5", 'stroke="#555"'); txt_(47.9, 39.6, "cadeiras empilhadas?", 10, "#e65100")

# Itens que precisam de lugar novo.
def item(c, r, t, cor="#6a1b9a"):
    s.append('<path d="M %.1f %.1f l 7 -7 l 7 7 l -7 7 z" fill="%s" stroke="white"/>' % (X(c) - 7, Y(r), cor)); txt_(c, r - .8, t, 10, cor)
item(87.5, 58.5, "chave da secretaria")
item(70.5, 56.5, "nota 4")
item(31.5, 50.5, "chave dos professores? (A)", "#e65100")
item(66, 58.5, "(B)", "#e65100")
item(97.5, 36.5, "fogão + gancho da chave")
for c, r in ((55.5, 30.5), (41.5, 12.6)): ret(c, r, .55, .9, "#d32f2f")   # extintores
txt_(57, 31.2, "extintor", 10, "#d32f2f", "start")

s.insert(0, '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" font-family="Helvetica"><rect width="100%%" height="100%%" fill="white"/>' % (X(C1) + 560, Y(R1) + 30))
s.insert(1, '<text x="%d" y="36" font-size="26" font-weight="bold">ETAPA 2 · posições propostas (29/11) — para aprovar</text>' % MX)
s.insert(2, '<text x="%d" y="62" font-size="15" fill="#555">rosa: rota do Miguel até a bolsa · laranja pontilhado: fuga até o portão 1 · vermelho: novo ou movido · laranja: preciso da sua escolha</text>' % MX)
notas = ["O QUE ESTA PLANTA PROPÕE",
         "1  Rota: acorda (Materiais de esportes) → refeitório → pátio →",
         "   corredor da coordenação → rampa → corredor aberto → pátio",
         "   de química (ritual, agachado) → escada → 3 Informática (bolsa).",
         "   Volta: desce a escada, espia e grava → fuga até o portão 1.",
         "   Sem tranca, sem telhado da cantina, sem corredor longo.",
         "2  Posto 6 novo: no corredor em frente à 2 e à 1 Contabilidade.",
         "3  Esconderijos: armário do corredor da rampa encosta na parede;",
         "   as pilhas de armários de metal (ao lado da 1 Cont. e em frente",
         "   à 3 Informática) viram esconderijo. Ficam os 8 marrons.",
         "4  Cobertura no lugar dos blocos, só com coisa real da escola:",
         "   pilares da varanda, bicicletário com bicicletas no",
         "   estacionamento, mesas brancas empilhadas (guardadas).",
         "?  Na rampa falta uma cobertura: cadeiras empilhadas ali, ou",
         "   outra coisa que existe nesse lugar?",
         "5  Chave da secretaria e nota 4: dentro da Secretaria e da Sala",
         "   dos professores novas. Fogão e gancho: dentro da cozinha.",
         "?  Chave dos professores (estava no vestiário, que não existe):",
         "   A = banheiro masculino da quadra, B = sala dos professores?",
         "6  Rua fora do portão 1: onde o Miguel cai depois de pular.",
         "?  A senha do cadeado (lousa + lanterna) perde o uso sem a",
         "   tranca: tiro esse enigma, ou ele vira outra coisa?"]
for k, n in enumerate(notas):
    s.append('<text x="%d" y="%d" font-size="15" fill="%s" font-weight="%s">%s</text>' % (X(C1) + 24, MY + 14 + k * 24, "#e65100" if n.startswith("?") else "#111", "bold" if k == 0 else "normal", n))
s.append("</svg>")
open(os.path.join(OUT, "etapa2.svg"), "w", encoding="utf-8").write("".join(s))
print("ok")
