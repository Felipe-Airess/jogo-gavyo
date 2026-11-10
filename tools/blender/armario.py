import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from comum import *
limpar()
W,D,H=.9,.5,1.85
cinza=mat("metal_cinza",(.42,.44,.45),.6,.3)
escuro=mat("metal_escuro",(.12,.12,.13),.7,.4)
fresta=mat("fresta",(.03,.03,.03),1)
# corpo
caixa("corpo",(W,D,H-.08),(0,0,(H-.08)/2+.08),cinza,.012)
# rodapé recuado
caixa("base",(W-.04,D-.04,.08),(0,0,.04),escuro)
# portas: duas folhas levemente salientes, separadas por fresta
for lado in (-1,1):
    x=lado*(W/4)
    caixa("porta",(W/2-.02,.02,H-.2),(x,-D/2-.008,(H-.08)/2+.08),cinza,.006)
    # ventilação: 4 rasgos horizontais no alto
    for i in range(4):
        caixa("vent",(W/2-.16,.012,.012),(x,-D/2-.02,H-.22-i*.035),fresta)
    # puxador vertical
    caixa("puxador",(.02,.03,.16),(lado*.06,-D/2-.03,1.0),escuro,.004)
    # porta-etiqueta
    caixa("etiqueta",(.09,.006,.05),(x,-D/2-.02,H-.42),escuro)
# fresta central entre portas
caixa("fresta",(.01,.004,H-.2),(0,-D/2-.02,(H-.08)/2+.08),fresta)
# argolas do cadeado
for lado in (-1,1):
    caixa("argola",(.012,.03,.04),(lado*.025,-D/2-.03,1.12),escuro)
# moldura do topo
caixa("topo",(W+.01,D+.01,.025),(0,0,H-.0125),cinza,.006)
o=juntar("armario_aco")
info(o)
exportar(sys.argv[-1])
render_vistas(os.path.join(os.path.dirname(__file__),"r_armario"),.95,3.6)
