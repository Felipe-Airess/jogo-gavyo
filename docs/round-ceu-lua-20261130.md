# Round de céu e lua (30/11/2026) — proposta, ainda não aplicada

Pedido do Felipe (30/11): "uma das piores coisas é que o jogo não tem céu nem lua". Round próprio,
separado do round de texturas (`docs/round-texturas-20261130.md`).

## Como está hoje (lido no código)

- **Céu**: não existe. O fundo é cor chapada e a neblina cobre 85% dele (`fog_sky_affect=.85`,
  `escola_grade.gd`, depois de `_environment()`); à noite a neblina é azul-escura com densidade .05.
- **Lua**: a luz direcional existe, mas fica com energia 0 à noite (`_iluminacao_noite`), para não
  vazar para dentro. Não há lua visível no céu.
- **Luar**: falso — brilho azul pintado nos materiais de piso e telhado a céu aberto (`_luar()`) e
  uma OmniLight azul que acompanha o Miguel quando ele está fora (`_camadas_luar` em `game.gd`).
- Renderizador: Compatibility (Godot 4.5.1). Em 13/11 foi medido que ele **respeita**
  `light_cull_mask`: dá para religar a lua só na camada externa (`CAMADA_EXTERNA=1`).

## O que o round entrega

1. **Céu noturno**: degradê (horizonte mais claro e azulado, alto quase preto), estrelas,
   nuvens finas. Feito como shader de céu (sky shader), leve, sem textura grande.
2. **Lua visível**: disco com halo, na mesma direção da luz direcional (sombras batem com a lua).
3. **Luar de verdade**: luz direcional da lua ligada só na camada externa, com sombra. Sai o brilho
   pintado (`_luar`) e a luz que segue o Miguel, se a lua real cobrir o mesmo papel.
4. **Neblina ajustada** para o céu aparecer sem perder o clima: menos efeito sobre o céu, mesma
   densidade no chão.
5. **Abertura (dia)**: o céu claro da abertura usa o mesmo shader com outras cores.

## Riscos que o round precisa medir

- **Lua vazando para dentro**: conferir em salas, corredores cobertos, refeitório e caixa da escada
  (passeio de 26 fotos, de noite).
- **Luz assada** (`luz_assada.gd`) considera a lua apagada à noite; precisa ser revista ou reassada.
- **Desempenho**: sombra direcional custa no Compatibility; medir FPS antes e depois.
- **Filtro de 200 px**: estrelas finas somem na resolução baixa; o tamanho delas é pensado para isso.
- **Testes**: os que olham `lua.light_energy` ou o luar precisam ser atualizados, sem afrouxar o que medem.

## Verificação

- Passeio fixo de 26 fotos de noite, antes e depois, mais vistas para cima no pátio, na quadra e
  na entrada.
- Suíte completa; dizer o que ela não prova (medo, clima).
- "Pronto" só com captura do jogo.

## Respostas do Felipe (30/11)

- Lua do **tamanho real** (~0,5° no céu). Fase não dita: **cheia** (combina com o luar que clareia).
- Céu **meio nublado, mas estrelado**.
- Luar **frio**.
- **Clareia** o pátio de verdade.
- Sem referência extra.

## O que foi feito (30/11)

- **Céu**: `godot-3d/capitulo1/ceu_noite.gdshader` (shader de céu, sem textura): degradê frio,
  estrelas piscando (~1 pixel na tela baixa), nuvens andando devagar (cobertura .42) com borda
  prateada perto da lua, lua cheia do tamanho real (0,26° de raio) com halo. `dia` = manhã da
  abertura (`escola_grade.ceu_dia`, chamado por `abertura._dia`).
- **Neblina**: `fog_sky_affect` de .85 para .3 (o céu aparece; a neblina no chão continua).
- **Luar**: o brilho frio nos materiais a céu aberto ficou mais forte (`LUAR_BRILHO`, era
  .16/.20/.32, agora .20/.25/.38) e passou a valer também nas **paredes de fora** (antes só pisos
  e telhados). A luz azul que segue o Miguel a céu aberto continua (energia .85 → 1.0).
- **Cimento do kit** um pouco mais claro (.36 → .50): era escuro demais para o luar aparecer;
  o concreto de verdade vem no round de texturas.
- **Lua direcional de verdade: tentada e descartada.** Medido no passeio (vista 10, pixel do chão):
  com a lua de energia 1,0, 1,7 e 8,0 o chão do pátio ficou **idêntico**; com a lua vindo do leste
  o chão acendia, de oeste/sul não; sem sombra ficava preto; num teste mínimo isolado também
  saiu estranho. Não dá para confiar nela no Compatibility 4.5.1 deste projeto. A lua fica
  apagada à noite, como antes; a direção dela só posiciona o disco no céu.
- `luz_assada.gd`: "é noite" agora vem de `escola.dia` (antes: lua apagada).
- Paredes de fora do revestimento vão para a `CAMADA_EXTERNA` (antes ficavam na camada 1 sem
  querer, e todas as de dentro também).
- Passeio: vistas 27–29 olhando o céu; modos de diagnóstico `so:`, `ceu`, `semsombra`,
  `comsombra`, `lua_toda`, `lua8`, `luay:`, `luadecostas`, `cubo`, `semlampadas`.

Fotos: `docs/mapa-para-riscar/ceu-lua-20261130/antes/` e `depois/` (noite, filtro de 200 px ligado).

Limites: a vista 28 olha o teto da quadra (é coberta), não o céu. Desempenho não foi medido
(o shader de céu é leve, mas é um custo novo por pixel do céu). Fotos não provam clima nem medo.

## Perguntas para o Felipe (respondidas acima)

1. **Lua**: cheia, crescente ou minguante? Grande (dramática) ou do tamanho real?
2. **Céu**: limpo e estrelado, ou nublado com a lua aparecendo entre nuvens?
3. **Cor do luar**: azulado frio (como hoje) ou mais branco/prateado?
4. **Quanto o luar clareia** o pátio: dá para ver bem, ou continua escuro e a lua é mais clima?
5. Tem foto ou referência de noite que você goste (da escola ou de outro jogo/filme)?
