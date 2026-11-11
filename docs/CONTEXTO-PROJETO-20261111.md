# Gavião — contexto completo do projeto (11/11/2026)

Documento para levar a outro agente. Felipe está pensando em mudar o jogo para
**100% primeira pessoa** e quer uma segunda opinião. Tudo aqui vem da
documentação e do código do repositório; os detalhes estão nos arquivos citados.

---

## 1. O jogo

- **Gavião** é um jogo de terror stealth em 3D do Felipe, para jogar entre amigos (não comercial).
- **Personagens:** Miguel (protagonista), Felipe e Bola (amigos do Miguel).
- **Tom:** terror cotidiano numa escola pública brasileira à noite.
  - Referências de clima: *Fears to Fathom*.
  - Impacto e gore: *Hotline Miami*; encaixe de golpes: UFC.
- **Escola:** inspirada na E.E.M.T.I. Joaquim Antônio Albano (Fortaleza), adaptada para jogar.
- **Visual:** personagens e cenário 3D low poly com textura de jogo antigo e filtro discreto de gravação. Felipe rejeitou a pixelização extrema.
- **Engine:** Godot **4.5.1**, renderizador **Compatibility**. Regra: não atualizar a engine.
- **Plataformas:**
  - PC (Mac do Felipe; Linux para testes);
  - Android: APK de teste gerado a cada push pela GitHub Actions, na release `apk-teste`;
  - versão web (workflow `godot-web.yml`).
- **Repositório:** `Felipe-Airess/jogo-gavyo` (privado).
  - Branch de trabalho: `feat/prototipo-terror-terceira-pessoa`.
  - Cena atual: `godot-3d/capitulo1/main.tscn`.
- **Idioma de tudo:** português do Brasil.

### História do capítulo 1 (o único que existe; não planejar o capítulo 2)
1. **Abertura de dia** com Miguel e Felipe. Miguel é monitor de educação física, brincalhão e medroso.
2. **Acorda à noite** na salinha de materiais de esporte, sem celular. A bolsa e o celular ficaram na sala do 3º Informática, no andar de cima.
3. **Cozinha:** com fome, encontra o primeiro cultista cortando algo. Passa escondido no tempo certo e pega a chave da cozinha. Um perseguidor (cultista grande, rosto descoberto, faca) observa de longe.
4. **Molho de chaves:** 3 chaves no térreo (Secretaria, Coordenação, vestiário da quadra).
5. **Acesso ao andar de cima:** a escada principal tem grade com cadeado. Ele entra pelos fundos da cantina, escala pela lateral, chuta o telhado e cai no corredor de cima.
6. **Desvio:** uma barricada de carteiras força o desvio por duas salas escuras.
7. **Bolsa:** sala com 3 fechaduras; lá ele pega a bolsa, o celular e a lanterna.
8. **Senha:** está meio apagada numa lousa; o resto só aparece com a lanterna. Abre a grade e desce.
9. **Ritual:** no pátio de química, ao redor de um gavião. Miguel **grava um vídeo** com o celular, enquadrando manualmente.
10. **Fuga:** se o alerta foi espalhado, há perseguição. A fuga segue placas de SAÍDA e termina pulando o portão 1.
11. **Final:** Miguel manda o vídeo. Corte para a casa de Felipe, com Bola no videogame e Felipe na rede; no começo não acreditam, depois ficam chocados.
12. **Créditos:** no celular, com a dança do empanado.

- **Opcionais:**
  - biblioteca ("o leitor") e laboratório (toque roteirizado do celular), com pistas da ave;
  - 5 empanados colecionáveis (dança e modo cabeça grande);
  - palco do refeitório com sofá e música;
  - ventilações como atalhos.
- **Duração alvo:** 30 a 40 min. O percurso automático leva cerca de 470 s em linha reta.
- **Morte:** o cultista crava o punhal, Miguel cai, é arrastado ao ritual e aparece GAME OVER na tela trincada do celular. Pulável.

Fluxo detalhado: `docs/FLUXO-CAPITULO1.md` (aprovado) e `docs/LEVEL-DESIGN.md` (curva de tensão).

---

## 2. Câmera hoje: majoritariamente TERCEIRA pessoa

Esta é a parte que muda com a ideia de 100% primeira pessoa.

**O que já é primeira pessoa:**
- **Fresta de porta** (`F`, espiar).
- **Fuga final:** controle em 1ª pessoa depois da apresentação do perseguidor (decisão antiga de Felipe).
- **Gravação do vídeo:** visão da lente do celular (`V`).
- **Interior do duto de ventilação.**
- **Braços em 1ª pessoa:** existe uma cópia do modelo real do Miguel só com os braços (`camera.gd`, `bracos` / `_so_bracos`).

**O que é terceira pessoa:**
- **Exploração e combate:** câmera sobre o ombro, com colisão, lock-on e troca de alvo (`capitulo1/camera.gd`, `prototipo/camera.gd`).
- **Cozinha:** câmera fixa no fim da cozinha durante o minigame.
- **Cutscenes:** avistamento, descoberta, laboratório, biblioteca, susto do duto, portão, final e morte. São planos de câmera livres mostrando o Miguel.
- **Apresentação do perseguidor:** montagem de planos (pés → Miguel gravando → faca → rosto).
- **Animações visíveis do corpo:** corrida, parkour, porta com o braço esticando, agarrão, morte, dança do empanado, sofá.

**O que depende de ver o próprio Miguel, e muda ou perde sentido em 100% 1ª pessoa:**
- **Animações de corpo inteiro:** a corrida, que Felipe acha artificial e que ia ser corrigida no rig, só aparece para os outros e em sombras e reflexos.
- **Modo cabeça grande:** em 1ª pessoa, só aparece nos outros personagens.
- **Esconderijos e parkour:** viram câmera em 1ª pessoa com mãos visíveis, no estilo *Outlast* ou *Mirror's Edge*.
- **Cozinha:** a câmera fixa precisa virar 1ª pessoa, espiando pela borda dos móveis.
- **Combate atual:** derrubada, finalização, lock-on. O combate foi pensado em 3ª pessoa. A direção mais recente é terror e stealth; o combate ficou como herança das fases anteriores.

**O que fica igual ou melhora:**
- O celular (menu estilo GTA 5 com Mensagens, Mapa, Câmera, Notas, Conquistas, Opções).
- A gravação do ritual.
- A lanterna.
- A fresta.
- O microfone real.
- A imersão de terror.

---

## 3. Sistemas implementados (Godot, `godot-3d/capitulo1/`, cerca de 37 scripts)

- **Mapa:** em texto, `capitulo1/mapa/terreo.txt` e `superior.txt`, 1 caractere = 1 m. Montado por GridMap e `mobilia.gd`.
  - Ainda é bloqueio cinza: a regra é não decorar antes de Felipe aprovar.
- **Objetivos e fluxo:** `objetivos.gd`, `fluxo.gd` (chaves, grade, senha, telhado) e `nivel.gd`. Os textos estão em `capitulo1/textos/objetivos.json`.
- **IA dos cultistas:** suspeita gradual, visão e som, patrulha, memória, busca em esconderijos, chamados interrompíveis e alerta espalhado.
  - Caçadores, observadores e perseguidor ficam em `observacao.gd`, `caca.gd` e `perseguidor`.
  - Arrombam portas.
- **Agarrão:** sequência de setas com interface de teclas desenhadas e barra de cabo de guerra. Errar leva à morte.
- **Minigames:**
  - cozinha: timing, vigilância e olho desenhado com arco;
  - cadeado da grade com 4 rodas giratórias;
  - ferramentas, que usam segurar para usar.
- **Celular** (`celular.gd`): menu completo, conquistas (14), notificação no topo e opção de cabeça grande.
- **Interação:** portas rápidas, em que o braço estica até a maçaneta.
- **Parkour contextual:** mesas, bancos e beiradas.
- **Esconderijos:** armários e móveis.
- **Lanterna:** falha quando a tensão sobe.
- **Ventilação:** `ventilacao.gd`, com túnel interior.
- **Extras:**
  - empanados com dança Head Spinning (Mixamo);
  - sofá com música;
  - toque do celular;
  - checkpoints com estado de alerta.
- **Toque e Android:** `toque.gd`. Controle de Xbox/PS ainda está pendente.

---

## 4. Animação e arte (pipeline atual)

- **Modelos dos personagens:** feitos no Tripo a partir das fotos (Miguel, Felipe, Bola e cultistas), em `capitulo1/assets/definitivos/`.
  - O cultista tem 2 m; o perseguidor, 2,5 m.
  - Felipe tem modelos prontos de móveis.
- **Clipes:**
  - biblioteca única em `capitulo1/animacoes/biblioteca.res`, com cerca de 121 clipes;
  - fontes: Mixamo, Quaternius e Uthana (IA de captura), gerados por Felipe;
  - retarget no Godot pelo perfil humanoide.
- **Regra fixa:** o código nunca escreve pose de osso em tempo de execução. Edição de clipe offline (Blender) pode.
- **Rig novo (11/11):** documentado em `docs/RIG-MIGUEL.md`.
  - O Miguel e o cultista são exportados do jogo para o Blender com IK/FK, polos e troca FK/IK, e voltam ao jogo.
  - A ida e volta é exata (menos de 0,1 mm).
- **Cena a dois** (`tools/blender/cena_punhalada.py`): mede contato e interpenetração nas malhas reais.
- **Padrão de animação da morte:** `docs/PADRAO-ANIMACAO-MORTE.md`. O teste `capitulo1_morte_test.gd` tem 13 regras.
- **Blender:** 4.0 no Linux, via scripts em `tools/blender/`.
- **Cuidado:** `.blend` não pode ficar dentro de `godot-3d`, porque o Godot trava ao tentar importar.

**Opinião de Felipe sobre animação:** ele acha as animações feitas pelo Claude "amadoras". A corrida está artificial. A morte foi refeita três vezes com medição de dois corpos; a última versão é a do rig.

---

## 5. Testes e verificação

- **Suíte:** `scripts/testar-capitulo1.sh` roda 34 suítes (ex.: escape, morte, fluxo, cozinha, IA). Precisa da variável `GODOT` apontando para o binário 4.5.1 do Linux.
- **Percurso:** `scripts/testar-percurso.sh` joga o capítulo inteiro sozinho. Hoje passa 22/22.
- **Capturas:** ficam em `docs/capturas/`. Felipe prefere imagens a vídeos.

---

## 6. Regras de trabalho do Felipe

- **Comunicação:** português do Brasil, com entregas integradas.
- **Perguntas:** não repetir perguntas já respondidas; decisões vêm de formulários registrados em `docs/TIMELINE.md`.
- **Projeto:** não recomeçar o projeto e preservar modelos originais e histórico.
- **Textos:** os textos e falas são do Felipe. Rascunhos levam a marca `[PROVISÓRIO]`. Falas do Miguel serão dadas pelo Felipe.
- **Capítulo 2:** não planejar.
- **Música:** o arquivo da faixa do sofá não pode ficar público, por direitos autorais. Se o repositório voltar a ser público, tem que sair do git.
- **Contribuição do Felipe:** desenhos, referências, falas, modelos, clipes da Uthana e avaliação jogando no Mac. Não precisa modelar nem animar.

---

## 7. Decisões mais recentes (formulários de 11/11/2026, antes da ideia de 1ª pessoa)

- **Próximo bloco era minigames e cutscenes.** Revisar todas as cutscenes. Na cozinha:
  - mais difícil;
  - esconderijos destacados;
  - medidor de ruído;
  - **microfone real do jogador** (no jogo todo, opcional, começa desligado).
- **Ferramentas:** anel de progresso.
- **Agarrão:** refazer a animação dos dois corpos no rig.
- **Animações no rig:** corrida, flash da câmera (atordoa cerca de 2 s, recarga de 20 s) e mancar depois do agarrão (cerca de 30 s).
- **Pendentes do ponto 8:**
  - controle Xbox/PS;
  - seleção de cenas (checkpoints alcançados);
  - faca com dois usos: finalizar um cultista pelas costas ou se soltar de um agarrão.

**Se a direção mudar para 1ª pessoa,** esses itens precisam ser revistos, sobretudo as cutscenes, a cozinha, o agarrão e a corrida.

---

## 8. Perguntas que valem levar ao outro agente

1. **Cutscenes em 1ª pessoa contínua**, sem cortes (estilo *Half-Life* ou *Amnesia*), ou cortes de câmera só nas cenas?
2. **Corpo visível:** corpo inteiro ao olhar para baixo (*Mirror's Edge*) ou só os braços?
3. **Agarrão e morte:** vistos de dentro dos olhos do Miguel, com o rosto do cultista na tela, mãos, tremor e visão escurecendo?
4. **Cozinha:** stealth em 1ª pessoa espiando pela borda dos móveis (inclinar com Q/E?).
5. **Combate:** sai de vez? A direção atual é stealth; o combate é herança.
6. **Apresentação do perseguidor:** a montagem em 3ª pessoa (pés, faca, rosto) vira tudo 1ª pessoa pelo visor do celular gravando?
7. **Performance:** o Android já é alvo, e a 1ª pessoa exige mais detalhe de perto (texturas, mãos, objetos).

---

## 9. Onde ler mais

| Arquivo | O que tem |
|---|---|
| `CLAUDE.md`, `AGENTS.md` | Entrada do projeto. O `AGENTS.md` tem muito histórico, que vem das fases Phaser e combate. |
| `docs/TIMELINE.md` | Todas as decisões, formulários e entregas, em ordem. |
| `docs/CONTINUAR-NOUTRO-CHAT.md`, `docs/DECISOES-RODADA-3.md` | História e decisões base. |
| `docs/VISAO-DO-JOGO.md`, `docs/DIRECAO-TERROR.md` | Direção. |
| `docs/FLUXO-CAPITULO1.md`, `docs/LEVEL-DESIGN.md` | Fluxo e níveis. |
| `docs/referencias/mapa-escola-felipe.png` | Mapa desenhado pelo Felipe. |
| `godot-3d/capitulo1/README.md` | Controles e o que está integrado. |
| `docs/RIG-MIGUEL.md`, `docs/PADRAO-ANIMACAO-MORTE.md` | Animação. |
| `docs/APK-ANDROID.md` | APK. |
