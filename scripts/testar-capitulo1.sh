#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
gavyo_godot="${GODOT:-$PWD/work/ferramentas/godot/Godot.app/Contents/MacOS/Godot}"
# Capítulo integrado + mapa em grade (texto/kit/física) + level design.
# PARALELO=N roda N suítes ao mesmo tempo (padrão 3; 1 = uma de cada vez, como antes).
# SUITES=texturas,ceu,mapa roda só as suítes cujo nome contém uma dessas palavras.
python3 - "$gavyo_godot" "$PWD/godot-3d" "${PARALELO:-3}" "${SUITES:-}" <<'PY'
import subprocess,sys,re
from concurrent.futures import ThreadPoolExecutor
suites=[('capitulo1_patio_test','CAPITULO1_PATIO'),('capitulo1_fluxo_chaves_test','CAPITULO1_FLUXO_CHAVES'),('capitulo1_fluxo_test','CAPITULO1_FLUXO'),('capitulo1_abertura_test','CAPITULO1_ABERTURA'),('capitulo1_percepcao_test','CAPITULO1_PERCEPCAO'),('capitulo1_ventilacao_test','CAPITULO1_VENTILACAO'),('capitulo1_biblioteca_test','CAPITULO1_BIBLIOTECA'),('capitulo1_laboratorio_test','CAPITULO1_LABORATORIO'),('capitulo1_fuga_test','CAPITULO1_FUGA'),('capitulo1_medo_test','CAPITULO1_MEDO'),('capitulo1_celular_test','CAPITULO1_CELULAR'),('capitulo1_correcoes_test','CAPITULO1_CORRECOES'),('capitulo1_parkour_test','CAPITULO1_PARKOUR'),('capitulo1_toque_test','CAPITULO1_TOQUE'),('capitulo1_observacao_test','CAPITULO1_OBSERVACAO'),('capitulo1_ia_test','CAPITULO1_IA'),('capitulo1_zona_ritual_test','CAPITULO1_ZONA_RITUAL'),('capitulo1_camera_test','CAPITULO1_CAMERA'),('capitulo1_empanados_test','CAPITULO1_EMPANADOS'),('capitulo1_sofa_test','CAPITULO1_SOFA'),('capitulo1_conquistas_test','CAPITULO1_CONQUISTAS'),('capitulo1_modelos_test','CAPITULO1_MODELOS'),('capitulo1_objetivos_test','CAPITULO1_OBJETIVOS'),('capitulo1_passeio_test','CAPITULO1_PASSEIO'),('capitulo1_pressao_test','CAPITULO1_PRESSAO'),('capitulo1_audio_test','CAPITULO1_AUDIO'),('capitulo1_caca_test','CAPITULO1_CACA'),('capitulo1_escape_test','CAPITULO1_ESCAPE'),('capitulo1_morte_test','CAPITULO1_MORTE'),('capitulo1_movimento_test','CAPITULO1_MOVIMENTO'),('capitulo1_animacao_test','CAPITULO1_ANIMACAO'),('capitulo1_test','CAPITULO1_TEST'),('capitulo1_mapa_test','CAPITULO1_MAPA'),('capitulo1_nivel_test','CAPITULO1_NIVEL'),('luz_assada_test','LUZ_ASSADA'),('cozinha_visual_test','COZINHA_VISUAL'),('capitulo1_ceu_test','CAPITULO1_CEU'),('capitulo1_texturas_test','CAPITULO1_TEXTURAS')]
filtro=[f.strip() for f in sys.argv[4].split(',') if f.strip()]
if filtro: suites=[s for s in suites if any(f in s[0] for f in filtro)]
def rodar(item):
    teste,marca=item
    try:
        r=subprocess.run([sys.argv[1],'--headless','--text-driver','Dummy','--path',sys.argv[2],'--script','res://tests/%s.gd'%teste],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=180)
        return teste,marca,r.returncode,r.stdout,False
    except subprocess.TimeoutExpired:
        return teste,marca,2,'',True
# Sensíveis à carga da máquina (30/11: a biblioteca falhou 1 em 3 com 3 cópias ao mesmo tempo e
# nunca sozinha; provável causa: várias etapas de física num quadro antes de o jogo terminar de montar).
# Rodam sozinhas, depois do grupo em paralelo.
# capitulo1_test tem prazo interno de 80 s em tempo real e leva ~61 s sozinho (30/11).
SOZINHAS=['capitulo1_biblioteca_test','capitulo1_test']
grupo=[x for x in suites if x[0] not in SOZINHAS]; depois=[x for x in suites if x[0] in SOZINHAS]
falhou=0
resultados={}
with ThreadPoolExecutor(max_workers=max(1,int(sys.argv[3]))) as pool:
    for r in pool.map(rodar,grupo): resultados[r[0]]=r
for x in depois: resultados[x[0]]=rodar(x)
if True:
    for teste,marca,codigo,saida,estourou in [resultados[x[0]] for x in suites]:   # ordem da lista
        if estourou:
            print('Tempo limite excedido em %s.'%teste); falhou=2; continue
        print(saida)
        if codigo or 'ERROR:' in saida or not re.search(marca+r': [1-9][0-9]* passed, 0 failed',saida):
            falhou=falhou or codigo or 1
print('SUITES RODADAS: %d'%len(suites))
sys.exit(falhou)
PY
