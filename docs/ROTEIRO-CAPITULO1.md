# Roteiro do capítulo 1 — rascunho de trabalho [PROVISÓRIO]

Rascunho para Felipe revisar e preencher. Base: `docs/FLUXO-CAPITULO1.md` (aprovado)
e `docs/NOVA-DIRECAO-20261111.md` (prevalece).

**Regras deste documento**
- Falas, textos de tela e pensamentos do Miguel são do Felipe. Aqui ficam como
  `[FALA — FELIPE]`, com a intenção da fala, nunca o texto.
- Toda mudança em relação ao que existe vem marcada **PROPOSTA** e com pergunta.
  Sem resposta, vale o que já existe.
- Só o capítulo 1.
- Câmera: escrita como **1ª pessoa** (direção nova), mas cada cena diz o que muda
  se a 3ª pessoa continuar.

**Legenda de cada cena**
- **Função**: por que a cena existe na história.
- **Onde / quando**.
- **Jogador faz**: a ação de jogo.
- **Vê / ouve**: o que o espaço e o som mostram.
- **Tensão** (0–5): a curva do capítulo.
- **Câmera**: livre (jogável) ou cutscene.
- **Hoje**: o que existe no jogo.
- **Muda?**: o que muda e por quê.
- **Falta**: falas, fotos, decisões.

---

## Visão geral: curva de tensão

| # | Cena | Tensão | Duração alvo |
|---|---|---|---|
| 1 | Abertura de dia | 0 | 2–3 min |
| 2 | Despertar na salinha | 1 | 1–2 min |
| 3 | Refeitório: primeira estranheza | 2 | 2–3 min |
| 4 | Cozinha: o primeiro cultista | 4 | 3–5 min |
| 5 | O perseguidor observa | 3 | 0,5 min |
| 6 | Térreo: as três chaves | 2–4 (ondas) | 8–12 min |
| 7 | Escada bloqueada | 2 | 0,5 min |
| 8 | Cantina e telhado | 3 | 2–3 min |
| 9 | Corredor de cima e desvio | 3–4 | 3–4 min |
| 10 | 3º Informática: bolsa e celular | 1 (alívio) | 1–2 min |
| 11 | A senha na lousa | 3 | 2 min |
| 12 | Descida e aproximação do ritual | 4 | 2–3 min |
| 13 | Gravar o ritual | 5 | 1–2 min |
| 14 | O perseguidor: fuga final | 5 | 2–3 min |
| 15 | Portão 1 | 2 | 0,5 min |
| 16 | Final: casa do Felipe | 0 (humor) | 1–2 min |
| 17 | Créditos no celular | 0 | 1 min |

Total: 30–45 min, dentro do alvo de 30–40 min.

**Problema da curva atual:** entre a cozinha (4) e o ritual (13) não há pico. As três
chaves são busca calma: "todas calmas, achar em gavetas". São 10 minutos de tensão 2
no meio do capítulo, e é ali que o jogador larga. A cena 6 traz uma proposta.

---

## 1. Abertura de dia

- **Função:** mostrar a escola **normal e cheia de vida**, para depois a noite ser a
  mesma escola estranha. Apresentar Miguel (monitor de educação física, brincalhão,
  medroso) e Felipe.
- **Onde / quando:** dia. **PROPOSTA:** passar pelos mesmos lugares da cena 3
  (refeitório, palco, salinha de materiais). O jogador grava o lugar de dia e
  reconhece de noite: o terror de "lugar familiar" depende disso.
- **Jogador faz:** hoje, cutscene. **PROPOSTA:** 1–2 minutos andando livre, com uma
  tarefa banal de monitor, por exemplo guardar bolas na salinha de materiais. Isso
  ensina o controle sem tutorial e planta a salinha onde ele vai acordar.
- **Vê / ouve:** alunos, cadeiras plásticas, barulho de recreio, sol, cores fortes
  (amarelo, verde e azulejo branco, das fotos).
- **Tensão:** 0. **Uma** coisa errada e pequena, que só quem prestar atenção nota.
  Ideia: o gavião pousado no telhado.
- **Câmera:** livre, com cortes de cutscene só nas falas.
- **Hoje:** `abertura.gd` (existe; detalhes a revisar).
- **Muda?** Se a tarefa jogável for aprovada, sim.
- **Falta:**
  - `[FALA — FELIPE]` Felipe e Miguel conversando; intenção: mostrar a amizade e o
    jeito medroso do Miguel.
  - Como Miguel acaba dormindo na salinha? (**pergunta 1**)

## 2. Despertar na salinha de materiais

- **Função:** o choque. Mesmo lugar, outro mundo. Sozinho, sem celular.
- **Onde / quando:** salinha de materiais, noite.
- **Jogador faz:**
  - acorda;
  - olha em volta: as bolas que ele guardou de dia estão no chão, **PROPOSTA**
    (primeira mudança pequena);
  - procura o celular no bolso e não acha;
  - sai.
- **Vê / ouve:** lâmpada tubular falhando, faixa de luar pela janela alta, silêncio
  com zumbido. Nenhum inimigo.
- **Tensão:** 1.
- **Câmera:** abre em 1ª pessoa deitado (piscar, levantar).
- **Hoje:** acorda na salinha; HUD diz "fome" e manda para a cozinha.
- **Muda?** **PROPOSTA:** a motivação inicial deixa de ser só "fome". Primeiro
  objetivo: "sair da escola". A porta que ele tenta (portão, entrada) está trancada,
  e daí vem a fome e a cozinha. Hoje o jogo começa num objetivo de HUD, não numa
  necessidade. (**pergunta 2**)
- **Falta:** `[FALA — FELIPE]` primeiro pensamento ao acordar.

## 3. Refeitório: primeira estranheza

- **Função:** apresentar a escola à noite e **plantar a paranoia** antes de qualquer
  inimigo.
- **Onde:** refeitório e palco; vista do pátio.
- **Jogador faz:** atravessa livre e explora.
- **Vê / ouve:**
  - cadeiras empilhadas;
  - **o sofá do palco virado para outro lado** em relação à abertura (mudança pequena);
  - um barulho de metal vindo da cozinha (`batida_metal`, já existe);
  - luz quente na fresta ou no passa-prato da cozinha.
- **Observador nº 1 (PROPOSTA):** uma silhueta parada do outro lado do pátio, que
  some se o jogador olhar de novo. Só uma vez, sem ataque. É o primeiro "eu vi
  mesmo?".
- **Tensão:** 2.
- **Hoje:** só atravessar.
- **Muda?** Espaço novo (ver `DIAGNOSTICO-CENARIO-20261111.md`) e o observador.
  Regra do fluxo aprovado: nenhum cultista **visível de perto** antes da cozinha.
  O observador distante respeita? (**pergunta 3**)
- **Falta:** foto do refeitório por dentro.

## 4. Cozinha: o primeiro cultista

- **Função:** primeiro perigo real. Ensina a furtividade.
- **Onde:** passa-prato (se existir), porta e interior da cozinha.
- **Jogador faz:**
  1. **Ouve antes de ver:** corte de faca e cantarolar (existe).
  2. **Vê antes de entrar:** pelo passa-prato ou pela fresta da porta (`F`, existe),
     o cultista cortando algo na bancada.
  3. **Entra e se move livre:** agachado atrás das bancadas, em volta da ilha. O
     cultista corta, para, escuta, vira, anda até a geladeira, volta.
  4. **Barulho importa:** pisar em algo, esbarrar numa panela.
  5. **Pega a chave da cozinha** (gancho perto do fogão? **pergunta 4**) e sai.
  6. **Se for visto:** agarrão (resistência breve) ou morte.
- **Tensão:** 4.
- **Câmera:** cutscene curta da revelação (storyboard Q1–Q3), depois **livre**.
- **Hoje:** minigame de ritmo. O jogador espera "DE COSTAS — AGORA" e aperta Espaço
  para ir à próxima parede. A direção nova pede o fim disso.
- **Muda?** **Sim, muda muito:**
  - minigame sai, furtividade livre entra;
  - a cozinha precisa de rota em volta de uma ilha (hoje é um corredor de 17×4 m);
  - o olho desenhado e o medidor de ruído podem continuar como **ajuda opcional**
    de interface (**pergunta 5**).
- **Falta:** foto da cozinha; `[FALA — FELIPE]` reação do Miguel ao ver o que o
  cultista está cortando.

## 5. O perseguidor observa

- **Função:** apresentar a ameaça maior **sem usá-la**. Ela é a promessa do final.
- **Jogador faz:** saindo da cozinha, vê o cultista grande parado longe, de rosto
  descoberto e com faca. Ele não persegue e some.
- **Tensão:** 3.
- **Câmera:** livre. **PROPOSTA:** sem cutscene; o jogador descobre olhando, e se
  não olhar, perde. Hoje há corte de câmera (`cozinha.gd::_mostrar_perseguidor`).
  (**pergunta 6**)
- **Muda?** Cutscene vira acontecimento no mundo.

## 6. Térreo: as três chaves

- **Função:** exploração da escola, com os caçadores comuns em ação.
- **Onde:** Secretaria, Coordenação e Sala dos professores.
- **Hoje:** três salas calmas, chave em gaveta, dica do Miguel depois de 1 min.
- **Problema:** é uma busca repetida três vezes, sem variação e sem tensão. O
  diagnóstico de curva acima é sobre isto.
- **PROPOSTA:** cada chave com uma situação diferente, usando os sistemas que já
  existem:
  - **Secretaria (exploração):** quadro de chaves; a chave certa está no lugar de
    outra. Pede ler etiquetas com atenção. Calma, com eventos ambientais (porta que
    estava aberta e agora está fechada).
  - **Coordenação (furtividade):** um caçador patrulha o corredor em frente. Entrar e
    sair na hora certa, com esconderijo (armário) perto.
  - **Sala dos professores (susto e consequência):** pegar a chave dispara algo (o
    telefone da sala toca, a luz acende) e um caçador vem investigar. Esconder ou
    fugir.
- **Tensão:** 2 → 3 → 4. Ondas, não linha reta.
- **Falta:** confirmar se mantém três chaves (**pergunta 7**); `[FALA — FELIPE]` dica
  do Miguel por sala.

## 7. Escada bloqueada

- **Função:** fechar o caminho óbvio e explicar o desvio.
- **Jogador faz:** chega à escada; grade com cadeado de quatro rodas (existe); não
  sabe a senha.
- **Tensão:** 2.
- **Muda?** Nada.
- **Falta:** `[FALA — FELIPE]` reação.

## 8. Cantina e telhado

- **Função:** momento físico, e o jogo mostrando a escola por cima.
- **Jogador faz:** a chave da cozinha abre os fundos da cantina; escala pela lateral;
  anda no telhado; chuta a cobertura; cai no corredor de cima.
- **Vê / ouve:** **PROPOSTA:** do telhado, vista do pátio de química com luz de velas
  ao longe e cultistas indo para lá. Planta o ritual sem mostrar o detalhe.
- **Tensão:** 3.
- **Câmera:** livre; braços na escalada e no chute (1ª pessoa).
- **Hoje:** existe (animação de escalada, queda física).
- **Muda?** A vista do ritual (pequena) e a 1ª pessoa.

## 9. Corredor de cima e desvio

- **Função:** o "túnel" que o Felipe criticou vira o trecho memorável.
- **Hoje:** corredor longo (70 m) com uma barricada de carteiras que força o desvio
  por duas salas escuras.
- **PROPOSTA:**
  - corredor com janelas para o pátio: **observador nº 2** do lado de fora, na altura
    da janela (andar de cima: impossível), visto uma vez;
  - as duas salas escuras com uma diferença cada (carteiras arrumadas em círculo;
    mochilas de outros alunos);
  - som de passos no andar de baixo acompanhando o ritmo do jogador.
- **Tensão:** 3–4.
- **Falta:** fotos do corredor de cima.

## 10. 3º Informática: bolsa e celular

- **Função:** **alívio** e recompensa. O celular volta e a lanterna aparece.
- **Jogador faz:** abre a porta das três fechaduras; pega a bolsa. O celular tem
  mensagens (Felipe, Bola).
- **Tensão:** 1. Primeiro lugar "seguro". **PROPOSTA:** um detalhe quebra a segurança
  ao sair; por exemplo, a porta que ele deixou aberta está fechada.
- **Falta:** `[FALA — FELIPE]` mensagens no celular.

## 11. A senha na lousa

- **Função:** quebra-cabeça curto que usa o item novo (lanterna).
- **Jogador faz:** sala vizinha; a lousa está meio apagada; a lanterna revela o resto
  da senha.
- **Tensão:** 3. A lanterna falha quando a tensão sobe (existe).
- **Muda?** Nada.

## 12. Descida e aproximação do ritual

- **Função:** subida lenta até o clímax.
- **Jogador faz:** abre a grade por cima; desce a escada; segue a trilha de velas
  apagadas e penas (existe) até a caixa da escada.
- **Tensão:** 4. Cantos cada vez mais altos. Os caçadores já não patrulham: todos
  estão no ritual, e o silêncio do resto da escola assusta.
- **Falta:** foto do pátio de química (há uma: `patio-quimica.jpg`).

## 13. Gravar o ritual

- **Função:** o objetivo do capítulo. A prova.
- **Jogador faz:** espia pelo vão da escada; enquadra com a câmera do celular (`V`,
  existe); grava. Precisa ficar escondido e manter o enquadramento.
- **Vê:** cultistas em volta do gavião, velas. **PROPOSTA:** algo acontece durante a
  gravação, e só pela tela do celular. (**pergunta 8**)
- **Tensão:** 5.
- **Falta:** o que exatamente o ritual faz (**pergunta 8**).

## 14. O perseguidor: fuga final

- **Função:** liberar toda a tensão.
- **Jogador faz:** o perseguidor aparece (obrigatório). Fuga em 1ª pessoa pelas
  placas de SAÍDA até o portão 1.
- **Condições variam** (existe: alerta espalhado). **PROPOSTA:** se o jogador foi
  visto muitas vezes no capítulo, a rota tem mais portas trancadas, e o atalho pela
  ventilação só existe se ele tiver achado antes.
- **Problema citado pelo Felipe:** a criatura parece presa a uma distância fixa. Ela
  precisa acelerar e perder tempo de verdade (porta arrombada, obstáculo).
- **Tensão:** 5.

## 15. Portão 1

- **Jogador faz:** pula o portão (existe). Rua: postes amarelos, carros.
- **Tensão:** 5 → 2.
- **PROPOSTA:** o perseguidor para no portão e só olha. Não sai da escola.

## 16. Final: casa do Felipe

- **Função:** o contraste humor × terror típico do grupo.
- **Hoje:** Miguel manda o vídeo; Felipe na rede, Bola no videogame; não acreditam,
  depois ficam chocados.
- **Falta:** `[FALA — FELIPE]` o diálogo inteiro.

## 17. Créditos no celular

- Dança do empanado (existe). Nada muda.

---

## Decisões do Felipe (11/11/2026, caixinhas)

Valem sobre as propostas das cenas acima.

| # | Tema | Decisão |
|---|---|---|
| 1 | Como dormiu | Cochilou na salinha depois da tarefa; ninguém percebeu. |
| 2 | Primeiro objetivo | Sair da escola → portão trancado → fome → cozinha. |
| 3 | Cozinha | Furtividade livre (sem minigame) + olho desenhado e medidor de ruído como ajuda opcional na tela. |
| 4 | Chave da cozinha | Gancho perto do fogão (obriga a chegar perto do cultista). |
| 5 | Perseguidor observando | Acontecimento no mundo, sem cutscene; dá para não ver. |
| 6 | Três chaves | Mantém as três, cada uma diferente: Secretaria = exploração (quadro de chaves); Coordenação = furtividade (patrulha na porta); Professores = susto (telefone toca, caçador investiga). |
| 7 | Ritual | Durante a gravação o gavião vira e encara a câmera do celular; isso dispara o perseguidor. |
| 8 | Abertura | Jogável: Miguel guarda as bolas na salinha (1–2 min). |
| 9 | Observador antes da cozinha | Sim: uma silhueta longe no pátio, que some. A regra antiga passa a ser "nenhum cultista **de perto** antes da cozinha". |
| 10 | Fuga final | Ventilação achada antes = atalho; perseguidor perde tempo de verdade (arromba portas, obstáculos), sem distância fixa. **Não** entra "visto muito = mais portas trancadas". |
| 11 | Portão 1 | O perseguidor para no portão e só olha. |
| 12 | Saída do 3º Informática | Nada acontece: o alívio fica inteiro. |

## Ainda em aberto

- Todas as falas `[FALA — FELIPE]`.
- Fotos: salinha de materiais, refeitório por dentro, cozinha, corredor de cima.
- Câmera definitiva (1ª pessoa) depois do protótipo.
