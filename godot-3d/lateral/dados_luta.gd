extends RefCounted
## Dados da luta: cada golpe é uma linha (clipe, instante do contato, membro, dano, empurrão).
## Para ajustar ou acrescentar golpe, mexa só aqui; a lógica fica em patio.gd.
## COMBO alterna mão esquerda e direita: é o que faz um soco emendar no outro.

## Agarrão = derrubada de verdade: os dois tocam o par de animações (atacante e vítima) do Mixamo juntos.
## dist = distância em que o par foi gravado; contato = instante da pegada (s).
const PARES:={
 "curta":{"a":"luta/derrubada_a","v":"luta/derrubada_v","dist":1.1,"contato":.95,"dano":22.0,"alcance":2.0,"fim":2.6,"soco":0.0,"pausas":[],"espera":0.0},
 "longa":{"a":"luta/derrubada_longa_a","v":"luta/derrubada_longa_v","dist":1.1,"contato":.95,"dano":15.0,"alcance":1.7,"fim":7.0,"soco":5.0,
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
 "upper_d":{"clipe":"luta/upper_d","ritmo":1.0,"contato":.70,"osso":"RightMiddleProximal","dano":16.0,"empurra":.35},
 "upper_e":{"clipe":"luta/upper_e","ritmo":1.0,"contato":.58,"osso":"LeftMiddleProximal","dano":15.0,"empurra":.35},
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
 "giratorio":  {"clipe":"luta/giratorio",  "ritmo":1.0,"contato":.45,"osso":"LeftToes",           "dano":24.0,"empurra":.80}}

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
 "dele_e":{"clipe":"luta/dele_e","ritmo":.80,"contato":.33,"osso":"RightMiddleProximal"}}

## queda → [distância mínima do Miguel, recuo extra] em metros
const NO_CHAO:={"luta/tombo_voo":[0.0,.7],"luta/tombo":[0.0,.55],"luta/nocaute":[1.85,0.0],"luta/r_getting_hit_and_flipping_backwards":[0.0,.9],"luta/r_knocked_down_to_stomach":[.6,.4]}

## Qual levantar combina com a queda: de costas, de bruços, ou o padrão.
const LEVANTES:={"luta/r_getting_hit_and_flipping_backwards":"luta/levantar_barriga","luta/r_knocked_down_to_stomach":"luta/levantar_brucos"}

## Partes do corpo que podem ser atingidas e a "grossura" de cada uma até a pele/roupa (m).
const ZONAS:={"Head":.11,"UpperChest":.15,"Spine":.15,"Hips":.16,"LeftUpperLeg":.12,"LeftLowerLeg":.09,"LeftFoot":.07}

## Reação certa para o golpe, lida da descrição de cada animação do Mixamo: parte do corpo atingida
## (cabeça, corpo, fígado/rim, perna), força (leve/média/pesada), tipo (reto, gancho, uppercut, chute),
## mão que bateu (esquerda/direita) e se pegou de frente ou pelas costas.
const RETOS:=["cruzado_alto","direto_curto","jab_corpo_longo","jab_cabeca_longo","jab_medio","jab_corpo_medio","jab_curto","jab","direto","cruzado","jab_longo","soco_alto","soco_corpo","dele_a"]

const UPPERS:=["upper_d","upper_e","dele_c"]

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
 {"nome":"PORRADA","de":0,"dano":.7,"ritmo":.92,
  "socos":["jab","direto_curto","jab_curto","direto","jab_medio","direto_curto"],
  "chutes":["chute_baixo","chute_frente"]},
 {"nome":"SANGUE","de":2,"dano":1.0,"ritmo":1.0,
  "socos":["gancho_cab","gancho","figado","gancho_direita","soco_corpo","cruzado","jab_cabeca_longo","direto","gancho_corpo","cruzado"],
  "chutes":["pontape","chute","chute_empurra","chute_baixo"]},
 {"nome":"MASSACRE","de":4,"dano":1.25,"ritmo":1.08,
  "socos":["upper_e","gancho_largo","jab_longo","cruzado_alto","soco_alto","upper_d","jab_corpo_longo","gancho_direita","jab_corpo_medio","gancho_largo"],
  "chutes":["giratorio","chute_redondo","chute"]},
 {"nome":"CARNIFICINA","de":7,"dano":1.75,"ritmo":1.12,
  "socos":["upper_e","upper_d","gancho_cab","gancho_largo","soco_alto","cruzado_alto"],
  "chutes":["chute_cabeca","chute_alto","chute_costas"]}]
const COMBO_SOME:=4.5             # s sem acertar para o combo zerar
const COMBO_APANHOU:=3            # apanhar tira isto do combo (em vez de zerar)
