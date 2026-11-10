import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from comum import *
limpar()
# Aluno olha para -Y no Blender (+Z no Godot, para a lousa). Mesa na frente
# (-Y), cadeira atrás (+Y). Tubo de aço cinza, tampo e assento de compensado.
tubo=mat("metal_cinza",(.36,.38,.40),.5,.5)
madeira=mat("madeira_clara",(.62,.50,.34),.75)
borda=mat("borda_escura",(.18,.15,.12),.8)
r=.013
def perna(x,y,h,z0=0):
    cilindro("perna",r,h,(x,y,z0+h/2),tubo,v=8)
# Mesa 0,60 x 0,45, tampo a 0,74
my=-.25
for x in (-.27,.27):
    for y in (my-.19,my+.19): perna(x,y,.72)
    caixa("trava",(.012,.38,.012),(x,my,.12),tubo)
caixa("tampo",(.60,.45,.022),(0,my,.735),madeira,.004)
caixa("tampo_borda",(.61,.46,.008),(0,my,.722),borda)
caixa("porta_livros",(.54,.30,.012),(0,my+.02,.56),tubo)
caixa("porta_livros_fundo",(.54,.012,.08),(0,my-.13,.6),tubo)
# Cadeira atrás: assento 0,40 x 0,38 a 0,45; encosto
cy=.32
for x in (-.18,.18):
    for y in (cy-.16,cy+.16): perna(x,y,.44)
    caixa("trava_c",(.012,.32,.012),(x,cy,.1),tubo)
caixa("assento",(.40,.38,.02),(0,cy,.455),madeira,.004)
for x in (-.18,.18): cilindro("haste",r,.42,(x,cy+.19,.66),tubo,rot=(math.radians(-8),0,0),v=8)
caixa("encosto",(.40,.02,.17),(0,cy+.22,.78),madeira,.004)
# barra que liga mesa e cadeira (conjunto)
for x in (-.18,.18): caixa("ligacao",(.012,.28,.012),(x,.05,.1),tubo)
o=juntar("carteira_conjunto")
info(o)
exportar(sys.argv[-1])
render_vistas(os.path.join(os.path.dirname(__file__),"r_carteira"),.5,2.4)
