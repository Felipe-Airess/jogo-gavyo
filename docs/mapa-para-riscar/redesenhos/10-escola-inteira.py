"""Redesenho da escola inteira (29/11) com as respostas do Felipe. Só desenho: não altera o jogo.
Uso: python3 10-escola-inteira.py <pasta de saída>  (gera terreo.svg e superior.svg)"""
import os, sys, re
AQUI = os.path.dirname(os.path.abspath(__file__))
# A planta parte do mapa de ANTES dela (guardado em work/mapa-antes-planta), nunca do jogo já trocado.
MAPA = os.environ.get("MAPA_BASE", os.path.join(AQUI, "../../../work/mapa-antes-planta"))
OUT = sys.argv[1] if len(sys.argv) > 1 else AQUI

def ler(nome):
    txt = open(os.path.join(MAPA, nome), encoding="utf-8").read().split("\n")
    i = [k for k, l in enumerate(txt) if l.startswith("---")][0]
    nomes = {}
    for l in txt[:i]:
        m = re.match(r"^(sala|area) (\S) (.+)$", l)
        if m: nomes[m.group(2)] = (m.group(1), m.group(3))
    g = [list(l) for l in txt[i + 1:]]
    w = max(max(len(l) for l in g), 110)
    g = g + [[] for _ in range(max(0, 86 - len(g)))]
    return [l + [" "] * (w - len(l)) for l in g], nomes

def ch(g, c, r):
    return g[r][c] if 0 <= r < len(g) and 0 <= c < len(g[0]) else " "

# ---------------------------------------------------------------- mudanças (térreo)
t, nt = ler("terreo.txt")
ABERTO = set(",:;")
removidos = []
for r in range(len(t)):
    for c in range(len(t[0])):
        if t[r][c] == "%":
            viz = [ch(t, c + dx, r + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if sum(v in ",:" for v in viz) >= 2:          # bloco solto em área aberta (pátio, corredor, quadra)
                # o chão do lugar fica igual ao dos vizinhos (na quadra é ":", coberto; não ",").
                pisos = [v for v in viz if v in ",:;."]
                removidos.append((c, r)); t[r][c] = max(set(pisos), key=pisos.count)
# Quadra: sem blocos nem colunas no meio (cobertura metálica com pilares só na borda).
for r in range(14, 56):
    for c in range(5, 29):
        if t[r][c] in "%C": t[r][c] = ":"
# Banheiros (riscado do Felipe, 29/11): dois em pé, lado a lado, porta em cima (para a rampa).
for r in range(45, 55):
    for c in range(30, 37): t[r][c] = "."
    t[r][33] = "#"; t[r][37] = "#"; t[r][29] = "#"
t[50][31] = "g"; t[50][35] = "h"
nt["g"] = ("sala", "Banh. masc."); nt["h"] = ("sala", "Banh. fem.")
t[44][30] = t[44][31] = "D"; t[44][34] = t[44][35] = "D"
# Corredor da rampa para o sul: mesma largura do corredor aberto (x 38-45) até embaixo,
# fechado por parede, e um muro até a quina da Sala dos professores.
for r in range(44, 55):
    for c in range(38, 46): t[r][c] = ","
    t[r][46] = "#"
for c in range(37, 53): t[55][c] = "#"   # reta (riscado 2)
for c in range(37, 42): t[56][c] = " "
# Coordenação: a porta é em cima, na ponta leste (virada para o pátio); embaixo não tem porta.
for c in range(56, 77):
    if t[39][c] == "D": t[39][c] = "#"
t[35][70] = t[35][71] = "D"
# Refeitório/auditório: pilares só na beirada (x 77); os de dentro saem.
for r in range(15, 35):
    for c in range(78, 96):
        if t[r][c] == "C": t[r][c] = ";"
# Entrada: a passagem murada vira passarela verde entre mato (esquerda) e areia com carros (direita).
# Riscado 2: Sala dos professores e Secretaria descem até a linha 61 (a fachada fica lá).
for r in range(54, 61):
    for c in range(52, 101):
        t[r][c] = ";" if 77 <= c <= 80 else "."
    for c in (52, 76, 81, 100): t[r][c] = "#"
for c in range(52, 101): t[61][c] = "O" if 77 <= c <= 80 else "#"
for r in range(55, 62):
    for c in (50, 51): t[r][c] = "¤"
for r in range(62, 79):
    for c in range(50, 101):
        t[r][c] = "¤" if c < 77 else ("§" if c < 81 else "µ")
for r in range(55, 80): t[r][49] = "#"
for c in range(49, 101): t[79][c] = "#"
for c in range(77, 81): t[79][c] = "G"
# Riscado 2: parede da coordenação descendo até a 1 Contabilidade; o canto leste é da coordenação.
for r in range(39, 49):
    t[r][70] = "#"
    for c in range(71, 76): t[r][c] = "."
for c in range(70, 77): t[49][c] = "#"
# Riscado 3: câmara fria não existe.
for r in range(41, 46):
    for c in range(101, 106): t[r][c] = " "
for r in range(41, 46): t[r][101] = "#"
# Riscado 3: tira as letras antigas de sala dos professores, secretaria e planejamento.
for r in range(40, 61):
    for c in range(50, 101):
        if t[r][c] in "wzy": t[r][c] = "."
# Sala dos professores: entre as linhas 52 e 57, porta para a passagem.
# Riscado 4: a faixa de cima não é nada (fechada); a de baixo é a própria sala dos professores.
for r in (50, 51, 52):
    for c in range(52, 77): t[r][c] = "#"
t[54][76] = t[55][76] = "D"; t[56][64] = "w"
for r in range(55, 62):                    # pedacinho à esquerda da sala: fechado
    for c in (49, 50, 51): t[r][c] = "#"
# Planejamento em cima, secretaria embaixo, uma faixa no meio; o lado leste é área de fora.
# Riscado 4: tudo a leste da x 100 sai (câmara fria e o canto da cozinha): borda reta.
for r in range(14, 85):
    for c in range(101, len(t[0])): t[r][c] = " "
for r in range(35, 80): t[r][100] = "#"
for r in range(64, 71): t[r][100] = "G"   # portão dos carros, na borda reta
# A área de fora em cima do portão: fechada.
for r in range(47, 62):
    t[r][94] = "#" if r < 61 else "µ"
    for c in range(95, 100): t[r][c] = "µ"   # resposta 5: faz parte da areia
for c in range(82, 94): t[53][c] = "#"
t[57][81] = t[58][81] = "D"
t[49][88] = "y"; t[57][88] = "z"
# Resposta 2: o quartinho do planejamento antigo é o outro banheiro dos professores.
nt["x"] = ("sala", "Banh. prof. masc."); nt["ñ"] = ("sala", "Banh. prof. fem.")
t[45][83] = "ñ"
# Resposta 4: o vestiário não existe; o canto vira quadra.
for r in range(48, 55):
    for c in range(5, 13): t[r][c] = ":"
for r in range(80, 85):
    for c in range(len(t[0])): t[r][c] = " "
# Salas de aula (riscados de 29/11, docs/moveis-por-sala-20261129.md): uma porta por sala.
def mover_porta(g, tira, poe):
    for c, r in tira:
        assert g[r][c] == "D", ("sem porta em", c, r); g[r][c] = "#"
    for c, r in poe:
        assert g[r][c] == "#", ("porta nova fora da parede", c, r); g[r][c] = "D"
mover_porta(t, [(65, 44), (66, 44)], [(68, 44), (69, 44)])   # 1 Contabilidade
mover_porta(t, [(56, 44), (57, 44)], [(59, 44), (60, 44)])   # 1 Enfermagem
mover_porta(t, [(37, 18), (37, 19)], [(37, 21), (37, 22)])   # 2 Contabilidade
mover_porta(t, [(37, 28), (37, 29)], [(37, 31), (37, 32)])   # 2 Enfermagem
mover_porta(t, [(7, 11), (8, 11)], [(10, 11), (11, 11)])     # 3 Contabilidade
# A porta nova da 2 Contabilidade abre em frente ao armário-esconderijo do corredor: ele desce 2 m
# (continua encostado na parede e perto dos postos 2 e 4).
assert t[22][38] == "&" and t[24][38] == "," and t[24][37] == "#"
t[22][38] = ","; t[24][38] = "&"
# Coluna da ponta do corredor aberto (Felipe, 30/11: "não existe, tira"; só a primeira — as outras
# 4 da fila ficam).
assert t[16][41] == "C" and t[15][41] == "," and t[17][41] == ","
t[16][41] = ","
# Calçada coberta do corredor aberto (Felipe, 30/11, sobre a captura do corredor): 2 m encostada
# nas salas (colunas 38–39, linhas 15–39), coberta no corredor todo; os pilares ficam na beirada,
# 1 m mais perto das salas (coluna 41 -> 40). O resto do corredor segue a céu aberto. O degrau
# (calçada um pouco mais alta) entra na Fase D, junto com as varandas do pátio.
for r in range(15, 40):
    for c in (38, 39):
        if t[r][c] == ",": t[r][c] = ";"
for r in (21, 26, 31, 36):
    assert t[r][41] == "C" and t[r][40] == ",", (r, t[r][40], t[r][41])
    t[r][41] = ","; t[r][40] = "C"

# ---------------------------------------------------------------- desenho
K = 15; MX, MY = 40, 90
COR = {".": "#efece4", ";": "#d7d4ca", ",": "#b9b8b3", ":": "#4f8a6c", "_": "#cdb68c",
       "¤": "#8fb36a", "µ": "#e0c897", "§": "#3f9a5a", "v": "#f7efd6", "^": "#f7efd6", "<": "#f7efd6", ">": "#f7efd6"}
def desenhar(g, nomes, titulo, c0, r0, c1, r1, extra, notas, arquivo):
    X = lambda c: MX + (c - c0) * K
    Y = lambda r: MY + (r - r0) * K
    W = (c1 - c0) * K + 2 * MX + 520
    H = max((r1 - r0) * K + MY + 60, MY + 40 + len(notas) * 23 + 40)
    s = ['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" font-family="Helvetica">' % (W, H),
         '<rect width="100%" height="100%" fill="white"/>',
         '<text x="%d" y="38" font-size="26" font-weight="bold">%s</text>' % (MX, titulo),
         '<text x="%d" y="64" font-size="15" fill="#555">1 quadrinho = 1 m · norte para cima · números azuis: o que muda · laranja com ?: preciso da sua resposta</text>' % MX]
    rot = {}
    for r in range(r0, r1):
        for c in range(c0, c1):
            v = g[r][c]
            if v == " ": continue
            fundo = v
            if v not in COR and v != "#":
                viz = [ch(g, c + dx, r) for dx in (-1, 1)] + [ch(g, c, r + dy) for dy in (-1, 1)]
                fundo = next((x for x in viz if x in COR), ".")
            if v == "#":
                s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#2b2b2b"/>' % (X(c), Y(r), K, K)); continue
            s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="%s"/>' % (X(c), Y(r), K, K, COR.get(fundo, "#efece4")))
            if v in "DOP":
                s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="%s"/>' % (X(c) + 2, Y(r) + 2, K - 4, K - 4, "#8a5a2b" if v == "D" else "#e9d8b0"))
            elif v == "W":
                s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#7fb2d9"/>' % (X(c) + 1, Y(r) + 4, K - 2, K - 8))
            elif v == "G":
                s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="none" stroke="#1d6b33" stroke-width="3" stroke-dasharray="3 2"/>' % (X(c) + 1, Y(r) + 1, K - 2, K - 2))
            elif v == "C":
                s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#111"/>' % (X(c) + 3, Y(r) + 3, K - 6, K - 6))
            elif v == "%":
                s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#8d8d8d"/>' % (X(c) + 2, Y(r) + 2, K - 4, K - 4))
            elif v == "T":
                s.append('<circle cx="%d" cy="%d" r="%d" fill="#3d7a35"/>' % (X(c) + K / 2, Y(r) + K / 2, K * .7))
            elif v in "v^<>":
                s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="#777" stroke-width="2"/>' % (X(c), Y(r) + K / 2, X(c) + K, Y(r) + K / 2))
            if v in nomes and v not in "CDGLOTW":
                rot[v] = (c, r)
    for v, (c, r) in rot.items():
        nome = nomes[v][1]
        s.append('<text x="%d" y="%d" font-size="12" font-weight="bold" text-anchor="middle" fill="#222" stroke="white" stroke-width="3" paint-order="stroke">%s</text>' % (X(c) + K / 2, Y(r) + 11, nome))
    extra(s, X, Y)
    xn = X(c1) + 30
    for i, n in enumerate(notas):
        cor = "#e65100" if "?" in n[:4] else "#111"
        s.append('<text x="%d" y="%d" font-size="15" fill="%s">%s</text>' % (xn, MY + 10 + i * 23, cor, n))
    s.append("</svg>")
    open(os.path.join(OUT, arquivo), "w", encoding="utf-8").write("".join(s))

def bola(s, X, Y, c, r, n, cor="#1565c0"):
    s.append('<circle cx="%d" cy="%d" r="13" fill="%s" stroke="white" stroke-width="2"/><text x="%d" y="%d" font-size="15" font-weight="bold" fill="white" text-anchor="middle">%s</text>' % (X(c), Y(r), cor, X(c), Y(r) + 5, n))
def texto(s, X, Y, c, r, txt, tam=13, cor="#111"):
    s.append('<text x="%d" y="%d" font-size="%d" font-weight="bold" fill="%s" text-anchor="middle" stroke="white" stroke-width="3" paint-order="stroke">%s</text>' % (X(c), Y(r), tam, cor, txt))
def caixa(s, X, Y, c0, r0, c1, r1, cor, tr=""):
    s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="none" stroke="%s" stroke-width="3" %s/>' % (X(c0), Y(r0), (c1 - c0) * K, (r1 - r0) * K, cor, tr))

def extra_terreo(s, X, Y):
    for c, r in removidos:
        s.append('<path d="M %d %d L %d %d M %d %d L %d %d" stroke="#d32f2f" stroke-width="2"/>' % (X(c), Y(r), X(c) + K, Y(r) + K, X(c) + K, Y(r), X(c), Y(r) + K))
    # Quadra: linhas pintadas e pilares da cobertura metálica só na borda.
    s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#b5594d" opacity=".55"/>' % (X(9), Y(24), 16 * K, 26 * K))
    s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="none" stroke="white" stroke-width="2"/>' % (X(9), Y(24), 16 * K, 26 * K))
    s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="white" stroke-width="2"/>' % (X(9), Y(37), X(25), Y(37)))
    s.append('<circle cx="%d" cy="%d" r="%d" fill="none" stroke="white" stroke-width="2"/>' % (X(17), Y(37), 3 * K))
    for r in range(22, 55, 6):
        for c in (5.3, 28.3):
            s.append('<rect x="%d" y="%d" width="8" height="8" fill="#111"/>' % (X(c), Y(r)))
    texto(s, X, Y, 17, 31, "QUADRA", 16, "white")
    texto(s, X, Y, 17, 44, "piso pintado · rede · telha metálica", 11, "white")
    # Pátio aberto: calçada elevada coberta com pilares na beirada.
    for c in range(56, 76, 3): s.append('<rect x="%d" y="%d" width="7" height="7" fill="#111"/>' % (X(c), Y(16.7)))
    for r in range(18, 34, 3): s.append('<rect x="%d" y="%d" width="7" height="7" fill="#111"/>' % (X(54.7), Y(r)))
    s.append('<path d="M %d %d L %d %d L %d %d" fill="none" stroke="#f9a825" stroke-width="4" stroke-dasharray="8 5"/>' % (X(76.8), Y(17), X(55), Y(17), X(55), Y(33)))
    texto(s, X, Y, 65, 27, "PÁTIO · concreto áspero · céu aberto", 13)
    # Corredor 2 Cont/2 Enf -> química: aberto.
    caixa(s, X, Y, 38, 14, 46, 44, "#f9a825", 'stroke-dasharray="10 6"')
    texto(s, X, Y, 42, 22, "céu aberto", 12)
    # Entrada.
    texto(s, X, Y, 64, 70, "mato", 15, "#24451a")
    texto(s, X, Y, 91, 70, "areia · carros", 15, "#6b4f1d")
    texto(s, X, Y, 79, 72, "passarela", 11, "white")
    s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#e8742a"/>' % (X(70), Y(61.15), 18 * K, int(K * .7)))
    texto(s, X, Y, 79, 60.4, "fachada · letreiro JOAQUIM ANTÔNIO ALBANO", 12, "#1d6b33")
    texto(s, X, Y, 79, 81.2, "portão 1 (rua)", 13); texto(s, X, Y, 103, 67.5, "portão", 13); texto(s, X, Y, 103, 68.6, "carros", 13)
    # Extintores (2) e armários empilhados.
    for c, r in ((55.5, 30.5), (41.5, 12.6)):
        s.append('<rect x="%d" y="%d" width="9" height="14" rx="3" fill="#d32f2f"/>' % (X(c), Y(r)))
    s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#9aa3ab" stroke="#333"/>' % (X(69.15), Y(40.3), int(K * .8), 3 * K))
    bola(s, X, Y, 18, 10.5, 1); bola(s, X, Y, 42, 30, 2); bola(s, X, Y, 33.5, 46.5, 3); bola(s, X, Y, 42, 50, 11); bola(s, X, Y, 73, 34, 12); bola(s, X, Y, 4, 36, 4)
    bola(s, X, Y, 53, 20, 5); bola(s, X, Y, 87, 25, 6); bola(s, X, Y, 79, 64, 7); bola(s, X, Y, 57.5, 30.5, 8); bola(s, X, Y, 67.5, 41.5, 9)


notas_t = [
    "1  Escada em U, corredor da escada e pátio de química: como já combinamos.",
    "2  Corredor da 2 Cont./2 Enf. até a química: céu aberto, concreto",
    "    áspero. Parede da esquerda (salas): azulejo 1,5 m + verde.",
    "    Direita: estacionamento de bicicleta, aberto.",
    "    A parede entre o estacionamento e os labs fica.",
    "3  Banheiros: dois em pé, lado a lado, porta em cima (rampa).",
    "11 Corredor da rampa segue largo até embaixo, fechado, com muro",
    "    até a Sala dos professores.",
    "12 Coordenação: porta em cima, na ponta leste; embaixo não tem.",
    "    Ela desce no canto leste até a 1 Contabilidade (parede nova).",
    "13 Sala dos prof. até a fachada, porta para a passagem; faixa de",
    "    cima fechada. Planejamento em cima, Secretaria embaixo.",
    "    Borda leste reta: câmara fria e o canto da cozinha saíram;",
    "    a área ao lado da Secretaria é areia; portão dos carros na borda.",
    "    Banheiros dos professores: um masculino e um feminino.",
    "4  Quadra: piso pintado, linhas, rede, cobertura de telha",
    "    metálica com pilares só na borda. Sem blocos.",
    "    O vestiário não existe: o canto é quadra.",
    "5  Pátio aberto: concreto áspero, céu aberto. Em volta, calçada",
    "    um degrau acima (tracejado amarelo), com telha e pilares.",
    "6  Refeitório e auditório: fechado como está, elevado, pilares",
    "    só na beirada. Os pilares de dentro saem.",
    "7  Entrada: portão 1 → passarela verde → fachada com letreiro",
    "    → direto no refeitório. Esquerda mato, direita areia/carros.",
    "8  Extintores: só 2 (pátio e corredor que leva à química).",
    "9  Armários de metal empilhados ao lado da 1 Contabilidade.",
    "X  vermelho: blocos cinza soltos que saem (eram esconderijo).",
    "",
    "Paredes: azulejo até 1,5 m + verde em toda a escola onde",
    "a foto mostra; dentro das salas, azulejo + branco.",
    "Pisos: azulejo coberto; concreto áspero no pátio e no",
    "corredor aberto; o resto segue as fotos.",
]
desenhar(t, nt, "TÉRREO · redesenho com as suas respostas (29/11)", 2, 0, 107, 84, extra_terreo, notas_t, "terreo.svg")

# ---------------------------------------------------------------- andar de cima
u, nu = ler("superior.txt")
for r in range(len(u)):
    for c in range(len(u[0])):
        if (c >= 24 and r >= 11) and u[r][c] != " ": u[r][c] = "ø"
for r in (11, 12, 13, 14): u[r][23] = "#"
mover_porta(u, [(7, 11), (8, 11)], [(10, 11), (11, 11)])     # 3 Enfermagem
mover_porta(u, [(16, 11), (17, 11)], [(18, 11), (19, 11)])   # 3 Informática
COR["ø"] = "#f3d6d6"
def extra_sup(s, X, Y):
    s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#a1a8af" stroke="#333"/>' % (X(19.1), Y(13.25), 3.8 * K, int(K * .7)))
    bola(s, X, Y, 21, 15.5, 10)
    texto(s, X, Y, 55, 13.6, "não existe na escola (corredor longo e o de cima da cantina)", 14, "#b71c1c")
notas_s = [
    "10  Armários de metal empilhados em frente à 3 Informática.",
    "     A escada chega de frente para a 3 Informática.",
    "     O corredor longo e o de cima da cantina (rosa) saem.",
    "     O Miguel sobe e desce pela escada. A grade com cadeado sai.",
]
desenhar(u, nu, "ANDAR DE CIMA · redesenho (29/11)", 2, 2, 104, 42, extra_sup, notas_s, "superior.svg")
print("ok", len(removidos), "blocos marcados")

# Grade exata da planta (caracteres do desenho), para congelar a versão aprovada.
if "--congelar" in sys.argv:
    for g, nomes, arq in ((t, nt, "aprovada-terreo.txt"), (u, nu, "aprovada-superior.txt")):
        linhas = ["".join(l).rstrip() for l in g]
        while linhas and not linhas[-1]: linhas.pop()
        cab = ["%s %s %s" % (v[0], k, v[1]) for k, v in nomes.items()]
        open(os.path.join(OUT, arq), "w", encoding="utf-8").write("\n".join(cab + ["---"] + linhas) + "\n")
    print("congelado")
