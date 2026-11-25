#!/usr/bin/env python3
"""Resume um registro de partida (registro_partida.gd no Godot, RegistroPartida.cs no Unity).

Uso: python3 tools/analisar-partida.py [arquivo.csv]
Sem argumento, pega o registro mais recente em work/godot/registros/ (ou work/unity-edson/registros/).

Mostra: linha do tempo de eventos, tempo e FPS por etapa, travadas (quadros > 100 ms),
trechos parado (> 15 s sem andar) e trechos "perdido" (30 s andando sem sair de um raio de 6 m).
Não mede medo nem diversão: é para cruzar com o vídeo e os comentários de quem jogou.
"""
import csv
import glob
import math
import os
import statistics
import sys

raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if len(sys.argv) > 1:
    caminho = sys.argv[1]
else:
    todos = sorted(glob.glob(os.path.join(raiz, "work/godot/registros/partida-*.csv")) + glob.glob(os.path.join(raiz, "work/unity-edson/registros/partida-*.csv")), key=os.path.getmtime)
    if not todos:
        sys.exit("Nenhum registro em work/unity-edson/registros/.")
    caminho = todos[-1]

linhas = list(csv.DictReader(open(caminho, encoding="utf-8")))
amostras = [l for l in linhas if l["tipo"] == "amostra"]
eventos = [l for l in linhas if l["tipo"] == "evento"]
for l in linhas:
    l["t"] = float(l["tempo"])
    l["x"], l["z"] = float(l["x"]), float(l["z"])
    l["fps"], l["pior"] = float(l["fps_medio"]), float(l["pior_quadro_ms"])
    l["vel"] = float(l["velocidade"])


def mmss(t):
    return "%d:%02d" % (t // 60, t % 60)


print("Registro:", os.path.basename(caminho))
if not amostras:
    sys.exit("Sem amostras.")
duracao = amostras[-1]["t"] - amostras[0]["t"]
print("Duração: %s  (%d amostras)\n" % (mmss(duracao), len(amostras)))

print("== Linha do tempo")
for e in eventos:
    print("  %s  [%s]  %s  (x %.1f, z %.1f)" % (mmss(e["t"]), e["relogio"], e["detalhe"], e["x"], e["z"]))

print("\n== Por etapa (tempo, FPS médio, FPS do pior 5%)")
por_etapa = {}
for a in amostras:
    por_etapa.setdefault(a["etapa"], []).append(a)
for nome, lista in por_etapa.items():
    fps = sorted(a["fps"] for a in lista if a["fps"] > 0)
    p5 = fps[max(0, int(len(fps) * .05) - 1)] if fps else 0
    print("  %-11s %6s   médio %3.0f   pior 5%% %3.0f" % (nome, mmss(len(lista) * .2), statistics.mean(fps) if fps else 0, p5))

print("\n== Travadas (quadro > 100 ms)")
travadas = [a for a in amostras if a["pior"] > 100]
for a in travadas[:40]:
    print("  %s  %4.0f ms  %s  (x %.1f, z %.1f)" % (mmss(a["t"]), a["pior"], a["etapa"], a["x"], a["z"]))
if not travadas:
    print("  nenhuma")


def trechos(cond, minimo):
    saida, inicio = [], None
    for a in amostras:
        if cond(a):
            inicio = inicio or a
        else:
            if inicio and a["t"] - inicio["t"] >= minimo:
                saida.append((inicio, a))
            inicio = None
    return saida


print("\n== Parado mais de 15 s")
for i, f in trechos(lambda a: a["vel"] < .3, 15):
    print("  %s → %s  (%s)  %s  (x %.1f, z %.1f)" % (mmss(i["t"]), mmss(f["t"]), mmss(f["t"] - i["t"]), i["etapa"], i["x"], i["z"]))

print("\n== Perdido (30 s andando sem sair de 6 m)")
janela = 150  # 30 s em amostras de 0,2 s
vistos = -1e9
for k in range(0, len(amostras) - janela, 10):
    trecho = amostras[k:k + janela]
    andando = sum(1 for a in trecho if a["vel"] > .3) > janela * .6
    cx = statistics.mean(a["x"] for a in trecho)
    cz = statistics.mean(a["z"] for a in trecho)
    raio = max(math.hypot(a["x"] - cx, a["z"] - cz) for a in trecho)
    if andando and raio < 6 and trecho[0]["t"] - vistos > 30:
        vistos = trecho[0]["t"]
        print("  %s → %s  %s  em volta de (x %.1f, z %.1f)" % (mmss(trecho[0]["t"]), mmss(trecho[-1]["t"]), trecho[0]["etapa"], cx, cz))
