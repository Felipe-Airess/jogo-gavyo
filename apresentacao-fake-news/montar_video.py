#!/usr/bin/env python3
"""Monta o vídeo de 2 min sobre fake news com os modelos 3D da turma.

Uso (da pasta apresentacao-fake-news):
  python3 montar_video.py                 # usa audio/L01.m4a ... ou voz de teste onde faltar
  python3 montar_video.py --ate 20        # só os primeiros 20 s (teste rápido)
  python3 montar_video.py --quadros 5,30,60   # grava PNGs nesses instantes (s) em saida/quadros/

Áudios gravados (qualquer formato que o ffmpeg abra), na pasta audio/:
  L01, L02, ... L10  e  L11_felipe, L11_sorriso, L11_passa_marcha, L11_bola
O tempo de cada fala vem do áudio: o vídeo se ajusta sozinho a quem fala mais rápido ou mais devagar.
Requer: ffmpeg, espeak-ng (só para a voz de teste), Pillow e numpy.
"""
import argparse, glob, json, math, os, re, subprocess, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

AQUI = Path(__file__).resolve().parent
W, H, FPS = 1920, 1080, 30
LIMITE = 120.0          # o trabalho precisa caber em 2 minutos
JAN = (1296, 729)       # janela do slide
JAN_POS = (60, 48)
PAINEL = (460, 729)
PAINEL_POS = (1400, 48)
BASE = (1456, 818)      # sistema de coordenadas das caixas do roteiro
OURO = (214, 170, 72)
OURO_ESC = (167, 131, 49)
FUNDO_TOPO, FUNDO_BASE = (13, 19, 28), (9, 13, 20)

ap = argparse.ArgumentParser()
ap.add_argument("--ate", type=float, default=None)
ap.add_argument("--quadros", type=str, default=None)
ap.add_argument("--saida", type=str, default=str(AQUI / "saida" / "video.mp4"))
ap.add_argument("--sem-ajuste-de-ritmo", action="store_true")
args = ap.parse_args()

SAIDA = AQUI / "saida"
(SAIDA / "audio").mkdir(parents=True, exist_ok=True)

def fonte(arq, tam):
    for c in (AQUI / "fontes" / arq, Path("/usr/share/fonts/truetype/roboto/unhinted") / arq,
              Path("/System/Library/Fonts/Supplemental/Arial Bold.ttf"), Path("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf")):
        if Path(c).exists(): return ImageFont.truetype(str(c), tam)
    return ImageFont.load_default()

def run(cmd, **kw):
    if cmd[0] == "ffmpeg": cmd = [cmd[0], "-nostdin"] + cmd[1:]
    kw.setdefault("stdin", subprocess.DEVNULL)
    return subprocess.run(cmd, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, **kw)

def duracao(arq):
    return float(run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(arq)]).stdout)

def ease(u):
    u = min(1.0, max(0.0, u)); return u * u * (3 - 2 * u)

# ------------------------------------------------------------------ roteiro
R = json.load(open(AQUI / "roteiro.json", encoding="utf-8"))
FALAS = R["falas"]
NOMES = {k: v["nome"] for k, v in R["falantes"].items()}
VOZES_TESTE = {"felipe": ("pt-br+m1", 45, 165), "sorriso": ("pt-br+m3", 62, 170), "passa_marcha": ("pt-br+m2", 30, 158), "bola": ("pt-br+m7", 55, 175)}

# ------------------------------------------------------------------ áudio
EXT = "wav m4a mp3 aac ogg opus mp4 caf aif aiff flac 3gp amr webm mov".split()
def achar_gravacao(base):
    for e in EXT:
        for c in (AQUI / "audio").glob(f"{base}.{e}"): return c
        for c in (AQUI / "audio").glob(f"{base}.{e.upper()}"): return c
    return None

def limpar(origem, destino, ruido, fator):
    f = ["highpass=f=90"]
    if ruido: f.append("afftdn=nr=10:nf=-40")
    f += ["silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.06", "areverse",
          "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.10", "areverse",
          "acompressor=threshold=-20dB:ratio=3:attack=5:release=80"]
    if abs(fator - 1) > 0.005: f.append(f"atempo={fator:.4f}")
    f += ["loudnorm=I=-17:TP=-1.5:LRA=9", "aresample=48000"]
    run(["ffmpeg", "-y", "-i", str(origem), "-ac", "1", "-af", ",".join(f), "-c:a", "pcm_s16le", str(destino)])

PIPER_DIR = Path(os.environ.get("PIPER_VOZES", "/tmp/piper"))
PIPER_VOZ = {"felipe": "faber-medium", "sorriso": "cadu-medium", "passa_marcha": "jeff-medium", "bola": "edresson-low"}
def voz_teste(quem, texto, destino, passo=0):
    m = PIPER_DIR / f"pt_BR-{PIPER_VOZ[quem]}.onnx"
    if m.exists():
        try:
            subprocess.run([sys.executable, "-m", "piper", "-m", str(m), "-f", str(destino), "--length-scale", "0.93"],
                           input=texto.encode("utf-8"), check=True, capture_output=True); return
        except Exception as e: print("piper falhou, usando espeak:", e)
    v, p, s = VOZES_TESTE[quem]
    run(["espeak-ng", "-v", v, "-p", str(p + passo), "-s", str(s), "-w", str(destino), texto])

def preparar_audios(fator):
    usado_teste = False
    for f in FALAS:
        partes = ["felipe", "sorriso", "passa_marcha", "bola"] if f["quem"] == "todos" else [f["quem"]]
        f["fontes"] = []
        grav_unica = achar_gravacao(f["id"]) if f["quem"] == "todos" else None
        for i, quem in enumerate(partes):
            nome = f["id"] if f["quem"] != "todos" else f"{f['id']}_{quem}"
            dest = SAIDA / "audio" / f"{nome}.wav"
            g = achar_gravacao(nome) if grav_unica is None else (grav_unica if i == 0 else None)
            if f["quem"] == "todos" and grav_unica is not None and i > 0: continue
            if g is not None:
                limpar(g, dest, True, fator)
            else:
                bruto = SAIDA / "audio" / f"{nome}_teste.wav"
                voz_teste(quem, f["texto"], bruto, passo=i * 6)
                limpar(bruto, dest, False, fator); usado_teste = True
            f["fontes"].append((dest, 0.045 * i))
        f["dur"] = max(duracao(d) + off for d, off in f["fontes"])
    return usado_teste

# duração total prevista -> ajuste de ritmo (só se estourar)
GAP, GAP_SLIDE, LEAD, FINAL = 0.32, 0.62, 3.4, 4.2
def linha_do_tempo():
    t = LEAD; prev = None
    for f in FALAS:
        if prev is not None: t += GAP_SLIDE if f["slide"] != prev["slide"] else GAP
        f["t0"] = t; f["t1"] = t + f["dur"]; t = f["t1"]; prev = f
    return t + FINAL

fator = 1.0
usado_teste = preparar_audios(fator)
total = linha_do_tempo()
if total > LIMITE - 1.0 and not args.sem_ajuste_de_ritmo:
    fala = sum(f["dur"] for f in FALAS)
    alvo = fala - (total - (LIMITE - 1.5))
    fator = fala / max(alvo, 1)
    print(f"Total {total:.1f}s passa de {LIMITE:.0f}s: acelerando as vozes em {fator:.2f}x")
    if fator > 1.22: print("AVISO: precisa acelerar demais; grave mais rápido ou corte falas.")
    usado_teste = preparar_audios(min(fator, 1.22)); total = linha_do_tempo()
print(f"Duração total do vídeo: {total:.1f}s ({int(total//60)}:{int(total%60):02d})  {'<- DENTRO' if total <= LIMITE else '<- ESTOUROU 2 min'}")
for f in FALAS: print(f"  {f['id']} {f['quem']:<13} slide {f['slide']}  {f['t0']:6.2f} -> {f['t1']:6.2f}  ({f['dur']:.1f}s)")
RASCUNHO = False  # versão final: sem marca de teste

# ------------------------------------------------------------------ palavras e legenda
def palavras(texto, t0, dur):
    toks = re.findall(r"\S+", texto)
    pesos = [len(t) + (5 if re.search(r"[.!?:]$", t) else 2 if t.endswith(",") else 0) for t in toks]
    tot = sum(pesos); acc = 0; out = []
    for t, p in zip(toks, pesos):
        out.append((t, t0 + dur * acc / tot, t0 + dur * (acc + p - (p - len(t)) * 0.6) / tot)); acc += p
    return out

def blocos(pals):
    out, cur = [], []
    for i, (w, a, b) in enumerate(pals):
        cur.append((w, a, b))
        fim_frase = re.search(r"[.!?:]$", w) is not None
        virg = w.endswith(",") and len(cur) >= 5
        longo = len(cur) >= 11 or len(" ".join(x[0] for x in cur)) > 78
        if fim_frase or virg or longo:
            out.append(cur); cur = []
    if cur: out.append(cur)
    return out

F_CAP = fonte("RobotoCondensed-Medium.ttf", 60)
F_CAPB = fonte("RobotoCondensed-Bold.ttf", 60)
def largura(txt, f): return f.getlength(txt)
def layout(bloco):
    linhas, cur, w = [], [], 0
    esp = largura(" ", F_CAP)
    for item in bloco:
        wd = largura(item[0], F_CAP)
        if cur and w + esp + wd > 1740: linhas.append(cur); cur, w = [], 0
        cur.append((item, wd)); w += wd + (esp if len(cur) > 1 else 0)
    if cur: linhas.append(cur)
    pos = []
    for li, l in enumerate(linhas):
        tw = sum(x[1] for x in l) + esp * (len(l) - 1); x = (W - tw) / 2
        for item, wd in l:
            pos.append((item, x, 838 + li * 82)); x += wd + esp
    return pos

for f in FALAS:
    f["pals"] = palavras(f["texto"], f["t0"], f["dur"])
    f["blocos"] = [(b[0][1], b[-1][2], layout(b)) for b in blocos(f["pals"])]

# srt
def srt_t(t): return f"{int(t//3600):02d}:{int(t%3600//60):02d}:{int(t%60):02d},{int((t%1)*1000):03d}"
with open(SAIDA / "legendas.srt", "w", encoding="utf-8") as s:
    n = 1
    for f in FALAS:
        for a, b, pos in f["blocos"]:
            s.write(f"{n}\n{srt_t(a)} --> {srt_t(b)}\n{' '.join(p[0][0] for p in pos)}\n\n"); n += 1

# ------------------------------------------------------------------ slides
K = 2667 / BASE[0]
def carregar_slide(n):
    return Image.open(AQUI / "slides" / f"p-{n}.png").convert("RGB")
SLIDES = {n: carregar_slide(n) for n in range(1, 8)}

# slide 6: troca a foto pelo modelo 3D do Bola (retrato) no mesmo lugar
def trocar_foto():
    im = SLIDES[6]; ret = AQUI / "saida" / "personagens" / "bola_retrato" / "0000.png"
    x0, y0, x1, y1 = [int(v * K) for v in (76, 220, 458, 648)]
    d = ImageDraw.Draw(im)
    fundo = Image.new("RGB", (x1 - x0, y1 - y0), (232, 226, 212))
    g = Image.radial_gradient("L").resize(fundo.size); g = ImageChops.invert(g).point(lambda v: int(v * 0.22))
    fundo = Image.composite(Image.new("RGB", fundo.size, (255, 247, 226)), fundo, g)
    if ret.exists():
        r = Image.open(ret).convert("RGBA"); esc = (y1 - y0) / r.height
        r = r.resize((int(r.width * esc), y1 - y0), Image.LANCZOS)
        fundo.paste(r, ((fundo.width - r.width) // 2, 0), r)
    im.paste(fundo, (x0, y0))
trocar_foto()

# ------------------------------------------------------------------ personagens
def carregar_loop(nome, tam, costura=6):
    arqs = sorted(glob.glob(str(AQUI / "saida" / "personagens" / nome / "*.png")))
    if not arqs: raise SystemExit(f"Faltam os quadros do personagem: {nome}. Rode renderizar_personagens.gd")
    q = [Image.open(a).convert("RGBA").resize(tam, Image.LANCZOS) for a in arqs]
    n = len(q); m = n - costura
    if m < 10: return q
    out = []
    for i in range(m):
        out.append(Image.blend(q[m + i], q[i], (i + 1) / (costura + 1)) if i < costura else q[i])
    return out

_cache = {}
def loop(nome, tam):
    k = (nome, tam)
    if k not in _cache: _cache[k] = carregar_loop(nome, tam)
    return _cache[k]

F_NOME = fonte("RobotoCondensed-Bold.ttf", 40)
F_PEQ = fonte("RobotoCondensed-Bold.ttf", 22)
F_NUM = fonte("RobotoCondensed-Bold.ttf", 78)
F_GRANDE = fonte("RobotoCondensed-Bold.ttf", 120)
F_SUB = fonte("RobotoCondensed-Medium.ttf", 44)
F_TICK = fonte("RobotoCondensed-Bold.ttf", 22)

def fundo_painel():
    p = Image.new("RGB", PAINEL, (14, 20, 30))
    g = Image.radial_gradient("L").resize(PAINEL).point(lambda v: 255 - v)
    luz = Image.new("RGB", PAINEL, (44, 62, 88))
    p = Image.composite(luz, p, g.point(lambda v: int(v * .85)))
    return p

def quadro_personagem(quem, f, t, tam):
    if f["quem"] == "todos": nome = f"{quem}_nao"
    elif quem == "bola" and f["slide"] == 6: nome = "bola_celular"
    else: nome = f"{quem}_fala"
    L = loop(nome, tam); i = int(max(0.0, t - f["t0"]) * FPS) % len(L)
    return L[i]

def painel_para(quem, f, t):
    """Retorna RGBA do painel inteiro (fundo + personagem + placa) para o falante `quem`."""
    p = fundo_painel().convert("RGBA")
    if quem == "todos":
        ordem = ["felipe", "sorriso", "passa_marcha", "bola"]; cw, ch = PAINEL[0] // 2, PAINEL[1] // 2
        for k, q in enumerate(ordem):
            fr = quadro_personagem(q, f, t, (cw, int(cw * 1.6)))
            p.alpha_composite(fr, ((k % 2) * cw, (k // 2) * ch - 12 + (k // 2) * 8))
        nome = "TODOS JUNTOS"
    else:
        al = PAINEL[1]; fr = quadro_personagem(quem, f, t, (int(al * 0.625), al))
        p.alpha_composite(fr, ((PAINEL[0] - fr.width) // 2, 0)); nome = NOMES[quem]
    d = ImageDraw.Draw(p)
    tw = largura(nome, F_NOME); pw = tw + 44
    x0 = (PAINEL[0] - pw) / 2; y0 = PAINEL[1] - 78
    d.rounded_rectangle((x0, y0, x0 + pw, y0 + 54), 10, fill=OURO_ESC + (245,))
    d.text((PAINEL[0] / 2, y0 + 27), nome, font=F_NOME, fill=(16, 20, 28), anchor="mm")
    return p

def milhar(n): return f"{int(round(n)):,}".replace(",", ".")

# ------------------------------------------------------------------ câmera do slide
def estado_caixa(cx, cy, z, hb, ha): return dict(cx=cx, cy=cy, z=z, hb=hb, ha=ha)
def estado_para(caixa):
    if caixa == "tela": return None
    x0, y0, x1, y1 = caixa; bw, bh = x1 - x0, y1 - y0
    z = min(BASE[0] / (bw * 1.22 + 70), BASE[1] / (bh * 1.22 + 50)); z = min(1.4, max(1.0, z))
    return estado_caixa((x0 + x1) / 2, (y0 + y1) / 2, z, (x0, y0, x1, y1), 1.0)
TELA = estado_caixa(BASE[0] / 2, BASE[1] / 2, 1.0, (BASE[0] * .4, BASE[1] * .4, BASE[0] * .6, BASE[1] * .6), 0.0)

def cronograma(f):
    """Lista de (instante, estado) da câmera para a fala f."""
    chaves = [(f["t0"] - 0.4, dict(TELA))]
    ant = dict(TELA)
    for sub, caixa in f.get("cues", []):
        idx = f["texto"].find(sub)
        if idx < 0: raise SystemExit(f"cue não encontrada em {f['id']}: {sub}")
        pal_i = len(f["texto"][:idx].split()); pal_i = min(pal_i, len(f["pals"]) - 1)
        tk = f["pals"][pal_i][1]
        est = estado_para(caixa)
        if est is None:
            est = dict(TELA); est["hb"] = ant["hb"]; est["ha"] = 0.0
        chaves.append((tk, est)); ant = est
    return chaves

def estado_em(f, t):
    ch = f["_cam"]; atual = ch[0][1]; prev = ch[0][1]
    for k, (tk, est) in enumerate(ch):
        ini = tk - 0.35 if k > 0 else tk
        if t >= ini:
            u = ease((t - ini) / 0.62) if k > 0 else 1.0
            a = ch[k - 1][1] if k > 0 else est
            def mix(x, y): return x + (y - x) * u
            hb_a = a["hb"] if a["ha"] > 0 or est["ha"] == 0 else est["hb"]
            hb_b = est["hb"] if est["ha"] > 0 or a["ha"] == 0 else a["hb"]
            if a["ha"] == 0 and est["ha"] > 0: hb_a = est["hb"]
            atual = dict(cx=mix(a["cx"], est["cx"]), cy=mix(a["cy"], est["cy"]), z=mix(a["z"], est["z"]),
                         hb=tuple(mix(p, q) for p, q in zip(hb_a, hb_b)), ha=mix(a["ha"], est["ha"]))
    # respiração lenta quando está na tela inteira
    atual = dict(atual); atual["z"] += 0.018 * min(1.0, max(0.0, (t - f["t0"]) / max(f["dur"], 1))) * (1 - atual["ha"])
    return atual

for f in FALAS: f["_cam"] = cronograma(f)

ESC_JAN = Image.new("L", JAN, 0); ImageDraw.Draw(ESC_JAN).rounded_rectangle((0, 0, JAN[0] - 1, JAN[1] - 1), 20, fill=255)
PRETO_JAN = Image.new("RGB", JAN, (0, 0, 0))
def render_slide(n, st, escala_extra=1.0):
    img = SLIDES[n]; z = st["z"] * escala_extra
    cw, chh = img.width / z, img.height / z
    cx, cy = st["cx"] * K, st["cy"] * K
    x0 = min(max(cx - cw / 2, 0), img.width - cw); y0 = min(max(cy - chh / 2, 0), img.height - chh)
    out = img.resize(JAN, Image.BILINEAR, box=(x0, y0, x0 + cw, y0 + chh))
    if st["ha"] > 0.01:
        sx = JAN[0] / cw; sy = JAN[1] / chh
        bx0, by0, bx1, by1 = st["hb"]
        r = ((bx0 * K - x0) * sx - 10, (by0 * K - y0) * sy - 8, (bx1 * K - x0) * sx + 10, (by1 * K - y0) * sy + 8)
        m = Image.new("L", JAN, int(255 * (1 - 0.42 * st["ha"])))
        ImageDraw.Draw(m).rounded_rectangle(r, 16, fill=255)
        m = m.filter(ImageFilter.GaussianBlur(5))
        out = Image.composite(out, PRETO_JAN, m)
        d = ImageDraw.Draw(out); cor = tuple(int(c * st["ha"] + 255 * (1 - st["ha"]) * 0) for c in OURO)
        d.rounded_rectangle(r, 16, outline=cor, width=4)
    return out

# ------------------------------------------------------------------ fundo estático
def fundo():
    base = Image.new("RGB", (W, H)); px = np.zeros((H, W, 3), np.uint8)
    for c in range(3): px[:, :, c] = np.linspace(FUNDO_TOPO[c], FUNDO_BASE[c], H)[:, None].astype(np.uint8)
    base = Image.fromarray(px)
    luz = Image.radial_gradient("L").resize((1500, 1500)).point(lambda v: int((255 - v) * 0.13))
    base.paste(Image.new("RGB", (1500, 1500), (80, 110, 160)), (-300, -500), luz)
    d = ImageDraw.Draw(base)
    d.rectangle((0, 0, 14, H), fill=OURO_ESC)
    sombra = Image.new("L", (W, H), 0)
    ImageDraw.Draw(sombra).rounded_rectangle((JAN_POS[0] + 6, JAN_POS[1] + 14, JAN_POS[0] + JAN[0] + 6, JAN_POS[1] + JAN[1] + 14), 24, fill=170)
    ImageDraw.Draw(sombra).rounded_rectangle((PAINEL_POS[0] + 4, PAINEL_POS[1] + 12, PAINEL_POS[0] + PAINEL[0] + 4, PAINEL_POS[1] + PAINEL[1] + 12), 24, fill=150)
    sombra = sombra.filter(ImageFilter.GaussianBlur(22))
    base = Image.composite(Image.new("RGB", (W, H), (0, 0, 0)), base, sombra)
    return base
FUNDO = fundo()
ESC_PAINEL = Image.new("L", PAINEL, 0); ImageDraw.Draw(ESC_PAINEL).rounded_rectangle((0, 0, PAINEL[0] - 1, PAINEL[1] - 1), 20, fill=255)

TICKER_TXT = "   URGENTE!   VERIFIQUE ANTES DE REPASSAR   •   PARECER VERDADEIRO NÃO SIGNIFICA SER VERDADEIRO   •   NA DÚVIDA, NÃO COMPARTILHE   "
_tk = Image.new("RGBA", (int(largura(TICKER_TXT, F_TICK)) + 4, 34), (0, 0, 0, 0))
ImageDraw.Draw(_tk).text((0, 3), TICKER_TXT, font=F_TICK, fill=OURO_ESC + (190,))
TICK = Image.new("RGBA", (_tk.width * 3, 34), (0, 0, 0, 0))
for i in range(3): TICK.paste(_tk, (i * _tk.width, 0))

VIGNETA = Image.radial_gradient("L").resize((W, H)).point(lambda v: 255 - int(max(0, v - 120) * 0.9))
# ------------------------------------------------------------------ quadro
def falante_em(t):
    atual = FALAS[0]
    for f in FALAS:
        if t >= f["t0"] - 0.30: atual = f
    return atual

def indice(f): return FALAS.index(f)

def contador(f, t):
    """Contador de compartilhamentos do slide 6 (só na fala L06)."""
    if f["id"] != "L06": return None
    tm = {}
    for sub, _ in f["cues"]:
        idx = f["texto"].find(sub); tm[sub] = f["pals"][min(len(f["texto"][:idx].split()), len(f["pals"]) - 1)][1]
    t3, t4, t5, t6 = tm["mando pro grupo"], tm["o pessoal repassa"], tm["e o boato cresce"], tm["Pra quebrar"]
    if t < t3 or t > t6 + 0.4: return None
    if t < t4: v = 3 * ease((t - t3) / 0.5)
    elif t < t5: v = 3 + 44 * ease((t - t4) / 0.7)
    else: v = 47 + 12353 * ease((t - t5) / max(0.4, t6 - t5 - 0.1)) ** 2
    a = ease((t - t3) / 0.3) * (1 - ease((t - t6) / 0.35))
    return v, a

def desenhar_contador(canvas, v, a):
    card = Image.new("RGBA", (400, 150), (0, 0, 0, 0)); d = ImageDraw.Draw(card)
    d.rounded_rectangle((0, 0, 399, 149), 18, fill=(10, 14, 22, int(215 * a)), outline=OURO + (int(255 * a),), width=3)
    d.text((200, 30), "COMPARTILHAMENTOS", font=F_PEQ, fill=OURO + (int(255 * a),), anchor="mm")
    d.text((200, 96), milhar(v), font=F_NUM, fill=(255, 255, 255, int(255 * a)), anchor="mm")
    canvas.alpha_composite(card, (PAINEL_POS[0] + 30, PAINEL_POS[1] + 22))

def quadro(t):
    f = falante_em(t); i = indice(f); prev = FALAS[i - 1] if i > 0 else None
    out = FUNDO.copy()
    # --- slide (com transição entre slides)
    ini = f["t0"] - 0.30
    st = estado_em(f, t)
    jan = render_slide(f["slide"], st)
    if prev is not None and prev["slide"] != f["slide"] and t < ini + 0.45:
        u = ease((t - ini) / 0.45)
        velho = render_slide(prev["slide"], estado_em(prev, prev["t1"]))
        novo = render_slide(f["slide"], st, escala_extra=1.0 + 0.045 * (1 - u))
        jan = Image.blend(velho, novo, u)
    out.paste(jan, JAN_POS, ESC_JAN)
    ImageDraw.Draw(out).rounded_rectangle((JAN_POS[0], JAN_POS[1], JAN_POS[0] + JAN[0], JAN_POS[1] + JAN[1]), 20, outline=(70, 80, 96), width=2)
    # --- painel do falante
    pa = painel_para(f["quem"], f, t).copy()
    if prev is not None and prev["quem"] != f["quem"] and t < ini + 0.45:
        u = ease((t - ini) / 0.45)
        pv = painel_para(prev["quem"], prev, min(t, prev["t1"]))
        pa = Image.blend(pv, pa, u)
        # entrada deslizando
        sh = int((1 - u) * 46)
        pa = ImageChops.offset(pa, sh, 0) if sh else pa
    c = contador(f, t)
    if c: desenhar_contador(pa, *c)
    pa.putalpha(ImageChops.multiply(pa.getchannel("A"), ESC_PAINEL))
    out.paste(pa.convert("RGB"), PAINEL_POS, pa.getchannel("A"))
    ImageDraw.Draw(out).rounded_rectangle((PAINEL_POS[0], PAINEL_POS[1], PAINEL_POS[0] + PAINEL[0], PAINEL_POS[1] + PAINEL[1]), 20, outline=(70, 80, 96), width=2)
    # --- legenda palavra a palavra
    d = ImageDraw.Draw(out)
    if f["t0"] - 0.05 <= t <= f["t1"] + 0.25:
        for a, b, pos in f["blocos"]:
            if a - 0.05 <= t <= b + (0.30 if (a, b, pos) is f["blocos"][-1] else 0.02):
                for (w, wa, wb), x, y in pos:
                    cor = (255, 255, 255) if t >= wb else OURO if t >= wa else (140, 152, 172)
                    d.text((x + 2, y + 3), w, font=F_CAP, fill=(0, 0, 0))
                    d.text((x, y), w, font=F_CAPB if t >= wa and t < wb else F_CAP, fill=cor)
                break
    # --- barra de tempo + faixa
    pr = min(1.0, t / LIMITE)
    d.rectangle((0, H - 8, W, H), fill=(26, 34, 46)); d.rectangle((0, H - 8, int(W * pr), H), fill=OURO)
    off = int((t * 55) % _tk.width)
    fx = TICK.crop((off, 0, off + W, 34)); out.paste(fx.convert("RGB"), (0, H - 50), fx.getchannel("A"))
    if RASCUNHO:
        d.rounded_rectangle((W - 372, 6, W - 18, 40), 8, fill=(120, 30, 40)); d.text((W - 195, 23), "RASCUNHO · VOZ DE TESTE", font=F_PEQ, fill=(255, 255, 255), anchor="mm")
    # --- vinheta suave
    out = Image.composite(out, Image.new("RGB", (W, H), (0, 0, 0)), VIGNETA)
    # --- cartão de abertura e de encerramento
    fim = total
    if t < LEAD:
        a = 1.0 if t < LEAD - 1.0 else 1 - ease((t - (LEAD - 1.0)) / 1.0)
        entra = ease(t / 0.9)
        card = Image.new("RGBA", (W, H), (7, 10, 16, int(255 * a)))
        txt = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d2 = ImageDraw.Draw(txt); al = int(255 * entra * (1 - ease((t - (LEAD - 1.0)) / 0.35))) if t > LEAD - 1.0 else int(255 * entra); dy = int((1 - entra) * 26)
        d2.text((W // 2, 360 + dy), "TRABALHO ESCOLAR", font=F_PEQ, fill=OURO + (al,), anchor="mm")
        d2.text((W // 2, 470 + dy), "FAKE NEWS NO BRASIL", font=F_GRANDE, fill=(255, 255, 255, al), anchor="mm")
        d2.text((W // 2, 570 + dy), "quando um boato vira dano real", font=F_SUB, fill=(190, 200, 215, al), anchor="mm")
        d2.rectangle((W // 2 - 90, 640, W // 2 + 90, 644), fill=OURO + (al,))
        d2.text((W // 2, 720 + dy), "FELIPE  ·  SORRISO  ·  PASSA MARCHA  ·  BOLA", font=F_NOME, fill=OURO + (al,), anchor="mm")
        card.alpha_composite(txt); out = out.convert("RGBA"); out.alpha_composite(card); out = out.convert("RGB")
    if t > fim - FINAL:
        u = ease((t - (fim - FINAL)) / 1.0); sai = ease((t - (fim - 0.9)) / 0.9)
        card = Image.new("RGBA", (W, H), (7, 10, 16, int(240 * u)))
        txt = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d2 = ImageDraw.Draw(txt); al = int(255 * u)
        d2.text((W // 2, 400), "NA DÚVIDA,", font=F_GRANDE, fill=(255, 255, 255, al), anchor="mm")
        d2.text((W // 2, 520), "NÃO COMPARTILHE.", font=F_GRANDE, fill=OURO + (al,), anchor="mm")
        d2.rectangle((W // 2 - 90, 600, W // 2 + 90, 604), fill=OURO + (al,))
        d2.text((W // 2, 670), "Verifique a fonte, a data e o contexto antes de repassar.", font=F_SUB, fill=(190, 200, 215, al), anchor="mm")
        d2.text((W // 2, 790), "OBRIGADO!", font=F_NOME, fill=OURO + (al,), anchor="mm")
        card.alpha_composite(txt); out = out.convert("RGBA"); out.alpha_composite(card); out = out.convert("RGB")
        if sai > 0: out = Image.blend(out, Image.new("RGB", (W, H)), sai)
    if t < 0.5: out = Image.blend(Image.new("RGB", (W, H)), out, ease(t / 0.5))
    return out

# ------------------------------------------------------------------ áudio final
def montar_audio(destino):
    ent = []; filtros = []; mix = []
    for f in FALAS:
        for dest, off in f["fontes"]:
            k = len(ent) // 2; ent += ["-i", str(dest)]
            ms = int((f["t0"] + off) * 1000); g = 0.72 if f["quem"] == "todos" else 1.0
            filtros.append(f"[{k}:a]adelay={ms}|{ms},volume={g}[a{k}]"); mix.append(f"[a{k}]")
    run(["ffmpeg", "-y", "-f", "lavfi", "-i", "anoisesrc=d=0.7:c=pink:r=48000:a=0.9", "-af",
         "highpass=f=250,lowpass=f=5200,afade=t=in:d=0.28,afade=t=out:st=0.28:d=0.42,volume=0.20", "-ac", "1", str(SAIDA / "whoosh.wav")])
    for j in range(1, len(FALAS)):
        if FALAS[j]["slide"] != FALAS[j - 1]["slide"]:
            k = len(ent) // 2; ent += ["-i", str(SAIDA / "whoosh.wav")]; ms = max(0, int((FALAS[j]["t0"] - 0.55) * 1000))
            filtros.append(f"[{k}:a]adelay={ms}|{ms}[a{k}]"); mix.append(f"[a{k}]")
    filtros.append("".join(mix) + f"amix=inputs={len(mix)}:normalize=0,alimiter=limit=0.95,apad=whole_dur={total:.2f},asplit=2[vox][chave]")
    km = len(ent) // 2
    # trilha: acorde sustentado (Lá menor) com leve pulsação grave, bem baixa, que abaixa quando alguém fala
    ent += ["-f", "lavfi", "-i", f"sine=f=110:d={total:.2f}:r=48000", "-f", "lavfi", "-i", f"sine=f=220:d={total:.2f}:r=48000",
            "-f", "lavfi", "-i", f"sine=f=261.63:d={total:.2f}:r=48000", "-f", "lavfi", "-i", f"sine=f=329.63:d={total:.2f}:r=48000",
            "-f", "lavfi", "-i", f"sine=f=55:d={total:.2f}:r=48000"]
    filtros.append(f"[{km}:a][{km+1}:a][{km+2}:a][{km+3}:a][{km+4}:a]amix=inputs=5:normalize=0,tremolo=f=0.18:d=0.45,"
                   f"lowpass=f=900,volume=0.34,afade=t=in:d=2.5,afade=t=out:st={total-3.2:.2f}:d=3.2[mus]")
    filtros.append("[mus][chave]sidechaincompress=threshold=0.02:ratio=6:attack=40:release=500[mduck]")
    filtros.append("[vox][mduck]amix=inputs=2:normalize=0,alimiter=limit=0.95[fim]")
    run(["ffmpeg", "-y"] + ent + ["-filter_complex", ";".join(filtros), "-map", "[fim]", "-t", f"{total:.2f}", "-ar", "48000", "-c:a", "pcm_s16le", str(destino)])

# ------------------------------------------------------------------ execução
if args.quadros:
    (SAIDA / "quadros").mkdir(exist_ok=True)
    for s in args.quadros.split(","):
        t = float(s); quadro(t).save(SAIDA / "quadros" / f"t{int(t * 10):04d}.png"); print("quadro", t)
    sys.exit(0)

limite = args.ate if args.ate else total
n = int(limite * FPS)
audio = SAIDA / "mix.wav"; montar_audio(audio)
saida = Path(args.saida)
cmd = ["ffmpeg", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", str(audio),
       "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p",
       "-c:a", "aac", "-b:a", "192k", "-shortest", "-movflags", "+faststart", str(saida)]
p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stderr=subprocess.DEVNULL)
for k in range(n):
    p.stdin.write(quadro(k / FPS).tobytes())
    if k % 150 == 0: print(f"  {k}/{n} quadros", flush=True)
p.stdin.close(); p.wait()
print("PRONTO:", saida, f"({duracao(saida):.1f}s)")
