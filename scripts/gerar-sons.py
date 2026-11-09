#!/usr/bin/env python3
"""Sons sintetizados pelo projeto (criação própria, sem licença de terceiros).

Uso: python3 scripts/gerar-sons.py
Gera em godot-3d/capitulo1/assets/sons/gerados/:
  cantarolar.wav  voz grave de boca fechada ("hmm"), melodia lenta em loop.
  susto.wav       estalo de susto: pancada grave + cluster dissonante + chiado.
"""
import os
import wave

import numpy as np

TAXA = 22050
DESTINO = os.path.join(os.path.dirname(__file__), "..", "godot-3d", "capitulo1", "assets", "sons", "gerados")


def ressonancia(sinal, freq, banda):
    """Ressonador de 2 polos (formante), sem scipy."""
    r = np.exp(-np.pi * banda / TAXA)
    a1 = -2 * r * np.cos(2 * np.pi * freq / TAXA)
    a2 = r * r
    saida = np.zeros_like(sinal)
    y1 = y2 = 0.0
    ganho = 1 - r
    for i, x in enumerate(sinal):
        y = ganho * x - a1 * y1 - a2 * y2
        saida[i] = y
        y2, y1 = y1, y
    return saida


def cantarolar():
    # Melodia em Ré menor, grave, sem ritmo marcado: notas longas que deslizam.
    notas = [(146.8, 1.1), (164.8, .7), (174.6, 1.2), (164.8, .6), (146.8, 1.0), (130.8, 1.4)]
    duracao = sum(d for _, d in notas)
    n = int(duracao * TAXA)
    t = np.arange(n) / TAXA
    freq = np.zeros(n)
    pos = 0
    for i, (f, d) in enumerate(notas):
        k = int(d * TAXA)
        prox = notas[(i + 1) % len(notas)][0]
        trecho = np.full(k, f)
        desliza = min(int(.12 * TAXA), k)
        trecho[-desliza:] = np.linspace(f, prox, desliza)
        freq[pos:pos + k] = trecho[: n - pos]
        pos += k
    freq *= 1 + .006 * np.sin(2 * np.pi * 5.2 * t)  # vibrato leve
    fase = 2 * np.pi * np.cumsum(freq) / TAXA
    # Fonte glotal: harmônicos decrescentes.
    fonte = sum(np.sin(h * fase) / h ** 1.3 for h in range(1, 14))
    # Boca fechada: nasal "m" (formantes baixos) e quase nada de agudo.
    voz = ressonancia(fonte, 250, 90) * 1.0 + ressonancia(fonte, 1000, 200) * .18 + ressonancia(fonte, 2200, 300) * .05
    # Respiração entre frases e envelope que fecha o loop sem estalo.
    env = np.ones(n)
    borda = int(.25 * TAXA)
    env[:borda] = np.linspace(0, 1, borda)
    env[-borda:] = np.linspace(1, 0, borda)
    env *= .85 + .15 * np.sin(2 * np.pi * .35 * t)
    voz = voz * env
    voz += np.random.default_rng(7).normal(0, .004, n) * env
    voz /= np.max(np.abs(voz)) + 1e-9
    return voz * .8


def susto():
    dur = 1.8
    n = int(dur * TAXA)
    t = np.arange(n) / TAXA
    rng = np.random.default_rng(13)
    # Pancada grave que cai de 70 para 38 Hz.
    f = 38 + 32 * np.exp(-t * 9)
    boom = np.sin(2 * np.pi * np.cumsum(f) / TAXA) * np.exp(-t * 3.2)
    # Cluster dissonante (segundas menores) em dente de serra, ataque seco.
    cluster = np.zeros(n)
    for base in (233.1, 246.9, 261.6, 349.2, 370.0, 523.3, 554.4):
        fase = 2 * np.pi * base * t * (1 + .004 * rng.standard_normal())
        cluster += 2 * ((fase / (2 * np.pi)) % 1) - 1
    cluster *= np.exp(-t * 2.4) * (1 - np.exp(-t * 400)) / 7
    # Chiado agudo (arco raspando): ruído em ressonância alta, decai rápido.
    chiado = ressonancia(rng.standard_normal(n), 3100, 700) * np.exp(-t * 5)
    chiado /= np.max(np.abs(chiado)) + 1e-9
    sinal = boom * 1.0 + cluster * .9 + chiado * .45
    sinal = np.tanh(sinal * 1.6)
    sinal[-int(.05 * TAXA):] *= np.linspace(1, 0, int(.05 * TAXA))
    return sinal / (np.max(np.abs(sinal)) + 1e-9) * .95


def salvar(nome, sinal):
    os.makedirs(DESTINO, exist_ok=True)
    caminho = os.path.join(DESTINO, nome)
    dados = (np.clip(sinal, -1, 1) * 32767).astype(np.int16)
    with wave.open(caminho, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(TAXA)
        w.writeframes(dados.tobytes())
    print(caminho, len(sinal) / TAXA, "s")


if __name__ == "__main__":
    salvar("cantarolar.wav", cantarolar())
    salvar("susto.wav", susto())
