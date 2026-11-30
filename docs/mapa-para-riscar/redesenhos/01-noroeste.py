"""Rascunho do redesenho da área 01 (só desenho; não altera o jogo)."""
import os, sys
RAIZ = os.getcwd()
fonte = open(os.path.join(RAIZ, "tools/gerar_sweethome.py"), encoding="utf-8").read().rsplit("\nmain()", 1)[0]
ns = {"__file__": os.path.join(RAIZ, "tools/gerar_sweethome.py"), "__name__": "x"}
exec(fonte, ns)
g = ns["Grade"](os.path.join(ns["MAPA"], "terreo.txt"))
linhas = [list(l.ljust(60)) for l in g.g]
def por(r, c0, c1, s):
    for c in range(c0, c1 + 1): linhas[r][c] = s
por(8, 21, 30, ".")                      # caixa da escada antiga
por(9, 23, 30, "."); por(10, 23, 30, ".")
for r in (5, 6): linhas[r][20] = "#"     # porta antiga do 2 Informática
por(11, 18, 19, "D")                     # porta nova do 2 Informática
por(11, 43, 44, "#")                     # porta antiga do lab. de química
for r in (5, 6): linhas[r][41] = "D"     # porta nova do lab. de química
por(11, 21, 40, ".")                     # parede vermelha: não existe
por(14, 5, 37, "#")                     # a quadra não tem acesso por aqui: parede inteira
por(14, 14, 17, ".")                    # passagem para o lugar da escada
linhas[12][20] = "O"; linhas[13][20] = "O"   # entrada pelo pátio (porta amarela, nº 1 da foto)
g.g = ["".join(l) for l in linhas]
g.eixos = {}
for c, r, s in g.celulas(ns["RETAS"]):
    x = g.parede(c-1, r) or g.parede(c+1, r); z = g.parede(c, r-1) or g.parede(c, r+1)
    if x and z: x = g.ch(c-1, r) == s or g.ch(c+1, r) == s
    g.eixos[(c, r)] = "x" if x else "z"

K = 44; C0, R0, C1, R1 = 3, 0, 50, 19; MX, MY = 70, 80
X = lambda c: MX + (c - C0) * K
Y = lambda r: MY + (r - R0) * K
W, H = (C1-C0)*K + 2*MX, (R1-R0)*K + MY + 250
s = ['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" font-family="Helvetica">' % (W, H),
     '<rect width="100%" height="100%" fill="white"/>',
     '<text x="%d" y="34" font-size="28" font-weight="bold">REDESENHO (rascunho) · salas do norte e pátio de química</text>' % MX,
     '<rect x="%d" y="%d" width="%d" height="%d" fill="#ecece6"/>' % (X(C0), Y(R0), (C1-C0)*K, (R1-R0)*K)]
def rect(a, b, c, d, cor, extra=""):
    s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="%s" %s/>' % (X(a), Y(b), (c-a)*K, (d-b)*K, cor, extra))
rect(4.5, 4.5, 20.5, 11.5, "#d8d3c4"); rect(20.5, 1.5, 41.5, 11.5, "#cfd6c6"); rect(41.5, 4.5, 47.5, 11.5, "#d8d3c4")
rect(4.5, 11.5, 47.5, 18, "#c2c9c4"); rect(20.5, 11.4, 41.5, 14.5, "#cfd6c6"); rect(4.5, 11.5, 20.5, 14.5, "#e4dfcf")
for c in range(C0, C1+1):
    f = c % 5 == 0
    s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="#000" stroke-opacity="%s"/>' % (X(c), Y(R0), X(c), Y(R1), .35 if f else .1))
    if f: s.append('<text x="%d" y="%d" font-size="17" text-anchor="middle">%d</text><text x="%d" y="%d" font-size="17" text-anchor="middle">%d</text>' % (X(c), Y(R0)-10, c, X(c), Y(R1)+24, c))
for r in range(R0, R1+1):
    f = r % 5 == 0
    s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="#000" stroke-opacity="%s"/>' % (X(C0), Y(r), X(C1), Y(r), .35 if f else .1))
    if f: s.append('<text x="%d" y="%d" font-size="17" text-anchor="end">%d</text>' % (X(C0)-10, Y(r)+6, r))
# escada no lugar marcado pelo Felipe: em frente (abaixo) do 2 Informática, seguindo as setas
rect(13.5, 14.5, 18.5, 17.5, "#f7efd6")
for a, b in (((13.5,14.5),(13.5,17.5)), ((13.5,17.5),(18.5,17.5)), ((18.5,17.5),(18.5,14.5))):
    s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="#141414" stroke-width="9" stroke-linecap="square"/>' % (X(a[0]), Y(a[1]), X(b[0]), Y(b[1])))
# Sem vão no meio (Felipe + foto escada-2andar): lances colados, uma parede só entre eles.
s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="#141414" stroke-width="9"/>' % (X(16), Y(14.5), X(16), Y(16.25)))
for i in range(5):
    y = 14.85 + i*.34
    s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="#555" stroke-width="3"/>' % (X(13.65), Y(y), X(15.88), Y(y)))
    s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="#555" stroke-width="3"/>' % (X(16.12), Y(y), X(18.35), Y(y)))
s.append('<path d="M %d %d L %d %d L %d %d L %d %d" fill="none" stroke="#c2185b" stroke-width="7" marker-end="url(#s)"/>' % (X(14.35), Y(13.4), X(14.35), Y(16.85), X(17.65), Y(16.85), X(17.65), Y(14.0)))
s.append('<path d="M %d %d L %d %d" fill="none" stroke="#c2185b" stroke-width="5" stroke-dasharray="12 9"/>' % (X(22.6), Y(13.1), X(14.8), Y(13.1)))
s.insert(2, '<defs><marker id="s" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="4" markerHeight="4" orient="auto"><path d="M0 0L10 5L0 10z" fill="#c2185b"/></marker></defs>')
cores = {340: ("#141414", 9), 110: ("#8a5a28", 8), 220: ("#141414", 9)}
for x0, y0, x1, y1, h in ns["paredes"](g):
    if x1 < C0 or x0 > C1 or y0 > R1: continue
    cl, e = cores[h]
    s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="%s" stroke-width="%d" stroke-linecap="square"/>' % (X(max(x0,C0)), Y(min(y0,R1)), X(min(x1,C1)), Y(min(y1,R1)), cl, e))
for simbolo, cor in (("D", "#e11919"), ("O", "#ff8c00"), ("W", "#1a73ff")):
    for (c, r), eixo, n in g.sequencias(simbolo):
        if not (C0 <= c < C1 and r < R1): continue
        a = (c, r+.5, c+n, r+.5) if eixo == "x" else (c+.5, r, c+.5, r+n)
        s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="%s" stroke-width="11"/>' % (X(a[0]), Y(a[1]), X(a[2]), Y(a[3]), cor))
def texto(c, r, t, tam=19, fundo="white", cor="#000"):
    w = len(t) * tam * .56 + 10
    s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="%s" opacity=".93"/><text x="%d" y="%d" font-size="%d" text-anchor="middle" fill="%s">%s</text>' % (X(c)-w/2, Y(r)-tam*.85, w, tam*1.4, fundo, X(c), Y(r)+tam*.25, tam, cor, t))
texto(8.5, 8, "3 Contabilidade"); texto(16.5, 8, "2 Informática"); texto(31, 6, "Pátio de química"); texto(44.5, 8.5, "Lab. de química"); texto(36.5, 7.5, "RITUAL", 16, "#f6d23c")
texto(16, 18.0, "ESCADA", 17, "#f6d23c"); texto(9, 16.8, "Quadra (sem acesso por aqui)", 17); texto(33, 16.8, "2 Contabilidade · oeste", 16); texto(43, 16.8, "Corredor aberto", 16)
def passo(c, r, n):
    s.append('<circle cx="%d" cy="%d" r="15" fill="#c2185b"/><text x="%d" y="%d" font-size="19" font-weight="bold" fill="white" text-anchor="middle">%s</text>' % (X(c), Y(r), X(c), Y(r)+7, n))
passo(14.35, 15.6, "A"); passo(16, 16.85, "B"); passo(17.65, 15.6, "C")
def bola(c, r, n):
    s.append('<circle cx="%d" cy="%d" r="19" fill="#1565c0"/><text x="%d" y="%d" font-size="22" font-weight="bold" fill="white" text-anchor="middle">%d</text>' % (X(c), Y(r), X(c), Y(r)+8, n))
bola(25.5, 9.8, 1); bola(19.7, 15.8, 2); bola(19, 10.7, 3); bola(20.5, 6, 4); bola(40.3, 6, 5); bola(31, 12.2, 6); bola(9, 13.0, 7)
notas = ["1  Escada antiga: saiu.",
         "2  Escada no lugar que você marcou, em frente ao 2 Informática: A vai, B vira, C sobe para o 2º andar.",
         "3  Porta do 2 Informática na parede de baixo. (confirmar)",
         "4  Porta antiga do 2 Informática: virou parede.",
         "5  Porta do lab. de química: foi para o lado do pátio.",
         "6  Parede vermelha: não existe. Entrada pelo pátio (tracejado).",
         "7  Parede que eu tinha criado (no X): saiu. Área fechada, sem acesso à quadra."]
for i, n in enumerate(notas):
    s.append('<text x="%d" y="%d" font-size="21">%s</text>' % (MX, Y(R1) + 62 + i*27, n))
s.append("</svg>")
open(sys.argv[1], "w", encoding="utf-8").write("".join(s))
print(W, H)
