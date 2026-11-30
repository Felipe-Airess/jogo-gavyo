#!/usr/bin/env python3
"""Gera uma planta do Sweet Home 3D (.sh3d) a partir do mapa em texto do capítulo 1.

Uso: python3 -I tools/gerar_sweethome.py <Furniture.jar> <saida.sh3d> [previa.svg]
Só lê godot-3d/capitulo1/mapa/*.txt. Não altera o jogo.
1 caractere = 1 m = 100 cm; as paredes passam pelo centro das células.
"""
import io
import math
import os
import re
import sys
import zipfile
from xml.sax.saxutils import escape, quoteattr

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPA = os.path.join(RAIZ, "godot-3d/capitulo1/mapa")
PAREDES = "#-DWOGP"
RETAS = "DWOGP"
VIZINHOS = ((1, 0), (0, 1), (-1, 0), (0, -1))
CAT = "com/eteks/sweethome3d/io/"


class Grade:
    def __init__(self, caminho):
        linhas = open(caminho, encoding="utf-8").read().split("\n")
        i = next(k for k, l in enumerate(linhas) if l.strip() == "---")
        self.nomes = {}
        for l in linhas[:i]:
            m = re.match(r"(sala|area)\s+(\S)\s+(.*)", l.strip())
            if m:
                self.nomes[m.group(2)] = (m.group(1), m.group(3).strip())
        self.g = linhas[i + 1:]
        while self.g and not self.g[-1].strip():
            self.g.pop()
        self.eixos = {}
        for c, r, s in self.celulas(RETAS):
            x = self.parede(c - 1, r) or self.parede(c + 1, r)
            z = self.parede(c, r - 1) or self.parede(c, r + 1)
            if x and z:
                x = self.ch(c - 1, r) == s or self.ch(c + 1, r) == s
            self.eixos[(c, r)] = "x" if x else "z"

    def ch(self, c, r):
        if 0 <= r < len(self.g) and 0 <= c < len(self.g[r]):
            return self.g[r][c]
        return " "

    def parede(self, c, r):
        return self.ch(c, r) in PAREDES

    def celulas(self, simbolos):
        for r, linha in enumerate(self.g):
            for c, s in enumerate(linha):
                if s != " " and s in simbolos:
                    yield c, r, s

    def liga(self, a, b):
        """Mesma regra de bracos() em grade.gd."""
        d = (b[0] - a[0], b[1] - a[1])
        for p in (a, b):
            s = self.ch(*p)
            if s not in PAREDES or s == " ":
                return False
            if s in RETAS and self.eixos[p] != ("x" if d[1] == 0 else "z"):
                return False
        return True

    def sequencias(self, simbolo):
        usado = set()
        for c, r, _ in self.celulas(simbolo):
            if (c, r) in usado:
                continue
            e = self.eixos[(c, r)]
            p = (1, 0) if e == "x" else (0, 1)
            n = 0
            q = (c, r)
            while self.ch(*q) == simbolo and self.eixos.get(q) == e:
                usado.add(q)
                n += 1
                q = (q[0] + p[0], q[1] + p[1])
            yield (c, r), e, n

    def regiao(self, inicio):
        visto, fila = {inicio}, [inicio]
        while fila:
            x, y = fila.pop()
            for dx, dy in VIZINHOS:
                n = (x + dx, y + dy)
                if n in visto or self.ch(*n) == " " or self.parede(*n):
                    continue
                visto.add(n)
                fila.append(n)
        return visto


def paredes(g):
    """Segmentos [(x0,y0,x1,y1,altura)] em células, já unidos quando colineares."""
    unit = {}
    soltas = []
    for c, r, s in g.celulas(PAREDES):
        tocou = False
        for d in VIZINHOS:
            n = (c + d[0], r + d[1])
            if g.liga((c, r), n):
                tocou = True
                a, b = sorted([(c, r), n])
                tipos = {g.ch(*a), g.ch(*b)}
                altura = 110 if "-" in tipos else 220 if "G" in tipos else 340
                unit[(a, b)] = altura
        if not tocou:
            soltas.append((c, r, s))
    segmentos = []
    for horizontal in (True, False):
        eixo = 0 if horizontal else 1
        feitos = set()
        for (a, b), h in sorted(unit.items(), key=lambda k: (k[0][0][1 - eixo], k[0][0][eixo])):
            if (a[1] == b[1]) != horizontal or (a, b) in feitos:
                continue
            fim = b
            feitos.add((a, b))
            while True:
                prox = (fim[0] + 1, fim[1]) if horizontal else (fim[0], fim[1] + 1)
                if unit.get((fim, prox)) != h:
                    break
                feitos.add((fim, prox))
                fim = prox
            segmentos.append((a[0] + .5, a[1] + .5, fim[0] + .5, fim[1] + .5, h))
    for c, r, s in soltas:
        altura = 110 if s == "-" else 340
        segmentos.append((c, r + .5, c + 1, r + .5, altura))
    return segmentos


def contorno(g, celulas):
    """Contorno externo do ambiente, encostado no meio das paredes (grade de 50 cm)."""
    meias = {(2 * c + i, 2 * r + j) for c, r in celulas for i in (0, 1) for j in (0, 1)}
    extra = set()
    for x, y in meias:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                q = (x + dx, y + dy)
                if g.parede(q[0] // 2, q[1] // 2):
                    extra.add(q)
    meias |= extra
    arestas = {}
    for x, y in meias:
        for viz, a, b in (((x, y - 1), (x, y), (x + 1, y)), ((x + 1, y), (x + 1, y), (x + 1, y + 1)),
                          ((x, y + 1), (x + 1, y + 1), (x, y + 1)), ((x - 1, y), (x, y + 1), (x, y))):
            if viz not in meias:
                arestas.setdefault(a, []).append(b)
    voltas = []
    while arestas:
        inicio = next(iter(arestas))
        volta, p = [], inicio
        while p in arestas:
            q = arestas[p].pop()
            if not arestas[p]:
                del arestas[p]
            volta.append(p)
            p = q
            if p == inicio:
                break
        voltas.append(volta)

    def area(v):
        return abs(sum(v[i][0] * v[i - 1][1] - v[i - 1][0] * v[i][1] for i in range(len(v)))) / 2

    v = max(voltas, key=area)
    limpo = []
    for i, p in enumerate(v):
        a, b = v[i - 1], v[(i + 1) % len(v)]
        if (p[0] - a[0]) * (b[1] - p[1]) != (p[1] - a[1]) * (b[0] - p[0]):
            limpo.append((p[0] * 50, p[1] * 50))
    return limpo


class Catalogo:
    def __init__(self, jar):
        self.zip = zipfile.ZipFile(jar)
        texto = self.zip.read(CAT + "DefaultFurnitureCatalog.properties").decode("latin-1")
        props, indice = {}, {}
        for linha in texto.splitlines():
            m = re.match(r"(\w+)#(\d+)=(.*)", linha)
            if m:
                props.setdefault(m.group(2), {})[m.group(1)] = m.group(3)
        self.pecas = {p["id"]: p for p in props.values() if "id" in p}
        self.usados = {}
        self.arquivos = {}

    def modelo(self, ident):
        """Copia o .obj do catálogo (com .mtl e texturas) para dentro da planta."""
        peca = self.pecas["eTeks#" + ident]
        if ident not in self.usados:
            pasta = str(len(self.usados))
            obj = peca["model"].lstrip("/")
            base = os.path.dirname(obj)
            dados = self.zip.read(obj)
            self.arquivos[pasta + "/" + os.path.basename(obj)] = dados
            for mtl in re.findall(r"^mtllib\s+(.+?)\s*$", dados.decode("latin-1"), re.M):
                m = self.zip.read(base + "/" + mtl)
                self.arquivos[pasta + "/" + mtl] = m
                for tex in re.findall(r"^\s*map_\w+\s+(\S+)\s*$", m.decode("latin-1"), re.M):
                    self.arquivos[pasta + "/" + tex] = self.zip.read(base + "/" + tex)
            self.usados[ident] = pasta + "/" + os.path.basename(obj)
        return peca, self.usados[ident]


def attrs(**k):
    return " ".join("%s=%s" % (n, quoteattr(str(v))) for n, v in k.items() if v is not None)


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    cat = Catalogo(sys.argv[1])
    niveis = [("terreo", "Térreo", 0, "terreo.txt"), ("superior", "1º andar", 352, "superior.txt")]
    moveis, muros, salas, rotulos, previa = [], [], [], [], {}
    n = 0

    def novo(prefixo):
        nonlocal n
        n += 1
        return "%s-%04d" % (prefixo, n)

    def peca(nivel, ident, nome, x, y, largura, fundo, altura, elev=0, angulo=0.0, porta=False, espelho=False):
        p, modelo = cat.modelo(ident)
        extra = {}
        if porta:
            extra = dict(wallThickness=float(p.get("doorOrWindowWallThickness", 100)) / float(p["depth"])
                         if "doorOrWindowWallThickness" in p else 1,
                         wallDistance=float(p.get("doorOrWindowWallDistance", 0)) / float(p["depth"]),
                         cutOutShape=p.get("doorOrWindowCutOutShape"), boundToWall="false", movable="false")
        tag = "doorOrWindow" if porta else "pieceOfFurniture"
        moveis.append("  <%s %s/>" % (tag, attrs(
            id=novo(tag), level=nivel, catalogId="eTeks#" + ident, name=nome, model=modelo,
            x=x, y=y, elevation=elev or None, angle=angulo or None, width=largura, depth=fundo, height=altura,
            modelMirrored="true" if espelho else None, **extra)))

    for nivel, nome_nivel, _, arquivo in niveis:
        g = Grade(os.path.join(MAPA, arquivo))
        segs = paredes(g)
        previa[nivel] = {"paredes": segs, "salas": [], "rotulos": []}

        # Paredes, ligando os cantos em que exatamente duas se encontram.
        ids = [novo("wall") for _ in segs]
        pontas = {}
        for i, s in enumerate(segs):
            pontas.setdefault((s[0], s[1]), []).append((i, "start"))
            pontas.setdefault((s[2], s[3]), []).append((i, "end"))
        liga = {}
        for lista in pontas.values():
            if len(lista) == 2:
                (i, a), (j, b) = lista
                liga.setdefault(i, {})["wallAtStart" if a == "start" else "wallAtEnd"] = ids[j]
                liga.setdefault(j, {})["wallAtStart" if b == "start" else "wallAtEnd"] = ids[i]
        for i, (x0, y0, x1, y1, h) in enumerate(segs):
            cor = "FF3A3A3A" if h == 220 else None
            muros.append("  <wall %s/>" % attrs(
                id=ids[i], level=nivel, xStart=x0 * 100, yStart=y0 * 100, xEnd=x1 * 100, yEnd=y1 * 100,
                height=h, thickness=20, leftSideColor=cor, rightSideColor=cor, **liga.get(i, {})))

        # Portas, janelas, passa-prato e vãos.
        for simbolo, ident, nome, altura, elev in (
                ("D", "door", "Porta", 220, 0), ("W", "window85x123", "Janela gradeada", 120, 100),
                ("P", "doorFrame", "Passa-prato", 130, 100), ("O", "doorFrame", "Vão aberto", 260, 0)):
            for (c, r), e, qtd in g.sequencias(simbolo):
                ang = 0.0 if e == "x" else math.pi / 2
                folhas = [(0, qtd)]
                if simbolo == "D":
                    folhas = [(i, 1) for i in range(qtd)]
                elif simbolo == "W":
                    folhas = [(i, min(2, qtd - i)) for i in range(0, qtd, 2)]
                for ini, tam in folhas:
                    meio = ini + tam / 2
                    x = (c + meio if e == "x" else c + .5) * 100
                    y = (r + .5 if e == "x" else r + meio) * 100
                    # Nas pontas da sequência o vão para no centro da célula vizinha.
                    peca(nivel, ident, nome, x, y, tam * 100, 22, altura, elev, ang, porta=True,
                         espelho=simbolo == "D" and ini % 2 == 1)

        # Portão de grade.
        for (c, r), e, qtd in g.sequencias("G"):
            x = (c + qtd / 2 if e == "x" else c + .5) * 100
            y = (r + .5 if e == "x" else r + qtd / 2) * 100
            previa[nivel]["rotulos"].append((x, y - 70, "PORTÃO"))

        # Blocos baixos (mesas, bancadas, caixotes) como peças que dá para arrastar.
        for c, r, _ in g.celulas("%"):
            peca(nivel, "table", "Bloco baixo (mesa/caixote)", (c + .5) * 100, (r + .5) * 100, 90, 90, 80)
        # Colunas.
        for c, r, _ in g.celulas("C"):
            muros.append("  <wall %s/>" % attrs(
                id=novo("wall"), level=nivel, xStart=c * 100 + 30, yStart=r * 100 + 50,
                xEnd=c * 100 + 70, yEnd=r * 100 + 50, height=340, thickness=40))
        # Escadas: um retângulo por escada.
        usado = set()
        for c, r, s in g.celulas("<>^v"):
            if (c, r) in usado:
                continue
            c1, r1 = c, r
            while g.ch(c1 + 1, r) == s:
                c1 += 1
            while g.ch(c, r1 + 1) == s:
                r1 += 1
            usado |= {(i, j) for i in range(c, c1 + 1) for j in range(r, r1 + 1)}
            w, h = (c1 - c + 1) * 100, (r1 - r + 1) * 100
            # O topo do modelo fica no fundo da peça (-y); gira para onde a escada sobe.
            ang = {"^": 0, ">": math.pi / 2, "v": math.pi, "<": 3 * math.pi / 2}[s]
            larg, fundo = (h, w) if s in "<>" else (w, h)
            peca(nivel, "staircase", "Escada (sobe %s)" % s, c * 100 + w / 2, r * 100 + h / 2,
                 larg, fundo, 340, 0, ang)

        # Ambientes nomeados.
        for letra, (tipo, nome) in g.nomes.items():
            cel = next(((c, r) for c, r, _ in g.celulas(letra)), None)
            if cel is None:
                continue
            regiao = g.regiao(cel)
            if len(regiao) > 600:  # área aberta que se liga ao resto: só o nome
                previa[nivel]["rotulos"].append(((cel[0] + .5) * 100, (cel[1] + .5) * 100, nome))
                continue
            pts = contorno(g, regiao)
            previa[nivel]["salas"].append((nome, pts))
            salas.append('  <room %s>\n%s\n  </room>' % (
                attrs(id=novo("room"), level=nivel, name=nome, areaVisible="false", ceilingVisible="false",
                      floorColor="FFCFC8B8" if tipo == "sala" else "FFB9C4B0"),
                "\n".join('    <point x="%s" y="%s"/>' % p for p in pts)))

        # Marcas do jogo.
        marcas = {"@": "@ Miguel acorda", "$": "$ Bolsa", "*": "* Ritual", "+": "+ Checkpoint 2",
                  "&": "& Armário (esconderijo)", "L": "L", "T": "Árvore"}
        for d in "1234567":
            marcas[d] = "Cultista %s" % d
        marcas["8"] = "8 Perseguidor"
        for c, r, s in g.celulas("".join(marcas)):
            if s in g.nomes:
                continue
            previa[nivel]["rotulos"].append(((c + .5) * 100, (r + .5) * 100, marcas[s]))
        for x, y, texto in previa[nivel]["rotulos"]:
            rotulos.append('  <label %s>\n    <textStyle fontSize="%d"/>\n    <text>%s</text>\n  </label>' % (
                attrs(id=novo("label"), level=nivel, x=x, y=y), 45 if len(texto) < 3 else 55, escape(texto)))

    cab = ['<?xml version="1.0"?>',
           '<home %s>' % attrs(version=7400, name="Gaviao capitulo 1", wallHeight=340,
                               selectedLevel="terreo", camera="topCamera")]
    cab.append('  <compass x="-150" y="-150" diameter="100" northDirection="0"/>')
    for i, (nivel, nome, elev, _) in enumerate(niveis):
        cab.append("  <level %s/>" % attrs(id=nivel, name=nome, elevation=elev, floorThickness=12,
                                           height=340, elevationIndex=0))
    xml = "\n".join(cab + moveis + muros + salas + rotulos + ["</home>", ""])
    saida = sys.argv[2]
    os.makedirs(os.path.dirname(os.path.abspath(saida)), exist_ok=True)
    with zipfile.ZipFile(saida, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("Home.xml", xml)
        for caminho, dados in cat.arquivos.items():
            z.writestr(caminho, dados)
    print("paredes %d, peças %d, ambientes %d, rótulos %d -> %s" % (len(muros), len(moveis), len(salas), len(rotulos), saida))

    if len(sys.argv) > 3:
        svg = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 11000 17000" width="1100" height="1700">'
               '<rect width="100%" height="100%" fill="white"/>']
        for k, (nivel, nome, _, _) in enumerate(niveis):
            svg.append('<g transform="translate(0,%d)"><text x="100" y="200" font-size="200">%s</text>' % (k * 8800, nome))
            for nome_sala, pts in previa[nivel]["salas"]:
                svg.append('<polygon points="%s" fill="#ddd6c4" stroke="#a99" stroke-width="5"/>' %
                           " ".join("%d,%d" % p for p in pts))
            for x0, y0, x1, y1, h in previa[nivel]["paredes"]:
                svg.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="%s" stroke-width="20"/>' %
                           (x0 * 100, y0 * 100, x1 * 100, y1 * 100, "#222" if h == 340 else "#c60"))
            for nome_sala, pts in previa[nivel]["salas"]:
                cx = sum(p[0] for p in pts) / len(pts)
                cy = sum(p[1] for p in pts) / len(pts)
                svg.append('<text x="%d" y="%d" font-size="90" text-anchor="middle">%s</text>' % (cx, cy, escape(nome_sala)))
            for x, y, texto in previa[nivel]["rotulos"]:
                svg.append('<text x="%d" y="%d" font-size="80" fill="#05c" text-anchor="middle">%s</text>' % (x, y, escape(texto)))
            svg.append("</g>")
        svg.append("</svg>")
        open(sys.argv[3], "w", encoding="utf-8").write("".join(svg))


main()
