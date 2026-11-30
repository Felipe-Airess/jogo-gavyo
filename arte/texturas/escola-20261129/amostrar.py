"""Tira cores médias de regiões das fotos da escola (valores sRGB 0-255)."""
import bpy, sys
R = "/Users/felipe/Projetos/jogo-gavyo/docs/referencias/escola-fotos/"
regioes = {
 "patio-quimica.jpg": {"verde_parede": (900, 240, 1020, 330), "azulejo_esq": (15, 380, 110, 470), "azulejo_dir": (1180, 360, 1270, 420),
                       "piso_meio": (520, 880, 640, 950), "piso_esq": (10, 600, 140, 700), "madeira_viga": (200, 105, 600, 140), "telha": (650, 20, 900, 90)},
 "escada-2andar.webp": {"telha_escada": (260, 10, 600, 150), "azulejo_escada": (20, 300, 200, 600), "degrau": (240, 1150, 420, 1270)},
}
for nome, regs in regioes.items():
    im = bpy.data.images.load(R + nome)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    px = list(im.pixels)
    for rot, (x0, y0, x1, y1) in regs.items():
        s = [0, 0, 0]; n = 0
        for y in range(y0, y1, 2):
            yy = h - 1 - y
            for x in range(x0, x1, 2):
                i = (yy * w + x) * 4
                for k in range(3): s[k] += px[i + k]
                n += 1
        print("COR %-16s %s" % (rot, tuple(round(v / n * 255) for v in s)))
