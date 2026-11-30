# Round de texturas (30/11/2026) — proposta, ainda não aplicada

Objetivo: cada lugar da escola com a textura da foto de referência, tudo no mesmo estilo.
Complementa `docs/mapa-definitivo-20261129.md` (seção Materiais). Mobília e telhados ficam fora.

## Por que hoje parece remendado

O mapa mistura **três estilos de material** ao mesmo tempo:

| Fonte | Onde está | Estilo |
|---|---|---|
| Texturas do Blender pelas fotos (`arte/texturas/escola-20261129/gerar_texturas.py`): azulejo, piso, verde, telha | só pátio de química, corredor da escada, caixa da escada e o azulejo das salas | 1024 px, relevo, aspereza, filtro suave |
| Texturas de 32 px feitas no código (`revestimento.gd`): reboco, verde e verde-escuro dos corredores, fachada, rodapé, madeira | paredes de todo o resto | pixelada (nearest), chapada, sem relevo |
| Cores do kit (`kit.gd`): cimento, azulejo do kit, quadra, teto, telhado, degrau | todos os pisos fora da área nova, todos os tetos e lajes | cor quase lisa com ruído |

Por isso o pátio de química ficou perto da foto e o resto não: lado a lado, os estilos não combinam.

## Regra do round

1. **Um estilo só**: tudo vira textura do Blender (mesmo script, mesma escala em metros, mesmo filtro).
   As texturas de 32 px do código e as cores do kit saem das superfícies visíveis.
2. Cada textura nova nasce de uma foto de referência citada, com prévia no Blender antes de entrar no jogo.
3. Verificação: passeio fixo de 26 fotos antes e depois, mais cada vista ao lado da foto real.
   "Pronto" só com captura do jogo.

## Inventário: superfície → hoje → deve ser

| Superfície | Hoje | Deve ser (foto) | Textura |
|---|---|---|---|
| Pátio aberto, corredor aberto (piso) | cimento do kit | concreto áspero (`patio-principal`, `patio-5/6`) | **nova: concreto_aspero** |
| Calçadas das varandas (piso, 1 degrau acima) | cimento do kit | concreto mais liso (`patio-varanda`) | **nova: concreto_liso** |
| Pátio de química (piso) | piso da foto | azulejo + canto de concreto áspero (`patio-quimica`) | azulejo (existe) + concreto_aspero |
| Andar de cima (piso) | azulejo do kit | azulejo (`escada-2andar`) | azulejo/piso (existe) |
| Salas de aula (piso) | azulejo do kit | ? | **pergunta 3** |
| Paredes dos corredores e fachadas das salas viradas para o pátio | verde 32 px + barrado verde-escuro 1 m | azulejo 1,5 m + verde | azulejo + verde (existem) |
| Paredes dentro das salas de aula | azulejo 1,6 m + reboco 32 px | azulejo + parede branca | **nova: reboco_branco** |
| Laboratórios, secretaria, coordenação etc. | reboco 32 px | parede branca | reboco_branco |
| Fachada da entrada | "fachada" 32 px | branca com faixa laranja e letreiro (`entrada-7/8`) | reboco_branco + faixa laranja; letreiro é peça à parte (etapa 6) |
| Fachadas a céu aberto (resto) | "fachada" 32 px | ? | **pergunta 4** |
| Rodapé cinza 12 cm | 32 px | nas fotos não aparece | sai (se você confirmar) |
| Tetos / lajes por baixo | cinza do kit | ? | **pergunta 2** |
| Quadra (piso) | "quadra" do kit | pintado verde/vermelho com linhas brancas (`quadra-2/3`, `quadra-coberta`) | **nova: quadra_pintada** (linhas em decalque) |
| Entrada: passarela | cimento | pintada de verde (`entrada-7/8`) | **nova: passarela_verde** |
| Entrada: areia dos carros, mato | cimento | areia / mato (`entrada-7/8`) | **novas: areia, mato** |
| Degraus da escada | piso da foto | azulejo (`escada-2andar`) | existe |
| Portas | cor do kit | verde-escuras, lisas, com batente | **nova: porta_verde** |
| Refeitório (paredes e piso) | módulo próprio | azulejo + verde dentro (`refeitorio-colunas`, `auditorio*`) | existentes; conferir piso |

Total: **8 texturas novas** (concreto áspero, concreto liso, reboco branco, quadra pintada, passarela verde, areia, mato, porta),
4 que já existem, e a troca de onde cada uma é aplicada.

## Ordem (uma entrega por passo, cada uma com fotos)

1. **Pisos externos**: concreto áspero e concreto liso (é o que mais aparece na tela).
2. **Paredes**: azulejo + verde nos corredores, branco nas salas e na fachada; tira o barrado verde-escuro e as texturas de 32 px.
3. **Tetos e lajes** (depois da resposta 2).
4. **Quadra e entrada**: quadra pintada, passarela, areia, mato.
5. **Portas.**
6. Passeio completo de 26 fotos e comparação com as fotos reais.

## Também apontado pelo Felipe (30/11)

- **Visual pixelado também está ruim — ver o filtro depois.** Vem de duas coisas:
  o jogo renderiza a 200 px de altura e amplia (`LOW_HEIGHT` em `game.gd`, filtro "film"),
  e as texturas de 32 px usam filtro nearest. As texturas saem neste round; a resolução do
  filtro é uma decisão à parte.
- **Não tem céu nem lua — uma das piores coisas.** Hoje o fundo é cor chapada com neblina, a lua
  direcional fica apagada à noite (`_iluminacao_noite` em `escola_grade.gd`, para não vazar para dentro)
  e o "luar" é só um brilho azul pintado nos pisos de fora mais uma luz que segue o Miguel.
  Falta: céu noturno (gradiente, nuvens, estrelas), a lua visível e o luar de verdade a céu
  aberto. O renderizador de compatibilidade respeita `light_cull_mask` (medido em 13/11), então
  dá para religar a lua só na camada externa.

## Respostas do Felipe (30/11)

1. Estilo único do Blender: sim (o pixelado também está ruim; o filtro de 200 px se vê depois).
2. **Teto**: corredores = **telhado à vista** (telha, como o pátio de química). Salas da região do
   pátio de química (**3 Informática, 2 Informática, 3 Contabilidade, 3 Enfermagem**) = **forro de PVC**
   branco em réguas (foto `docs/referencias/escola-fotos/forro-pvc-sala.png`). **Demais salas = forro branco** liso.
3. **Piso das salas**: **granilite** em todas, menos **2 Contabilidade e 2 Enfermagem = azulejo**.
4. Fachadas a céu aberto: **verde** (como os corredores).
5. Rodapé cinza (faixa escura de 12 cm no pé das paredes brancas): **sai** (Felipe, 30/11, depois de ver a captura).

## Perguntas (respondidas acima)

1. Confirma **um estilo só** (o das texturas do Blender, como no pátio de química)? Isso aposenta o visual pixelado de 32 px.
2. **Teto** dos corredores e das salas: laje de concreto aparente, forro branco ou outra coisa?
3. **Piso das salas de aula**: azulejo como o de cima, cerâmica, granilite?
4. **Fachadas a céu aberto** (fora a entrada): verde como os corredores ou outra cor?
5. O **rodapé cinza** sai?
