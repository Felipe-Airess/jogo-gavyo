#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
gavyo_godot="${GODOT:-$PWD/work/ferramentas/godot/Godot.app/Contents/MacOS/Godot}"
# Capítulo integrado + mapa em grade (texto/kit/física) + level design.
python3 - "$gavyo_godot" "$PWD/godot-3d" <<'PY'
import subprocess,sys,re
suites=[('capitulo1_patio_test','CAPITULO1_PATIO'),('capitulo1_fluxo_chaves_test','CAPITULO1_FLUXO_CHAVES'),('capitulo1_fluxo_test','CAPITULO1_FLUXO'),('capitulo1_abertura_test','CAPITULO1_ABERTURA'),('capitulo1_percepcao_test','CAPITULO1_PERCEPCAO'),('capitulo1_ventilacao_test','CAPITULO1_VENTILACAO'),('capitulo1_biblioteca_test','CAPITULO1_BIBLIOTECA'),('capitulo1_laboratorio_test','CAPITULO1_LABORATORIO'),('capitulo1_fuga_test','CAPITULO1_FUGA'),('capitulo1_medo_test','CAPITULO1_MEDO'),('capitulo1_celular_test','CAPITULO1_CELULAR'),('capitulo1_correcoes_test','CAPITULO1_CORRECOES'),('capitulo1_parkour_test','CAPITULO1_PARKOUR'),('capitulo1_toque_test','CAPITULO1_TOQUE'),('capitulo1_observacao_test','CAPITULO1_OBSERVACAO'),('capitulo1_ia_test','CAPITULO1_IA'),('capitulo1_zona_ritual_test','CAPITULO1_ZONA_RITUAL'),('capitulo1_camera_test','CAPITULO1_CAMERA'),('capitulo1_empanados_test','CAPITULO1_EMPANADOS'),('capitulo1_sofa_test','CAPITULO1_SOFA'),('capitulo1_conquistas_test','CAPITULO1_CONQUISTAS'),('capitulo1_modelos_test','CAPITULO1_MODELOS'),('capitulo1_objetivos_test','CAPITULO1_OBJETIVOS'),('capitulo1_passeio_test','CAPITULO1_PASSEIO'),('capitulo1_pressao_test','CAPITULO1_PRESSAO'),('capitulo1_audio_test','CAPITULO1_AUDIO'),('capitulo1_caca_test','CAPITULO1_CACA'),('capitulo1_escape_test','CAPITULO1_ESCAPE'),('capitulo1_morte_test','CAPITULO1_MORTE'),('capitulo1_movimento_test','CAPITULO1_MOVIMENTO'),('capitulo1_animacao_test','CAPITULO1_ANIMACAO'),('capitulo1_test','CAPITULO1_TEST'),('capitulo1_mapa_test','CAPITULO1_MAPA'),('capitulo1_nivel_test','CAPITULO1_NIVEL'),('luz_assada_test','LUZ_ASSADA'),('cozinha_visual_test','COZINHA_VISUAL')]
falhou=0
for teste,marca in suites:
    try:
        result=subprocess.run([sys.argv[1],'--headless','--text-driver','Dummy','--path',sys.argv[2],'--script','res://tests/%s.gd'%teste],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=180)
    except subprocess.TimeoutExpired:
        print('Tempo limite excedido em %s.'%teste);sys.exit(2)
    print(result.stdout)
    if result.returncode or 'ERROR:' in result.stdout or not re.search(marca+r': [1-9][0-9]* passed, 0 failed',result.stdout):
        falhou=result.returncode or 1
sys.exit(falhou)
PY
