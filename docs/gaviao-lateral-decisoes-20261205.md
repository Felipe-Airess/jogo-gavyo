# Gavião de lado — decisões do Felipe (05/12/2026)

Entrevista (grill-me). Prevalece sobre direções anteriores onde divergir.

## Decidido
- Vista de lado, Godot, mesmo projeto.
- Escola 3D ao vivo com câmera de lado, tela em ~320×180; Miguel 3D pixelado ("rotoscopia estranha").
- Coração do jogo: luta, sem modo separado: explora e briga no mesmo mundo.
- Luta inspirada no sistema corpo a corpo de GTA VI, primeira versão só o núcleo:
  soco rápido, golpe forte, bloqueio, esquiva com contra-ataque, agarrão.
  (Fôlego, armas e desarme: fora por enquanto.)
- Inimigos: cultistas primeiro; qualquer pessoa depois. Um cultista brigando por vez.
- Perdeu: morte e volta ao checkpoint.
- Escola em faixas ligadas por portas e escadas.
- Jogáveis: Miguel e Felipe; a troca é pela história.
- Terror continua: observação, vultos, esconderijo, perseguidor que não se vence; a luta é arriscada.

## Ordem
1. Primeiro cenário: o pátio.
2. Aperfeiçoar o combate por completo antes de qualquer outra coisa.

Protótipo visual existente: `godot-3d/lateral/` (corredor provisório 2D; a escola 3D substitui o fundo).

## Refinamento do combate (Felipe, 04/12 no relógio do Mac)
"Não vamos sair da parte do combate enquanto eu não achar que tá bom."
- Golpes trocados pelos do Mixamo já em `arte/mixamo/` (biblioteca separada `godot-3d/lateral/luta.res`,
  gerada por `lateral/importar_luta.gd`; recorte e tempos no próprio arquivo).
- Ferramentas de análise: `lateral/filmar.tscn` (tira de quadros e medidas de cada golpe) e
  `lateral/galeria.tscn` (todos os clipes). Fotos em `docs/lateral-20261205/{antes,depois,clipes2}/`.
- O arremesso do agarrão virou um chute que empurra (o clipe antigo era de jogar bola).
- Corpo do Miguel torcido/com buracos nos golpes: os FBX antigos de arte/mixamo têm pose de descanso própria; o importador agora transporta posições das juntas (lateral/importar_luta.gd, transportar). Conferir com lateral/closeup.gd.

## Animações do Mixamo do Felipe (05/12)
- Originais na raiz do projeto; cópias organizadas em `godot-3d/lateral/anim/` (145 arquivos);
  `lateral/importar_luta.gd` gera `lateral/luta.res` (145 + recortes da luta, em `CORTES`).
- A luta usa tocador próprio (o AnimationTree do jogo 3D atrasava o golpe).
- Sincronia punho-alvo (pedido: "nada de somente acertar a hitbox"): cada golpe é calibrado no
  boneco (alcance, ângulo, altura); o corpo gira e se posiciona para o membro encostar na parte
  do alvo. O teste confere folga < 6 cm.
- Em uso: fighting_idle, quad_punch, cross_punch, hook_punch, jab_to_elbow_punch, kicking_4,
  uppercut_jab, receive_uppercut_to_the_face, dodging, taking_punch, receive_stomach_uppercut,
  sweep_fall_1, getting_up, strangling, being_strangled, knee_kick_lead, andar/correr/parado.
- Ainda sem uso: capoeira, injured, gestures, action adventure, flying_kick, shoulder_throw_victim,
  surprise/elbow uppercut combos, brutal_assassination, entre outros.

## Mais animações no combate (05/12)

Controles novos: `I` rajada de 4 socos (cada um sincronizado), `E` capoeira (alterna martelo, meia-lua,
pontera, bênção, armada), `W`+`J` cotovelada alta, `S`+`J` rasteira (derruba), correndo + `J` voadora
(derruba), `T` provocar. Segurar `J` agora alterna três chutes. Cultista ganhou um terceiro golpe e fica
tonto depois de 4 acertos seguidos. Abaixo de 35 de vida o Miguel para e anda machucado. Esquiva às vezes
usa o giro de capoeira. O corpo sobe ou desce até 9 cm para o punho pegar na altura certa.

Teste da luta: 40 verificações, todas passaram; folga punho/pé-alvo menor que 6 cm em todos os golpes.
Pontos fracos nas filmagens: cotovelada alta lê mal (braços juntos no peito); a queda do cultista é a mesma
para voadora e rasteira e o manto abre muito no ar.
Ficaram de fora: gestos sem função de luta, pulos e giros de locomoção e as demais capoeiras.

## Quedas do cultista (05/12)

Causa do manto virando asa: o pano é preso aos ossos das pernas, e a queda usada para tudo erguia uma
perna a 1,61 m com a outra no chão. Agora cada caso tem a sua queda, com as pernas aproximadas pelo
importador: voadora e arremesso desabam de costas (`tombo`), rasteira varre as pernas (`varrido`),
fim da vida ajoelha e cai de bruços (`nocaute`). O levantar mostra só a subida, e quem caiu de bruços
levanta de bruços, sem girar. O corpo desliza para longe do Miguel. O "tonto" da rodada anterior era
na verdade um desabamento; virou cambaleio em pé.

Teste da luta: 53 verificações, todas passaram (pés a no máximo 0,75 m um do outro nas três quedas).
Ainda: na rasteira o corpo sobe bastante no ar; a morte do Miguel segue com a queda antiga.

## Fluidez e botões (05/12)

Pedido do Felipe: Miguel ficava de lado do nada, socos difíceis (o combo virava chute), corpo girando e
flutuando ao dar ou levar golpe.

Causas medidas: cada animação virava o quadril para um lado (guarda 71°, parado 4°); o código inclinava
o boneco inteiro no impacto e o subia ou descia até 9 cm; o avanço das animações (até 1,1 m nos chutes)
estava travado, então o pé patinava; o andar mandava tocar a cada quadro e engolia a mistura; soco era
no soltar do `J`, e segurar virava chute.

Mudanças: um botão por golpe (`J` soco, `I` chute, `U` rajada, `O` cotovelada, `E` capoeira,
`C` rasteira, `V` voadora; `K`, `L`, `T` iguais; clique do meio chuta), com legenda na tela; golpes começam
e terminam no ângulo da postura; o corpo anda junto com o passo da animação; sem inclinação e sem subir
ou descer; recuo de pé limitado a 28 cm; andar com arrancada e freada, passo para trás próprio, de frente
para o cultista até 6 m; soco corta o aviso "!" do cultista.

Teste da luta: 58 verificações, todas passaram; giro do quadril no máximo 10° por quadro (antes 48°),
pé de apoio entre -1 e 6 cm no combo.

## Animações novas e combo agressivo (05/12)

Importados 89 FBX novos (soltos na raiz e nos pacotes de zumbi e criatura), copiados para
`lateral/anim/`; os repetidos foram ignorados. `luta.res` tem 289 clipes. Ferramenta de ficha por clipe:
`lateral/analisar.gd`.

No combate: jabs novos e cabeçada no combo de 8 golpes; chute giratório no `I`; `V` alterna voadora,
soco saltando e chute mortal; `F` garra (três acertos); `H` cabeçada. Correndo, `J` salta com soco e `I`
dá voadora. Com o cultista no chão, `J`/`I` socam no chão. Cultista ganhou um golpe de criatura; os dois
ganharam reações variadas a pancada; nova queda para trás nos saltos.

Testado e recusado: parado de zumbi e soco de zumbi no cultista (o manto estufa e abre).

Teste da luta: 76 verificações, todas passaram.

## Reações importadas: o que cada uma faz (05/12, proposta, ainda não aplicada)

Assistidas as 28 (imagens em `docs/lateral-20261205/hits/mapa-0..3.png`).

| Uso proposto | Clipes |
|---|---|
| soco alto leve | light_hit_to_head, medium_hit_to_head, medium_hit_to_head_1 |
| gancho, cotovelo | head_hit, head_hit_1, head_hit_3 |
| pancada forte na cabeça | big_hit_to_head, big_hit_to_head_2, head_hit_2 |
| soco no corpo | hit_to_body, hit_to_body_1, kidney_hit |
| pancada forte no corpo (dobra) | big_stomach_hit, big_kidney_hit, big_side_hit, big_hit_to_head_1 |
| cambaleia longe e se recupera (fim de combo) | hit_on_side_of_head, _2, hit_on_side_of_body, _1 |
| pego de costas | hit_on_back_of_head, hit_on_the_back |
| derruba e termina sentado | hit_to_head, hit_to_side_of_body, hit_to_the_legs, hit_on_legs |
| derruba de costas | shoulder_hit_and_fall, flying_back_death |

## Protótipo de queda com física (06/12)

Escolha do Felipe: queda mista (animação no impacto, física depois), primeiro só na voadora.
`lateral/boneco.gd`: juntas como pontos que caem, ossos de tamanho fixo, joelhos limitados (o manto é
preso nas pernas), coluna presa ao plano da luta. Sem o motor de ragdoll do Godot e sem mudar
configuração do projeto. Na voadora os dois vão ao chão; o Miguel levanta primeiro e `J` apertado
durante a queda emenda os socos no chão. `G` liga e desliga, para comparar com a queda antiga.

Teste da luta: 85 verificações, todas passaram (nada fura o chão, ossos esticam menos de 2 cm, quadril
anda no máximo 9 cm por quadro). Limites: os corpos não colidem um com o outro, o Miguel cai aos pés
dele e não por cima, e o corpo caído fica reto demais. FPS não medido.

## Limpeza e medida da travada (06/12)

Medido: com a máquina livre, 689 quadros batendo, mediana 16,7 ms, pior 20,2 ms, sem engasgo no impacto.
As travadas que medi antes (100 a 1400 ms) vinham de laços meus de captura de tela que ficaram rodando em
segundo plano (um por 6 horas) e sobrecarregaram o Mac; já encerrados e scripts corrigidos.

Removido por pedido do Felipe: congelamento no impacto (50 quadros congelados de propósito), clarão
branco, queda com física (`boneco.gd` apagado; cópia em `work/antes-reforma/`) e teclas extras. Ficam
`J` soco, `I` chute, `L` agarrar, `K` defesa. Faísca agora é um emissor só, criado e aquecido no começo.
Teste da luta: 76 verificações, todas passaram. Ferramenta de medida: `lateral/engasgo.gd`.

## Golpes inteiros, sem puxão (06/12)

Regras novas: animação inteira na velocidade original (só o tempo parado do começo é aparado), sem
empurrar o corpo no contato (o punho só conta se encostar: até 15 cm), próximo golpe sai na metade da
recuperação com passagem de 0,16 s. O alvo é a parte do corpo mais perto da mão naquele instante: com o
cultista dobrado a cabeça desce e o gancho acerta mais alto.

Altura: o cultista é bem mais alto que o Miguel (cabeça 1,82 m contra 1,45 m; quadril 1,07 contra 0,82).
O soco do Miguel só chega no peito; rosto só com ele dobrado ou com salto.

`J` combo: jab, direto, fígado (lead_jab_2), gancho, depois variações. `I` chute: giratório (corpo),
alto (cabeça), rasteira (perna, derruba). Reações por parte: cabeça, fígado (Spine), corpo. Teste: 63
verificações, todas passaram.

## Agarrão = derrubada em par (06/12)

Pedido do Felipe: o agarrão antigo era uma pegada e depois um chute colado, sem sentido. Foi apagado
(segurar, joelhadas, arremesso) e `L` agora toca o par de animações do Mixamo "Double Leg Takedown"
(atacante e vítima, 3,5 s) junto, com o avanço de cada um vindo da própria animação. Distância gravada
do par: 1,25 m (estimada na filmagem; o avanço do Miguel se ajusta à distância real, de 0,7 a 1,45 vez).
Dano 22 no instante da pegada; o cultista fica caído e `J` bate nele no chão antes de levantar.
Se ele está no meio do soco, o Miguel erra e fica exposto. Passo de costas usa `walking_backwards`.
Pares conferidos: brutal_assassination_1 (agressor) com brutal_assassination_2 (vítima), por trás;
strangling com being_strangled (17 s); shoulder_throw_victim sem o agressor (falta baixar). Os dois
primeiros ainda não estão ligados.

## Menos peso, sem capoeira, derrubada ajustada (06/12)

Capoeira: todos os golpes, a esquiva giratória e o pacote saíram do jogo e do import (arquivos mantidos).
Terceiro chute passou a ser `kicking_4` (corpo). Chutes: giratório, alto e corpo.

Agilidade: o próximo golpe sai 0,2 s depois do contato (antes metade da recuperação); o Miguel só anda
até o alvo se estiver bem longe (antes quase sempre); travas de reação a 60–70% do clipe.

Acerto: o golpe vale numa janela de ±0,07 s em volta do contato, assim que a mão chega a 5 cm da pele,
ou no ponto mais perto da janela se passar a até 15 cm. O quarto golpe do combo (gancho) errava por 18 cm
porque o cultista dobrava durante a animação.

Derrubada: medi as mãos contra as pernas em 24 combinações de distância; o melhor encaixe ficou a
0,19 m do eixo das pernas (a pele fica a uns 0,15), então o contato já está perto do possível. Distância
do par trocada para 1,1 m; o Miguel é liberado em 2,6 s em vez de 3,5 s. Falhas que sobram são do
próprio par: o cultista fica em pé de braços erguidos enquanto o Miguel mergulha, e o corpo do Miguel
atravessa o manto na pegada (sem colisão entre os dois).

## Derrubada com ground and pound opcional (06/12)

Pedido do Felipe: o par longo de derrubada já traz o ground and pound; parar quando o Miguel fica parado em
cima do cultista e deixar o soco opcional, com a vítima recebendo, bem encaixado.

`L` toca o par longo (Double Leg Takedown, 7,2 s) até o primeiro ponto de pouco movimento (2,97 s, já
montado) e para. Cada `J` avança as duas animações juntas até a próxima pausa (um soco, com a vítima
recebendo no mesmo trecho; 7 pausas medidas: 2,97 3,60 4,23 4,90 5,63 6,03 6,43 6,83). `L` de novo ou 4 s
sem apertar: o Miguel levanta com `crouch_to_stand` e o cultista levanta sozinho depois. Dano: 15 na
derrubada, 5 por soco. Encaixe: a distância de partida (0,8 a 1,6 m) é desfeita na caminhada até a
montaria; montado, os dois ficam a 0,34 m medidos em qualquer distância. Pernas da vítima juntadas a
50–65% nos clipes. Teste: só as cenas 6 e 19 (o teste agora aceita `cenas 6,19`).

Conhecido: com a vítima deitada o manto forma pontas (espinhos) perto dos pés; o aperto das pernas não
resolveu.

## Derrubada: manto, encaixe e soco (06/12, segunda rodada)

Respostas do Felipe: manto em pontas, posição dos corpos e soco que não acerta.

Manto: experimento zerando partes da vítima em tempo real: sem os braços as pontas somem; sem as pernas ou
o tronco, não. A causa são os braços jogados para cima, que esticam as mangas. Depois de 1,7 s os braços
dela vão à pose de repouso (em tempo real, `_bracos_ao_lado`); no import não funcionou, porque o repouso do
cultista é outro. Soco: antes só valia se a mão fosse detectada descendo perto do peito; agora cada J garante
um acerto por trecho (o ponto mais perto da mão). Posição: medidas de 7 distâncias gravadas; 1,1 m deixa as
mãos mais perto (0,23 m dos ossos do peito/cabeça); 1,3 m perdia os socos. Mantido 1,1.
Ainda: corpos não colidem entre si, então o Miguel ajoelha dentro do volume do manto.
