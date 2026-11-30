"""Texturas da escola (29/11) geradas no Blender 3.6, pelas fotos do Felipe.

Regras da skill blender-pbr-materials:
- albedo sem luz/sombra pintada, faixa sRGB ~30–240;
- aspereza variando ±0,1–0,2 (é o que tira a cara de "CG");
- relevo em normal map OpenGL (Y+), mesmo padrão do Godot;
- cor em sRGB; aspereza e normal são dados (Non-Color).
Tudo sem emenda: ruído por FFT (periódico) e grades de azulejo inteiras dentro do quadro.

Saída: <pasta>/<nome>_cor.png, _normal.png, _aspereza.png  (1024 px).
Prévia em Cycles: <pasta>/previa.png (canto com parede, piso e forro).
Uso: blender -b --factory-startup --python gerar_texturas.py -- <pasta_saida>
"""
import math
import sys

import bpy
import numpy as np

SAIDA = sys.argv[sys.argv.index("--") + 1]
N = 1024
rng = np.random.default_rng(29112026)


def srgb(c):
    """Cor sRGB 0-255 -> 0..1 (as PNG de cor ficam em sRGB)."""
    return np.array(c, dtype=np.float32) / 255.0


def ruido(escala_px, n=N, semente=None):
    """Ruído suave periódico (sem emenda): ruído branco filtrado por gaussiana no FFT."""
    g = np.random.default_rng(semente) if semente is not None else rng
    w = g.standard_normal((n, n)).astype(np.float32)
    f = np.fft.fftfreq(n)
    fx, fy = np.meshgrid(f, f)
    filtro = np.exp(-(fx ** 2 + fy ** 2) * (2 * math.pi * escala_px) ** 2 / 2)
    r = np.real(np.fft.ifft2(np.fft.fft2(w) * filtro))
    return (r - r.mean()) / (r.std() + 1e-6)


def fbm(escalas, pesos, semente=0):
    s = sum(p * ruido(e, semente=semente + i) for i, (e, p) in enumerate(zip(escalas, pesos)))
    return s / sum(pesos)


def normal_de_altura(h, forca):
    """Normal map OpenGL (Y+) a partir da altura, com bordas que dão a volta (sem emenda)."""
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.5 * forca
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.5 * forca
    # Linha 0 do array é o topo da imagem: em OpenGL o V cresce para cima, então inverte dy.
    nz = np.ones_like(h)
    n = np.stack([-dx, dy, nz], axis=-1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def grade(pecas, rejunte_px):
    """Máscara de rejunte (1 no rejunte), id de cada peça e distância à borda da peça (px)."""
    passo = N / pecas
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    lx = np.mod(x, passo); ly = np.mod(y, passo)
    borda = np.minimum(np.minimum(lx, passo - lx), np.minimum(ly, passo - ly))
    rej = (borda < rejunte_px * 0.5).astype(np.float32)
    pid = (np.floor(x / passo) + np.floor(y / passo) * pecas).astype(np.int32)
    return rej, pid, borda


def por_peca(pid, pecas, desvio, semente):
    v = np.random.default_rng(semente).normal(0, desvio, pecas * pecas).astype(np.float32)
    return v[pid]


def salvar(nome, img, cor):
    """img: HxWx3 (0..1). Cor em sRGB; dados em Non-Color."""
    im = bpy.data.images.new(nome, N, N, alpha=False, float_buffer=False)
    im.colorspace_settings.name = "sRGB" if cor else "Non-Color"
    rgba = np.ones((N, N, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(img, 0, 1)
    im.pixels.foreach_set(rgba[::-1].ravel())  # Blender guarda de baixo para cima
    im.filepath_raw = "%s/%s.png" % (SAIDA, nome)
    im.file_format = "PNG"
    im.save()
    return im


def desfocar(h, px):
    f = np.fft.fftfreq(N)
    fx, fy = np.meshgrid(f, f)
    return np.real(np.fft.ifft2(np.fft.fft2(h) * np.exp(-(fx ** 2 + fy ** 2) * (2 * math.pi * px) ** 2 / 2)))


def gravar(nome, cor, altura, aspereza, forca, ao_forca=1.0):
    # AO de cavidade (vai separado para o motor: canal AO do Godot, nunca multiplicado na cor).
    h = (altura - altura.min()) / (np.ptp(altura) + 1e-6)
    ao = np.clip(1 - ao_forca * np.clip(desfocar(h, 10) - h, 0, None) * 3.0, .35, 1)
    salvar(nome + "_ao", np.repeat(ao[..., None], 3, axis=-1), False)
    salvar(nome + "_cor", cor, True)
    salvar(nome + "_normal", normal_de_altura(altura, forca), False)
    salvar(nome + "_aspereza", np.repeat(np.clip(aspereza, 0.04, 1)[..., None], 3, axis=-1), False)
    print("TEXTURA", nome)


# ------------------------------------------------------------------ azulejo de parede (1 m, 5×5 peças de 20 cm)
def azulejo():
    rej, pid, borda = grade(5, 6)
    base = srgb((222, 223, 214))
    tom = por_peca(pid, 5, 0.018, 1)[..., None]
    manchas = fbm([90, 30], [1, .5], 10)
    sujeira_rej = np.clip(fbm([25, 6], [1, .6], 20) * .5 + .5, 0, 1)
    cor = base * (1 + tom) * (1 - .025 * np.clip(manchas, 0, None)[..., None])
    grout = srgb((132, 130, 122)) * (0.85 + 0.3 * sujeira_rej[..., None])
    cor = cor * (1 - rej[..., None]) + grout * rej[..., None]
    # Altura: peça plana com quina arredondada (~3 px), rejunte afundado.
    altura = np.clip(borda / 4.0, 0, 1) ** .6 + .015 * fbm([3], [1], 30)
    asp = .12 + .05 * np.clip(manchas, -1, 1) + rej * .72 + .04 * fbm([8], [1], 40)
    gravar("azulejo", cor, altura, asp, 2.4)


# ------------------------------------------------------------------ piso do pátio (0,9 m, 3×3 peças de 30 cm)
def piso():
    rej, pid, borda = grade(3, 7)
    base = srgb((212, 205, 194))
    tom = por_peca(pid, 3, 0.03, 2)[..., None]
    pintas = (ruido(1.2, semente=50) > 2.2).astype(np.float32)          # granulado do porcelanato
    gasto = np.clip(fbm([160, 50], [1, .6], 60), -1, 1)                   # trilha de passos, mais escuro
    cor = base * (1 + tom) * (1 - .06 * np.clip(gasto, 0, None)[..., None]) * (1 - .12 * pintas[..., None])
    perto_rej = np.clip(1 - borda / 14.0, 0, 1)                           # sujeira acumulada junto à junta
    cor *= (1 - .10 * perto_rej)[..., None]
    grout = srgb((86, 84, 80)) * (0.85 + 0.3 * np.clip(fbm([12], [1], 70) * .5 + .5, 0, 1))[..., None]
    cor = cor * (1 - rej[..., None]) + grout * rej[..., None]
    altura = np.clip(borda / 5.0, 0, 1) ** .7 + .02 * fbm([2.5], [1], 80)
    asp = .32 + .10 * gasto + .06 * fbm([6], [1], 90) + rej * .6
    gravar("piso", cor, altura, asp, 2.8)


# ------------------------------------------------------------------ pintura verde do pátio (1 m)
def verde():
    base = srgb((14, 104, 86))
    nuvens = fbm([120, 40, 10], [1, .6, .3], 100)
    escorrido = np.clip(fbm([200, 4], [1, .3], 110), 0, None)  # sujeira e escorridos leves
    y = np.linspace(0, 1, N, dtype=np.float32)[:, None]
    cor = base * (1 + .06 * nuvens[..., None]) * (1 - .10 * escorrido[..., None] * (0.3 + .7 * y)[..., None])
    altura = .6 * fbm([2, 6], [1, .5], 120)                            # reboco texturizado
    asp = .82 + .08 * nuvens
    gravar("verde", cor, altura, asp, 1.6)


# ------------------------------------------------------------------ telha cerâmica vista de baixo (1 m): 5 canais de 20 cm, 3 ripas
def telha():
    """Telha colonial vista de baixo: bicas de 20 cm com junta escura entre elas, fiadas de
    ~33 cm com a sombra da telha de cima, grão de cerâmica e ripas finas cruzando."""
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    canal = N / 5.0
    u = np.mod(x, canal) / canal
    fiada = N / 3.0
    v = np.mod(y, fiada) / fiada
    pid = (np.floor(x / canal) + np.floor(y / fiada) * 5).astype(np.int32)
    tom = np.random.default_rng(7).normal(0, .06, 15).astype(np.float32)[pid]
    curva = np.sin(u * math.pi) ** .7                                   # bica arredondada
    junta = np.clip(1 - np.minimum(u, 1 - u) / .045, 0, 1)              # fresta entre bicas
    sobrepoe = np.clip(1 - v / .16, 0, 1)                               # ponta da telha de cima
    grao = fbm([1.2, 3], [1, .6], 131)
    base = srgb((184, 98, 64))
    cor = base * (1 + tom[..., None]) * (1 + .06 * grao[..., None])
    cor *= (1 - .10 * np.clip(fbm([28, 9], [1, .5], 132), 0, None))[..., None]   # manchas pequenas
    cor *= (1 - .45 * junta)[..., None]                                 # fresta escura (cor real: vão)
    altura = curva * .9 - sobrepoe * .35 - junta * .6 + .03 * grao
    ripa = ((v > .47) & (v < .53)).astype(np.float32)                   # ripa no meio de cada fiada
    madeira = srgb((92, 62, 42)) * (1 + .12 * fbm([2, 25], [1, .5], 150)[..., None])
    cor = cor * (1 - ripa[..., None]) + madeira * ripa[..., None]
    altura = altura * (1 - ripa) + 1.15 * ripa
    asp = .80 + .06 * grao - .12 * ripa
    gravar("telha", cor, altura, asp, 6.0, 1.6)


# ================================================================== round de texturas (30/11)
# Cores tiradas das fotos (patio-principal, patio-5/6, entrada-7/8, forro-pvc-sala).

def concreto_aspero():
    """Pátio e corredor aberto (foto patio-principal): cinza claro, manchas de umidade e de uso,
    poros e pedrinhas, uma fissura fina de vez em quando. 1 m."""
    base = srgb((178, 176, 170))
    manchas = fbm([220, 70, 20], [.6, .6, .4], 200)
    poros = (ruido(1.0, semente=201) > 2.0).astype(np.float32)
    pedras = np.clip(ruido(2.5, semente=202) - 1.6, 0, None)
    cor = base * (1 + .07 * manchas[..., None]) * (1 - .18 * poros[..., None]) * (1 + .10 * pedras[..., None])
    altura = .5 * fbm([1.5, 4, 12], [1, .6, .4], 203) - .6 * poros + .3 * pedras
    asp = .90 + .05 * manchas
    gravar("concreto_aspero", cor, altura, asp, 3.0)


def concreto_liso():
    """Calçada das varandas: cimento queimado mais liso, junta de dilatação a cada 1 m (borda)."""
    rej, pid, borda = grade(1, 5)
    base = srgb((168, 168, 163))
    manchas = fbm([180, 50], [1, .5], 210)
    cor = base * (1 + .05 * manchas[..., None]) * (1 - .04 * np.clip(fbm([6], [1], 211), 0, None)[..., None])
    cor = cor * (1 - rej[..., None]) + srgb((96, 95, 92)) * rej[..., None]
    altura = .15 * fbm([2, 8], [1, .5], 212) - rej * .8
    asp = .62 + .08 * manchas + rej * .3
    gravar("concreto_liso", cor, altura, asp, 1.8)


def reboco_branco():
    """Parede branca (salas, secretaria, fachada da entrada): pintura látex sobre reboco."""
    base = srgb((226, 225, 218))
    nuvens = fbm([150, 40], [1, .5], 220)
    cor = base * (1 + .012 * nuvens[..., None]) * (1 - .02 * np.clip(fbm([300, 6], [1, .2], 221), 0, None)[..., None])
    altura = .5 * fbm([1.5, 5], [1, .5], 222)
    asp = .85 + .05 * nuvens
    gravar("reboco_branco", cor, altura, asp, 1.2)


def granilite():
    """Piso de granilite das salas: placas de 40 cm (0,4 m por repetição = 1 placa), fundo cinza
    com grãos claros e escuros, junta fina de latão/plástico."""
    rej, pid, borda = grade(1, 4)
    base = srgb((150, 150, 146))
    claro = (ruido(1.3, semente=230) > 1.7).astype(np.float32)
    escuro = (ruido(1.3, semente=231) > 1.9).astype(np.float32)
    cor = base * (1 + .04 * fbm([60], [1], 232)[..., None])
    cor = cor * (1 - claro[..., None]) + srgb((214, 212, 204)) * claro[..., None]
    cor = cor * (1 - escuro[..., None]) + srgb((58, 58, 56)) * escuro[..., None]
    cor = cor * (1 - rej[..., None]) + srgb((120, 112, 96)) * rej[..., None]
    altura = .05 * fbm([2], [1], 233) - rej * .5
    asp = .35 + .08 * fbm([30], [1], 234) + rej * .3
    gravar("granilite", cor, altura, asp, 1.4)


def forro_pvc():
    """Forro de PVC branco em réguas de 10 cm (foto forro-pvc-sala): friso escuro entre réguas."""
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    regua = N / 10.0
    u = np.mod(x, regua) / regua
    friso = np.clip(1 - np.minimum(u, 1 - u) / .05, 0, 1)
    base = srgb((236, 236, 232))
    cor = base * (1 + .015 * fbm([200], [1], 240)[..., None]) * (1 - .35 * friso[..., None])
    altura = -friso * .9 + .3 * np.sin(u * math.pi)
    asp = .45 + .04 * fbm([40], [1], 241) + friso * .2
    gravar("forro_pvc", cor, altura, asp, 2.0)


def forro_branco():
    """Forro branco liso (demais salas): gesso pintado, quase sem relevo."""
    base = srgb((232, 231, 226))
    nuvens = fbm([200, 60], [1, .4], 250)
    cor = base * (1 + .02 * nuvens[..., None])
    altura = .2 * fbm([2, 6], [1, .5], 251)
    asp = .88 + .03 * nuvens
    gravar("forro_branco", cor, altura, asp, .8)


def passarela_verde():
    """Passarela da entrada pintada de verde (entrada-7): tinta de piso sobre cimento, gasta no meio."""
    base = srgb((78, 150, 104))
    gasto = np.clip(fbm([160, 40], [1, .5], 260), 0, None)
    cor = base * (1 + .025 * fbm([80], [1], 261)[..., None]) * (1 + .04 * gasto[..., None])
    altura = .3 * fbm([1.5, 5], [1, .5], 262)
    asp = .55 + .15 * gasto
    gravar("passarela_verde", cor, altura, asp, 1.5)


def areia():
    """Areia batida onde param os carros (entrada-7): bege avermelhada, grãos e pegadas."""
    base = srgb((196, 160, 124))
    manchas = fbm([120, 30, 6], [1, .6, .4], 270)
    grao = ruido(1.0, semente=271)
    cor = base * (1 + .08 * manchas[..., None] + .05 * grao[..., None])
    altura = .6 * fbm([3, 12, 40], [1, .6, .5], 272) + .2 * grao
    asp = .95 + .03 * grao
    gravar("areia", cor, altura, asp, 2.2)


def mato():
    """Mato baixo à esquerda da passarela: verde seco com falhas de terra."""
    terra = np.clip(fbm([45, 12], [1, .5], 280) - .7, 0, None)
    folha = ruido(1.2, semente=281)
    verde_ = srgb((86, 128, 56)) * (1 + .18 * folha[..., None])
    chao = srgb((130, 106, 78))
    t = np.clip(terra * 1.4, 0, 1)[..., None]
    cor = verde_ * (1 - t) + chao * t
    altura = .8 * np.clip(folha, 0, None) * (1 - t[..., 0]) + .2 * fbm([8], [1], 282)
    asp = .9 + .05 * folha
    gravar("mato", cor, altura, asp, 3.0)


def porta_verde():
    """Folha de porta verde-escura lisa (esmalte), pouco gasta."""
    base = srgb((32, 74, 52))
    nuvens = fbm([200, 50], [1, .4], 290)
    cor = base * (1 + .05 * nuvens[..., None]) * (1 + .1 * np.clip(fbm([8], [1], 291), 0, None)[..., None])
    altura = .1 * fbm([3], [1], 292)
    asp = .35 + .08 * nuvens
    gravar("porta_verde", cor, altura, asp, .8)


QUADRA_M = (24.0, 40.0)   # área da quadra no mapa: colunas 5–28 × linhas 15–54 (m)


def quadra():
    """Piso da quadra (fotos quadra-2/3): imagem única esticada sobre 24 × 40 m (não repete).
    Faixa vermelha em volta, quadra verde de 20 × 32 m na parte livre (linhas 21–54 do mapa),
    linhas brancas de 8 cm: contorno, meio, círculo central (r 3 m) e áreas de gol (r 6 m)."""
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    u = (x + .5) / N * QUADRA_M[0]; v = (y + .5) / N * QUADRA_M[1]
    u0, u1, v0, v1 = 2.0, 22.0, 7.0, 39.0
    cu, cv = (u0 + u1) / 2, (v0 + v1) / 2
    dentro = ((u > u0) & (u < u1) & (v > v0) & (v < v1)).astype(np.float32)
    w = .04
    def faixa(d): return (np.abs(d) < w).astype(np.float32)
    borda = (faixa(u - u0) + faixa(u - u1)) * ((v > v0 - w) & (v < v1 + w)) + (faixa(v - v0) + faixa(v - v1)) * ((u > u0 - w) & (u < u1 + w))
    meio = faixa(v - cv) * ((u > u0) & (u < u1))
    circ = faixa(np.hypot(u - cu, v - cv) - 3.0)
    gol = (faixa(np.hypot(u - cu, v - v0) - 6.0) * (v > v0) + faixa(np.hypot(u - cu, v - v1) - 6.0) * (v < v1)) * ((u > u0) & (u < u1))
    linha = np.clip(borda + meio + circ + gol, 0, 1)
    gasto = np.clip(fbm([120, 30, 6], [1, .5, .3], 300), 0, None)
    vermelho = srgb((150, 64, 54)); verde_q = srgb((44, 122, 92)); branco = srgb((228, 228, 222))
    cor = vermelho * (1 - dentro[..., None]) + verde_q * dentro[..., None]
    cor = cor * (1 + .03 * fbm([60], [1], 301)[..., None]) * (1 + .06 * gasto[..., None])
    cor = cor * (1 - linha[..., None]) + branco * (1 - .1 * gasto[..., None]) * linha[..., None]
    altura = .2 * fbm([2, 8], [1, .5], 302) + .15 * linha
    asp = .6 + .1 * gasto - .1 * linha
    gravar("quadra", cor, altura, asp, .35, .15)   # pintura lisa: quase sem relevo nem sombra de canto


TODAS = {f.__name__: f for f in [azulejo, piso, verde, telha, concreto_aspero, concreto_liso, reboco_branco,
                                 granilite, forro_pvc, forro_branco, passarela_verde, areia, mato, porta_verde, quadra]}
PEDIDAS = sys.argv[sys.argv.index("--") + 2:]
for nome in (PEDIDAS or list(TODAS)):
    TODAS[nome]()
if PEDIDAS:
    # Só as pedidas: amostra 2×2 de cada (mostra a repetição) em vez da prévia em Cycles.
    tiles = []
    for nome in PEDIDAS:
        im = bpy.data.images[nome + "_cor"]
        a = np.array(im.pixels[:], dtype=np.float32).reshape(N, N, 4)[::-1, :, :3]
        p = a[::4, ::4]
        tiles.append(np.concatenate([np.concatenate([p, p], 1), np.concatenate([p, p], 1)], 0))
    folha = np.concatenate(tiles, 1)
    h, w = folha.shape[:2]
    amostra = bpy.data.images.new("amostras", w, h, alpha=False)
    rgba = np.ones((h, w, 4), dtype=np.float32); rgba[..., :3] = folha
    amostra.pixels.foreach_set(rgba[::-1].ravel())
    amostra.filepath_raw = SAIDA + "/amostras.png"; amostra.file_format = "PNG"; amostra.save()
    print("AMOSTRAS OK")
    sys.exit(0)

# ------------------------------------------------------------------ prévia em Cycles: canto de pátio (parede, piso, forro)
bpy.ops.wm.read_factory_settings(use_empty=True)
c = bpy.context.scene


def mat(nome, rx, ry=None, chave=None):
    ry = rx if ry is None else ry
    m = bpy.data.materials.new(chave or nome)
    m.use_nodes = True
    nt = m.node_tree; nd = nt.nodes; ln = nt.links
    p = nd["Principled BSDF"]
    tc = nd.new("ShaderNodeTexCoord"); mp = nd.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (rx, ry, 1)
    ln.new(tc.outputs["UV"], mp.inputs["Vector"])
    def img(suf, cs):
        t = nd.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load("%s/%s_%s.png" % (SAIDA, nome, suf))
        t.image.colorspace_settings.name = cs
        ln.new(mp.outputs["Vector"], t.inputs["Vector"])
        return t
    ln.new(img("cor", "sRGB").outputs["Color"], p.inputs["Base Color"])
    ln.new(img("aspereza", "Non-Color").outputs["Color"], p.inputs["Roughness"])
    nm = nd.new("ShaderNodeNormalMap")
    ln.new(img("normal", "Non-Color").outputs["Color"], nm.inputs["Color"])
    ln.new(nm.outputs["Normal"], p.inputs["Normal"])
    # AO só para a prévia (o Cycles calcula a oclusão de verdade; aqui ajuda a ler o relevo fino).
    mix = nd.new("ShaderNodeMixRGB"); mix.blend_type = "MULTIPLY"; mix.inputs[0].default_value = .6
    ln.new(p.inputs["Base Color"].links[0].from_socket, mix.inputs[1])
    ln.new(img("ao", "Non-Color").outputs["Color"], mix.inputs[2])
    ln.new(mix.outputs[0], p.inputs["Base Color"])
    return m


def plano(nome, loc, rot, tam, m):
    bpy.ops.mesh.primitive_plane_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object; o.name = nome; o.scale = (tam[0], tam[1], 1)
    bpy.ops.object.transform_apply(scale=True)
    o.data.materials.append(m)
    return o


# Parede: azulejo até 1,5 m, verde acima. Piso 4 × 4 m. Forro de telha a 3,2 m.
plano("piso", (0, 0, 0), (0, 0, 0), (4, 4), mat("piso", 4 / .9))
plano("azulejo", (0, 2, .75), (math.pi / 2, 0, 0), (4, 1.5), mat("azulejo", 4, 1.5))
plano("verde", (0, 2, 2.35), (math.pi / 2, 0, 0), (4, 1.7), mat("verde", 4, 1.7))
plano("azulejo2", (-2, 0, .75), (math.pi / 2, 0, math.pi / 2), (4, 1.5), bpy.data.materials["azulejo"])
plano("verde2", (-2, 0, 2.35), (math.pi / 2, 0, math.pi / 2), (4, 1.7), bpy.data.materials["verde"])
plano("telha", (0, 0, 3.2), (math.pi, 0, 0), (4, 4), mat("telha", 4))
for o in bpy.data.objects:
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.reset(); bpy.ops.object.mode_set(mode="OBJECT")
c.render.engine = "CYCLES"; c.cycles.device = "CPU"; c.cycles.samples = 64; c.cycles.use_denoising = True
c.render.threads_mode = "FIXED"; c.render.threads = 2
c.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("w"); c.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (.8, .85, .9, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = .35
luz = bpy.data.objects.new("luz", bpy.data.lights.new("luz", "AREA"))
luz.data.energy = 260; luz.data.size = 1.2; luz.location = (1.2, -.6, 3.0)
c.collection.objects.link(luz)
sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
sol.data.energy = 2.0; sol.rotation_euler = (math.radians(60), 0, math.radians(30))
c.collection.objects.link(sol)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); c.collection.objects.link(cam); c.camera = cam
from mathutils import Vector
cam.location = Vector((1.6, -1.8, 1.55))
cam.rotation_euler = (Vector((-1.2, 1.6, 1.3)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 18
c.render.resolution_x, c.render.resolution_y = 1100, 800
c.render.filepath = SAIDA + "/previa.png"
bpy.ops.render.render(write_still=True)
print("PREVIA OK")
