# Animações do Uthana (texto → movimento)

Geradas por Felipe no Uthana em 09/11/2026 com os prompts combinados no chat.
FBX originais (vieram com malha; só o esqueleto `pelvis`, 79 ossos, 30 fps, é usado).
Identificadas por silhueta: `docs/capturas/uthana-identificacao-20261109.png`.

| Arquivo | Movimento | Duração |
|---|---|---|
| 01_vault | correr e pular por cima da mureta | 5,4 s |
| 02_escalada | pular, agarrar a borda e subir | 4 s |
| 03_rastejar | rastejar em quatro apoios (duto) | 4 s |
| 04_morte | agarrado, desaba no chão | 4 s |
| 05_susto | recua e protege o rosto | 4 s |
| 06_encurralado | agachado contra a parede | 4 s |
| 07_espiar | inclina para espiar | 4 s |
| 08_armario | parado, tremendo | 4 s |
| 09_andar_medo | andar curvado e tenso | 4 s |
| 10_pouso | pouso de pulo, joelhos dobrados | 4 s |
| 11_celular | segurando o celular, gravando | 4 s |
| 12_portao | escalar o portão e descer | 4 s |

Exportação web exclui estes FBX (`export_presets.cfg`); o jogo usará só as
animações convertidas para o esqueleto do Miguel.

## Conversão para o Miguel
- `mapa_ossos_uthana.tres`: UE5 Manny → humanoide do Godot (pelvis→Hips,
  spine_01/03/05→Spine/Chest/UpperChest, clavicle/upperarm/lowerarm/hand,
  thigh/calf/foot/ball). Os `.fbx.import` usam esse mapa com retarget.
- `tools/adicionar_uthana.gd` acrescenta os clipes à `biblioteca.res` como
  `novo/U_*`, só com rotações e altura do quadril, e recorta os trechos úteis
  (vault 1,4–4,4 s; escalada 0,15–3,8; morte 1,5–3,6; susto 1,65–3,2; pouso 0,75–3,6).
- Para refazer depois de trocar um FBX:
  `godot --headless --path godot-3d --import` e depois
  `godot --headless --path godot-3d --script tools/adicionar_uthana.gd`.

## Onde cada uma entra no jogo
- U_Vault: pular por cima (parkour) · U_Escalada: escalada alta (parkour)
- U_Pouso: queda de mais de 1 m sem rolar · U_Susto: reação de Miguel aos sustos
- U_Morte: morte (agarrão, cozinha, laboratório), antes da tela preta
- U_Encurralado: colado na parede da cozinha e atrás da bancada do laboratório
- U_Rastejar: entrando e saindo da ventilação
- U_Portao: pular o portão 1 (pegada alinhada com o topo da grade)
- U_Celular: gravar (braços em 1ª pessoa) e enviar o vídeo no final
- U_Armario (parado tremendo) e U_AndarMedo: corpo com medo quando a tensão
  passa de 0,5 (desliga abaixo de 0,3); andar com medo a 65% da velocidade
- Ainda sem uso: U_Espiar (espiar pela porta e o armário são vistos de
  dentro, com o corpo fora do quadro).
