extends SceneTree
## Monta lateral/luta.res com as animações que o Felipe baixou no Mixamo (lateral/anim/, 145
## arquivos, no próprio esqueleto de 65 ossos do Miguel, com dedos). Não toca na biblioteca do jogo.
## Uso: Godot --headless --path godot-3d --script res://lateral/importar_luta.gd
const ORIGEM:="res://lateral/anim/"
const MODELOS=preload("res://capitulo1/modelos_definitivos.gd")
const LOOPS:=["bouncing_boxing_idle","boxing_idle","walking_backwards","zombie_running","zombie_idle","zombie_idle_2","mutant_run","mutant_walking","mutant_idle","mutant_breathing_idle","injured_stumble_idle","injured_hurting_idle","injured_idle","injured_walk","walking","standard_run","fighting_idle","bouncing_fight_idle","boxing","idle","strangling","being_strangled"]
## Pedaços usados na luta: nome → [clipe, de (s), até (s; 0 = fim), loop]. Instantes medidos com
## lateral/medir.gd e conferidos nas tiras da galeria.
const CORTES:={
 "guarda":["mixamo2__guarda_boxe__bouncing_boxing_idle",0.0,0.0,true],
 "passo_frente":["mixamo2__guarda_boxe__long_boxing_step_forward",0.0,0.0,true],   # 0,50 m em 1 s
 "passo_tras":["mixamo2__guarda_boxe__long_boxing_step_backward",0.0,0.0,true],    # 0,31 m em 0,83 s
 "chute_baixo":["mixamo2__chutes__mma_low_kick",0.00,0.0,false],
 "chute_cabeca":["mixamo2__chutes__mma_high_kick",0.00,0.0,false],
 "pontape":["mixamo2__chutes__mma_side_kick",0.00,0.0,false],
 "chute_frente":["mixamo2__chutes__male_front_snap_kick_with_the_lead_foot",0.45,0.0,false],
 "gancho_cab":["mixamo2__socos__mid_hook_punch_to_the_head",0.00,0.0,false],
 "cruzado":["mixamo2__socos__back_hand_cross",0.00,0.0,false],
 "upper_d":["mixamo2__socos__boxing_back_hand_uppercut",0.00,0.0,false],
 "upper_e":["mixamo2__socos__standing_left_uppercut_punch",0.45,0.0,false],
 "jab_longo":["mixamo2__socos__boxing_leading_hand_jab",0.00,0.0,false],
 "r_cab1":["mixamo2__reacoes__receiving_a_light_hit_to_the_head_from_a_right_punch",0.0,0.0,false],
 "r_cab2":["mixamo2__reacoes__receiving_a_medium_hit_to_the_head_from_a_left_punch",0.0,0.0,false],
 "r_cab3":["mixamo2__reacoes__receiving_a_medium_hit_to_the_head_from_a_straight_punch",0.0,0.0,false],
 "r_cab4":["mixamo2__reacoes__receiving_a_medium_hit_to_the_head_from_a_right_punch",0.0,0.0,false],
 "r_cab5":["mixamo2__reacoes__small_hit_reaction_from_the_front",0.0,0.0,false],
 "r_cabG":["mixamo2__reacoes__receiving_a_big_hit_to_the_head_from_a_straight_punch",0.0,0.0,false],
 "r_cabG2":["mixamo2__reacoes__receiving_a_big_hit_to_the_head_from_a_left_punch",0.0,0.0,false],
 "r_cor1":["mixamo2__reacoes__receiving_a_hit_in_the_stomach",0.0,0.0,false],
 "r_cor2":["mixamo2__reacoes__receive_punch_to_the_body",0.0,0.0,false],
 "r_cor3":["mixamo2__reacoes__receiving_a_hit_to_the_body_by_a_straight",0.0,0.0,false],
 "r_cor4":["mixamo2__reacoes__receiving_a_body_hit_by_a_right_uppercut",0.0,0.0,false],
 "r_cor5":["mixamo2__reacoes__receiving_a_hit_in_the_ribs",0.0,0.0,false],
 "r_corG":["mixamo2__reacoes__receiving_a_big_hit_in_the_ribs",0.0,0.0,false],
 "r_figG":["mixamo2__reacoes__receiving_a_big_hit_in_the_kidneys",0.0,0.0,false],
 "cruzado_alto":["mixamo2__socos__a_cross_punch",0.60,0.0,false],
 "gancho_largo":["mixamo2__socos__a_hook_punch",0.50,0.0,false],
 "direto_curto":["mixamo2__socos__cross_punch",0.00,0.0,false],
 "jab_corpo_longo":["mixamo2__socos__long_body_jab",0.00,0.0,false],
 "jab_cabeca_longo":["mixamo2__socos__long_head_jab",0.00,0.0,false],
 "jab_medio":["mixamo2__socos__med_head_jab",0.00,0.0,false],
 "jab_corpo_medio":["mixamo2__socos__mid_body_jab",0.00,0.0,false],
 "gancho_corpo":["mixamo2__socos__mid_hook_punch_to_the_body",0.45,0.0,false],
 "gancho_direita":["mixamo2__socos__right_hook_punch_from_idle",0.00,0.0,false],
 "jab_curto":["mixamo2__socos__short_head_jab",0.00,0.0,false],
 "chute_redondo":["mixamo2__chutes__mma_roundhouse_kick",0.00,0.0,false],
 "chute_empurra":["mixamo2__chutes__male_thrust_kick_with_the_lead_foot",0.60,0.0,false],
 "chute_recuando":["mixamo2__chutes__male_front_snap_kick_with_the_rear_foot_retreating",0.55,0.0,false],
 "chute_costas":["mixamo2__chutes__spinning_back_kick_advancing",0.90,0.0,false],
 "def_alta1":["mixamo2__defesa__blocking_with_arm",0.67,0.87,false],
 "def_alta2":["mixamo2__defesa__blocking_body_with_arms",1.10,1.30,false],
 "def_alta3":["mixamo2__defesa__inward_block",0.47,0.67,false],
 "def_corpo1":["mixamo2__defesa__blocking_the_chest_area_with_both_arms",1.63,1.83,false],
 "def_corpo2":["mixamo2__defesa__blocking_inward",0.40,0.60,false],
 "def_corpo3":["mixamo2__defesa__blocking_outward",0.20,0.40,false],
 "def_corpo4":["mixamo2__defesa__high_left_block",0.60,0.80,false],
 "def_corpo5":["mixamo2__defesa__blocking_with_both_arms_out",0.63,0.83,false],
 "def_baixa1":["mixamo2__defesa__low_center_block",0.33,0.53,false],
 "def_baixa2":["mixamo2__defesa__low_right_block",0.13,0.33,false],
 "esquiva_lado":["mixamo2__defesa__dodging_to_the_right_in_place",0.20,1.20,false],
 "esquiva_atras":["mixamo2__defesa__boxing_dodge_retreat",0.40,1.50,false],
 "passo_lado":["mixamo2__guarda_boxe__long_left_boxing_side_step",0.0,0.0,true],
 "jab":["lead_jab",0.0,0.0,false],                      # inteiro; punho E em .37
 "direto":["cross_punch",0.70,1.85,false],           # punho D em .43
 "gancho":["hook_punch",0.55,1.75,false],            # punho D em .45
 "cotovelo":["jab_to_elbow_punch",1.65,2.45,false],  # cotovelo E em .38
 "chute":["kicking_4",0.80,2.10,false],              # pé E em .60
  "contra":["uppercut_jab",1.10,2.05,false],          # punho D em .30
 "dele_a":["cross_punch",0.50,1.55,false],           # punho D em .63
 "dele_b":["hook_punch",0.35,1.45,false],            # punho D em .65
 "bloqueio":["mixamo2__defesa__transition_from_standing_idle_to_block_idle",0.0,0.50,false],   # levanta a guarda UMA vez e fica (em loop o braço tremia)
 "esquiva":["dodging",0.40,1.35,false],
 "ai_cabeca":["taking_punch",0.12,1.10,false],
 "ai_corpo":["receive_stomach_uppercut",0.10,1.00,false],
 "queda":["sweep_fall_1",0.85,0.0,false],
 "levantar":["mixamo2__reacoes__getting_up_from_being_knocked_down_on_the_ground",0.0,0.0,false],            # só a subida (antes disso fica deitado)
 "levantar_brucos":["mixamo2__reacoes__getting_up_from_being_knocked_down_on_the_ground",0.0,0.0,false],   # para quem caiu de cabeça para o lado do Miguel
 "agarra":["strangling",6.6,7.1,false],
 "segura":["strangling",7.1,7.35,true],
 "preso":["being_strangled",0.6,1.6,true],
 "joelhada":["knee_kick_lead",0.55,1.45,false],      # joelho E em .43
 "rajada":["quad_punch",0.25,1.55,false],            # E .25, D .45, E .68, D .95
 "chute_alto":["kicking_1",0.75,2.30,false],         # pé D em .62
 "chute_lado":["kicking_3",0.65,1.85,false],         # pé D em .58
 "voadora":["drop_kick",0.60,0.0,false],             # drop kick (baixado com o Miguel novo); pé D em .80
 "cotovelada_alta":["elbow_uppercut_combo",0.35,1.35,false], # cotovelo E em .35
 "dele_c":["upward_thrust",0.40,1.45,false],         # punho D em .60
 "tonto":["male_injured__injured_stumble_idle",0.0,0.0,true],
 "derrubada_a":["double_leg_takedown_attacker_1",0.0,0.0,false],   # quem derruba (3,5 s)
 "levanta_montado":["crouch_to_stand",0.0,0.0,false],      # sai de cima do cultista
 "derrubada_longa_a":["double_leg_takedown_attacker",0.0,0.0,false],  # derruba e bate no chão (7,2 s)
 "derrubada_longa_v":["double_leg_takedown_victim_1",0.0,0.0,false,0.65],   # par do anterior
 "derrubada_v":["double_leg_takedown_victim",0.0,0.0,false,0.5],        # quem é derrubado (3,5 s): par do anterior
 # Novas (05/12): jabs, cabeçada, giratório, salto, soco no chão, garra, reações e queda para trás.
 "soco_alto":["lead_jab_3",0.0,0.0,false],            # inteiro; punho E em .40 (cabeça)
 "soco_corpo":["lead_jab_1",0.0,0.0,false],           # inteiro; punho E em .50 (corpo)
 "figado":["lead_jab_2",0.0,0.0,false],               # inteiro; punho E em .47 (corpo)
 "cabecada":["headbutt",0.20,1.30,false],
 "giratorio":["roundhouse_kick",0.55,1.90,false],
 "salto_soco":["flying_knee_punch_combo",0.45,1.75,false],
 "chao_soco":["flying_knee_punch_combo",1.55,2.35,false],   # um soco só
 "joelho_voador":["flying_knee_punch_combo",0.40,1.30,false],
 # 11/12 (pasta mixamo3): golpes de boxe, facadas do cultista, pisão e mortes. Instantes medidos quadro a quadro.
 # Arremesso na parede (12/12): a vítima de "swing_to_crashing_into_a_wall" começa voando alto; cortado no impacto
 # e com a altura do pulo reduzida (ela sai do chão nas mãos do Miguel, não do teto).
 "gola_resiste":["being_strangled",9.20,11.80,true],      # seguro pela gola: mãos no pescoço, joelhos cedendo, tentando se soltar
 "parede_vitima":["mixamo3__swing_to_crashing_into_a_wall",0.80,2.40,false],
 "costas_nuca":["hit_on_back_of_head",0.0,1.9,false],        # leva na nuca: cambaleia para frente e se recompõe
 "costas_pesado":["hit_on_the_back",0.0,1.8,false],          # porrada forte nas costas: arqueia e dá uns passos
 "chute_360":["mixamo2__chutes__aerial_360_degree_front_side_rotation_kick_with_rear_foot",0.50,2.10,false],   # pé D em .83
 "joelhada_muay":["mixamo2__socos__muay_thai_illegal_knee",0.30,1.50,false],                              # joelho D em .60
 "haymaker":["hook_punch",0.55,1.85,false],                                                              # mão D em .58
 "gancho_corpo_forte":["mixamo2__socos__long_hook_punch_to_the_body",0.60,1.95,false],                   # mão E em .60
 "gancho_traseiro":["mixamo3__boxing_back_hand_hook",0.0,1.35,false],           # mão D em .70
 "gancho_frontal":["mixamo3__boxing_lead_hand_hook",0.0,1.30,false],            # mão E em .47
 "upper_frontal":["mixamo3__boxing_lead_hand_uppercut",0.0,1.45,false],         # mão E em .70
 "cotovelo_passo":["mixamo3__illegal_elbow_rear_arm_with_forward_step",0.0,1.45,false],   # cotovelo D em .67
 "faca_a":["mixamo3__male_knife_stab_with_the_rear_hand_and_fore_grip",0.0,1.35,false],   # mão D em .60
 "faca_b":["mixamo3__male_knife_stab_with_lead_hand_and_fore_grip",0.40,1.65,false],      # mão E em .63
 "faca_c":["mixamo3__static_double_dagger_stab_with_outward_grip",0.80,2.00,false],       # mão D em .57
 "pisao":["mixamo3__hard_floor_stomp",0.20,1.50,false],                                   # pé D no chão em .73
 # 11/12 (pasta mixamo4, lote 1): reações em pé por lado, mais mortes e um levantar rápido. Estudados nas tiras de quadros.
 "r4_grande_esq":["mixamo4__standing_react_large_from_left",0.0,0.0,false],
 "r4_grande_dir":["mixamo4__standing_react_large_from_right",0.0,0.0,false],
 "r4_barriga":["mixamo4__standing_react_large_gut",0.0,0.0,false],
 "r4_pequena_frente":["mixamo4__standing_react_small_from_front",0.0,0.0,false],
 "r4_pequena_cabeca":["mixamo4__standing_react_small_from_headshot",0.0,0.0,false],
 "morte_longa":["mixamo4__dying",0.0,0.0,false],
 "morte_cabeca4":["mixamo4__dying_with_front_impact_to_the_head_and_fall_on_one_knee",0.0,0.0,false],
 "morte_costas2":["mixamo4__dying_shot_to_back_of_head_falling_on_two_knees",0.0,0.0,false],
 "morte_peito2":["mixamo4__shot_to_the_chest_falling_backwards",0.0,0.0,false],
 "morte_tras3":["mixamo4__standing_death_backward_01",0.0,0.0,false],
 "morte_frente1":["mixamo4__standing_death_forward_01",0.0,0.0,false],
 "morte_andando":["mixamo4__walking_to_dying",0.0,0.0,false],
 "levantar_rapido":["mixamo4__standing_up",0.0,0.0,false],
 # lote 2 (golpes do pacote de melee): cinco golpes, um impacto cada. Instantes do impacto medidos quadro a quadro.
 "chute_reto_curto":["mixamo4__standing_melee_attack_kick_ver_1",0.30,1.30,false],     # pé D em .47
 "chute_arco":["mixamo4__standing_melee_attack_kick_ver_2",0.30,1.25,false],           # pé D em .50
 "chute_empurrao":["mixamo4__standing_melee_kick",0.25,1.20,false],                    # pé D em .48
 "gancho_esq_largo":["mixamo4__standing_melee_punch",0.25,1.00,false],                 # mão E em .52
 "direto_esq":["mixamo4__punching",0.00,1.00,false],                                   # mão E em .43
 "morte_cabeca1":["mixamo3__dying_front_head_impact_to_two_knees",0.0,0.0,false],
 "morte_cabeca2":["mixamo3__dying_with_front_hit_to_the_head_and_fall_on_one_knee",0.0,0.0,false],
 "morte_cabeca3":["mixamo3__dying_shot_to_the_head_falling_on_two_knees",0.0,0.0,false],
 "morte_costas":["mixamo3__death_hit_from_the_back_falling_on_one_knee",0.0,0.0,false],
 "morte_tras1":["mixamo3__death_falling_backwards",0.0,0.0,false],
 "morte_tras2":["mixamo3__dying_falling_backward",0.0,0.0,false],
 "morte_voando":["mixamo3__dying_flying_backward",0.0,0.0,false],
 "morte_peito":["mixamo3__dying_shot_to_the_chest_falling_on_two_knees",0.0,0.0,false],
 "morte_parado":["mixamo3__death_from_standing_idle",0.0,0.0,false],  # só a joelhada no ar (D em .50), antes do soco
 "mortal":["flying_shoulder_throw",0.45,2.90,false],
 "fera":["criatura__mutant_swiping",0.45,1.75,false],
 "dele_d":["zumbi__zombie_punching",0.10,1.03,false],
 "dele_e":["criatura__mutant_punch",0.0,1.0,false],
 "ai_cab1":["light_hit_to_head",0.0,0.0,false],
 "ai_cab2":["medium_hit_to_head",0.0,0.0,false],
 "ai_cab3":["big_hit_to_head",0.0,0.0,false],
 "ai_corpo1":["hit_to_body",0.0,1.0,false],
 "ai_corpo2":["kidney_hit",0.0,1.0,false],
 "ai_corpo3":["big_stomach_hit",0.0,0.0,false],
 "ai_fig":["big_kidney_hit",0.0,0.0,false],
 "montado_a":["derrubada_longa_a",2.80,2.8333,true],      # pose parada montado (atacante)
 "montado_v":["derrubada_longa_v",2.80,2.8333,true],      # pose parada deitado (vítima)
 "montado_d_a":["derrubada_longa_a",2.80,3.13,false],     # soco D: bate em .17
 "montado_d_v":["derrubada_longa_v",2.80,3.13,false],
 "montado_e_a":["derrubada_longa_a",3.05,3.43,false],     # soco E: bate em .18
 "montado_e_v":["derrubada_longa_v",3.05,3.43,false],
 "levantar_costas":["mixamo2__levantar__getting_up_from_back",2.4,6.0,false],     # de costas: do começo de subir até em pé
 "levantar_barriga":["getting_up_1",2.2,5.8,false],  # de bruços com a cabeça para a frente: é como o flip termina (medido)
 "tombo_voo":["flying_back_death",0.0,0.0,false,0.65],
 # Quedas do cultista. O 5º valor junta as pernas (0..1): o manto é preso nelas e vira asa se abrem.
 "tombo":["mixamo2__reacoes__knocked_over_and_falling_to_the_ground",0.0,0.0,false,0.35],          # levou voadora ou arremesso: desaba de costas
 "varrido":["sweep_fall_1",0.85,0.0,false,0.75],     # levou rasteira: pernas varridas
 "nocaute":["mixamo2__reacoes__knocked_out_falling_to_back",0.0,3.6,false,0.35],   # cai e fica; o resto do clipe era ele deitado parado # acabou a vida: ajoelha e cai
}
## Giro do quadril: os clipes vêm cada um virado para um lado (a guarda a 71°, parado a 4°), e trocar
## de um para outro virava o Miguel de lado. Cada golpe começa e termina no ângulo da postura de quem
## usa; no contato fica o ângulo original (a mira é feita no jogo). nome → [ângulo da postura, contato s]
const GUARDA:=-20.0
const POSTURA:={
 "guarda":[GUARDA,-1.0],"passo_lado":[GUARDA,-1.0],"def_alta1":[GUARDA,-1.0],"def_alta2":[GUARDA,-1.0],"def_alta3":[GUARDA,-1.0],"def_corpo1":[GUARDA,-1.0],"def_corpo2":[GUARDA,-1.0],"def_corpo3":[GUARDA,-1.0],"def_corpo4":[GUARDA,-1.0],"def_corpo5":[GUARDA,-1.0],"def_baixa1":[GUARDA,-1.0],"def_baixa2":[GUARDA,-1.0],"esquiva_lado":[GUARDA,.37],"esquiva_atras":[GUARDA,.43],"cruzado_alto":[GUARDA,0.53],"gancho_largo":[GUARDA,0.50],"direto_curto":[GUARDA,0.37],"jab_corpo_longo":[GUARDA,0.47],"jab_cabeca_longo":[GUARDA,0.50],"jab_medio":[GUARDA,0.40],"jab_corpo_medio":[GUARDA,0.50],"gancho_corpo":[GUARDA,0.55],"gancho_direita":[GUARDA,0.30],"jab_curto":[GUARDA,0.37],"chute_redondo":[GUARDA,0.83],"chute_empurra":[GUARDA,0.67],"chute_recuando":[GUARDA,0.65],"chute_costas":[GUARDA,0.93],"chute_baixo":[GUARDA,0.60],"chute_cabeca":[GUARDA,0.73],"pontape":[GUARDA,0.67],"chute_frente":[GUARDA,0.68],"gancho_cab":[GUARDA,0.50],"cruzado":[GUARDA,0.67],"upper_d":[GUARDA,0.70],"upper_e":[GUARDA,0.58],"jab_longo":[GUARDA,0.47],"r_cab1":[-20.0,-1.0],"r_cab2":[-20.0,-1.0],"r_cab3":[-20.0,-1.0],"r_cab4":[-20.0,-1.0],"r_cab5":[-20.0,-1.0],"r_cabG":[-20.0,-1.0],"r_cabG2":[-20.0,-1.0],"r_cor1":[-20.0,-1.0],"r_cor2":[-20.0,-1.0],"r_cor3":[-20.0,-1.0],"r_cor4":[-20.0,-1.0],"r_cor5":[-20.0,-1.0],"r_corG":[-20.0,-1.0],"r_figG":[-20.0,-1.0],"passo_frente":[GUARDA,-1.0],"passo_tras":[GUARDA,-1.0],"bloqueio":[GUARDA,-1.0],"esquiva":[GUARDA,.40],"joelhada":[GUARDA,.43],
 "jab":[GUARDA,.37],"direto":[GUARDA,.43],"gancho":[GUARDA,.45],"figado":[GUARDA,.47],"cotovelo":[GUARDA,.38],"chute":[GUARDA,.60],"contra":[GUARDA,.30],
 "chute_alto":[GUARDA,.62],"chute_lado":[GUARDA,.58],"voadora":[GUARDA,.80],"cotovelada_alta":[GUARDA,.35],
 "rajada":[GUARDA,.55],"martelo":[GUARDA,.43],"meia_lua":[GUARDA,.48],"pontera":[GUARDA,.40],"bencao":[GUARDA,.42],"armada":[GUARDA,.53],
 "ai_cabeca":[-20.0,-1.0],"ai_corpo":[-20.0,-1.0],
 "ai_fig":[-20.0,-1.0],"ai_cab1":[-20.0,-1.0],"ai_cab2":[-20.0,-1.0],"ai_cab3":[-20.0,-1.0],"ai_corpo1":[-20.0,-1.0],"ai_corpo2":[-20.0,-1.0],"ai_corpo3":[-20.0,-1.0],
 "soco_alto":[GUARDA,.40],"soco_corpo":[GUARDA,.50],"cabecada":[GUARDA,.50],"giratorio":[GUARDA,.45],"salto_soco":[GUARDA,.72],"joelho_voador":[GUARDA,.50],
 "parede_vitima":[GUARDA,-1.0],"gola_resiste":[GUARDA,-1.0],
 "costas_nuca":[GUARDA,-1.0],"costas_pesado":[GUARDA,-1.0],
 "chute_360":[GUARDA,.83],"joelhada_muay":[GUARDA,.60],"haymaker":[GUARDA,.58],"gancho_corpo_forte":[GUARDA,.60],
 "gancho_traseiro":[GUARDA,.70],"gancho_frontal":[GUARDA,.47],"upper_frontal":[GUARDA,.70],"cotovelo_passo":[GUARDA,.67],"pisao":[GUARDA,.73],
 "faca_a":[0.0,.60],"faca_b":[0.0,.63],"faca_c":[0.0,.57],
 "r4_grande_esq":[GUARDA,-1.0],"chute_reto_curto":[GUARDA,.47],"chute_arco":[GUARDA,.50],"chute_empurrao":[GUARDA,.48],"gancho_esq_largo":[GUARDA,.52],"direto_esq":[GUARDA,.43],"r4_grande_dir":[GUARDA,-1.0],"r4_barriga":[GUARDA,-1.0],"r4_pequena_frente":[GUARDA,-1.0],"r4_pequena_cabeca":[GUARDA,-1.0],"levantar_rapido":[GUARDA,-1.0],
 "morte_cabeca1":[GUARDA,-1.0],"morte_longa":[GUARDA,-1.0],"morte_cabeca4":[GUARDA,-1.0],"morte_costas2":[GUARDA,-1.0],"morte_peito2":[GUARDA,-1.0],"morte_tras3":[GUARDA,-1.0],"morte_frente1":[GUARDA,-1.0],"morte_andando":[GUARDA,-1.0],"morte_cabeca2":[GUARDA,-1.0],"morte_cabeca3":[GUARDA,-1.0],"morte_costas":[GUARDA,-1.0],"morte_tras1":[GUARDA,-1.0],"morte_tras2":[GUARDA,-1.0],"morte_voando":[GUARDA,-1.0],"morte_peito":[GUARDA,-1.0],"morte_parado":[GUARDA,-1.0],
 "chao_soco":[GUARDA,.25],"mortal":[GUARDA,.55],"fera":[GUARDA,.45],"dele_d":[0.0,.57],"dele_e":[0.0,.33],
 "dele_a":[0.0,.63],"dele_b":[0.0,.65],"dele_c":[0.0,.60]}
var target: Skeleton3D

func _initialize() -> void: call_deferred("run")
func _arquivos(dir: String,prefixo: String) -> Array:
 var r: Array=[]
 for f in DirAccess.get_files_at(dir):
  if f.ends_with(".fbx"): r.append([prefixo+f.get_basename(),dir+f])
 for d in DirAccess.get_directories_at(dir):
  if d.begins_with("capoeira"): continue      # capoeira fora do jogo (Felipe, 06/12)
  r.append_array(_arquivos(dir+d+"/",d.get_slice("_pack",0)+"__"))
 return r

func run() -> void:
 var model: Node3D=MODELOS.instantiate("miguel"); root.add_child(model)
 target=model.find_children("*","Skeleton3D",true,false)[0]
 var library:=AnimationLibrary.new(); var falhas:=0
 for par in _arquivos(ORIGEM,""):
  var nome: String=par[0]
  var scene: Node3D=load(par[1]).instantiate(); root.add_child(scene)
  var ap: AnimationPlayer=scene.find_children("*","AnimationPlayer",true,false)[0]
  if not ap.has_animation("mixamo_com"): print("SEM ANIMACAO ",nome," ",ap.get_animation_list()); falhas+=1; scene.free(); continue
  var a: Animation=transportar(scene,ap)
  if nome.get_slice("__",1) in LOOPS or nome in LOOPS: a.loop_mode=Animation.LOOP_LINEAR
  library.add_animation(nome,a)
  scene.free()
 _assentar(library,model)
 # Reações do 2º lote: um clipe por descrição (r_<nome do Mixamo>), alinhado à postura de quem apanha.
 for nome in library.get_animation_list():
  if not nome.begins_with("mixamo2__reacoes__"): continue
  var curto: String=nome.trim_prefix("mixamo2__reacoes__")
  if curto.begins_with("getting_up") or curto.begins_with("knocked_out") or curto.begins_with("getting_hit_in_the_face"): continue
  var f: Animation=library.get_animation(nome)
  var r:=cortar(f,0.0,1.9 if curto.begins_with("getting_hit_and_flipping") else f.length,false)   # o clipe do Mixamo já termina levantando
  if curto.begins_with("getting_hit_and_flipping") or curto.begins_with("knocked_down") or curto.begins_with("knocked_over"): juntar_pernas(r,0.35)
  endireitar(r,-20.0,-1.0); library.add_animation("r_"+curto,r)
 for nome in CORTES:
  var c: Array=CORTES[nome]
  var fonte: Animation=library.get_animation(c[0])
  var a:=cortar(fonte,c[1],c[2] if c[2]>0.0 else fonte.length,c[3])
  if c.size()>4: juntar_pernas(a,c[4])
  if POSTURA.has(nome): endireitar(a,POSTURA[nome][0],POSTURA[nome][1])
  library.add_animation(nome,a)
 # passo para a direita: o da esquerda ao contrário
 var pd:=inverter(library.get_animation("passo_lado")); pd.loop_mode=Animation.LOOP_LINEAR
 library.add_animation("passo_lado_d",pd)
 # andar de costas: clipe próprio (tocar ao contrário fazia a passagem entre animações saltar)
 library.add_animation("andando_tras",inverter(library.get_animation("male_locomotion__walking")))
 _baixar_pulo(library.get_animation("parede_vitima"),library.get_animation("guarda"),.12)
 # O Godot cai (sinal 11 em AnimationPlayer.play) quando a biblioteca passa de ~645 clipes. Os que nenhum script usa
 # vão para uma biblioteca de reserva (luta_reserva.res), carregada só quando alguém precisar: nada é apagado.
 var reserva:=AnimationLibrary.new()
 if FileAccess.file_exists("res://lateral/reserva_luta.txt"):
  for nome in FileAccess.get_file_as_string("res://lateral/reserva_luta.txt").split("\n"):
   if nome!="" and library.has_animation(nome): reserva.add_animation(nome,library.get_animation(nome)); library.remove_animation(nome)
 ResourceSaver.save(reserva,"res://lateral/luta_reserva.res",ResourceSaver.FLAG_COMPRESS)
 print("RESERVA clipes=",reserva.get_animation_list().size())
 var err:=ResourceSaver.save(library,"res://lateral/luta.res",ResourceSaver.FLAG_COMPRESS)
 print("LUTA.RES clipes=",library.get_animation_list().size()," falhas=",falhas," erro=",err)
 model.free(); quit(err)

func cortar(fonte: Animation,de: float,ate: float,loop: bool) -> Animation:
 var a:=Animation.new(); a.length=ate-de
 a.loop_mode=Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
 for t in fonte.get_track_count():
  var tipo:=fonte.track_get_type(t); var n:=a.add_track(tipo); a.track_set_path(n,fonte.track_get_path(t))
  for i in int(a.length*30)+1:
   var quando: float=minf(i/30.0,a.length)
   if tipo==Animation.TYPE_POSITION_3D: a.position_track_insert_key(n,quando,fonte.position_track_interpolate(t,de+quando))
   else: a.rotation_track_insert_key(n,quando,fonte.rotation_track_interpolate(t,de+quando))
 # viagem do quadril neste pedaço, a partir do começo
 var v: PackedVector2Array=fonte.get_meta("viagem"); var r:=PackedVector2Array()
 var zero: Vector2=v[clampi(roundi(de*30),0,v.size()-1)]
 for i in int(a.length*30)+1: r.append(v[clampi(roundi((de+i/30.0)*30),0,v.size()-1)]-zero)
 a.set_meta("viagem",r)
 return a

## Vítima deitada: os braços jogados para cima e para trás esticavam as mangas do manto em pontas pretas
## (medido: com os braços na pose de repouso as pontas somem; pernas não eram a causa). Depois de t0 os braços
## vão w% para a pose de repouso; tronco e cabeça continuam reagindo aos socos.
func bracos_ao_lado(a: Animation,t0: float,w_max: float) -> void:
 for lado in ["Left","Right"]:
  for osso in ["Shoulder","UpperArm","LowerArm","Hand"]:
   var idx:=target.find_bone(lado+osso)
   if idx<0: continue
   var t:=a.find_track(NodePath("MiguelRig/Skeleton3D:"+lado+osso),Animation.TYPE_ROTATION_3D)
   if t<0: continue
   var repouso: Quaternion=target.get_bone_rest(idx).basis.get_rotation_quaternion()
   for i in a.track_get_key_count(t):
    var w: float=smoothstep(t0,t0+.5,a.track_get_key_time(t,i))*w_max
    if w>0.0: a.track_set_key_value(t,i,(a.track_get_key_value(t,i) as Quaternion).slerp(repouso,w))

func inverter(fonte: Animation) -> Animation:
 var a:=Animation.new(); a.length=fonte.length; a.loop_mode=fonte.loop_mode
 for t in fonte.get_track_count():
  var tipo:=fonte.track_get_type(t); var n:=a.add_track(tipo); a.track_set_path(n,fonte.track_get_path(t))
  for i in range(fonte.track_get_key_count(t)-1,-1,-1):
   a.track_insert_key(n,fonte.length-fonte.track_get_key_time(t,i),fonte.track_get_key_value(t,i))
 return a

## Direção do quadril (graus; 0 = de frente para o alvo) para uma rotação do osso Hips.
func _giro_quadril(q: Quaternion) -> float:
 var h:=target.find_bone("Hips"); var rest: Transform3D=target.get_bone_global_rest(h)
 var d: Vector3=target.get_bone_global_rest(target.find_bone("LeftUpperLeg")).origin-target.get_bone_global_rest(target.find_bone("RightUpperLeg")).origin
 d=Basis(q)*(rest.basis.inverse()*d)
 return rad_to_deg(atan2(-d.z,d.x))

## Corrige o giro para o clipe começar e acabar na postura. contato<0: correção fixa (a do começo).
func endireitar(a: Animation,postura: float,contato: float) -> void:
 var t:=a.find_track(NodePath("MiguelRig/Skeleton3D:Hips"),Animation.TYPE_ROTATION_3D)
 var n:=a.track_get_key_count(t)
 var ini:=wrapf(postura-_giro_quadril(a.track_get_key_value(t,0)),-180.0,180.0)
 var fim:=wrapf(postura-_giro_quadril(a.track_get_key_value(t,n-1)),-180.0,180.0)
 for i in n:
  var s: float=a.track_get_key_time(t,i); var off:=ini
  if contato>0.0:
   off=ini*(1.0-smoothstep(0.0,contato,s)) if s<contato else fim*smoothstep(contato,a.length,s)
  a.track_set_key_value(t,i,Quaternion(Vector3.UP,deg_to_rad(off))*(a.track_get_key_value(t,i) as Quaternion))

## Puxa as duas pernas para a média delas (coxa e canela), na proporção f.
func juntar_pernas(a: Animation,f: float) -> void:
 for osso in ["UpperLeg","LowerLeg"]:
  var lados: Array=[]
  for l in ["Left","Right"]:
   var rest: Quaternion=target.get_bone_rest(target.find_bone(l+osso)).basis.get_rotation_quaternion()
   lados.append([a.find_track(NodePath("MiguelRig/Skeleton3D:"+l+osso),Animation.TYPE_ROTATION_3D),rest])
  for i in a.track_get_key_count(lados[0][0]):
   var d: Array=lados.map(func(x): return (x[1] as Quaternion).inverse()*(a.track_get_key_value(x[0],i) as Quaternion))
   var media: Quaternion=(d[0] as Quaternion).slerp(d[1],.5)
   for n in 2: a.track_set_key_value(lados[n][0],i,(lados[n][1] as Quaternion)*(d[n] as Quaternion).slerp(media,f))

## Transporte dos clipes antigos (04/12). Eles foram exportados com pose de descanso própria: copiar os
## ângulos dos ossos torcia pernas e pés 180° (buracos no corpo). Aqui vale a POSIÇÃO das juntas no
## esqueleto de origem: cada osso do Miguel é girado para apontar na mesma direção.
const FILHO:={"Spine":"Chest","Chest":"UpperChest","Neck":"Head","LeftShoulder":"LeftUpperArm","LeftUpperArm":"LeftLowerArm",
 "LeftLowerArm":"LeftHand","RightShoulder":"RightUpperArm","RightUpperArm":"RightLowerArm","RightLowerArm":"RightHand",
 "LeftUpperLeg":"LeftLowerLeg","LeftLowerLeg":"LeftFoot","LeftFoot":"LeftToes",
 "RightUpperLeg":"RightLowerLeg","RightLowerLeg":"RightFoot","RightFoot":"RightToes",
 "LeftIndexProximal":"LeftIndexIntermediate","LeftIndexIntermediate":"LeftIndexDistal","LeftMiddleProximal":"LeftMiddleIntermediate","LeftMiddleIntermediate":"LeftMiddleDistal",
 "LeftRingProximal":"LeftRingIntermediate","LeftRingIntermediate":"LeftRingDistal","LeftLittleProximal":"LeftLittleIntermediate","LeftLittleIntermediate":"LeftLittleDistal",
 "LeftThumbMetacarpal":"LeftThumbProximal","LeftThumbProximal":"LeftThumbDistal",
 "RightIndexProximal":"RightIndexIntermediate","RightIndexIntermediate":"RightIndexDistal","RightMiddleProximal":"RightMiddleIntermediate","RightMiddleIntermediate":"RightMiddleDistal",
 "RightRingProximal":"RightRingIntermediate","RightRingIntermediate":"RightRingDistal","RightLittleProximal":"RightLittleIntermediate","RightLittleIntermediate":"RightLittleDistal",
 "RightThumbMetacarpal":"RightThumbProximal","RightThumbProximal":"RightThumbDistal"}
## Ossos cuja torção vem de um referencial de três pontos: [acima, abaixo, esquerda, direita].
const TRONCO:={"Hips":["Spine","Hips","LeftUpperLeg","RightUpperLeg"],"UpperChest":["Neck","UpperChest","LeftUpperArm","RightUpperArm"],
 # a mão se orienta pelo indicador e pelo médio: o Miguel novo (rig de 49 ossos) não tem anelar nem mínimo
 "LeftHand":["LeftMiddleProximal","LeftHand","LeftIndexProximal","LeftMiddleProximal"],"RightHand":["RightMiddleProximal","RightHand","RightMiddleProximal","RightIndexProximal"]}
const TROCAS:=[["UpLeg","UpperLeg"],["ForeArm","LowerArm"],["ToeBase","Toes"],["Spine1","Chest"],["Spine2","UpperChest"]]
const DEDOS:={"Index1":"IndexProximal","Index2":"IndexIntermediate","Index3":"IndexDistal","Middle1":"MiddleProximal","Middle2":"MiddleIntermediate","Middle3":"MiddleDistal",
 "Ring1":"RingProximal","Ring2":"RingIntermediate","Ring3":"RingDistal","Pinky1":"LittleProximal","Pinky2":"LittleIntermediate","Pinky3":"LittleDistal",
 "Thumb1":"ThumbMetacarpal","Thumb2":"ThumbProximal","Thumb3":"ThumbDistal"}
## "mixamorig_LeftHandIndex1" → "LeftIndexProximal"; "mixamorig_RightArm" → "RightUpperArm".
func nome_alvo(origem: String) -> String:
 var n:=origem.trim_prefix("mixamorig_").trim_prefix("mixamorig1_").trim_prefix("mixamorig:")
 for d in DEDOS:
  if n.ends_with("Hand"+d): return n.trim_suffix("Hand"+d)+DEDOS[d]
 for t in TROCAS:
  if n.contains(t[0]): return n.replace(t[0],t[1])
 if n=="LeftLeg" or n=="RightLeg": return n.replace("Leg","LowerLeg")
 if n=="LeftArm" or n=="RightArm": return n.replace("Arm","UpperArm")
 return n

func _referencial(p: Dictionary,n: Array) -> Basis:
 var cima: Vector3=(p[n[0]]-p[n[1]]).normalized()
 var lado: Vector3=p[n[2]]-p[n[3]]
 lado=(lado-cima*lado.dot(cima)).normalized()
 return Basis(lado,cima,lado.cross(cima))

func _juntas(sk: Skeleton3D,base: Transform3D,repouso: bool) -> Dictionary:
 var p:={}
 for i in sk.get_bone_count():
  p[nome_alvo(sk.get_bone_name(i))]=base*(sk.get_bone_global_rest(i) if repouso else sk.get_bone_global_pose(i)).origin
 return p

func transportar(cena: Node3D,ap: AnimationPlayer) -> Animation:
 var fonte: Skeleton3D=cena.find_children("*","Skeleton3D",true,false)[0]
 var t0:={}; for i in target.get_bone_count(): t0[target.get_bone_name(i)]=target.get_bone_global_rest(i)
 var pt0:=_juntas(target,Transform3D.IDENTITY,true)
 var dur: float=ap.get_animation("mixamo_com").length
 var a:=Animation.new(); a.length=dur
 var trilhas:={}
 for i in target.get_bone_count():
  var nome:=target.get_bone_name(i)
  var n:=a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(n,NodePath("MiguelRig/Skeleton3D:"+nome)); trilhas[nome]=n
 var hp:=a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(hp,NodePath("MiguelRig/Skeleton3D:Hips"))
 ap.play("mixamo_com"); ap.pause()
 var escala:=0.0; var viagem:=PackedVector2Array(); var partida:=Vector3.ZERO
 for k in int(dur*30)+1:
  var quando: float=minf(k/30.0,dur)
  ap.seek(quando,true)
  var no: Node3D=fonte.get_parent()
  var base: Transform3D=(no.transform if no!=cena else Transform3D.IDENTITY)*fonte.transform
  var ps:=_juntas(fonte,base,false)
  if escala==0.0:
   var perna_s: float=ps["LeftUpperLeg"].distance_to(ps["LeftLowerLeg"])+ps["LeftLowerLeg"].distance_to(ps["LeftFoot"])
   var perna_t: float=pt0["LeftUpperLeg"].distance_to(pt0["LeftLowerLeg"])+pt0["LeftLowerLeg"].distance_to(pt0["LeftFoot"])
   escala=perna_t/perna_s
  var globais: Array[Basis]=[]
  for i in target.get_bone_count():
   var nome:=target.get_bone_name(i); var pai:=target.get_bone_parent(i)
   var herdado: Basis=Basis.IDENTITY if pai<0 else globais[pai]*(t0[target.get_bone_name(pai)] as Transform3D).basis.inverse()
   var g: Basis=herdado*(t0[nome] as Transform3D).basis
   if TRONCO.has(nome) and ps.has(TRONCO[nome][0]):
    g=_referencial(ps,TRONCO[nome])*_referencial(pt0,TRONCO[nome]).inverse()*(t0[nome] as Transform3D).basis
   elif FILHO.has(nome) and ps.has(nome) and ps.has(FILHO[nome]) and pt0.has(FILHO[nome]):
    var antes: Vector3=herdado*(pt0[FILHO[nome]]-pt0[nome]).normalized()
    var depois: Vector3=(ps[FILHO[nome]]-ps[nome]).normalized()
    g=Basis(Quaternion(antes.normalized(),depois))*g
   g=g.orthonormalized()
   globais.append(g)
   var local: Basis=g if pai<0 else globais[pai].inverse()*g
   a.rotation_track_insert_key(trilhas[nome],quando,local.get_rotation_quaternion())
  a.position_track_insert_key(hp,quando,Vector3(0,(ps["Hips"] as Vector3).y*escala/target.motion_scale,0))
  if k==0: partida=ps["Hips"]
  var andou: Vector3=(ps["Hips"]-partida)*escala
  viagem.append(Vector2(andou.x,andou.z))
 a.set_meta("viagem",viagem)
 return a

## Pés no chão: os clipes do 2º lote vêm com o quadril ~4 cm mais baixo que os da base (pé atravessava o piso).
## Para cada clipe em pé, sobe/desce o quadril até o ponto mais baixo do pé ficar na altura da base (4 cm).
const CHAO_PE:=0.040
const NAO_ASSENTAR:=["knock","getting_up","flipping","falling","slip","prone","lying","ground","takedown","slam","strangl","assassin","loser","victim","kip","roll","aerial","jumps","levantar","quedas","pares","stand_up","standing_up","standing_from","crouch","back_leg_sweep","twirl","turn","dying","death","unconscious","crawl","tackle","tripping","crashing","terrified","morte_"]
func _assentar(library: AnimationLibrary,model: Node3D) -> void:
 var ap:=AnimationPlayer.new(); model.add_child(ap); ap.root_node=ap.get_path_to(model); ap.add_animation_library("t",library)
 var ossos:=["LeftToes","RightToes","LeftFoot","RightFoot"].map(func(n): return target.find_bone(n))
 for nome in library.get_animation_list():
  if not nome.begins_with("mixamo2__"): continue
  var pula:=false
  for p in NAO_ASSENTAR: if nome.contains(p): pula=true
  if pula:
   var h2:=library.get_animation(nome).find_track(NodePath("MiguelRig/Skeleton3D:Hips"),Animation.TYPE_POSITION_3D)
   if h2>=0:
    var b: Animation=library.get_animation(nome)
    for i in b.track_get_key_count(h2): b.track_set_key_value(h2,i,b.track_get_key_value(h2,i)+Vector3(0,.05,0))
   continue
  var a: Animation=library.get_animation(nome)
  var hp:=a.find_track(NodePath("MiguelRig/Skeleton3D:Hips"),Animation.TYPE_POSITION_3D)
  if hp<0: continue
  ap.play("t/"+nome); ap.pause()
  var minimo:=99.0
  for k in int(a.length*30)+1:
   ap.seek(minf(k/30.0,a.length),true)
   for o in ossos: minimo=minf(minimo,(target.global_transform*target.get_bone_global_pose(o)).origin.y)
  var d:=CHAO_PE-minimo
  for i in a.track_get_key_count(hp):
   a.track_set_key_value(hp,i,a.track_get_key_value(hp,i)+Vector3(0,d,0))
  print("ASSENTA ",nome," %+.3f"%d)
 ap.queue_free()

## Edição de clipe: tudo que o quadril sobe acima da altura em pé vira uma fração dela (pulo mais baixo).
func _baixar_pulo(a: Animation,em_pe: Animation,fracao: float) -> void:
 var alt:=0.0
 for t in em_pe.get_track_count():
  if em_pe.track_get_type(t)==Animation.TYPE_POSITION_3D and String(em_pe.track_get_path(t)).ends_with(":Hips"):
   alt=(em_pe.track_get_key_value(t,0) as Vector3).y
 for t in a.get_track_count():
  if a.track_get_type(t)!=Animation.TYPE_POSITION_3D or not String(a.track_get_path(t)).ends_with(":Hips"): continue
  for k in a.track_get_key_count(t):
   var p: Vector3=a.track_get_key_value(t,k)
   if p.y>alt: p.y=alt+(p.y-alt)*fracao
   a.track_set_key_value(t,k,p)
