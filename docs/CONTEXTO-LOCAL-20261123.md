# Contexto para o Claude local — capítulo "Edson" (23/11/2026)

Responda sempre em **português do Brasil**. Este é o ponto de partida: resume o
que mudou entre 22 e 23/11 e o que vale. Se algum documento antigo contradisser
este, **este vale**; confira no código.

## 0. Regras do Felipe (obrigatórias)

- **Não faça nada sem ele pedir.** Ele já interrompeu uma sessão por isso.
  Antes de mexer em engine, renderizador ou estrutura, pergunte.
- Seja **crítico**: aponte problemas e discorde quando tiver razão. Ele pediu
  isso de forma explícita.
- **Falas, mensagens e textos são dele.** Rascunho vai entre colchetes e
  marcado `[PROVISÓRIO]`. Não invente fala aprovada.
- Nada visual é "pronto" sem **captura real do jogo**. Render do Blender não
  vale como prova.
- Testes automáticos não medem medo nem ritmo. Diga o que eles **não** provam.
- Se não puder testar algo, diga. Nunca invente resultado.
- Não peça nem aceite **senha** dele no chat.
- Prefere trabalho em **entregas pequenas, verificáveis e reversíveis**, e
  que você pare para ele avaliar.

## 1. Situação do Felipe

- **Prazo:** apresentação **sexta, 27/11/2026**, na escola, para a turma. É um
  trabalho/piada interna, **não será publicado nem vendido** (por isso pode usar
  o nome real do Seu Edson). Basta uma "proposta" de **um capítulo** jogável.
- **Máquina:** **MacBook Pro 13" de meados de 2014, Intel, Iris 5100**, macOS
  até o Big Sur. Fraca para gráficos modernos.
- Inspiração principal: **Fears to Fathom** (episódio *Ironbark Lookout*):
  primeira pessoa, muito tempo de vida normal, pequenas coisas estranhas com
  explicação plausível, e uma ameaça humana e real no final com reviravolta.
- Tom: **terror psicológico**, sem monstro e sem "terror barato". O que ele quer
  que a pessoa sinta ao terminar: *"caramba, eu não esperava isso"*.
- O jogo antigo tinha cultistas e furtividade e "não dava vontade de jogar".
  **Cultistas saem de cena por enquanto.** Não planejar o capítulo 2.

## 2. A história (decidida com o Felipe)

Documento completo: `docs/PROPOSTA-CAPITULO1-20261122.md`. Resumo:

- **Miguel**, monitor de educação física, 3º ano, cochila na sala de materiais
  esportivos e acorda à noite. **Se trancou** de propósito: a turma (Alessandro
  etc.) queria entrar para fazer resenha e ele não quis. Abertura em flashback
  curto: o **Alessandro** esmurra a porta repetindo "o **Sandrão** (não Sandro)
  vai te pegar / é o Sandrão do mal". Miguel responde com piadas bestas e
  caricatas ("vacilou na casca do ovo"). A chave cai do bolso e some.
- Precisa: **chave → comer (cuscuz) → mijar → pegar a bolsa (o celular está
  nela) → avisar o pessoal → ir para casa.** Mensagens do **Sorriso** cobram o
  estágio que ele perdeu.
- **Seu Edson** (vigia, pessoa real da escola) **parece ir embora**: Miguel o vê
  pela janela da cozinha trancar o portão. Na verdade **nunca saiu**: trancou
  por dentro e ficou para receber os **ladrões** (2–3), que pulam o muro da
  quadra pelo lado de fora para parecer invasão externa.
- Banheiro: Miguel acha que vê alguém, é só uma **blusa** pendurada. O banheiro
  (colado na quadra) volta três vezes, cada vez pior.
- Antes da escada ele **hesita por medo do escuro**; quem olha para trás vê o
  **vulto do Edson** cruzar a luz e entrar no banheiro. Miguel acha que está
  vendo coisa e sobe.
- Em cima: bolsa e celular; **barulho** de gente pulando o muro. Na descida o
  homem sai do banheiro, some, e quando Miguel passa pela lateral da quadra ele
  está **bem do lado, de costas**, esperando os outros. Reconhece pela
  silhueta/voz: **é o Edson**. Agacha, foge. Se for visto: perseguição curta e
  **game over**.
- Em casa manda mensagem, **ninguém acredita**, e **não pode chamar a polícia**
  (estava na escola sem autorização, no dia em que faltou ao estágio). No dia
  seguinte, **jogável e leve**: a turma comenta o roubo ("pularam o muro") e o
  **Edson cumprimenta todo mundo no portão**. Miguel passa por ele. Fim.
- **Descartado:** ligar para o Edson (não faz sentido); portãozinho da quadra
  direto para a rua (não foi confirmado, o Felipe disse que no lugar real não
  dá para ver o corredor da escada). O mapa real é "mais ou menos como está
  desenhado".
- Eventos são **disparados pelo jogador** (chegar a um ponto), nunca por
  relógio.
- **Primeira pessoa**, com **terceira pessoa só em cenas curtas** (acordar,
  pegar a bolsa) para aproveitar o modelo do Miguel.
- **Vozes:** texto sempre na tela. O Felipe grava o Miguel; o Edson será
  dublado por um colega (Alessandro ou Luiz Henrique); o pessoal grava a
  própria fala improvisando. **Você produz um guia de gravação** (o que dizer
  em cada momento, intenção, duração), não um roteiro palavra por palavra.
- Visual-alvo (4 fotos dele): **uma cor dominante por cena** (fim de tarde
  rosado/enevoado; noite azul), **uma luz quente isolada contra o azul**,
  pontilhado/VHS, objetos comuns e vazios (copo, latas, cadeiras). O
  **refeitório** do mapa antigo pode ser aproveitado; o resto do mapa ele quer
  **refeito, lugar por lugar, com captura e revisão até ficar bom** (o mapa
  antigo era "um monte de quadrado").

## 3. Estado do código

Branch: **`claude/wonderful-bell-f9g7xj`** (tudo já no GitHub).

### 3.1 Versão Godot (funciona, em cinza)
- `godot-3d/edson/` — `main.gd`, `jogador.gd`, `hud.gd`, `roteiro.gd`.
  Capítulo inteiro jogável de ponta a ponta em cinza, validado por script.
- Usa a escola antiga em grade (`capitulo1/mapa/escola_grade.gd`) só como caixa
  provisória. Falas = marcações `[PROVISÓRIO]`.
- **Problema:** o projeto está configurado em **Forward+**, que **não abre no
  Mac Intel** (MoltenVK falha com `Subgroup emulation does not support
  operations other than Elect`; o driver Metal só existe em chip Apple). Só
  abre com `--rendering-method gl_compatibility`. Não foi trocado no projeto.
- `JOGAR-EDSON.command` (atalho do Mac, hoje com forward_plus).
- **Godot 4.5.1 não deve ser atualizado.**

### 3.2 Versão Unity (feita por outro chat/Codex, no Mac)
- Pasta **`unity-edson/`** (Unity **2022.3.62f3**, URP 14.0.12), commit
  `1a9a8a4`. Cenas `Escola.unity`, `Deposito.unity`, `RevisaoDeRig.unity`;
  scripts em `Assets/Edson/Runtime/` e `Editor/`; ferramentas em `tools/unity/`
  (Python/Blender e Godot exportando FBX). Ver `unity-edson/README.md` e
  `docs/ILUMINACAO-EDSON-UNITY.md`.
- Está dito que foi validado no Mac Intel com Metal. **Eu (Claude na nuvem) não
  consigo abrir o Unity**: a licença Personal só ativa por login no Unity Hub
  numa máquina com tela; não existe ativação manual nem por linha de comando
  para Personal.
- **Decisão pendente:** o Felipe estava avaliando migrar de Godot para Unity
  porque o Forward+ não roda no Mac dele. **Ele ainda não decidiu**. Opções:
  1. Godot em `gl_compatibility` (roda no Mac, estilo retrô disfarça a perda);
  2. Unity 2022.3 (Metal direto, mais efeitos, mas tudo em C# e testes só no
     Mac dele).
  Recomende com honestidade; o prazo é sexta.

## 4. O que falta (em ordem sugerida)

1. **Decidir a engine** (acima). Se Godot: trocar para `gl_compatibility` no
   `project.godot` e no `JOGAR-EDSON.command` e conferir as capturas.
2. **Modelar os lugares um por um**, na ordem do trajeto, capturando e criticando
   a cada um: sala de esportes → cozinha (refazer; a antiga era labirinto) →
   refeitório (reaproveitar) → banheiro da quadra → corredor e escada → sala do
   3º ano → lateral da quadra e muro → entrada e portão → escola de dia.
3. Cenas em **terceira pessoa** (acordar, pegar a bolsa): não existem ainda.
4. Edson e ladrões hoje são modelos de colegas/silhuetas provisórios.
5. **Textos do Felipe:** pensamentos do Miguel, mensagens do Sorriso, o que a
   turma fala do roubo, nome do capítulo (provisório: "Edson").
6. **Guia de gravação** de voz.
7. Luz de verdade (noite azul, luzes quentes isoladas), conforme as referências.

## 5. Lições técnicas aprendidas (para não repetir)

- Mac Intel Iris 5100: **sem Forward+ no Godot**; Metal no Godot 4.5.1 só em
  chip Apple.
- **`light_cull_mask` funciona no Compatibility 4.5.1** e luz mascarada não
  ocupa as 8 vagas por objeto (mas ocupa as 32 por quadro). Já há luz assada
  por vértice do trecho 1 (`capitulo1/mapa/luz_assada.gd`,
  `tools/luz_assada/assar.gd`).
- No Godot importado, o `fix_silhouette` girava a clavícula do Miguel e
  encolhia os ombros; foi corrigido com `fix_silhouette/filter` nos `.import`
  do Miguel. O clipe `Walk_ombro`/`Sprint_ombro` (clavícula atenuada) já está
  na biblioteca e é usado só no Miguel.
- A nuvem (Linux) **não tem GPU**: capturas do Godot saem com
  `xvfb-run` e `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json`
  (Vulkan por software) para Forward+.
- Testes antigos: `bash scripts/testar-capitulo1.sh` (36 suítes) e
  `bash scripts/testar-percurso.sh`. Valem para o **jogo antigo**; a cena nova
  em `godot-3d/edson/` ainda não tem suíte própria.
- Regras de cenário do Godot: colisão só em `BoxShape3D` camada 1; `.blend`
  **nunca** dentro de `godot-3d/` (o Godot trava na importação); editáveis em
  `arte/`.
- Blender disponível na nuvem é o 4.0 (apt); o Felipe tem o 4.5.

## 6. Para começar localmente

```bash
git fetch origin claude/wonderful-bell-f9g7xj
git checkout claude/wonderful-bell-f9g7xj
git pull
```

Leia nesta ordem: este arquivo → `docs/PROPOSTA-CAPITULO1-20261122.md` →
`unity-edson/README.md` → `docs/ILUMINACAO-EDSON-UNITY.md` → `CLAUDE.md`.
(`CLAUDE.md` e `AGENTS.md` falam do jogo antigo com cultistas: use só como
histórico.)

Primeira mensagem sugerida do Felipe para o Claude local:

> Leia `docs/CONTEXTO-LOCAL-20261123.md` e me diga, em poucas linhas, o que
> entendeu, o que está pronto e qual a decisão pendente. Não mexa em nada ainda.
