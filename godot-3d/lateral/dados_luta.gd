extends RefCounted
## Dados da luta: cada golpe é uma linha (clipe, instante do contato, membro, dano, empurrão).
## Para ajustar ou acrescentar golpe, mexa só aqui; a lógica fica em patio.gd.
## COMBO alterna mão esquerda e direita: é o que faz um soco emendar no outro.

## Agarrão = derrubada de verdade: os dois tocam o par de animações (atacante e vítima) do Mixamo juntos.
## dist = distância em que o par foi gravado; contato = instante da pegada (s).
const PARES:={
 "curta":{"a":"luta/derrubada_a","v":"luta/derrubada_v","dist":1.1,"contato":.95,"dano":22.0,"alcance":2.0,"fim":2.6,"soco":0.0,"pausas":[],"espera":0.0},
 "longa":{"a":"luta/derrubada_longa_a","v":"luta/derrubada_longa_v","dist":1.1,"contato":.95,"dano":15.0,"alcance":1.7,"fim":7.0,"soco":5.0,"ritmo":1.75,
  # Montado: a derrubada toca até "montou" e entra numa pose parada (montado_a/v). Cada J toca UM soco, que é
  # uma animação separada (cortada do clipe, instantes medidos nas mãos), e volta para a mesma pose parada.
  "pausas":[2.80],"montou":2.80,
  "socos":[{"a":"luta/montado_d_a","v":"luta/montado_d_v","bate":.17,"mao":"RightHand"},
           {"a":"luta/montado_e_a","v":"luta/montado_e_v","bate":.18,"mao":"LeftHand"}],
  "espera":4.0}}

## contato = instante (s do clipe cortado) em que o membro está mais estendido (medido);
## osso = membro que acerta. A distância e o giro do corpo saem da calibragem (_calibrar).
const SOCOS:={
 "chute_baixo":{"clipe":"luta/chute_baixo","ritmo":1.0,"contato":.60,"osso":"RightToes","dano":14.0,"empurra":.40},
 "chute_cabeca":{"clipe":"luta/chute_cabeca","ritmo":1.0,"contato":.73,"osso":"RightToes","dano":26.0,"empurra":.80,"derruba":"luta/r_getting_hit_and_flipping_backwards"},
 "pontape":{"clipe":"luta/pontape","ritmo":1.0,"contato":.67,"osso":"LeftToes","dano":20.0,"empurra":.90},
 "chute_frente":{"clipe":"luta/chute_frente","ritmo":1.0,"contato":.68,"osso":"LeftToes","dano":16.0,"empurra":.70},
 "gancho_cab":{"clipe":"luta/gancho_cab","ritmo":1.0,"contato":.50,"osso":"LeftMiddleProximal","dano":12.0,"empurra":.26},
 "cruzado":{"clipe":"luta/cruzado","ritmo":1.0,"contato":.67,"osso":"RightMiddleProximal","dano":12.0,"empurra":.25},
 "upper_d":{"clipe":"luta/upper_d","ritmo":1.0,"contato":.70,"osso":"RightMiddleProximal","dano":21.0,"empurra":.35},
 "upper_e":{"clipe":"luta/upper_e","ritmo":1.0,"contato":.58,"osso":"LeftMiddleProximal","dano":20.0,"empurra":.35},
 "jab_longo":{"clipe":"luta/jab_longo","ritmo":1.0,"contato":.47,"osso":"LeftMiddleProximal","dano":9.0,"empurra":.18},
 "cruzado_alto":{"clipe":"luta/cruzado_alto","ritmo":1.0,"contato":0.53,"osso":"RightMiddleProximal","dano":13.0,"empurra":0.28},
 "gancho_largo":{"clipe":"luta/gancho_largo","ritmo":1.0,"contato":0.50,"osso":"RightMiddleProximal","dano":14.0,"empurra":0.3},
 "direto_curto":{"clipe":"luta/direto_curto","ritmo":1.0,"contato":0.37,"osso":"RightMiddleProximal","dano":10.0,"empurra":0.2},
 "jab_corpo_longo":{"clipe":"luta/jab_corpo_longo","ritmo":1.0,"contato":0.47,"osso":"LeftMiddleProximal","dano":10.0,"empurra":0.22},
 "jab_cabeca_longo":{"clipe":"luta/jab_cabeca_longo","ritmo":1.0,"contato":0.50,"osso":"LeftMiddleProximal","dano":9.0,"empurra":0.2},
 "jab_medio":{"clipe":"luta/jab_medio","ritmo":1.0,"contato":0.40,"osso":"LeftMiddleProximal","dano":8.0,"empurra":0.18},
 "jab_corpo_medio":{"clipe":"luta/jab_corpo_medio","ritmo":1.0,"contato":0.50,"osso":"LeftMiddleProximal","dano":9.0,"empurra":0.2},
 "gancho_corpo":{"clipe":"luta/gancho_corpo","ritmo":1.0,"contato":0.55,"osso":"LeftMiddleProximal","dano":13.0,"empurra":0.28},
 "gancho_direita":{"clipe":"luta/gancho_direita","ritmo":1.0,"contato":0.30,"osso":"RightMiddleProximal","dano":13.0,"empurra":0.28},
 "jab_curto":{"clipe":"luta/jab_curto","ritmo":1.0,"contato":0.37,"osso":"LeftMiddleProximal","dano":8.0,"empurra":0.16},
 "chute_redondo":{"clipe":"luta/chute_redondo","ritmo":1.0,"contato":0.83,"osso":"RightToes","dano":22.0,"empurra":0.8},
 "chute_empurra":{"clipe":"luta/chute_empurra","ritmo":1.0,"contato":0.67,"osso":"LeftToes","dano":18.0,"empurra":1.0},
 "chute_costas":{"clipe":"luta/chute_costas","ritmo":1.0,"contato":0.93,"osso":"RightToes","dano":24.0,"empurra":0.9},
 "jab":     {"clipe":"luta/jab",     "ritmo":1.0,"contato":.37,"osso":"LeftMiddleProximal", "dano":8.0, "empurra":.18},
 "figado":  {"clipe":"luta/figado",  "ritmo":1.0,"contato":.47,"osso":"LeftMiddleProximal", "dano":13.0,"empurra":.30},
 "direto":  {"clipe":"luta/direto",  "ritmo":1.0,"contato":.43,"osso":"RightMiddleProximal","dano":11.0,"empurra":.22},
 "gancho":  {"clipe":"luta/gancho",  "ritmo":1.0,"contato":.45,"osso":"RightMiddleProximal","dano":13.0,"empurra":.28},
 "chute_alto":{"clipe":"luta/chute_alto","ritmo":1.0,"contato":.62,"osso":"RightToes","dano":26.0,"empurra":.80,"derruba":"luta/r_knocked_down_to_stomach"},
 "voadora":   {"clipe":"luta/voadora",   "ritmo":1.0,"contato":.80,"osso":"RightToes", "dano":30.0,"empurra":1.4,"voo":true,"longe":3.2,"derruba":"luta/tombo"},
 "soco_alto":  {"clipe":"luta/soco_alto",  "ritmo":1.0,"contato":.40,"osso":"LeftMiddleProximal", "dano":9.0, "empurra":.18},
 "soco_corpo": {"clipe":"luta/soco_corpo", "ritmo":1.0,"contato":.50,"osso":"LeftMiddleProximal", "dano":11.0,"empurra":.22},
 "chute":      {"clipe":"luta/chute",      "ritmo":1.0,"contato":.60,"osso":"LeftToes",           "dano":20.0,"empurra":.80},
 "giratorio":  {"clipe":"luta/giratorio",  "ritmo":1.0,"contato":.45,"osso":"LeftToes",           "dano":24.0,"empurra":.80},
 # Fim de combo: um impacto cada (medidos quadro a quadro em 11/12).
 "cotovelada":      {"clipe":"luta/cotovelo",        "ritmo":1.05,"contato":.37,"osso":"LeftLowerArm", "dano":15.0,"empurra":.30},
 "cotovelada_alta": {"clipe":"luta/cotovelada_alta", "ritmo":1.05,"contato":.30,"osso":"LeftLowerArm", "dano":22.0,"empurra":.38},
 "gancho_traseiro": {"clipe":"luta/gancho_traseiro","ritmo":1.0,"contato":.70,"osso":"RightMiddleProximal","dano":20.0,"empurra":.30},
 "gancho_frontal":  {"clipe":"luta/gancho_frontal", "ritmo":1.0,"contato":.47,"osso":"LeftMiddleProximal", "dano":12.0,"empurra":.26},
 "upper_frontal":   {"clipe":"luta/upper_frontal",  "ritmo":1.0,"contato":.70,"osso":"LeftMiddleProximal", "dano":20.0,"empurra":.34},
 "cotovelo_passo":  {"clipe":"luta/cotovelo_passo", "ritmo":1.0,"contato":.67,"osso":"RightLowerArm",      "dano":22.0,"empurra":.36},
 "chute_reto_curto": {"clipe":"luta/chute_reto_curto","ritmo":1.0,"contato":.47,"osso":"RightToes",         "dano":16.0,"empurra":.55},
 "chute_arco":      {"clipe":"luta/chute_arco",      "ritmo":1.0,"contato":.50,"osso":"RightToes",         "dano":19.0,"empurra":.7},
 "chute_empurrao":  {"clipe":"luta/chute_empurrao",  "ritmo":1.0,"contato":.48,"osso":"RightToes",         "dano":18.0,"empurra":1.0},
 "gancho_esq_largo":{"clipe":"luta/gancho_esq_largo","ritmo":1.0,"contato":.52,"osso":"LeftMiddleProximal","dano":15.0,"empurra":.35},
 "direto_esq":      {"clipe":"luta/direto_esq",      "ritmo":1.0,"contato":.43,"osso":"LeftMiddleProximal","dano":10.0,"empurra":.22},
 "chute_360":       {"clipe":"luta/chute_360",      "ritmo":1.0,"contato":.83,"osso":"RightToes",       "dano":30.0,"empurra":1.1,"derruba":"luta/tombo"},
 "joelhada_muay":   {"clipe":"luta/joelhada_muay",  "ritmo":1.0,"contato":.60,"osso":"RightLowerLeg",   "dano":22.0,"empurra":.55},
 "haymaker":        {"clipe":"luta/haymaker",       "ritmo":1.0,"contato":.58,"osso":"RightMiddleProximal","dano":24.0,"empurra":.55},
 "gancho_corpo_forte":{"clipe":"luta/gancho_corpo_forte","ritmo":1.0,"contato":.60,"osso":"LeftMiddleProximal","dano":20.0,"empurra":.45},
 "joelho_voador":   {"clipe":"luta/joelho_voador",   "ritmo":1.05,"contato":.50,"osso":"RightLowerLeg","dano":32.0,"empurra":1.2,"voo":true,"longe":3.0,"derruba":"luta/tombo"}}

const CHUTES:=["chute_baixo","chute_frente","giratorio","pontape","chute","chute_cabeca","chute_alto","chute_redondo","chute_empurra","chute_costas"]      # corpo, cabeça, corpo

const COMBO:=["jab","direto_curto","gancho_cab","gancho_largo",
 "jab_curto","direto","figado","upper_d",
 "jab_medio","gancho_direita","soco_alto","cruzado_alto",
 "soco_corpo","gancho","upper_e","cruzado",
 "jab_longo","gancho_direita","jab_corpo_medio","direto_curto",
 "jab_cabeca_longo","direto","gancho_corpo","gancho","jab_corpo_longo","cruzado"]

const DELE:={
 "dele_a":{"clipe":"luta/dele_a","ritmo":.95,"contato":.63,"osso":"RightMiddleProximal"},
 "dele_b":{"clipe":"luta/dele_b","ritmo":.95,"contato":.65,"osso":"RightMiddleProximal"},
 "dele_c":{"clipe":"luta/dele_c","ritmo":.95,"contato":.60,"osso":"RightMiddleProximal"},
 "dele_e":{"clipe":"luta/dele_e","ritmo":.80,"contato":.33,"osso":"RightMiddleProximal"},
 # Possuído (pacote zumbi) e criatura (pacote criatura): instantes medidos quadro a quadro.
 "zumbi_soco":  {"clipe":"luta/zumbi__zombie_punching","ritmo":.90,"contato":.33,"osso":"LeftMiddleProximal"},
 "zumbi_soco2": {"clipe":"luta/zumbi__zombie_punching","ritmo":.90,"contato":.67,"osso":"RightMiddleProximal"},
 "patada":      {"clipe":"luta/criatura__mutant_punch","ritmo":.85,"contato":.27,"osso":"RightMiddleProximal"},
 "faca_a": {"clipe":"luta/faca_a","ritmo":.95,"contato":.60,"osso":"RightMiddleProximal","fura":true},
 "faca_b": {"clipe":"luta/faca_b","ritmo":.95,"contato":.63,"osso":"LeftMiddleProximal","fura":true},
 "faca_c": {"clipe":"luta/faca_c","ritmo":.95,"contato":.57,"osso":"RightMiddleProximal","fura":true},
 "garra":       {"clipe":"luta/criatura__mutant_swiping","ritmo":1.25,"contato":1.07,"osso":"RightMiddleProximal"}}

## Tipos de inimigo (F3 troca). cabeca = quanto aguenta na cabeça; forca = dano que ele tira;
## emenda = chance de dar dois golpes seguidos; foge = tenta correr quando está quase apagando.
const INIMIGOS:=[
 {"nome":"CULTISTA","parado":"luta/male_locomotion__idle","andando":"luta/male_locomotion__walking",
  "ataques":["dele_a","dele_b","dele_c","dele_e"],"cabeca":150.0,"forca":1.0,"emenda":.4,"foge":true,"entrada":""},
 {"nome":"POSSUÍDO","parado":"luta/zumbi__zombie_idle","andando":"luta/zumbi__walking",
  "ataques":["zumbi_soco","zumbi_soco2","dele_e"],"cabeca":190.0,"forca":.8,"emenda":.75,"foge":false,"entrada":"luta/zumbi__zombie_scratch_idle"},
 {"nome":"CRIATURA","parado":"luta/criatura__mutant_breathing_idle","andando":"luta/criatura__mutant_walking",
  "ataques":["patada","garra"],"cabeca":300.0,"forca":1.5,"emenda":.25,"foge":false,"entrada":"luta/criatura__mutant_roaring"},
 {"nome":"ARMADO","parado":"luta/male_locomotion__idle","andando":"luta/male_locomotion__walking",
  "ataques":["faca_a","faca_b","faca_c"],"cabeca":175.0,"forca":1.3,"emenda":.35,"foge":true,"entrada":"luta/mixamo3__getting_spit_in_face_and_drawing_weapon"}]

## queda → [distância mínima do Miguel, recuo extra] em metros
const NO_CHAO:={"luta/mixamo3__slip_and_fall_backwards":[0.0,.8],"luta/mixamo3__tripping_forward_while_walking":[0.0,.7],"luta/mixamo3__swing_to_crashing_into_a_wall":[0.0,.2],"luta/tombo_voo":[0.0,.7],"luta/tombo":[0.0,.55],"luta/nocaute":[1.85,0.0],"luta/r_getting_hit_and_flipping_backwards":[0.0,.9],"luta/r_knocked_down_to_stomach":[.6,.4]}

## Qual levantar combina com a queda: de costas, de bruços, ou o padrão.
const LEVANTES:={"luta/mixamo3__tripping_forward_while_walking":"luta/levantar_rapido","luta/mixamo3__swing_to_crashing_into_a_wall":"luta/levantar_rapido","luta/r_getting_hit_and_flipping_backwards":"luta/levantar_barriga","luta/r_knocked_down_to_stomach":"luta/levantar_rapido"}

## Partes do corpo que podem ser atingidas e a "grossura" de cada uma até a pele/roupa (m).
const ZONAS:={"Head":.11,"UpperChest":.15,"Spine":.15,"Hips":.16,"LeftUpperLeg":.12,"LeftLowerLeg":.09,"LeftFoot":.07}

## Reação certa para o golpe, lida da descrição de cada animação do Mixamo: parte do corpo atingida
## (cabeça, corpo, fígado/rim, perna), força (leve/média/pesada), tipo (reto, gancho, uppercut, chute),
## mão que bateu (esquerda/direita) e se pegou de frente ou pelas costas.
const RETOS:=["direto_esq","cruzado_alto","direto_curto","jab_corpo_longo","jab_cabeca_longo","jab_medio","jab_corpo_medio","jab_curto","jab","direto","cruzado","jab_longo","soco_alto","soco_corpo","dele_a"]

const UPPERS:=["upper_d","upper_e","upper_frontal","dele_c"]

## Defesa conforme a altura do golpe que vem: braços em cima (cabeça), no peito/barriga ou embaixo.
const DEFESAS:={"alta":["def_alta1","def_alta2","def_alta3"],"corpo":["def_corpo1","def_corpo2","def_corpo3","def_corpo4","def_corpo5"],"baixa":["def_baixa1","def_baixa2"]}

const ESQUIVAS:=["luta/esquiva","luta/esquiva_lado","luta/esquiva_atras"]

## Tempo de cada golpe conforme o peso (decidido pelo dano):
##   ativo   = s antes e depois do contato em que o golpe ainda pode acertar
##   cancela = s depois do contato em que o próximo golpe já pode sair
## Leve emenda rápido; pesado te prende mais, então errar um chute forte custa caro.
## Um golpe pode ter valor próprio: é só pôr "ativo" ou "cancela" na linha dele em SOCOS.
const TEMPOS:={
 "leve":  {"ativo":.07,"cancela":.12},
 "medio": {"ativo":.07,"cancela":.22},
 "pesado":{"ativo":.09,"cancela":.38}}

static func tempo(dano: float) -> Dictionary:
 return TEMPOS["leve" if dano<10.0 else ("medio" if dano<16.0 else "pesado")]

## A violência sobe com o combo. A cada nível: golpes mais brutos, mais rápidos e que arrancam mais.
##   de = golpes seguidos acertados para chegar no nível · dano e ritmo = multiplicadores
const NIVEIS:=[
 {"nome":"PORRADA","de":0,"dano":1.0,"ritmo":.95,
  "socos":["jab","direto_curto","jab_curto","direto","jab_medio","direto_esq"],
  "chutes":["chute_baixo","chute_frente","chute_reto_curto"]},
 {"nome":"SANGUE","de":2,"dano":1.0,"ritmo":1.08,
  "socos":["gancho_cab","gancho","figado","gancho_frontal","gancho_direita","gancho_corpo_forte","soco_corpo","cruzado","jab_cabeca_longo","direto","gancho_corpo","gancho_esq_largo"],
  "chutes":["pontape","chute","chute_empurra","chute_baixo","chute_empurrao"]},
 {"nome":"MASSACRE","de":4,"dano":1.0,"ritmo":1.22,
  "socos":["cotovelada","gancho_traseiro","haymaker","upper_frontal","upper_e","gancho_largo","cruzado_alto","joelhada_muay","upper_d","gancho_corpo_forte","soco_alto","gancho_direita"],
  "chutes":["giratorio","chute_redondo","chute_costas","chute_arco","chute_empurra"]},
 {"nome":"CARNIFICINA","de":7,"dano":1.0,"ritmo":1.38,
  "socos":["haymaker","upper_e","cotovelo_passo","upper_d","joelhada_muay","upper_frontal","cotovelada_alta","gancho_traseiro","gancho_corpo_forte"],
  "chutes":["chute_360","joelho_voador","chute_cabeca","chute_alto","chute_costas"]}]
## Violência não dá dano extra: dá VELOCIDADE (ritmo) e troca os golpes por outros mais pesados (cada um tem o seu dano).
## Prensado na parede: golpes curtos de corpo a corpo (os de longe passariam por dentro dela).
const COMBO_PAREDE:=["figado","gancho_corpo_forte","cotovelada","upper_d","cotovelada_alta","haymaker"]
const CHUTES_PAREDE:=["joelhada_muay","chute_empurrao"]
const COMBO_SOME:=4.5             # s sem acertar para o combo zerar
const COMBO_APANHOU:=3            # apanhar tira isto do combo (em vez de zerar)
