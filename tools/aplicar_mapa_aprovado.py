"""Aplica a planta aprovada por Felipe (29/11/2026) ao mapa do jogo, sem redesenhar nada à mão.

Fonte: docs/mapa-para-riscar/redesenhos/escola-20261129/aprovada-{terreo,superior}.txt
(grades congeladas da planta aprovada; decisões em docs/mapa-definitivo-20261129.md).

Uso (na raiz do projeto):
  python3 tools/aplicar_mapa_aprovado.py            grava terreo.txt e superior.txt
  python3 tools/aplicar_mapa_aprovado.py --conferir só confere: sai com erro se o jogo
                                                    não bater com a planta, célula por célula
"""
import os, re, sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLANTA = os.path.join(RAIZ, "docs/mapa-para-riscar/redesenhos/escola-20261129")
MAPA = os.path.join(RAIZ, "godot-3d/capitulo1/mapa")

# Símbolos só do desenho -> símbolo do jogo. A diferença de material (mato, areia, passarela)
# entra na etapa de materiais; na grade é tudo chão de fora.
TROCA = {"¤": ",", "µ": ",", "§": ",", "ø": " "}
# Ambientes novos ou renomeados (letra do jogo, tipo, nome, célula onde a letra fica).
NOVOS_TERREO = [
    ("Z", "area", "Entrada (mato, passarela e areia dos carros)", (79, 70)),
    ("V", "area", "Passagem para o portão 1", (78, 50)),
    ("S", "sala", "Banheiro feminino dos professores", None),   # era "ñ" no desenho
]
NOMES_TERREO = {"x": "Banheiro masculino dos professores", "g": "Banheiro masculino", "h": "Banheiro feminino",
                "d": "2 Contabilidade", "u": "1 Enfermagem"}   # Felipe 29/11: não existem duas 2 Contabilidade
REMOVIDOS = {"terreo": ["J", "M"], "superior": ["c", "d", "Y"]}


def ler_planta(arq):
    txt = open(os.path.join(PLANTA, arq), encoding="utf-8").read().split("\n")
    i = txt.index("---")
    nomes = {}
    for l in txt[:i]:
        m = re.match(r"^(sala|area) (\S) (.+)$", l)
        if m: nomes[m.group(2)] = (m.group(1), m.group(3))
    return nomes, [list(l) for l in txt[i + 1:]]


def ler_jogo(arq):
    txt = open(os.path.join(MAPA, arq), encoding="utf-8").read().split("\n")
    i = [k for k, l in enumerate(txt) if l.startswith("---")][0]
    return txt[:i + 1], txt[i + 1:]


def grade_do_jogo(nivel):
    nomes, g = ler_planta("aprovada-%s.txt" % nivel)
    for linha in g:
        for k, v in enumerate(linha):
            if v in TROCA: linha[k] = TROCA[v]
            elif v == "ñ": linha[k] = "S"
    if nivel == "terreo":
        for letra, _tipo, _nome, onde in NOVOS_TERREO:
            if onde is None: continue
            c, r = onde
            assert g[r][c] in ",;", "célula %s não é chão para a letra %s" % (onde, letra)
            g[r][c] = letra
    return ["".join(l).rstrip() for l in g]


def legenda(cabecalho, nivel):
    """Reescreve só as linhas sala/area do cabeçalho; o resto (explicações) fica."""
    tira = set(REMOVIDOS[nivel])
    # 30/11: idempotente — as linhas que esta função acrescenta no fim saem antes (rodar de novo
    # duplicava o comentário e as declarações de NOVOS_TERREO no cabeçalho).
    novas = set(l for l, _t, _n, _o in NOVOS_TERREO) if nivel == "terreo" else set()
    comentarios = {"; 29/11/2026: planta aprovada por Felipe (docs/mapa-definitivo-20261129.md).",
                   "; 29/11/2026: corredor longo e corredor de cima da cantina não existem (planta aprovada)."}
    saida = []
    for l in cabecalho:
        if l in comentarios: continue
        m = re.match(r"^(sala|area) (\S) (.+)$", l)
        if m:
            letra = m.group(2)
            if letra in tira or letra in novas: continue
            if nivel == "terreo" and letra in NOMES_TERREO: l = "%s %s %s" % (m.group(1), letra, NOMES_TERREO[letra])
            if nivel == "terreo" and letra == "V": continue        # regravada abaixo
        saida.append(l)
    fim = saida.pop()                                             # a linha "---"
    if nivel == "terreo":
        saida.append("; 29/11/2026: planta aprovada por Felipe (docs/mapa-definitivo-20261129.md).")
        for letra, tipo, nome, _ in NOVOS_TERREO: saida.append("%s %s %s" % (tipo, letra, nome))
    else:
        saida.append("; 29/11/2026: corredor longo e corredor de cima da cantina não existem (planta aprovada).")
    return saida + [fim]


def conferir_letras(cab, grade):
    """Cada letra da legenda aparece uma vez só; nenhuma letra de ambiente sobra sem legenda."""
    erros = []
    letras = {}
    for l in cab:
        m = re.match(r"^(sala|area) (\S) (.+)$", l)
        if m: letras[m.group(2)] = m.group(3)
    texto = "\n".join(grade)
    for k, nome in letras.items():
        n = texto.count(k)
        if n != 1: erros.append("letra %s (%s) aparece %d vezes" % (k, nome, n))
    return erros


def main():
    conferir = "--conferir" in sys.argv
    falhas = []
    for nivel in ("terreo", "superior"):
        cab_jogo, grade_jogo = ler_jogo("%s.txt" % nivel)
        nova = grade_do_jogo(nivel)
        if conferir:
            atual = [l.rstrip() for l in grade_jogo]
            while atual and not atual[-1]: atual.pop()
            alvo = list(nova)
            while alvo and not alvo[-1]: alvo.pop()
            for r in range(max(len(atual), len(alvo))):
                a = atual[r] if r < len(atual) else ""; b = alvo[r] if r < len(alvo) else ""
                if a != b:
                    for c in range(max(len(a), len(b))):
                        x = a[c] if c < len(a) else " "; y = b[c] if c < len(b) else " "
                        if x != y: falhas.append("%s (%d,%d): jogo %r, planta %r" % (nivel, c, r, x, y))
            falhas += ["%s: %s" % (nivel, e) for e in conferir_letras(cab_jogo, atual)]
            continue
        cab = legenda(cab_jogo, nivel)
        erros = conferir_letras(cab, nova)
        if erros:
            sys.exit("NÃO gravado (%s): %s" % (nivel, "; ".join(erros)))
        open(os.path.join(MAPA, "%s.txt" % nivel), "w", encoding="utf-8").write("\n".join(cab + nova) + "\n")
        print("gravado", nivel)
    if conferir:
        if falhas:
            print("\n".join(falhas[:40])); print("DIFERENÇAS:", len(falhas)); sys.exit(1)
        print("CONFERE: o mapa do jogo é a planta aprovada, célula por célula")


if __name__ == "__main__":
    main()
