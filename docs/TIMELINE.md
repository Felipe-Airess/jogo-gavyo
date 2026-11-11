# Timeline — Gavião, capítulo 1 jogável

Definida com Felipe em 02/11/2026. Qualquer IA (Claude ou Codex) segue esta ordem,
**uma etapa por vez**. Ao fim de cada etapa: Felipe testa, e só então a próxima
começa. Ao pegar o trabalho, leia também `docs/TESTE-FELIPE-20261102.md` e
`docs/PASSAGEM-PARA-CLAUDE.md`. Marque o checklist ao concluir.

## Visão do capítulo (decisões de Felipe)

- **Meta:** capítulo 1 jogável do começo ao fim, de **20 a 30 minutos**, no **PC
  e no celular**. Sem prazo; Felipe tem bastante tempo por semana.
- **Medo:** perseguição, atmosfera, sustos e perturbação, os quatro.
- **Defesa:**
  - o **empurrão sai**;
  - sem item, o cultista **agarra** e começa um **minigame de escape em
    sequência** (botões/direções); falhar leva à morte;
  - há **um item escondido de uso único** que **finaliza** um cultista comum.
- **Perseguidor:** **nunca** pode ser finalizado; só fugir e se esconder.
  Aparece **só se o alerta se espalhar** (como hoje).
- **Quantidade:** 6 a 8 cultistas comuns e 1 perseguidor.
- **Morte:** cena **cruel e pesada** e depois o checkpoint.
- **Salvar:** checkpoints fixos e automáticos.
- **Nova abertura — decisão de Felipe, 02/11/2026:** substitui o início em que
  Miguel já acordava na salinha. De manhã, Miguel e Felipe saem de 3º Informática,
  descem a escada e se separam; Miguel atravessa o refeitório, deita na salinha
  e acorda à noite após um corte brusco no mesmo enquadramento. A luz diurna
  existe apenas nessa abertura, que deve ser pulável e não se repetir ao morrer.
- **Primeiro objetivo após acordar:** cozinha por fome; depois celular/bolsa,
  gravação do ritual e fuga. Primeiro cultista na cozinha com sequência
  cinematográfica e passagem jogável por timing entre coberturas. Vigilância
  cheia na cozinha mata e retoma o checkpoint anterior à cozinha; fora dela,
  dispara a caça. Checkpoints ao acordar e antes da cozinha.
- **Falas aprovadas na escada, sem alterações:**
  - Miguel: "Vou pra sala descansar."
  - Felipe: "Eu vou contigo."
  - Miguel: "Não, vai não, que tu é o porcão, gosta de ficar com o porcão não."
- **Objetivos:**
  - pegar a bolsa, gravar o ritual e fugir;
  - **notas do culto**;
  - **chave/acesso**, sem trancas arbitrárias, com propósito na história;
  - **item de finalizar**;
  - **pistas da ave**.
  O conteúdo (textos das notas, significado da ave) **Felipe escreve**. A IA só
  coloca no jogo e usa texto provisório marcado `[PROVISÓRIO]` até lá.
- **Visual dos inimigos:**
  - **cultistas comuns:** altos, "animais fingindo ser humanos", olhos fundos e
    escuros com pupila pequena; uns encapuzados, outros de cabelo comprido;
  - **perseguidores:** não escondem o rosto; pálidos, muito altos, cabelo
    longo, sorriso grande.
- **Cutscenes:** cinematográficas, com cortes de câmera e clima de filme. Falas
  de Miguel vêm de Felipe.
- **Trilha:** Felipe está criando e manda os arquivos.
- **Amigos:** Felipe também participa da nova abertura com seu modelo existente;
  Bola permanece no final. A decisão da abertura substitui a restrição anterior.
- **Proibido:** combate de luta (socos/combos), armas de fogo, gameplay do
  capítulo 2.
- **Trabalho:** Claude e Codex se revezam. Quem pega lê este arquivo e a
  passagem, e atualiza ao sair.

## Etapas

### Etapa 0 — Preparar
- [ ] Voltar ao Miguel original (`cp arte/miguel_animado.glb godot-3d/miguel_animado.glb`).
- [ ] Luz de contorno no Miguel, para ele aparecer no escuro.
- **Teste de Felipe:** o Miguel aparece bem?

### Etapa 1 — Medo

**Etapa jogável entregue para o teste de Felipe (02/11/2026).** Pressão e sete
patrulheiros na grade implementados. Morte e trilha definitivas continuam nas
pendências abaixo; os substitutos provisórios foram autorizados nas Partes 1/4.
- [x] Remover o empurrão.
- [x] Cultista vê → pausa 0,4 s → grita → corre a 3,0 m/s → cerca → agarra.
  Sem visão: último ponto visto, busca por 60 s, retorno lento ao posto.
- [x] Minigame de escape em sequência; falhar é morte. Implementado em 02/11/2026:
  WASD/setas e quatro botões de toque; morte temporária com tela preta de 1,5 s
  e retorno automático ao checkpoint. Cena de morte abaixo continua pendente.
- [ ] Cena de morte cruel e pesada, depois checkpoint.
- [x] Perseguição com pressão: passos novos por proximidade, respiração acelerada,
  tremor óptico leve e som de tensão [PROVISÓRIO]. Trilha final virá de Felipe.
- [x] Armários contra quem caça: só abre e retira Miguel quem viu a entrada.
  Memória individual por cultista; sem testemunha, ronda sem abrir.
- [x] Sete patrulheiros comuns nos postos 1–7 e perseguidor condicional no posto 8.
  Todos com caminho de até 10 m até armário; duas rotas continuam livres.
- **Teste de Felipe:** fugir dá desespero?

### Etapa 2 — Movimento
- [ ] Andar, correr e agachar sem travar: transições suaves, passo casado com
  a velocidade.
- [ ] Integrar o que falta do Mixamo (Felipe baixa): agachar, espiar, agarrar,
  ser agarrado, se soltar, procurar.
- **Teste de Felipe:** mover é gostoso?

### Etapa 3 — Enxergar
- [ ] Clarear a cena mantendo o filtro retrô.
- [ ] Resolução do filtro um pouco maior.
- [ ] Luzes guiando o caminho.
- **Teste de Felipe:** dá para jogar sem forçar a vista?

### Etapa 4 — Mapa e objetivos
- Revisão preparada em [REVISAO-MAPA.md](REVISAO-MAPA.md): plantas renderizadas,
  rota proposta e F9 de passeio em debug. Aguardando resposta de Felipe no próprio arquivo.
- [ ] Felipe aprova ou corrige a grade (`godot-3d/capitulo1/mapa/terreo.txt`).
- [x] Colocar quatro notas, chave/acesso, item opcional de finalizar e duas pistas
  da ave. Textos em `capitulo1/textos/objetivos.json`, todos `[PROVISÓRIO]`.
  Leitor PC/toque e registros no celular; checkpoints na chave e na bolsa.
  Entrega técnica de 03/11/2026 em [OBJETIVOS-ETAPA4.md](OBJETIVOS-ETAPA4.md).
  Abertura/cozinha do Prompt C continuam pendentes; isto não aprova o mapa.
- [ ] Ajustar a duração para 20 a 30 minutos. Medido em 03/11: percurso atual
  3 min 27 s; exploração estimada 9–13 min. Curto; sem conteúdo extra inventado.
- [ ] Decorar com as fotos (`docs/referencias/escola-fotos/`).
- **Teste de Felipe:** o caminho e os objetivos fazem sentido?

### Etapa 5 — Inimigos novos (visual)
- [x] modelos de Felipe integrados, aguardando teste (05/11/2026).
  Cultista de 2,00 m nos sete postos; perseguidor de 2,50 m continua condicional.
  QA dos originais e limitações em `../arte/modelos-definitivos/RESULTADO.md`.
- [ ] Cultistas comuns conforme a descrição acima.
- [ ] Perseguidor conforme a descrição acima.
- **Teste de Felipe:** dão medo?

### Etapa 6 — Cutscenes cinematográficas
- Nova direção registrada em 02/11/2026; implementação ainda pendente:
  - [x] Abertura diurna pulável com Miguel e o modelo existente do Felipe
    (`capitulo1/abertura.gd`, 05/11/2026, Claude). Falas exatas de Felipe.
  - [x] Cochilo, corte manhã/noite e entrega do controle com objetivo da cozinha.
  - [x] Primeiro cultista conforme storyboard, timing por coberturas no PC/toque
    (`capitulo1/cozinha.gd`). Erro de tempo enche a vigilância; cheia = morte direta.
  - [x] Vigilância no HUD (canto) e checkpoint na porta da cozinha.
  - [ ] Faltam sons da escola viva (vozes, sinal): Felipe manda. Hoje só silhuetas.
  - [ ] Cena de morte cruel: hoje é tela preta (provisório, como no agarrão).
  - **Aguardando teste de Felipe.**
- [ ] Abertura, primeiro cultista, perseguidor descobrindo o Miguel, final.
- [ ] Falas de Miguel enviadas por Felipe.
- **Teste de Felipe:** parecem filme?

### Etapa 7 — Trilha e som

SFX da Parte 3 integrados em 02/11/2026; tabela em `SONS-FELIPE-PARTE3.md`.
Trilha, respiração humana e canto definitivo não vieram nesse pacote.
- [ ] Integrar a trilha de Felipe.
- [ ] Mixagem de ambiente, sustos e tensão.

### Etapa 8 — Miguel
- [x] modelos de Felipe integrados, aguardando teste (05/11/2026).
  Miguel definitivo de 1,76 m, malha/textura/pesos preservados; galeria debug F10.
- [ ] Aprovação visual de Felipe do modelo definitivo; não remodelar o corpo.
  O original permanece arquivado e `arte/miguel_animado.glb` está intacto.

### Etapa 9 — Publicar
- [ ] Build web por PR para a `main` (pasta `capitulo1/`), testada no PC e no
  celular.

## Decisões de direção — 05/11/2026 (questionário com Felipe)

- **Iluminação:** luar frio (azulado pelas janelas e pátios, interiores mais
  escuros). O ritual mantém as **velas quentes**, uma ilha laranja perigosa de
  atravessar. Com a IA nova, luz expõe e sombra esconde.
- **Cozinha:** passa a ser **obrigatória** (o caminho da chave passa pelo
  primeiro cultista).
- **Duração (meta 20–30 min):** mais encontros roteirizados (**biblioteca** e
  **laboratório**; Claude propõe e Felipe aprova), puzzles de **distração**
  (jogar objeto, ligar algo para tirar o cultista do caminho) e **fuga longa
  roteirizada** do perseguidor até o portão (portas batendo, obstáculos).
- **Morte:** mostrar mais, cruel. **Felipe vai baixar as animações do Mixamo.**
- **Ordem:** luz → cozinha obrigatória → encontros (biblioteca/laboratório) → fuga.
- **Encontros aprovados (05/11):**
  - **Biblioteca — "O leitor":** um cultista anda devagar entre as estantes,
    lendo em voz baixa. Miguel atravessa usando a distração (jogar um livro ou
    objeto para um lado e passar pelo outro). Há uma nota do culto opcional na
    mesa.
  - **Laboratório — "Trancado por dentro":** Miguel entra para pegar a pista
    da ave; um cultista entra logo atrás e tranca a porta. Miguel se esconde
    sob a bancada ou no armário de jalecos e precisa ficar parado e agachado
    enquanto ele mexe nos frascos, cada vez mais perto (mover ou sair antes
    enche a vigilância). Ao sair, o cultista deixa a porta aberta.
- **Mais decisões (05/11, questionário 2):**
  - **Lanterna do celular:** sem bateria; **pisca e falha** em momentos de tensão.
  - **Perseguidor:** primeira aparição só observando, numa cutscene **logo depois
    da cozinha** (fim do corredor/pátio); depois volta como perseguidor.
  - **Ventilações:** novo recurso. **Atalho rastejando**: entra por uma grade,
    rasteja por um duto curto e sai em outra sala. São **totalmente seguras**.
  - **Dificuldade:** uma só, sem opção no menu.
  - **Final:** o mesmo roteiro, porém **mais cinematográfico** (Etapa 6).
  - **Celular:** **mensagens dos amigos** (Bola/Felipe) durante o capítulo,
    com textos de Felipe e `[PROVISÓRIO]` até lá.
  - **Sustos:** **jumpscare raro**, poucos e fortes, em momentos-chave.
  - **Vozes dos cultistas:** **murmúrios ininteligíveis** (cantos, sussurros).
  - **Plataforma:** **PC primeiro**; celular só precisa funcionar.
- **Mais decisões (05/11, questionário 3):**
  - **A ave:** mistério só visto (ritual e pistas); o significado fica para depois.
  - **HUD mínimo:** a vigilância só aparece com perigo; o objetivo, ao apertar uma tecla.
  - **Sem mapa.** A orientação vem da **luz guiando** o caminho principal e de
    **pensamentos do Miguel** quando o jogador fica perdido muito tempo (textos
    de Felipe; `[PROVISÓRIO]` até lá).
  - **Morte:** tudo reinicia no checkpoint, com todos os cultistas nos postos.
  - **Tela de título cinematográfica:** logo GAVIÃO, a escola à noite ao fundo e a trilha.
  - **Créditos:** depois, na publicação.
  - **Sem gancho** para o capítulo 2: termina na casa do Felipe.
- **Mais decisões (05/11, questionário 4):**
  - **Jumpscares (2):** ao abrir a caixa de materiais na salinha; e um rosto na
    grade ao sair da ventilação. Só susto: a ventilação continua segura.
  - **Medo do Miguel:** respiração (ofegante perto de inimigos, presa quando
    escondido), tremor leve de câmera quando a vigilância sobe, batimentos
    audíveis acelerando e lentidão breve depois de um susto.
  - **Parado ou escondido por muito tempo:** um cultista passa a rondar a área.
  - **Cutscenes médias (20–45 s)**, como a abertura atual.
- **Clima por área (06/11, questionário 5):**
  - **Pátio aberto e quadra:** neblina baixa com luar; silhuetas aparecem e somem nela.
  - **Corredores internos:** lâmpadas falhando (algumas piscam, outras queimadas,
    trechos de breu).
  - **Andar de cima:** respiro calmo, mais silencioso e escuro; alívio enganoso.
  - **Sinais do culto:** penas e restos pelo chão e trilhas de velas apagadas
    levando ao pátio de química.

### Iluminação de luar — feita em 06/11/2026 (Claude), aguardando teste de Felipe
- [x] Luar frio no pátio e na quadra: brilho azulado nos pisos e telhados a céu
  aberto, mais uma luz azul fraca que acompanha Miguel do lado de fora. O
  renderizador de compatibilidade ignora a máscara de luz, então uma lua
  direcional vazaria para dentro (medido: dobrava o brilho do andar de cima).
- [x] Interior mais escuro (ambiente 0,27), neblina azulada.
- [x] Lâmpadas: as do caminho principal ficam firmes (a luz guia); das 40, 9
  piscam e 12 estão queimadas.
- [x] Ritual com velas quentes; trilha de velas apagadas e penas até o pátio de química.
- [x] Lanterna pisca e falha quando a vigilância sobe ou há perseguição.
- [x] A IA conta o luar: a céu aberto Miguel aparece mais que num corredor escuro.
- Captura: [capturas/iluminacao-luar-20261106.jpg](capturas/iluminacao-luar-20261106.jpg).

### Cozinha obrigatória e o perseguidor observando — feito em 06/11/2026 (Claude)
- [x] A chave saiu do estoque e foi para o canto da cozinha; Miguel a pega na
  cena, ao chegar à última cobertura. Textos dizem "na cozinha" (`[PROVISÓRIO]`).
- [x] Ao sair, primeira aparição do perseguidor: parado ao longe no corredor,
  com contraluz fria, só observando (por cima do ombro → zoom → reação de
  Miguel), e some no corte. Cerca de 6 s.
- [x] Teste de percurso joga a cozinha; teste da abertura verifica a chave e a aparição.

### Ventilações — feito em 06/11/2026 (Claude), aguardando teste de Felipe
- [x] `capitulo1/ventilacao.gd`: grades na parede (35 cm do chão), uma em cada sala.
  - **Materiais de esportes ↔ Estoque da cozinha:** evita o refeitório vigiado.
  - **Laboratório Informática 2 ↔ Laboratório de hardware:** ala oeste.
- [x] Totalmente seguras: dentro do duto Miguel fica escondido e ninguém o vê.
- [x] Jumpscare na primeira saída no estoque: cultista visto de baixo, através
  da grade, com luz fria e grito; só susto, uma vez por sessão.
- [ ] Trocar o rastejar provisório pela animação "Crawling" quando Felipe mandar.
- Teste: `tests/capitulo1_ventilacao_test.gd` (12). Captura:
  [capturas/ventilacao-20261106.jpg](capturas/ventilacao-20261106.jpg).

### Biblioteca — "O leitor" — feito em 06/11/2026 (Claude), aguardando teste de Felipe
- [x] `capitulo1/biblioteca.gd`: 5 fileiras de estantes (1,9 m, com livros) e
  corredores no fundo e na frente; a área da porta fica livre.
- [x] O leitor é o 8º cultista comum: anda devagar (0,7 m/s) pelos corredores e
  para de 3 a 5,5 s para ler. Percepção, caça e agarrão são os de sempre.
- [x] Distração: dois livros na entrada para jogar ([T]). O barulho atrai o
  leitor sem alertá-lo. A regra antiga mandava todo arremesso depois do
  primeiro direto para a posição do Miguel; agora isso só acontece ao repetir
  o truque no mesmo lugar em menos de 20 s.
- [x] Recompensa: a pista da ave 1 foi para o fundo da biblioteca; a nota 3 continua lá.
- Murmúrios de leitura: hoje só um ruído leve; faltam os sons de voz (Felipe).
- Teste: `tests/capitulo1_biblioteca_test.gd` (8). Os testes que contavam 7
  cultistas agora contam os 7 dos postos mais o leitor.

### Laboratório — "Trancado por dentro" — feito em 06/11/2026 (Claude), aguardando teste de Felipe
- [x] `capitulo1/laboratorio.gd`, no **Laboratório de matemática** (ao lado da
  biblioteca, uma porta, uma bancada, sem posto). A pista da ave 2 foi para lá.
- [x] Pegar a pista → um cultista entra e **tranca a porta**. São 3 s para
  apertar [Espaço/toque] e se esconder atrás da bancada; sem isso, morte direta.
- [x] Escondido: tecla de movimento enche a vigilância; parado, só sobe um pouco
  quando ele está colado. Ele mexe nos frascos em 3 pontos, cada vez mais perto,
  e sai deixando a porta aberta. Vigilância cheia = morte direta → checkpoint.
- [x] Câmera baixa ao lado do Miguel: o cultista aparece por cima da bancada.
- Teste: `tests/capitulo1_laboratorio_test.gd` (11). Captura:
  [capturas/laboratorio-20261106.jpg](capturas/laboratorio-20261106.jpg).

### Fuga final roteirizada — feita em 06/11/2026 (Claude), aguardando teste de Felipe
- [x] `capitulo1/fuga.gd`. Com o vídeo gravado, o perseguidor **sempre** vem,
  com ou sem alerta (antes, só com alerta). Ele surge do ritual, atrás de
  Miguel, nunca no caminho do portão.
- [x] Pressão colada: fica ~4,5 m atrás de quem corre; quem para ou anda devagar
  por mais de 1,4 s é alcançado. Não é finalizável; esconder-se continua possível.
- [x] Eventos pela distância até o portão: 25% uma porta bate atrás · 50% as
  luzes perto estouram e apagam · 75% um carrinho tomba ao lado do caminho ·
  perto do portão, ele grita.
- Testes: `tests/capitulo1_fuga_test.gd` (8). O percurso corre na fuga e chega
  ao portão sem mortes. Testes que exigiam "vídeo sem alerta não cria
  perseguidor" foram atualizados para a decisão nova.

### Medo e atmosfera — feito em 06/11/2026 (Claude), aguardando teste de Felipe
- [x] `capitulo1/medo.gd`.
- [x] **Coração:** som próprio gerado por código (`assets/sons/gerados/coracao.wav`).
  Acelera de 60 para ~126 bpm e fica mais alto com a pressão, a vigilância, a
  fuga e os sustos. Soma-se à respiração, ao tremor e à tensão que já existiam.
- [x] **Lentidão depois de um susto:** 55% da velocidade por ~1,2 s (caixa,
  rosto na grade, perseguidor observando, grito da fuga).
- [x] **Jumpscare da caixa de materiais** na salinha: uma ave escura sai voando
  na cara do jogador, com grito agudo. Só susto, uma vez (amarra com o mistério da ave).
- [x] **Parado ou escondido por 45 s:** o cultista livre mais próximo vem rondar.
- [x] **Pensamentos do Miguel:** depois de 2,5 min sem avançar, uma dica do
  objetivo atual (cozinha → bolsa → ritual → portão), a cada 2 min no máximo.
  Textos `[PROVISÓRIO]` em `objetivos.json`, para Felipe escrever.
- Teste: `tests/capitulo1_medo_test.gd` (10).

### Celular e HUD mínimo — feito em 06/11/2026 (Claude), aguardando teste de Felipe
- [x] **Mensagens dos amigos** (`objetivos.gd::receber`): chegam ao pegar a
  bolsa (3 não lidas da tarde: Bola 14:12, Felipe 15:40, Bola 18:03), no
  checkpoint antes do ritual (Felipe) e ao salvar o vídeo (Bola). Aparecem como
  notificação "CELULAR ·" com vibração e ficam listadas no celular [N].
  Os textos são `[PROVISÓRIO] (mensagem … a definir por Felipe)`, sem falas inventadas.
- [x] **HUD mínimo:** o objetivo aparece por 6 s quando muda e depois só ao
  segurar [Tab]. O indicador de sombra/luz só aparece com cultista a menos de
  12 m. A vigilância já só aparecia com perigo.
- Teste: `tests/capitulo1_celular_test.gd` (10).

### Tela de título e final cinematográfico — feito em 06/11/2026 (Claude), aguardando teste de Felipe
- [x] **Título:** câmera passeando devagar sobre o pátio à noite, atrás de um
  painel translúcido; logo "G A V I Ã O" grande, subtítulo e comandos
  centralizados. Trilha provisória: o canto do culto baixo, até chegar a de Felipe.
- [x] **Final (19 s, sem falas):** rua, câmera baixa (Miguel fora, o
  perseguidor parado atrás da grade) → mão com "Enviando vídeo… %" → corte
  preto → casa por fora, aproximando → dentro, Bola no videogame e o celular
  acendendo na mesa → Felipe pega o celular, rosto iluminado → "CAPÍTULO 1 CONCLUÍDO".
- [ ] **Morte cruel:** aguarda as animações do Mixamo que Felipe vai mandar.
- Captura: [capturas/titulo-final-20261106.jpg](capturas/titulo-final-20261106.jpg).

### Publicação (preparo) — 06/11/2026 (Claude)
- [x] `CREDITOS.md` na raiz e tela de créditos no jogo ([K] no título e no
  final), com o texto da licença MIT do Godot e os avisos de terceiros
  (`Engine.get_license_text()`), Work Sans (OFL 1.1), Quaternius (CC0),
  Mixamo, e sons Kenney/artisticdude/TinyWorlds (CC0).
- [x] Exportação web sem as versões detalhadas dos personagens (o jogo usa as
  leves): pacote 71 → 64 MB. Conferido no Chromium: carrega, com textura.
- [ ] **Antes de publicar oficialmente:** confirmar a origem/licença de
  `respiracao.wav`, `culto.wav` e `grilos.wav` (provisórios, origem
  desconhecida) ou trocá-los pela trilha e pelos sons de Felipe.
- [ ] Publicar: merge do PR para a `main` (o workflow Godot Web exporta e publica).

### Correções da rodada de teste de Felipe — bloco 1 (rápidas) — 09/11/2026 (Claude)
Ordem aprovada por Felipe: rápidas → cozinha legível → medo/tela tremer →
caminho → parkour → animações → arte do mapa.
- [x] **Porta da abertura:** a sala da bolsa ficava trancada e a porta recusava
  abrir, então Miguel a atravessava. Agora a abertura destranca e abre; no corte
  para a noite a porta fecha e volta a trancar até a chave.
- [x] **Escada lenta:** o corpo era limitado à velocidade nativa do clipe
  (descia a ~0,3 m/s até correndo). Agora anda na velocidade normal; o ritmo
  dos clipes de escada fica limitado a 2,2× para as pernas não virarem borrão.
- [x] **Ventilação visível:** grade de 0,9 × 0,6 m a 45 cm do chão, 7 barras
  claras levemente emissivas e moldura (lê no escuro).
- [x] **Brilho:** ambiente noturno 0,46 (antes mais escuro), luar mais forte
  nos materiais externos e opção **Brilho** no título e na pausa ([-] [+],
  60–180%, salvo em `user://configuracao.cfg`).
- Teste novo: `tests/capitulo1_correcoes_test.gd` (8). Testes de escada passam a
  contar só os quadros em que Miguel ainda está nos degraus.
- Captura: [capturas/brilho-20261109.jpg](capturas/brilho-20261109.jpg).

### Bloco 2 — cozinha legível — 09/11/2026 (Claude)
Felipe: "tu literalmente não consegue ver se o cara tá olhando pra tu ou não".
- [x] **Lâmpada pendurada** sobre a mesa (fio, cúpula, bulbo aceso e luz quente):
  o cultista fica sempre iluminado.
- [x] **Cantarolar:** de costas, cortando na mesa, ele cantarola; para de
  cantar ~0,45 s antes de virar (o aviso). A cena de abertura já ensina a regra:
  ele cantarola cortando e se cala quando desconfia. Som sintetizado no projeto
  (`scripts/gerar-sons.py`, `gerados/cantarolar.wav`) [PROVISÓRIO].
- [x] **Giro rápido do corpo** (antes girava devagar e ficava ambíguo), com fases
  claras: olhando → vira de costas (0,3 s) → janela → aviso (0,45 s) → olhando.
  Um passo começado dentro da janela termina em paz durante o aviso.
- [x] **Indicador grande** no centro: ◉ OLHANDO (vermelho pulsando) ·
  ◌ DE COSTAS — AGORA (verde) · ◐ VAI VIRAR… (âmbar).
- Teste: +5 verificações em `tests/capitulo1_correcoes_test.gd` (13).
- Captura: [capturas/cozinha-legivel-20261109.jpg](capturas/cozinha-legivel-20261109.jpg).

### Bloco 3 — medo: tela tremer, visão turva, sustos — 09/11/2026 (Claude)
Felipe: "a tela tremer quando o Miguel tá muito tenso, a visão ficar meio
turva"; "os sustos não tão dando susto".
- [x] **Tensão suavizada** (0–1; sobe rápido, desce devagar) a partir da
  pressão, da vigilância, da fuga e dos sustos (`medo.gd`).
- [x] **Tremor:** contínuo e fino acima de ~35% de tensão (até 3,5 cm) e forte
  no susto (até 22 cm + rolagem da lente, ~0,8 s). Só desvio óptico: não move
  corpo, ossos nem colisão da câmera (`camera.gd`).
- [x] **Visão turva** (`retro.gdshader`): acima de 45% de tensão as bordas
  borram, a cor perde saturação, a aberração cresce e a vinheta aperta pulsando
  no ritmo do coração. O centro continua nítido para jogar.
- [x] **Susto** (`medo.susto()`): estalo alto sintetizado (`gerados/susto.wav`),
  flash branco curto, soco de FOV, tremor forte, lentidão e ambiente abafado
  logo depois. Usado na ave da caixa, no rosto da ventilação, na silhueta,
  quando o ritual nota Miguel, na fuga e no grito perto do portão.
- [x] **Silêncio antes:** a tampa da caixa agora range devagar (0,6 s) com o
  ambiente sumindo antes de a ave sair; no duto do susto o ambiente some no
  último 1,6 s antes do rosto.
- Testes: +4 em `capitulo1_correcoes_test.gd` (17); `capitulo1_medo_test.gd`
  ajustado (11); teto do tremor contínuo em `capitulo1_pressao_test.gd`
  passou de 4,5 mm para 3,5 cm, conforme o pedido.
- Captura (calmo · tenso · susto): [capturas/medo-visao-20261109.jpg](capturas/medo-visao-20261109.jpg).

### Bloco 4 — caminho claro — 09/11/2026 (Claude)
Felipe: "o caminho que tu tem que seguir não tá muito claro" → luz mais forte,
placas de saída acesas, marcador no Tab e pensamentos mais cedo.
- [x] Módulo novo `capitulo1/caminho.gd`: rota de cada etapa (salinha →
  cozinha → escada → pátio de química → portão) numa grade A* própria do
  térreo, que trata portas como passagem.
- [x] **Luz na rota:** lâmpadas do térreo a até 3,5 m da rota nunca ficam
  queimadas nem falhando e brilham 1,6× (alcance +15%). Hoje: 8 das 40.
- [x] **Placas verdes "SAÍDA"** acesas na rota do pátio de química ao portão
  (a fuga): uma ~2 m antes de cada curva, com seta para o lado da curva, e "↑"
  nas retas longas (10 placas). Só emissão, sem luz extra (desempenho).
- [x] **Marcador no [Tab]:** losango no próximo trecho da rota (~6 m à frente),
  com nome do objetivo e distância; fora da tela vira seta na borda. Mudando de
  andar, aponta primeiro a escada.
- [x] **Pensamentos mais cedo:** 1 min sem avançar (antes 2,5 min), repetindo a
  cada 75 s. Textos continuam [PROVISÓRIO] até Felipe escrever.
- Teste: +5 em `capitulo1_correcoes_test.gd` (22).
- Captura: [capturas/caminho-20261109.jpg](capturas/caminho-20261109.jpg).

### Bloco 5 — parkour — 09/11/2026 (Claude)
Felipe: "eu queria poder pular com o Miguel… não dá pra fazer parkour" →
parkour completo. Módulo novo `capitulo1/parkour.gd`, por detecção física
(raios e cápsula), sem marcação no mapa.
- [x] **[Espaço] contextual** (quando não há nada para interagir):
  - obstáculo de 45 cm a 1,45 m com espaço em cima → **subir** (`ClimbUp_1m`);
  - fino (até 75 cm), correndo, até 1,15 m → **pular por cima** e seguir correndo;
  - 1,45 a 2,2 m → **escalada alta** [PROVISÓRIO: mesmo clipe, mais lento, até
    a escalada do Mixamo];
  - parede mais alta → nada; espaço livre → **pulo** (~0,7 m; `Jump_Start` →
    `Jump_Land`), com um pouco de controle no ar.
- [x] **Correndo + [Ctrl] → deslizar** (~4 m, `Slide_Start`/`Slide`/`Slide_Exit`),
  passando sob vãos de 1 m; só levanta se couber em pé.
- [x] **Queda de mais de 2,2 m correndo → rolamento** (`Roll`).
- [x] **Pousos fazem barulho:** os cultistas ouvem como uma corrida, mesmo agachado.
- [x] Dica de contexto "[Espaço] Subir" / "[Espaço] Pular por cima" só quando
  há algo à frente. O agarrão, a morte e o checkpoint cancelam o parkour.
- [ ] O "pular por cima" com `NinjaJump_Start` fica quase ereto; trocar por
  um vault do Mixamo no bloco de animações.
- Teste novo: `tests/capitulo1_parkour_test.gd` (17), numa arena fora do mapa.

### Animações do Uthana no Miguel — 09/11/2026 (Claude)
Felipe gerou 12 animações por texto no Uthana com os prompts combinados.
- [x] Identificadas por silhueta e renomeadas (`assets/animacoes/uthana/`,
  `docs/capturas/uthana-identificacao-20261109.png`).
- [x] Convertidas do esqueleto UE5 Manny para o do Miguel (BoneMap + retarget
  do Godot, como Mixamo/Quaternius) e recortadas nos trechos úteis
  (`tools/adicionar_uthana.gd`). Capturas no Miguel:
  [1](capturas/uthana-miguel-1-20261109.jpg) · [2](capturas/uthana-miguel-2-20261109.jpg).
- [x] No jogo: vault e escalada alta (parkour), pouso pesado, reação ao susto,
  **cena de morte** (Miguel desaba por 1,5 s antes da tela preta de 1,5 s, no
  agarrão, na cozinha e no laboratório), encurralado na cozinha e no
  laboratório, rastejar na entrada e na saída da ventilação.
- [x] (09/11, ver "Portão com U_Portao") Portão: U_Portao precisa alinhar a pegada da mão com a grade (o
  percurso é medido pelo ClimbUp_1m). Espiar, armário, andar com medo e
  celular ainda sem uso.
- Testes ajustados ao novo tempo da morte (3 s até o checkpoint): fuga,
  cozinha, laboratório e áudio. Biblioteca falhou 1 vez em 4 (arremesso
  do livro, física), sem relação.

### Decisões de Felipe — rodada de perguntas, 09/11/2026
- Ligar as quatro animações restantes do Uthana: andar com medo (tensão alta),
  celular (gravando o ritual), espiar (fresta [F] e caixa da escada) e armário
  (escondido).
- Portão final: trocar pelo U_Portao, alinhando a mão na grade.
- Arte do mapa: tudo junto, por áreas (rota principal primeiro): móveis,
  texturas e detalhes.
- Morte: "mais cruel": plano próximo, som forte, tela tremendo e vermelho na
  tela antes do preto.
- Arte do mapa: low poly retrô (combina com o filtro e roda no celular);
  começar pela rota principal (salinha → corredor → cozinha → escada →
  3º Informática → pátio de química → portão).
- Morte: explícita (cultista atacando, sangue visível); classificação etária
  mais alta.
- Site: PR para a `main` só depois que Felipe aprovar no Mac.
- Ritmo: Felipe pede para não começar implementação até ele mandar; rodada
  de formulários primeiro. O portão com U_Portao ficou guardado num git stash.

### Decisões de Felipe — formulário 2, 09/11/2026
- Auditório: continua um espaço quadrado, como está, mas MAIOR (mais largo) e
  MAIS ALTO, com um sofá velho preto no meio.
- Som: misto. Trilha e vozes de Felipe; efeitos (passos, portas, impactos)
  Claude procura com licença CC0 e lista nos créditos.
- Mobile: só PC por enquanto.
- Opções do menu: volume (música/efeitos/vozes), sensibilidade do mouse,
  reduzir efeitos (tremor/visão turva) e legendas.
- Layout: menus e legendas hoje são "textos jogados"; precisam de arte de
  interface (painéis, hierarquia, tipografia).

### Decisões de Felipe — formulário 3, 09/11/2026
- Interface: tela de celular inspirada no do GTA 5 (só a ideia, arte própria),
  pixelada no estilo do jogo, com papel de parede de um empanado.
- "Auditório" na verdade é um PALCO no refeitório: um bloco de ~1,40 m de
  altura, comprido do refeitório até a parede, com uma escadinha atrás e um
  sofá velho preto no meio.
- Sofá: o jogador pode se sentar; ao sentar toca a música do Verity (mod de
  terror do Minecraft). Felipe: o jogo é só para jogar entre amigos, não será
  publicado comercialmente. Cuidado: o site (GitHub Pages) é público, então o
  arquivo da música fica fora do repositório público/exportação web, ou o
  site fica privado.
- Legendas: rosto do personagem ao lado do texto (estilo Hotline Miami),
  feito a partir das fotos de Felipe, Bola e Miguel que já estão no projeto,
  com o filtro do jogo.
- O celular estilo GTA é TUDO: menu inicial, pausa, mensagens, mapa e opções.

### Decisões de Felipe — formulário 4, 09/11/2026
- Apps do celular: Mensagens, Câmera/Galeria, Mapa (muda a decisão antiga
  "sem mapa": o mapa fica no celular) e Notas.
- Controle (Xbox/PlayStation) suportado além de teclado e mouse, com as dicas
  mostrando os botões certos.
- Salvar: menu para escolher capítulo/cena já jogada.
- Perseguidor na fuga: passos pesados (tremor leve), respiração/rosnado grave
  que cresce com a proximidade e música de perseguição só na fuga.

### Decisões de Felipe — formulário 5, 09/11/2026
- Mapa do celular: planta limpa pixelada vista de cima, salas nomeadas.
- Galeria: vídeo do ritual (assistir de novo), fotos das pistas encontradas e
  tirar fotos livres (o flash pode chamar atenção).
- Seleção de cena: só checkpoints já alcançados.
- Dificuldade: continua única.

### Decisões de Felipe — formulário 6, 09/11/2026
- Flash da câmera: atordoa o cultista por ~2 s (ferramenta de fuga), mas ele
  nota o Miguel.
- Refeitório: mesas compridas com bancos (além do palco e do sofá).
- Cultistas patrulhando: murmúrio/canto baixo (ajuda a localizar).
- Cultista vê o Miguel e começa a caçar: estínger musical (acorde de terror) e
  bordas da tela pulsando vermelho por um instante.

### Decisões de Felipe — formulário 7, 09/11/2026
- Flash: recarga de 20 s, uso ilimitado.
- Flash no perseguidor: ele cobre o rosto e atrasa ~1 s, depois continua.
- Itens: mantém a faca. O empanado como cura não foi marcado (confirmar se sai).
- Lanterna: como está (sem bateria, falha quando a tensão sobe).

### Decisões de Felipe — formulário 8, 09/11/2026
- Empanado: deixa de curar e vira colecionável; toda vez que Miguel pega um,
  toca uma cutscene curta dele dançando.
- Faca: os dois usos (escolha do jogador): finalizar um cultista comum pelas
  costas OU se soltar de um agarrão. Um uso por faca.
- Morte: golpe de faca/punhal ritual (explícito), e em seguida uma cutscene
  do Miguel sendo levado para o ritual + tela de GAME OVER.
- Animações novas da morte e da dança: Uthana de novo (Claude escreve os
  prompts do Miguel e do cultista; Felipe gera).

### Decisões de Felipe — formulário 9, 09/11/2026
- 5 empanados colecionáveis; uma dança só, que dá para pular com [Espaço].
- Achar os 5 desbloqueia algo (o quê: a definir).
- Cutscene "levado ao ritual" + GAME OVER em toda morte, pulável.

### Decisões de Felipe — formulário 10, 09/11/2026
- Os 5 empanados desbloqueiam o **modo cabeça grande** (zoeira).
- GAME OVER: a tela do celular do Miguel trinca e mostra GAME OVER, com
  [Tentar de novo].
- Conquistas (ex.: morreu 10 vezes, achou todos os empanados, sentou no sofá);
  a lista final a combinar.
- Celular: tela 2D subindo da borda (como no GTA 5), sem animação na mão.

### Decisões de Felipe — formulário 11, 09/11/2026
- Conquistas: todas as categorias — progresso (chave, bolsa, ritual, fuga),
  zoeira (sentou no sofá, dançou 5 vezes, morreu 10 vezes, pulou em 20 mesas),
  habilidade (sem ser visto, sem flash, sem morrer, abaixo de X min) e
  segredos (todos os empanados, pistas da ave, notas do culto).
- Aparecem como notificação no topo do celular + app "Conquistas".
- Modo cabeça grande: todos os personagens.
- Personagens: Miguel, Felipe e Bola (confirmado).

### Decisões de Felipe — formulário 12, 09/11/2026
- Pátio de química (ritual): círculo de velas, símbolo da ave no chão, altar
  (mesa de laboratório virada de altar) e neblina/luz vermelha só no pátio.
- A ave do culto é um gavião.
- Corredores: murais e cartazes, armários de aço, bebedouro e extintor,
  janelas com grade para o pátio.
- Salas de aula: arrumadas (carteiras em fileiras, lousa com matéria).

### Decisões de Felipe — formulário 13, 09/11/2026
- Cozinha: fogão industrial e panelas, freezer/geladeira, azulejo branco.
- 3º Informática: sala de aula normal (da turma do 3º ano de informática):
  azulejo branco até metade da altura da parede, parede branca acima, porta
  verde. **Todas as portas da escola são verdes.** Ar-condicionado e a bolsa
  do Miguel em destaque.
- Salinha onde Miguel acorda: materiais de esporte (bolas, cones, colchonetes).
- Rua (fora do portão): poste com luz amarela, carros estacionados, casas em
  volta.

### Decisões de Felipe — formulário 14, 09/11/2026
- Azulejo branco até meia parede: só nas salas de aula.
- Paredes brancas acima; piso cinza (granilite/cimento).
- Portas verde-escuro musgo (como já estão).
- Sem fotos novas: usar a planta e as descrições.

### Decisões de Felipe — formulário 15, 09/11/2026
- Corredores: paredes na maioria verdes.
- Teto cinza com lâmpadas comuns (não tubulares).
- Sem cobertura metálica: só lajes; pátios descobertos.
- Nenhum outro lugar especial além dos já descritos.

### Decisões de Felipe — formulário 16, 09/11/2026
- Mensagens do celular e pensamentos do Miguel: Claude propõe rascunhos
  marcados [PROVISÓRIO] e Felipe aprova ou reescreve (muda a regra antiga de
  só deixar espaço vazio; nada vira texto aprovado sem Felipe).
- Jeito do Miguel: gírias do Nordeste, pode falar palavrão, faz piada
  nervosa mesmo com medo.
- Vozes: serão gravadas por eles (Felipe, Bola e quem fizer o Miguel).

### Decisões de Felipe — formulário 17, 09/11/2026
- Vozes enviadas como áudio do WhatsApp/celular; Claude limpa ruído e
  normaliza volume.
- Claude prepara um roteiro completo de gravação: fala, quem diz, emoção e
  nome do arquivo.
- Sons do Miguel a gravar: respiração ofegante (substitui a provisória),
  grito de susto/morte, esforço (pular/escalar) e sussurros nervosos.
- Murmúrio/canto dos cultistas: gravado por eles (voz grave, em grupo).

### Decisões de Felipe — formulário 18, 09/11/2026
- Quando Felipe mandar começar: celular/menus primeiro.
- Entregas: tudo seguido (vários blocos e mostra no fim).
- Felipe consegue testar no Mac todo dia.

### Decisões de Felipe — formulário 19, 09/11/2026
- Tela inicial do celular: Mensagens, Mapa, Câmera/Galeria, Opções (o resto
  numa segunda página).
- Menu inicial: tela bloqueada (relógio, notificações do Bola) → desliza para
  desbloquear → apps (Jogar, Cenas, Opções, Créditos).
- Fundo do menu inicial: Miguel deitado na salinha, câmera por cima.
- Celular Android genérico (barra de status, bateria, sinal).

### Decisões de Felipe — formulário 20, 09/11/2026
- [Esc] abre o celular (a pausa vira o celular).
- O jogo só pausa no app Opções; nos outros apps o mundo continua.
- A tela acesa ilumina o rosto do Miguel, mas não afeta a percepção dos
  cultistas.
- Toque alto de mensagem num momento roteirizado (perigo: chama atenção).

### Decisões de Felipe — formulário 21, 09/11/2026
- Toque alto roteirizado: no laboratório, escondido atrás da bancada enquanto
  o cultista mexe nos frascos; a mensagem é do Bola.
- O jogador pode silenciar rápido (QTE curto, ~2 s); se falhar, é notado.
- [Esc] abre e fecha o celular; [Backspace] volta um app.

### Decisões de Felipe — formulário 22, 09/11/2026
- Final: mantém a estrutura, mas reforça o terror e a vida das cenas: Miguel
  mais ofegante e assustado; Felipe e Bola mais dinâmicos (reagem, se mexem,
  não ficam parados).
- Créditos no app Créditos do celular, com a dança do empanado ao lado.
- Duração alvo do capítulo 1: 30–40 min jogando normal.
- Sem gancho para o capítulo 2 (confirmado).

### Decisões de Felipe — formulário 23, 09/11/2026
- Para chegar a 30–40 min: mais objetivos no caminho e puzzles de escola.
- Sobrenatural: só sugestões (vultos, sons, a ave que parece observar),
  nunca confirmado.
- Depois de escapar de um agarrão, Miguel fica mancando (mais lento) ~30 s.

### Decisões de Felipe — formulário 24, 09/11/2026
- Puzzles: senha/cadeado (código numa lousa, caderno ou mural) e chave em
  partes (molho de chaves; cada chave abre uma área).
- Novo objetivo: a escada principal está bloqueada; Miguel precisa achar
  outro acesso ao andar de cima.
- Dicas: pensamentos do Miguel depois de ~1 min travado.
- Puzzles calmos (respiro entre os trechos tensos).

### Decisões de Felipe — formulário 25, 09/11/2026
- Escada principal bloqueada por um portão de grade trancado com cadeado.
- Outro acesso ao andar de cima: escalar por fora (parkour até uma janela).
- Molho de chaves em partes: espalhadas em 3 salas (ex.: secretaria, sala dos
  professores, coordenação — confirmar se existem no mapa).
- Senha do cadeado: rabiscada na lousa de uma sala, entre a matéria.

### Decisões de Felipe — formulário 26, 09/11/2026
- Grade com cadeado na escada = atalho de volta: Miguel sobe escalando por
  fora, acha a senha lá em cima e abre a grade para descer pela escada.
- Escalada por fora: lateral da cantina (telhado da cozinha/refeitório).
- As 3 chaves do molho são todas obrigatórias: a sala da bolsa tem 3
  fechaduras.
- A chave da cozinha continua separada (o que ela abre: a confirmar).

### Decisões de Felipe — formulário 27, 09/11/2026
- Chave da cozinha abre a porta dos fundos da cantina (acesso à escalada).
- Senha da grade: lousa da sala vizinha ao 3º Informática.
- As 3 chaves ficam no térreo.
- Nova sequência desenhada para aprovação: `docs/FLUXO-CAPITULO1.md`.

### Decisões de Felipe — formulário 28, 09/11/2026
- As 3 chaves: Secretaria, Coordenação e Sala dos professores (térreo).
  Todas calmas: só achar a chave na sala.
- Biblioteca e laboratório continuam opcionais (pistas da ave).
- Fluxograma (`docs/FLUXO-CAPITULO1.md`) ainda não revisado por Felipe.
- Felipe encerrou a rodada de perguntas aqui. Nada implementado; aguardar
  ordem para começar (prioridade: celular/menus).
- Entrada no andar de cima (Felipe): Miguel sobe no telhado pela lateral da
  cantina e dá um chute no telhado, quebrando e entrando (no lugar da janela).
- Ao quebrar o telhado, Miguel cai no corredor do andar de cima.
- O telhado quebrado não faz barulho.
- **Correção pedida (adendo de Felipe):** o primeiro cultista visto tem que
  ser o da cozinha, mas hoje, logo ao começar, há 2 ou mais cultistas na
  região do pátio. Até a cena da cozinha terminar, nenhum outro cultista pode
  aparecer no caminho da salinha até a cozinha (ativar/posicionar os postos do
  pátio só depois da cozinha).
- Fluxo novo do capítulo (`docs/FLUXO-CAPITULO1.md`) **aprovado** por Felipe.
- Pedido: arrumar a cena da cozinha com MAIS SUSPENSE e o cultista mais
  visível ("quase não dá pra ver o cultista").
- Cozinha (fazer DEPOIS do celular/menus):
  - suspense: entrada mais lenta (ouve o corte e o cantarolar antes de ver;
    câmera revela aos poucos), silêncio total antes de ele virar a cabeça
    devagar, "ele quase pega" (anda até perto da parede de Miguel, para,
    cheira o ar e volta) e closes rápidos no rosto encapuzado, na faca e no
    sangue da mesa;
  - visibilidade: luz mais forte e fria em cima, recortando a silhueta.
  - junto: cultistas do pátio só aparecem depois da cozinha.
- Ritual (Felipe: "passar sem ser notado é estranho"). Hoje: visão de 7,5 m,
  cone virado para o centro do círculo, ~8 s agachado para notar e só espalha
  alerta. Decidido (fazer quando Felipe mandar, ainda não):
  - **zona proibida:** entrar na luz das velas / perto do círculo = notado na
    hora; só dá para gravar de longe, da sombra da escada;
  - **notado = morte direta** (como na cozinha), volta ao checkpoint.

### Decisões de Felipe — IA e câmera, 09/11/2026
- IA dos cultistas/perseguidores está ruim: **travam** (presos em parede,
  porta, móvel, andam em círculo), são **injustos** (veem através de parede,
  acham o Miguel escondido, pegam do nada) e **parecem robôs** (linha reta,
  giro duro, patrulha previsível, sem reação).
- Ao perder o Miguel de vista: **procurar de verdade** (último lugar visto,
  olhar em volta, abrir armários perto, chamar outro).
- Câmera: balanço **forte** ao correr (sensação de fuga), leve andando, nada
  parado.
- Primeira pessoa (fuga): braços do Miguel balançando na parte de baixo da
  tela ao correr; a mão com o celular quando grava.
- **Nova ordem (Felipe):** começar pelo MAPA, porque as cutscenes dependem
  dele e terão de ser refeitas depois. Mapa = estrutura do fluxo novo (palco
  no refeitório, grade da escada, telhado da cantina quebrável, 3 salas das
  chaves) + arte low poly retrô pela rota principal. Depois: cutscenes,
  celular/menus, cozinha, ritual, IA, câmera, animações.

### Arte do mapa — fase A (cores e revestimento) — 09/11/2026 (Claude)
- [x] Ambiente com liberação de `kenney.nl` e `quaternius.com`; baixados os
  pacotes Kenney (CC0): Furniture Kit, City Kit Suburban e Car Kit
  (`godot-3d/capitulo1/assets/kenney/`, com as licenças).
- [x] Prompts do Tripo para os móveis brasileiros: `docs/PROMPTS-TRIPO-MOVEIS.md`.
- [x] Cores do kit: reboco branco, piso granilite cinza, teto cinza (camada
  própria embaixo de pisos e telhados), batentes verde-musgo; sem a grade de
  1 m do protótipo; texturas com filtro nearest (retrô).
- [x] Revestimento por ambiente (`capitulo1/mapa/revestimento.gd`), mesclado
  por região: salas de aula com azulejo branco até 1,6 m; cozinha, estoque e
  banheiros com azulejo inteiro; corredores e áreas cobertas em verde com
  barrado escuro; demais salas em reboco branco; fachadas em concreto claro.
- Captura (luz neutra em cima, noite real embaixo):
  [capturas/arte-fase-a-20261109.jpg](capturas/arte-fase-a-20261109.jpg).

### Arte do mapa — fases B e C (móveis, palco, rua) — 09/11/2026 (Claude)
- [x] `capitulo1/mapa/mobilia.gd`: modelos Kenney normalizados para medidas
  reais e recoloridos numa paleta escura de escola antiga (madeira marrom,
  metal cinza, assento azul-marinho); visual mesclado por região e material.
  - salas de aula: lousa verde com moldura na parede sem porta, mesa do
    professor e fileiras de carteiras viradas para a lousa;
  - cozinha: geladeira, armários, fogões e pia na parede oposta à porta;
  - secretaria, coordenação, planejamento: mesas com monitor e cadeira, estantes;
  - sala dos professores: mesa grande com cadeiras; salinha e estoque: caixas e banco.
  - Nada perto de portas, esconderijos, itens de objetivo (linha de visão),
    ventilação, caixa da ave, postos dos cultistas e o caminho de cada posto
    até o esconderijo.
- [x] **Palco do refeitório** (Felipe): bloco de 1,40 m, 13 × 3 m mais a faixa
  de trás, com escadinha atrás (degraus + rampa de colisão) e 2 m livres até a
  porta da salinha; **sofá velho preto** no meio. Sentar + música: a fazer.
- [x] **Rua** além do portão 1: 2 postes com luz amarela, carros estacionados
  e casas Kenney atrás do muro do fundo (aparecem por cima).
- [ ] Carteira, lousa, armário de aço, mesa de refeitório etc. definitivos:
  modelos do Tripo (`docs/PROMPTS-TRIPO-MOVEIS.md`).
- Capturas: [móveis (luz neutra)](capturas/arte-fase-b-moveis-20261109.jpg) ·
  [rua e palco (noite)](capturas/arte-fase-c-rua-palco-20261109.jpg).

### Direção do terror — 09/11/2026
Felipe trouxe um texto sobre terror psicológico (Silent Hill 2, Amnesia, SOMA,
Visage) e decidiu: observação como mecânica central; observadores só observam
e somem; só 2–3 caçadores de verdade; primeiros minutos sem cultista visível.
Tudo em `docs/DIRECAO-TERROR.md` (a implementar quando Felipe mandar).

### Plano de trabalho atualizado — 09/11/2026 (após a direção do terror)
1. **Mapa** (em andamento): cores e revestimento ✓, móveis ✓, palco e rua ✓;
   falta o pátio do ritual (velas, gavião no chão, altar, neblina vermelha).
2. **Fluxo novo + estrutura**: 3 chaves (secretaria, coordenação, professores),
   grade com cadeado na escada, telhado da cantina quebrável, senha na lousa.
3. **Terror por observação** (substitui "IA dos cultistas" e "cultistas do
   pátio só depois da cozinha"): até a cozinha nenhum cultista visível, só
   anomalias; observadores que só observam e somem; só 2–3 caçadores, com IA
   melhor (não travar, não ser injusto, procurar de verdade); sons que mentem
   às vezes; salinha que deixa de ser segura; perseguidor só no ritual e fuga.
4. **Cutscenes refeitas no mapa novo**: abertura, cozinha com mais suspense
   (luz fria, silêncio antes de virar, "quase pega", closes), final mais vivo.
5. **Celular e menus** (estilo GTA pixelado, empanado de fundo, apps, game
   over trincado, opções, legendas com rosto).
6. **Ritual**: zona proibida e morte direta.
7. **Câmera** (balanço ao correr, braços em primeira pessoa).
8. **Animações e extras**: portão (U_Portao), 4 animações restantes, morte com
   punhal e cutscene, empanados com dança, sofá com música, conquistas,
   controle, seleção de cena, flash da câmera.
- **Prioridade mudou (Felipe, 09/11):** celular e menus AGORA, para gerar um
  **APK Android** com HUD de toque e testar no celular. (Antes: "só PC por
  enquanto".) Ferramentas: modelos de exportação Android do Godot 4.5.1,
  apksigner/zipalign (apt) e JDK 21 da máquina.

### Celular e menus — 09/11/2026 (Claude)
- [x] APK Android de teste gerado (`scripts/exportar-apk.sh`, `docs/APK-ANDROID.md`).
- [x] `capitulo1/celular.gd`: celular do Miguel como menu de tudo, desenhado
  em baixa resolução (pixelado) com fontes pixel CC0 do Kenney (Mini/Pixel) e
  papel de parede de empanado gerado por código.
  - Título: Miguel deitado na salinha (câmera por cima), logo "GAVIÃO" e o
    celular: tela bloqueada (23:47, notificações do Bola [PROVISÓRIO]) →
    Enter/toque → Jogar, Cenas (do começo / último checkpoint), Opções, Créditos.
  - Jogo: [Esc] abre/fecha; [Backspace] volta; apps Mensagens, Mapa (planta
    pixelada com Miguel e objetivo), Galeria (vídeo do ritual), Notas
    (objetivo, notas e pistas), Opções, Sair. Só Opções pausa o jogo.
  - Opções: brilho, volume geral, música/ambiente, efeitos, vozes,
    sensibilidade do mouse, inverter Y, reduzir efeitos (tremor/visão turva) e
    tamanho da legenda; salvas em `user://configuracao.cfg`.
  - GAME OVER: celular trincado por cima da tela preta, [Tentar de novo].
  - Toque: o botão "CEL" abre o celular; toques na tela dele navegam,
    deslizar para cima destrava.
- Captura: [capturas/celular-20261109.jpg](capturas/celular-20261109.jpg).
- [x] **APK pelo GitHub:** workflow `.github/workflows/godot-apk.yml` gera o
  APK a cada push na branch e publica na Release **"APK de teste (Android)"**
  (`gaviao-teste.apk`). Chave de teste fixa (`tools/android/teste.keystore`):
  cada versão atualiza por cima da anterior.
- [x] **Câmera no toque** (Felipe: "toda bugada" na versão web): o giro era por
  pixel (hipersensível em tela de alta densidade, aos saltos); agora é
  proporcional à largura da tela (arrastar a tela inteira = meia volta),
  suavizado, ignora saltos absurdos e respeita a sensibilidade do app Opções.
  Teste `capitulo1_toque_test.gd` (11) atualizado e incluído na suíte local.

### Pátio do ritual + fluxo novo — 09/11/2026 (outro agente no Mac; conferido na nuvem)
- [x] Pátio do ritual (`capitulo1/mapa/patio_ritual.gd`, `patio_neblina.gdshader`):
  gavião no chão, círculo de velas, altar, neblina/luz vermelha só no pátio.
- [x] Fluxo novo (`docs/FLUXO-CAPITULO1.md`): chave da cozinha abre os fundos;
  3 chaves (Secretaria, Coordenação, Sala dos professores); sala da bolsa com
  3 fechaduras; escalada pela cantina, chute no telhado e queda no corredor de
  cima; senha na lousa da sala vizinha; grade com cadeado na escada (atalho de
  volta); pensamentos-dica [PROVISÓRIO].
- Testes novos: `capitulo1_patio_test`, `capitulo1_fluxo_test`,
  `capitulo1_fluxo_chaves_test`; percurso automático refeito pelo fluxo novo.
- Conferência na nuvem: 26 suítes sem falha e percurso 21/21.

### Terror por observação — 09/11/2026 (Claude)
- [x] `capitulo1/observacao.gd` (Diretor, ritmo em dente de serra):
  - até a cozinha, nenhum cultista no mapa; só anomalias: passos que
    acompanham Miguel e param quando ele para, uma porta que ele deixou aberta
    se fecha fora da vista, um relance de silhueta ao longe;
  - depois da cozinha, só 3 caçadores (postos 1 — avistamento —, 5 e 6, perto
    das chaves e da cozinha) + o leitor da biblioteca;
  - os outros postos e pontos ao longo das rotas viram lugares de
    OBSERVADOR: aparece fora da tela, de onde vê Miguel, fica parado olhando e
    some quando sai da tela depois de visto (alívio de 40–85 s entre
    aparições). Nunca ataca nem reage;
  - passos sem dono e rangidos de vez em quando; honesto: os grilos somem
    quando um caçador está perto;
  - salinha: depois da bolsa, vela acesa e pena de gavião na caixa.
- Modo QA (testes antigos) mantém o mapa de sempre; teste novo
  `capitulo1_observacao_test.gd` (14) liga o Diretor.
- [ ] IA dos caçadores (não travar, não ser injusto, procurar de verdade):
  próxima etapa.

### IA dos caçadores — 09/11/2026 (Claude)
Felipe: "travam, são injustos, parecem robôs"; ao perder Miguel: "procurar de verdade".
- [x] **Não travar:** sem avançar 12 cm em 1 s, desvia de lado; três vezes
  seguidas, desiste daquele destino. O "caminho direto" agora confere a
  largura do corpo (linhas laterais ±0,3 m), não só uma linha fina.
- [x] **Justo:** só testemunha o armário quem já caçava, estava bem
  desconfiado ou estava a menos de 5 m olhando; o distante e distraído não
  "adivinha" mais. Reação notar → gritar de 0,4 s para 0,9 s.
- [x] **Patrulha viva:** pontos livres perto do posto com pausas olhando em
  volta (sem espaço: sentinela parada), em vez de ir e voltar 1,7 m.
- [x] **Procurar de verdade:** ao perder Miguel, chama o caçador mais próximo
  para o último ponto; confere o armário mais perto: se Miguel está dentro sem
  ter sido visto, para na porta escutando 2,5 s e só acha se ele se mexer;
  vazio, abre e fecha.
- Teste novo `capitulo1_ia_test.gd` (6); `capitulo1_caca_test.gd` lê o tempo
  de reação do código.

### Cozinha com mais suspense — 09/11/2026 (Claude)
- [x] Cena nova (12 s): ouvir antes de ver (close em Miguel no batente, só o
  corte e o cantarolar) → revelação lenta por cima do ombro → closes rápidos
  (faca e sangue na mesa, rosto encapuzado) → silêncio (corte, cantarolar e
  ambiente param) → ele vira a cabeça devagar em contra-plongée → vem verificar.
- [x] Luz fria por cima recortando a silhueta (além da lâmpada quente) e
  sangue na mesa.
- [x] Minigame: aviso antes de virar mais longo (0,8 s) e em silêncio, cabeça
  virando devagar; uma vez, a partir da 3ª parede, ele "quase pega": anda até
  ~1,6 m da parede de Miguel, para farejando ~2,5 s e volta.
- Testes da abertura/cozinha (23) e correções (22) passando.

### Zona proibida do ritual — 09/11/2026 (Claude)
- [x] Chegar a menos de 4 m do centro do ritual (círculo de velas ~2 m + luz
  delas 2,65 m + margem), fora da sombra da escada e antes de gravar: o
  encapuzado interrompe o canto e aponta → susto → morte direta (cena de
  morte + GAME OVER) e volta ao checkpoint. Fora da zona, continua a
  percepção gradual. Gravar com segurança só da sombra da escada (espiar, 8 m).
- Teste `capitulo1_zona_ritual_test.gd` (4).
- Ajuste da IA: cultista que já caçava e reencontra Miguel parte direto, sem a
  pausa de surpresa de 0,9 s (só quem ainda não sabia "nota").

### Câmera e braços — 09/11/2026 (Claude)
- [x] Balanço da câmera no ritmo dos passos: nada parado, leve andando
  (~2,4 cm), forte correndo (~6,7 cm) com leve rolagem; "reduzir efeitos"
  atenua. Só desvio óptico.
- [x] ~~Braços de caixa~~ trocados pelo modelo de Miguel (Felipe: "use o
  modelo do miguel"): uma segunda cópia do modelo aprovado acompanha a câmera
  só com braços e mãos (malha derivada em memória, o arquivo não muda) e toca
  os clipes reais — Sprint/Walk pela velocidade na fuga, U_Celular ao gravar,
  com o celular preso ao osso da mão direita. Ombros ancorados logo acima da
  lente para os antebraços entrarem pelos cantos de baixo no balanço da
  corrida. Nenhum osso escrito; só leitura de ombros/mão. Captura:
  [capturas/miguel-primeira-pessoa-20261109.jpg](capturas/miguel-primeira-pessoa-20261109.jpg).
- [x] `begin()` fecha o celular do título (segurança).
- Teste `capitulo1_camera_test.gd` (7). Captura:
  [capturas/bracos-primeira-pessoa-20261109.jpg](capturas/bracos-primeira-pessoa-20261109.jpg).

### Abertura e final refeitos no mapa novo — 09/11/2026 (Claude)
- [x] Abertura: cada plano escolhe a primeira posição de câmera com a vista
  livre (sem parede, móvel, palco ou cabeça do outro ator na frente; raio nos
  dois sentidos para não nascer dentro da parede), fixada por plano.
- [x] O palco novo ocupava o caminho reto do refeitório: Miguel agora segue a
  rota livre do mapa (A*) nos últimos ~8 m até a salinha; vultos ao fundo, na
  faixa de cimento ao sul do palco.
- [x] De dia a grade da escada está aberta (eles descem por ela); fecha no
  corte para a noite. Dicas do fluxo (ex.: senha da grade) não aparecem mais
  durante cenas.
- [x] Miguel acorda visto do lado leste da salinha (o armário tapava o plano).
- [x] Final: Miguel tira o celular (U_Celular) e o plano por cima do ombro
  mostra o envio; casa de Felipe com janela acesa e poste na rua; no quarto,
  Bola no videogame e **Felipe deitado na rede** (decisão antiga de Felipe);
  o celular vibra no peito dele, ele se senta e o rosto acende com a tela.
- Captura: [capturas/abertura-final-mapa-novo-20261109.jpg](capturas/abertura-final-mapa-novo-20261109.jpg).
- 30 suítes sem falha; percurso 21/21.

### Portão com U_Portao — 09/11/2026 (Claude)
- [x] A escalada do portão usa a animação do Uthana (U_Portao) em vez do
  ClimbUp genérico. O quadro da pegada (mão esquerda mais alta no primeiro
  segundo) vira o evento "contact" e é alinhado com o topo da grade.
- [x] A marquise cobria as células do portão (laje a 3,3 m, grade a 2,35 m):
  Miguel atravessava a laje. Agora o vão do portão fica sem laje e Miguel
  sobe rente à grade, passa por cima e cai do lado de fora (2,6 s).
- Testes: animação 70/70 (mão toca a grade no evento); `capitulo1_test`
  espera o fim do clipe novo; 30 suítes; percurso 21/21.

### Corpo com medo (Uthana) — 09/11/2026 (Claude)
- [x] Tensão alta (> 0,5; desliga < 0,3): parado vira U_Armario (tremendo) e
  andar vira U_AndarMedo (curvado), a 65% da velocidade; correr não muda.
- U_Espiar segue sem uso: ao espiar pela porta ou dentro do armário a câmera
  fica no lugar dos olhos e o corpo não aparece.
- Teste `capitulo1_medo_test.gd` (+5).

### Empanados e modo cabeça grande — 10/11/2026 (Claude)
- [x] 5 empanados colecionáveis (4 sobre blocos + a caixa de materiais com o
  alicate); não curam mais ([E] comer saiu). HUD "EMPANADO n/5".
- [x] A cada um, Miguel dança ~4 s com câmera girando (procura ângulo livre,
  não filma por janela); [Espaço]/toque pula. Dança [PROVISÓRIO]: clipe
  "Dance" até a do Uthana (`docs/PROMPTS-UTHANA-DANCA-MORTE.md`).
- [x] Os 5 liberam o **modo cabeça grande** (todos os personagens, inclusive
  os que entram depois), ligável no app Opções e salvo entre partidas. Feito
  só nas poses de ligação do skin (cópia em memória), a partir da junta do
  pescoço; nenhuma pose de osso escrita.
- Prompts do Uthana para a dança e a morte com punhal (Miguel e cultista).
- Teste `capitulo1_empanados_test.gd` (15). 31 suítes; percurso 21/21.
- Captura: [capturas/empanados-cabeca-grande-20261110.jpg](capturas/empanados-cabeca-grande-20261110.jpg).

### Sofá com música — 10/11/2026 (Claude)
- [x] [Espaço] perto do sofá do palco: Miguel senta (Sitting_Idle), de frente
  para o refeitório, e toca a música de Felipe (MATRIX,
  `capitulo1/musica/sofa.mp3`, lida do disco, em loop, no bus de música).
  [Espaço] ou andar levanta e para a música. Cultistas continuam agindo.
- Faixa versionada só depois que o repositório ficou privado; fora da web.
- Teste `capitulo1_sofa_test.gd` (8).

### Conquistas — 10/11/2026 (Claude)
- [x] `capitulo1/conquistas.gd`: 14 conquistas nas 4 categorias combinadas
  (nomes e textos [PROVISÓRIO] até Felipe escrever):
  - progresso: primeira chave, bolsa, gravar o ritual, pular o portão;
  - zoeira: sentar no sofá, dançar 5 vezes, morrer 10 vezes, pular 20 obstáculos;
  - habilidade: fugir sem nenhum cultista gritar, sem morrer, em menos de 20 min;
  - segredo (aparecem como "???"): 5 empanados, 2 pistas da ave, 4 notas.
- [x] Notificação no topo da tela (estilo celular, desce e sobe) e app
  "Conquistas" no celular (menu e jogo). Salvas entre partidas em
  `user://configuracao.cfg` (contadores de mortes, danças e pulos também).
- "Sem flash" entra junto com o flash da câmera.
- Teste `capitulo1_conquistas_test.gd` (13).

### Blender na nuvem e primeiros modelos — 10/11/2026 (Claude)
- Blender 4.0.2 instalado na máquina da nuvem (apt; some ao fim da sessão).
  Scripts em `tools/blender/` (modelar → renderizar 4 vistas → exportar .glb).
- [x] Armário-esconderijo (corpo + porta na mesma dobradiça; colisão e lógica
  iguais), carteira em conjunto (mesa + cadeira de tubo) e quadro branco de
  pincel (salas e a lousa da senha, em pincel azul).
- Felipe tem modelos prontos dessas coisas: trocar quando ele mandar. Foco
  agora: level design.
- Testes rodados: capitulo1 (37), caça (34), fluxo (31), nível (15). Suíte
  completa não rodada depois desta troca.

### Mapa revisado por Felipe — 10/11/2026
Felipe redesenhou o mapa (imagem enviada no chat); aplicado em `terreo.txt`:
- [x] Pátio grande do sul ("Área de saída") removido; sobra o corredor coberto
  até o portão 1. Ponto "saida" movido para esse corredor.
- [x] Jardim do refeitório maior (o anel de relevo e colunas virou jardim).
- [x] Faixa ao lado da sala (colunas 47–51): vazio em cima e a sala estendida
  até a linha 15. Com isso a **rota norte até o ritual foi fechada**; só existe
  a do sul. Quina da sala fechada (passava gente na diagonal).
- [x] Parede nova no corredor ao lado da cozinha (coluna 76, linhas 40–43).
- Portas mantidas como estavam (sumiram só no desenho).
- Armário que estava na faixa foi para (45,12); posto 8 para (44,15), com
  esconderijo a ~3 m.
- Consequências: chave da secretaria → coordenação passa de 27 para 61 m
  (contorna o jardim); fuga ritual → portão de 103 para 121 m.
- Mapa da rota: [capturas/rota-principal-mapa-novo-20261110.png](capturas/rota-principal-mapa-novo-20261110.png).

## 2026-11-10 — Morte nova (punhalada + arrastado)
- `capitulo1/morte.gd`: o cultista que pegou o Miguel (ou um temporário) crava o punhal (U_CultistaPunhal / U_MortePunhal em velocidade natural, 1,75 s), corte seco para o preto, Miguel arrastado rumo ao ritual (U_CultistaArrasta / U_Arrastado, 2,8 s), depois GAME OVER. Total `MORTE_CENA` 4,8 s; Espaço/Enter/toque pula.
- O clipe U_MortePunhal da Uthana ajoelha e depois levanta: por isso o corte vem logo após ele cair sentado.
- O painel "MIGUEL MORREU" e a legenda do agarrão ficam escondidos durante a cena.
- Captura: `docs/capturas/morte-punhal-20261110.png`.

## 2026-11-10 — Cadeado da grade com 4 rodas
- `capitulo1/cadeado_ui.gd` substitui o teclado numérico: cadeado desenhado com haste, quatro rodas que giram animadas, roda escolhida em âmbar, tremor ao errar.
- PC: ←→ escolhem a roda, ↑↓ giram, números escrevem e avançam, Backspace volta, Enter testa, Esc fecha. Toque/mouse: ▲▼ em cada roda (alvos 64×48), ABRIR e FECHAR.
- Senha e abertura continuam em `fluxo.gd` (`digitar`). Captura: `docs/capturas/cadeado-rodas-20261110.png`.

## 2026-11-11 — Olho da cozinha + diagnóstico da morte
- HUD da cozinha: olho desenhado (aberto/vermelho olhando, semicerrado virando, fechado/verde de costas) com arco de vigilância em volta. Ainda sem captura de tela revisada.
- Medição da morte por punhalada (mãos do cultista × peito do Miguel, quadro a quadro, clipes inteiros): U_CultistaPunhal ergue as duas mãos acima da cabeça (0,9–2,0 s) e baixa rente ao próprio corpo; as mãos nunca passam de 0,57 m à frente dele. Com os corpos a 0,40 m, a mão fica no mínimo a 0,36 m do peito: não há contato possível. U_MortePunhal: Miguel desaba de 1,9 s a 3,2 s. Conclusão: o clipe do cultista não é uma punhalada para a frente; ajustar distância/tempo não resolve.

## 2026-11-11 — Punhalada refeita com a regra dos dois corpos
- Felipe: "vê se tá anatômico, comparar os dois corpos". Método da skill `game-dev-combat-animation`: medir antes de olhar, quadro a quadro, nos dois esqueletos.
- Clipe do cultista: `tools/blender/punhalada.py` refaz no Blender só a descida dos braços de `15_cultista_punhal.fbx` (original preservado) → `15b_cultista_punhal_editado.fbx`. IK de dois ossos analítico (os ossos do FBX são tocos e o IK do Blender mirava errado); influência 0→1 em f55–f63, segura até f78, devolve ao clipe até f98. Cotovelos a 28° no golpe (regra 10–152°, ≥20° no meio do golpe).
- Bugs achados medindo:
  - o clipe do Miguel rodava em velocidade dobrada na morte (`_process` e `_escape_tick` avançavam a animação), e ao terminar cedo ele voltava a ficar de pé ("guarda");
  - o punhal saía 1,95× maior (escala do rig do cultista);
  - o cultista desta cena não tinha punhal.
- Regra dos dois corpos em `morte.gd` (`_sem_atravessar`): cabeça e tronco do Miguel nunca entram no manto (raio de 0,32 m); se o clipe o curva para a frente, o ator recua (nenhum osso escrito).
- Medido no jogo real: a ponta do punhal chega a 1 cm do tronco aos 2,18 s; a cabeça e o tronco ficam a no mínimo 0,32 m do eixo do cultista. A lâmina mira a base da nuca (Miguel está curvado no golpe).
- Câmera do golpe: 3/4 por cima do ombro do Miguel (1,85–2,45 s). Cena total de 6,05 s; continua pulável.
- Captura: `docs/capturas/morte-punhal-20261111.png`.

## 2026-11-11 — Punhalada, segunda passada (anatomia e interação dos dois corpos)
- Pedido do Felipe: corrigir no Blender pensando em anatomia e na interação dos dois corpos, usando as skills. Usadas: `game-dev-combat-animation` (padrão escrito antes das chaves, medir antes de olhar, regras de braço, duas câmeras) e `blender-character-workflow` (contrato de pose, contato e alcance).
- Padrão escrito em `docs/PADRAO-ANIMACAO-MORTE.md`; as regras marcadas **teste** ficam em `tests/capitulo1_morte_test.gd` (11 verificações; entrou na suíte).
- Leitura do clipe do Miguel (Uthana) no Blender:
  - mãos na barriga em 0,45 s, tronco dobrado até 58° em 1,7 s, ajoelha em 1,9–2,3 s e cai de bruços em 3,2 s;
  - ou seja, é a reação a uma facada de frente;
  - a passada anterior (punhal na nuca com ele já curvado) contrariava o clipe.
- Cultista (`tools/blender/punhalada.py`, reescrito):
  - o tronco flexiona 22° começando 5 quadros antes da descida dos braços (cadeia cinética);
  - as duas mãos descem juntas no cabo, do alto ao contato em 0,1 s no jogo;
  - empurra 2 cm, depois o tronco estende e ele puxa o punhal de volta ao próprio peito, respirando (sem pose morta);
  - cotovelos de 13° a 119°, 33° no golpe.
- Sincronia (`morte.gd`):
  - Miguel parado em pé até o golpe;
  - a reação dele começa no contato (2,13 s);
  - o cultista recua 45 cm enquanto Miguel dobra;
  - o corte para o preto só vem com Miguel no chão;
  - distância de 0,62 m, escolhida para Miguel não deslizar (0,000 m medido).
- Medido: ponta da lâmina a 2,7 cm do osso do peito no contato; cabeça e tronco a no mínimo 0,326 m do eixo do cultista.
- Achado de medição: no headless o `BoneAttachment3D` não acompanha o osso; o teste calcula a ponta pela pose do osso.
- Câmera do golpe: 3/4 do lado do cultista, com o rosto e o peito de Miguel no quadro.
- Em aberto:
  - no instante exato do contato a manga do cultista cobre parte da lâmina;
  - o recuo do cultista é deslocamento do ator, com os pés cobertos pelo manto.
- Captura: `docs/capturas/morte-punhal-20261111b.png`.

## 2026-11-11 — Punhalada com os dois corpos no Blender (rig novo)
- **Rig:** `rig_miguel.py` também monta o cultista (mesmo esqueleto de 65 ossos) → `tools/blender/cultista_rig.blend`. Exportador do jogo com `--modelo=id`.
- **Cena a dois** (`tools/blender/cena_punhalada.py` → `tools/blender/cena_punhalada.blend`):
  - os dois rigs são posicionados e sincronizados como em `morte.gd`;
  - mede nas malhas deformadas: interpenetração manto × corpo, profundidade, ponta da lâmina dentro do corpo e mãos × ferida.
- **Erros de montagem achados e corrigidos (medidos, não supostos):**
  - o glTF cria objetos em modo quatérnio e `rotation_euler` era ignorado: o cultista estava de costas para o Miguel. A cena agora verifica a frente pelos pés (do tornozelo aos dedos);
  - o importador glTF desloca o corpo deformado para cima, cada modelo de um jeito (7 cm de diferença entre os dois). Cada raiz é calibrada pela altura do quadril medida no jogo no quadro do golpe;
  - resultado: peito, mão e ponta batem com o jogo com 1 cm ou menos.
- **Edições com o rig (achados da medição de malha):**
  - **Mãos do Miguel na ferida:** o clipe as levava à barriga, 24 cm longe do ponto do golpe. Agora o IK as leva à ferida, que segue o peito dele. Elas só chegam quando o cultista puxa a lâmina (antes disso o antebraço atravessava as mãos do cultista). Clipe `U_MortePunhalMaos`.
  - **Cabeça do Miguel dentro do manto:** entrava até 3,9 cm ao dobrar. O cultista agora recua 45 cm com dois passos de verdade: pé plantado por IK, o pé descola antes de andar e assenta antes de parar. Fica no máximo 1,9 cm de contato encostando no tecido. Clipe `U_CultistaPunhalRecuo`; o ator faz a mesma curva em `morte.gd`.
  - **Pés do cultista arrastavam ao erguer o punhal:** o clipe original recuava 1,1 m e o jogo descarta o quadril horizontal. Agora ficam plantados. O clipe segura a pose final, respirando, até o corte.
  - **Crossfade de 0,22 s na entrada da cena fazia os pés deslizarem:** novo `iniciar_seco` no controlador, usado no corte de câmera.
- **Teste `capitulo1_morte_test.gd`:** 13 regras. Novas:
  - mãos na ferida (≤12 cm; medido 8,8 cm);
  - pés apoiados do cultista sem deslizar (≤6 mm/quadro; medido 2,7 mm).
  - A regra dos pés passava antes sem medir nada (o osso do tornozelo fica a 16 cm do chão); corrigido.
- **Originais preservados:** `U_MortePunhal` e `U_CultistaPunhal` continuam na biblioteca.
- **Capturas:** `docs/capturas/morte-punhal-rig-20261111.png` (jogo) e `docs/capturas/morte-punhal-blender-dois-corpos-20261111.png` (Blender, duas vistas).

### Decisões de Felipe — formulários de 11/11/2026
- **Corrida do Miguel:** Claude corrige no rig novo (braços, postura), com medição e prancha antes de integrar. Não espera mais a Uthana.
- **Morte:** a pose final de lado, encolhido, fica.
- **Flash da câmera e mancar:** Claude anima no rig (os clipes 18 e 21 da Uthana não vêm).
- **Próximo bloco: minigames e cutscenes.**
  - Cutscenes a revisar, todas: avistamento, descoberta do ritual, laboratório/biblioteca, duto e portão.
  - Cozinha:
    - o olho desenhado;
    - mais difícil (vira mais rápido, sem padrão fixo);
    - esconderijos destacados quando ele está de costas;
    - medidor de ruído dos passos;
    - **microfone real**.
  - Ferramentas: anel de progresso (segurar enche; soltar cancela).
  - Agarrão: refazer a animação da luta dos dois corpos no rig, como na morte.
- **Microfone real do jogador:**
  - vale no jogo todo: cultistas perto ouvem o barulho de verdade;
  - opcional, começa desligado, liga no app Opções;
  - o sistema pede permissão.
