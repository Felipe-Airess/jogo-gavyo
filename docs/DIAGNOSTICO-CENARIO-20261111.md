# Diagnóstico do cenário e plano do 1º trecho (11/11/2026)

Resposta à seção 20 de `docs/NOVA-DIRECAO-20261111.md`. **Só diagnóstico e plano:
nenhum arquivo do jogo foi alterado.** Este commit traz o documento, as capturas e o
script que as gera (para repetir os mesmos ângulos no "depois").

- Branch: `feat/prototipo-terror-terceira-pessoa`, a partir do commit `8835062`.
- Ambiente: Godot 4.5.1 Linux (Compatibility), `xvfb-run`, GPU por software.
- Capturas: `docs/diagnostico-cenario-20261111/capturas-antes/`. São 16 ângulos ×
  2 luzes, mais as pranchas `prancha-clara.jpg` e `prancha-noite.jpg`.
- Script: `docs/diagnostico-cenario-20261111/capturar_trecho1.gd`. Ele só lê a cena.

```bash
xvfb-run -a "$GODOT" --path godot-3d \
  --script "$PWD/docs/diagnostico-cenario-20261111/capturar_trecho1.gd" -- <pasta> clara   # ou noite
```

**"clara"** desliga o filtro e a névoa e sobe a luz ambiente, para ler a arquitetura.
**"noite"** usa a luz e o filtro do jogo. Junto com cada passada, o script grava
`*-desempenho.tsv`, com desenhos, primitivas e objetos por ângulo.

---

## 0. Resumo: o que eu acho

1. **O trecho não tem problema só de acabamento; o problema é de espaço.** Do acordar
   até a porta da cozinha, o caminho é uma linha reta de cerca de 20 m.
   - Começa numa sala de 4×4 m vazia.
   - Sai de cara num bloco cinza de 1,40 m (o palco).
   - Atravessa um salão de 18×20 m com 8 blocos idênticos em grade 2×4.
   - Termina numa parede de 18 m sem nenhuma abertura, com uma porta e uma placa.

   Não há o que observar, nem decisão a tomar, nem marco. Texturas melhores não resolvem isso.
2. **O elemento mais reconhecível da escola real sumiu do refeitório.**
   - A foto `refeitorio-colunas.jpg` mostra colunas revestidas de azulejo, viga
     amarela, telha com beiral e o vão aberto para o pátio.
   - Essas colunas existiam no mapa e saíram em 10/11, quando o anel virou jardim
     (commit `16406d1`).
   - Hoje o refeitório é uma laje plana sem apoio: lê como garagem, não como escola.
3. **A arquitetura técnica é boa para a lógica e ruim para o visual.**
   - Para a lógica, a grade de texto é a fonte única de salas, portas, colisão,
     rotas da IA, pontos da história e testes. Isso vale preservar.
   - Para o visual, `kit.gd` gera caixas sem espessura trabalhada, sem chanfro e sem
     moldura. O revestimento são quadros planos colados a 1 cm da parede. Os móveis
     da Kenney são automáticos e de outro estilo.
   - A troca deve ser da **camada visual**, não da grade.
4. **A noite achata em vez de compor.**
   - Uma luz ambiente azul uniforme cobre tudo.
   - As lâmpadas são caixas flutuantes sem luminária, e não há poças de luz.
   - O ponto mais claro do refeitório é a placa verde "SAÍDA".
   - Hoje a escuridão esconde a pobreza do cenário, exatamente o que a direção proíbe.
5. **O desempenho já está no limite antes da arte.**
   - De dentro da sala de 4×4 m, o contador interno mostra **535 a 609 objetos
     desenhados**, porque nada é ocultado por sala.
   - O cenário é mesclado em blocos de 16 m, que não seguem as salas.
   - Qualquer arte nova precisa vir junto com uma mudança de agrupamento (detalhes no §4.3).

---

## 1. O que foi verificado e como

| Item | Feito? | Resultado |
|---|---|---|
| Branch e commits recentes | sim | `feat/prototipo-terror-terceira-pessoa`, limpo e em dia com o remoto. Os últimos 12 commits são de animação/morte/rig; o último toque no mapa é de 10/11. |
| Código do cenário | sim | `terreo.txt`, `superior.txt`, `grade.gd`, `escola_grade.gd`, `kit.gd`, `mobilia.gd`, `revestimento.gd`, `caminho.gd`, `cozinha.gd` (montagem). |
| Capturas antigas | sim | `arte-fase-a/b/c`, `cozinha-legivel` (09/11). |
| Fotos de referência | sim | `docs/referencias/escola-fotos/` e `mapa-escola-felipe.png`. |
| Capturas novas do trecho, dia e noite | **sim, no Godot real** | 32 imagens, listadas no §2. |
| Contagem de desenhos por ângulo | sim | Contador interno do Godot (ver a ressalva no §3.4). |
| Suíte `scripts/testar-capitulo1.sh` | sim | Ver o §1.1. |
| Percurso `scripts/testar-percurso.sh` | sim | Ver o §1.1. |
| Medição WebGL no navegador (`scripts/medir-webgl.js`) | **não** | Não executei. Sem ela, os números de desempenho valem só como comparação relativa. |
| APK no Android | **não** | Não há aparelho aqui. Só o Felipe pode medir. |
| Blender | **não** | Não está instalado neste container e não foi necessário para o diagnóstico. |

### 1.1 Testes executados (linha de base, antes de qualquer mudança)

Rodados aqui, no Godot 4.5.1 Linux, no commit `8835062`:

- **`scripts/testar-capitulo1.sh`**: as 34 suítes passaram (0 falhas, 5 min 43 s).
  Exemplos: mapa 18/18, nível 14/14, objetivos 48/48, caça 34/34, escape 39/39.
- **`scripts/testar-percurso.sh` (modo `rota`)**: 22/22 PASS, 460 s de jogo, 0 mortes.
  - Registro: "portão 1: TRAVOU … faltam 0,5 m". Mesmo assim, o teste aprova.
  - **Neste modo os cultistas não percebem Miguel e não têm colisão**
    (`capitulo1_percurso_test.gd::step`).
- **`scripts/testar-percurso.sh --real`** (percepção ligada, só observacional):
  3 PASS e 16 FAIL. O robô **morreu na cozinha aos 58 s** ("cozinha vencida por
  timing" falhou), e o resto do capítulo não foi alcançado. O script sai com código 0
  porque esse modo não reprova.
  - Não investiguei a causa: o robô não é um jogador e pode só não esperar a janela
    do minigame.
  - O fato importante é este: **o capítulo só é percorrido de ponta a ponta com a
    percepção desligada**. Nenhum teste automático prova hoje que a furtividade da
    cozinha funciona.
- Modo `--furtivo`: não rodado.

---

## 2. Capturas do trecho (antes)

Pasta: `docs/diagnostico-cenario-20261111/capturas-antes/`. Prefixo `clara-` ou
`noite-`, mesmo número = mesmo ângulo. Coordenadas em células da grade (coluna, linha).

| Nº | Ângulo | Tipo |
|---|---|---|
| 00a | Planta do trecho, cortada a 3,2 m | geral (ortográfica) |
| 00b / 00c | Maquete do trecho vista de sudoeste / noroeste, cortada a 3,2 m | geral |
| 01 | Sala de materiais: do fundo (99,18) para a porta | olho, 1,6 m |
| 02 | Sala de materiais: da porta para o fundo | olho |
| 03 | Acordar, câmera do jogo | jogador (3ª pessoa) |
| 04 | Da porta da sala para o refeitório | olho |
| 05 | Entrada do refeitório olhando a cozinha | olho |
| 06 | Meio do refeitório olhando o palco | olho |
| 07 | Refeitório olhando o pátio | olho |
| 08 | Do pátio olhando o refeitório (ângulo próximo ao da foto real) | olho |
| 09 | Refeitório, câmera do jogo | jogador |
| 10 | Chegada à porta da cozinha | olho |
| 11 | Porta da cozinha, câmera do jogo | jogador |
| 12 / 13 | Cozinha vista da porta: leste / oeste | olho |

Visão geral rápida: `prancha-clara.jpg` e `prancha-noite.jpg` (as 16 vistas em ordem).

---

## 3. Diagnóstico crítico

Separei o que é **arte de ambiente** (mesmo layout, aparência melhor resolveria) do
que é **level design** (precisa mudar o espaço). Cada ponto aponta a captura.

### 3.1 Level design (o espaço em si)

| # | Problema | Evidência |
|---|---|---|
| LD1 | **O percurso é uma reta sem decisão.** O acordar (97,17) e a porta da cozinha (88–89,35) estão a cerca de 20 m em linha quase reta pelo piso aberto. O `caminho.gd` calcula e ilumina essa rota; o jogador só segue. | 00a, 05 |
| LD2 | **A sala do despertar não tem nada para descobrir.** São 4×4 m com armário-esconderijo, grade de ventilação e uma caixa. A porta fica a 2 m do ponto de acordar. `_deposito()` põe caixas em três cantos, mas o `livre()` descarta quase todas (raios de 1,6 m do acordar, do armário e da ventilação). Nada diz "materiais esportivos". | 01, 02, 03 |
| LD3 | **A primeira visão fora da sala é um bloco cinza.** O palco (colunas 80–92, linhas 15–18, 1,40 m de altura) começa a ~2 m da porta. Ele tampa o refeitório inteiro na primeira imagem do jogo, em vez de revelá-lo. | 04 |
| LD4 | **O refeitório é um salão sem estrutura interna.** São 18×20 m de piso contínuo, sem colunas e sem mudança de cobertura ou de piso. Tem 8 mesas = 8 blocos `%` 4×1 m numa grade 2×4 perfeita. A cobertura existe (os blocos), mas é simétrica e repetida, e não cria rota alternativa nem ponto de observação. | 00b, 06, 07 |
| LD5 | **Não há marco.** O olho não tem para onde ir: o palco é um bloco, as quatro portas da parede leste são iguais e a parede da cozinha é lisa. Sem a placa "Cozinha", a porta não se distingue. | 05, 10 |
| LD6 | **A cozinha não pode ser observada antes de entrar.** A parede norte da cozinha (linha 35) tem 18 m de alvenaria cega, com uma porta. O storyboard do Felipe (Q1–Q2) pede ouvir e ver por cima do ombro antes de entrar. O espaço não oferece isso: o jogador só vê o cultista depois de cruzar a porta. | 10, 11, `storyboard-cozinha.png` |
| LD7 | **A cozinha é um corredor de 17×4 m.** Isso força a passagem linear de "parede em parede" do minigame atual. Fogão e geladeira estão soltos no meio do piso porque o minigame precisa de cobertura (`cozinha.gd::moveis_cobertura`). Com movimento livre (pedido na seção 8), esse formato não dá rota em volta de nada. O interior da cozinha é o marco seguinte, mas o acesso depende dele. | 12, 13 |
| LD8 | **O posto 6 (88,32) fica a 3 m da porta da cozinha**, no meio da rota, sem nada que o anuncie (som, luz, silhueta) nem cobertura pensada em volta. Isso é potencial desperdiçado: é o primeiro lugar natural para um observador. | 00a |

### 3.2 Arte de ambiente (o mesmo espaço, mal representado)

| # | Problema | Evidência |
|---|---|---|
| A1 | **Paredes são caixas de 20 cm sem detalhe.** Não há rodapé com volume, nem quina de azulejo, nem verga saliente ou peitoril. O revestimento é um quadro plano de 1 m colado a 1,2 cm da parede. | 01, 05, 10 |
| A2 | **Espessuras de vão com a textura errada.** Batentes e vergas mostram a textura triplanar do kit (um padrão bege que lembra cobogó), porque o revestimento só cobre a face. É o defeito mais visível na primeira imagem do jogo. | 01, 03, 10, 11 |
| A3 | **O teto é um conjunto de lajes desencontradas.** Partes da laje do andar de cima (corredor sobre as colunas 88–90), telhado a 3,4 m, telhado a 6,8 m e o painel removível da cantina aparecem como placas cinza em alturas diferentes, sem viga nem acabamento. No refeitório isso parece erro de montagem. | 04, 06, 07, 12 |
| A4 | **Lâmpadas são caixas de 60×6×16 cm flutuando sem luminária.** A única luminária modelada é o pendente da cozinha (feito em código). | 01, 07, 12 |
| A5 | **Mesas do refeitório são blocos sem pés.** Não há bancos, cadeiras empilhadas nem carrinhos, apesar de a foto mostrar cadeiras plásticas empilhadas e carrinhos de metal. | 06, 07, 09, `refeitorio-colunas.jpg` |
| A6 | **O palco não tem frente, borda, degrau visível nem cortina.** A escadinha fica atrás. Ele lê como um bloco de concreto. | 04, 06 |
| A7 | **Móveis Kenney recoloridos.** São cartunescos, com proporção de brinquedo, e brigam com os personagens do Tripo e com os armários do Blender. Fogão e geladeira da cozinha são o caso mais claro. | 12, 13 |
| A8 | **Azulejo da cozinha.** O rejunte é forte demais para a escala e lê como papel quadriculado, não como azulejo. | 12, 13 |
| A9 | **Portas iguais em fila na parede leste**, verde sobre verde, com plaquinha. Na foto real há mais contraste: paredes amarelas no alto, azulejo branco embaixo e portas verdes. | 05, 09 |
| A10 | **Faltam os elementos que fazem a escola brasileira**, todos nas fotos: coluna revestida, viga pintada, telha com beiral, refletor na viga, mureta azulejada e grade verde. | 08 × `refeitorio-colunas.jpg`, `auditorio-1.jpg` |

### 3.3 Iluminação

| # | Problema | Evidência |
|---|---|---|
| I1 | **A noite é uma luz ambiente azul uniforme** (`AMBIENTE_NOITE=.46`). Tudo tem o mesmo valor e não há zonas de sombra legível nem de luz. Escuro aqui não significa "perigoso", só "sem informação". | `prancha-noite.jpg` |
| I2 | **O refeitório tem duas lâmpadas `L`**, (86,23) e (78,31), e mais nada. As placas "SAÍDA" são o elemento mais claro do quadro. | noite-05, noite-08 |
| I3 | **O luar é um brilho (emissão) dentro do material do piso externo** (`escola_grade.gd::_luar`), porque o Compatibility ignora a máscara de luz da direcional. Consequência: o pátio fica azul até na captura "clara", e não dá para avaliar a arquitetura externa com luz neutra. | clara-08, clara-00b |
| I4 | **A regra do caminho iluminado (`caminho.gd`) liga a luz ao marcador de rota**, não à arquitetura: luzes na rota ficam mais fortes, as fora dela queimam ou falham. Isso guia, mas uniformiza o percurso e mata o contraste como ferramenta de composição. | noite-05 |

### 3.4 Integração técnica

| # | Achado | Consequência para a troca visual |
|---|---|---|
| T1 | A grade é a fonte única de salas, portas, colisões (373 corpos mesclados), pontos da história e testes. | **Preservar.** É o que permite trocar o visual sem quebrar o jogo. |
| T2 | **A IA monta o A* lendo todos os `StaticBody3D` com `BoxShape3D`** na camada 1 (`caminho.gd::_grade_do_andar`). Formas que não são caixa são ignoradas. | Um móvel novo com colisão por malha (trimesh/convexa) **fica invisível para a IA**: o cultista anda através dele, ou o teste aprova uma rota que a física bloqueia. Toda colisão nova precisa ser caixa, ou o A* precisa aprender outras formas. |
| T3 | O visual é mesclado em blocos de 16 m × material: hoje são **480 malhas** (eram 187 em 05/11; revestimento e móveis entraram depois). | Os blocos não seguem as salas, então não dá para esconder o que está atrás de uma parede. Daí os 535–609 objetos desenhados dentro de uma sala de 4×4 m (`clara-desempenho.tsv`). |
| T4 | Contador interno ≠ WebGL. Em 05/11, o mesmo contador mostrava ~376 desenhos quando o navegador fazia 1.624 (`docs/DESEMPENHO.md`). | Os números de hoje **sugerem** piora desde 05/11 (404 desenhos medidos no navegador depois da correção), mas **isso não foi medido no navegador**. Antes de produzir arte, é preciso medir a linha de base na web. |
| T5 | 63 OmniLights no capítulo, todas sem sombra. | Sombras continuam fora de cogitação na web e no Android. A composição de luz tem de vir de valores pintados (textura, cor de vértice) e de poucas luzes bem colocadas. |
| T6 | `kit.gd` usa UV triplanar em espaço de mundo com filtro nearest. | A textura não acompanha a peça (A2). Peças do Blender com UV próprio resolvem. |
| T7 | `tools/capturar_vistas.gd` desliga `s.telhados.visible` para fazer a "vista sem telhado", mas desde a mesclagem os telhados estão em `visual_mesclado`. | As aéreas antigas não tiram o telhado. O meu script corta a geometria acima de 3,2 m na própria captura. Correção pequena, fora do escopo agora. |
| T8 | `mobilia.gd` decide a posição dos móveis por regra (fileiras, cantos, `livre()`). | É a origem do "matemático e artificial" da seção 5.2. Regra serve para preencher salas secundárias, não para compor um ambiente-chave. |

---

## 4. Arquitetura de produção proposta

### 4.1 O que comparar

| Opção | Qualidade final | Manutenção | Desempenho | Encaixe com a grade |
|---|---|---|---|---|
| **A. GridMap + MeshLibrary com peças do Blender** (trocar as caixas por glb) | Média. Tudo continua preso a módulos de 1–2 m, uma peça por célula e um ritmo só. Bom para paredes e pisos, ruim para compor ambientes. | Boa. A grade já escolhe peça e rotação. | O GridMap cru já mostrou o problema de desenhos (05/11); continuaria precisando da mesclagem. | Total. |
| **B. Cenas `.tscn` por setor compostas à mão** com peças glb reutilizáveis | Alta. A composição é deliberada e vista no editor. | Média. A posição visual pode se descolar da grade, e é preciso um teste que pegue isso. | Boa se cada setor for mesclado ao carregar. | Precisa de regras de amarração (§4.2). |
| **C. Setor inteiro modelado no Blender** (um glb do refeitório) | A mais alta por área (luz e sujeira assadas, silhueta única). | Ruim. Qualquer mudança na grade exige remodelar, e o Felipe não consegue mexer. | Ótima (poucas malhas). | Fraca: a grade vira só colisão. |
| **D. Híbrido** (recomendado) | Alta onde importa, consistente no resto. | Boa. | Boa, com mesclagem por setor. | Total. |

### 4.2 Recomendação: híbrido em três camadas, com a grade como fonte única

**Camada 0: lógica (não muda de natureza).**
- `terreo.txt` e `superior.txt` continuam definindo salas, portas, vãos, janelas,
  colunas, blocos baixos (`%`), marcas da história e postos.
- A colisão continua gerada da grade em caixas mescladas.
- A IA, os objetivos e os testes continuam lendo a grade.
- Mudanças de **level design** são feitas aqui primeiro, ainda em cinza, e aprovadas
  na planta antes de qualquer arte.

**Camada 1: estrutura gerada (substitui as caixas de `kit.gd`).**
- Peças arquitetônicas modeladas no Blender, exportadas em `.glb`, com UV próprio e
  atlas pequeno:
  - parede com rodapé e barrado;
  - quina de azulejo;
  - batente e verga com espessura;
  - janela com peitoril, basculante e grade;
  - coluna revestida;
  - viga e beiral;
  - laje com viga aparente.
- O código que **já escolhe** a peça e a rotação (`escola_grade.gd::_paredes`,
  `_volumes`) continua igual: só a malha de cada nome muda.
- **Variantes por ambiente** vêm de material ou atlas (azulejo meia-parede, verde com
  barrado, amarelo com azulejo como na foto), não de mais peças.
- O GridMap continua só como armazenamento de dados e paleta no editor. A malha do
  jogo continua mesclada.

**Camada 2: composição do setor (o que dá identidade).**
- Uma cena por setor importante (ex.: `capitulo1/setores/refeitorio.tscn`),
  posicionada na origem da grade e composta no editor com **cenas de objeto
  reutilizáveis**:
  - mesa com bancos;
  - pilha de cadeiras;
  - carrinho;
  - balcão;
  - estante com material esportivo;
  - luminária;
  - ventilador;
  - mural.
- Cada objeto é uma cena com malha glb e, se bloquear, **colisão em caixa** (por causa do T2).
- **Regra de amarração**, verificada por teste novo: um objeto com colisão só pode
  ficar sobre célula `%` (bloco baixo) ou `C` (coluna) da grade, e toda célula `%` do
  setor precisa estar coberta por algum objeto. Assim a grade continua dizendo a
  verdade para a IA e para os testes, e a cena decide só **a aparência** do bloco.
- Salas secundárias continuam com `mobilia.gd`, já com os modelos novos, até
  ganharem uma cena própria.

**Mesclagem e visibilidade.**
- Trocar o agrupamento de 16 m por **ambiente da grade** (a grade já sabe a que sala
  cada célula pertence).
- Com isso dá para ligar e desligar setores pela vizinhança de portas e vãos (um
  "portal" simples, calculado da grade).
- É a mudança de desempenho que paga a arte nova. Precisa ser medida no navegador
  antes e depois.

**Luz e materiais.**
- Densidade de textura de ~64 px/m (hoje 32), filtro nearest, poucos materiais por setor (atlas).
- Oclusão e sujeira **assadas no Blender** em cor de vértice ou textura, porque
  sombra em tempo real está fora.
- Luminárias como objetos (corpo + emissão + uma OmniLight só onde precisa).
- Ainda falta verificar se o `LightmapGI` assado funciona no Compatibility 4.5.1
  e na web. **Não afirmo que sim**; é a tarefa T2 do §8.

**Por que não só GridMap:** ele resolve as paredes, mas não a composição, que é a
queixa central do Felipe. **Por que não um glb por setor:** congela o level design
cedo demais e tira o Felipe do processo.

### 4.3 Orçamento proposto para o trecho (a validar com medição real)

| Métrica (por vista, no trecho) | Hoje (contador interno) | Alvo |
|---|---|---|
| Objetos desenhados | 80–609 | ≤ 250 (com visibilidade por setor) |
| Primitivas | 28 mil–179 mil | ≤ 150 mil |
| OmniLights que alcançam a vista | não medido | ≤ 8 |
| Materiais por setor | não medido | ≤ 6 |
| Desenhos WebGL (`medir-webgl.js`) | **não medido** | a definir depois da linha de base |

---

## 5. Plano do 1º trecho: sala de materiais → refeitório → acesso à cozinha

### 5.1 Preservar (não muda sem conversar)

- Posição e porta da sala de materiais (porta em 95,16–17), o ponto de acordar `@`
  (97,17) e o armário-esconderijo (99,15).
- Porta da cozinha (88–89,35), porta do estoque (95,31–32), portas da parede leste.
- Pontos `refeitorio` (90,23) e `batida_metal` (84,25) de `nivel.gd`, posto 6 (88,32),
  armário (84,34), ventilação da sala.
- Objetivo e textos ("fome" → cozinha), fluxo de chaves, painel removível da
  cantina (`fluxo.gd::PAINEL`, 87–89 × 36–38).
- Lógica do minigame da cozinha e o storyboard. A reforma da cozinha por dentro é
  o marco seguinte.
- Modelos dos personagens, armário, carteira e quadro branco do Blender.
- A planta antiga (`terreo.txt`) fica no histórico do git, e a nova vai numa branch.

### 5.2 Redesenhar (level design: mudanças na grade, a aprovar na planta antes da arte)

São propostas. Cada uma vira uma planta antes/depois para o Felipe decidir.

1. **Faixa de circulação junto às salas do leste.**
   - Uma linha de colunas `C` a cada 3 m, na coluna 92 da grade (linhas 19–34).
   - Separa um "corredor coberto" de 2 m (portas de contabilidade, música e estoque)
     do salão.
   - Dá ritmo, cobertura intermitente e uma rota alternativa à travessia aberta.
   - Retoma a linguagem da foto (colunas revestidas).
2. **Colunas na borda do pátio** (coluna 76/77 da grade), como antes de 10/11, a cada 3 m.
   - **Depende do Felipe**: ele transformou o anel em jardim. Preciso saber se as
     colunas voltam na borda do jardim ou se aquela decisão vale para elas também.
3. **Palco recuado ou reorientado.**
   - Hoje ele bloqueia a primeira visão.
   - Proposta: liberar 2–3 m em frente à porta da sala de materiais para a primeira
     imagem ser o salão em diagonal até a cozinha, com o palco de lado, de frente
     legível e degraus na frente.
4. **Mesas fora da grade 2×4.**
   - Fileiras longas com bancos, uma fileira empurrada, uma pilha de cadeiras e um carrinho.
   - Os `%` passam a formar 2–3 rotas cobertas diferentes até a cozinha e um bolsão
     de sombra perto do posto 6.
5. **Passa-prato ou balcão de distribuição na parede norte da cozinha** (linha 35,
   colunas ~83–86).
   - Seria uma abertura com peitoril de ~1 m e grade de enrolar meio aberta, por onde
     se vê a luz pendente e o cultista **antes** de entrar (storyboard Q1–Q2).
   - É a maior melhoria de tensão do trecho: ouvir, depois ver, depois decidir.
   - **Só com confirmação da escola real** (§5.4). Se não existir, a alternativa é
     uma janela alta gradeada ou uma porta com visor.
   - Pede um símbolo novo na grade (ex.: `P` passa-prato) com perfil de colisão
     próprio, como `W`.
6. **Sala de materiais, mesma área (4×4 m), composta.**
   - Estantes de aço com bolas, cones, rede enrolada e colchonetes empilhados.
   - Um gancho vazio onde ficaria a bolsa.
   - Janela alta basculante na parede externa (coluna 100) deixando entrar uma faixa
     de luar, e uma lâmpada tubular falhando.
   - Objetivo: o primeiro quadro do jogo já dizer "lugar real", sem mecânica nova.

### 5.3 Modelos a criar (poucos e bons)

Ordem de prioridade. Cada um passa por `blender-asset-qa` (prancha de renders) antes
de entrar no jogo.

| # | Modelo | Uso | Observação |
|---|---|---|---|
| 1 | Coluna revestida (azulejo embaixo, pintura em cima) | refeitório, corredores | da foto |
| 2 | Viga de borda com beiral, calha e refletor | refeitório, pátio | da foto |
| 3 | Batente + porta escolar + verga com espessura | todas as portas | resolve o A2 |
| 4 | Peças de parede com rodapé, barrado e quina de azulejo (variantes por material) | estrutura | substitui `revestimento.gd` no trecho |
| 5 | Laje com viga aparente / forro | teto do refeitório | resolve o A3; depende da referência |
| 6 | Mesa de refeitório com bancos | refeitório | depende da referência |
| 7 | Pilha de cadeiras plásticas brancas | refeitório | da foto |
| 8 | Carrinho de metal | refeitório | da foto |
| 9 | Frente do palco com degraus | refeitório | das fotos do auditório |
| 10 | Passa-prato com grade de enrolar | cozinha | **só se confirmado** |
| 11 | Estante de aço + conjunto esportivo (bolas, cones, rede) | sala de materiais | depende da referência |
| 12 | Luminária tubular de sobrepor | todo o trecho | substitui as caixas |
| 13 | Janela basculante com grade | sala de materiais, cozinha | — |

Fogão, geladeira e bancada da cozinha ficam para o marco da cozinha. Os modelos
prontos do Felipe (citados em `TIMELINE.md`) entram no lugar desta lista onde
servirem: **mandar a lista do que ele já tem antes de eu modelar**.

### 5.4 Referências da escola real que faltam

Hoje há fotos do pátio e varanda, do refeitório por fora (colunas), do auditório e
palco (parciais), da quadra, da entrada e do lab de hardware. **Para o trecho, faltam:**

1. **Sala de materiais esportivos**: qualquer foto. Preciso de tamanho aproximado,
   janela (tem? onde?), o que fica guardado, tipo de prateleira e porta.
2. **Refeitório por dentro**: uma foto larga de dentro olhando para o palco e outra
   olhando para a cozinha.
3. **Teto do refeitório**: laje, forro ou telha aparente com estrutura?
4. **Mesas e bancos do refeitório**: tipo (mesa fixa com banco, mesa plástica e
   cadeiras soltas?).
5. **Palco por inteiro, de frente**: altura, degraus, acabamento da frente, e se o
   sofá fica sempre lá.
6. **Parede entre o refeitório e a cozinha**: há passa-prato, balcão de distribuição
   ou janela? Que porta é?
7. **Cozinha por dentro** (para o marco seguinte, mas a parede do item 6 depende
   dela): bancadas, fogão industrial, piso.
8. **Luminárias e ventiladores** do refeitório e dos corredores (tipo e altura).
9. **Murais, avisos, bebedouro** no refeitório ou perto da cozinha, se existirem.
10. **A escola à noite** (opcional): o que fica aceso? Refletores no pátio?

Onde não houver foto, proponho uma solução marcada **[SUPOSIÇÃO]** na planta. Não a
trato como a escola real.

### 5.5 Capturas a gerar

- **Antes**: este commit (`capturas-antes/`, 16 ângulos, clara e noite).
- **Depois de cada etapa visual**: o mesmo script, a mesma pasta-irmã
  (`capturas-depois-<etapa>/`), os mesmos 16 ângulos e as duas luzes.
- **Pranchas lado a lado** antes × depois por ângulo, clara e noite.
- **Visão do jogador**: as vistas 03, 09 e 11 (3ª pessoa de hoje) e as vistas de olho
  a 1,6 m, que já antecipam a 1ª pessoa.
- **Visão geral**: 00a/b/c, com corte a 3,2 m.
- **Planta da grade antes e depois** (`tools/exportar_planta.gd` +
  `scripts/desenhar-planta.py`), com a rota A* e o cone do posto 6 desenhados.
- **Renders do Blender** de cada modelo (prancha do `blender-asset-qa`) antes de entrar no jogo.

### 5.6 Como verificar

**Visual (a aprovação é do Felipe):**
- Pranchas antes × depois e autocrítica escrita pelos critérios da seção 17: o que
  ainda parece artificial, repetitivo, desproporcional ou sem identidade.
- Comparar com as fotos lado a lado nos ângulos em que existir foto (ex.: vista 08 ×
  `refeitorio-colunas.jpg`).

**Level design (medido, não só olhado):**
- Comprimento da rota A* acordar → cozinha (hoje ≈ 20 m) e número de **rotas
  distintas** até a porta da cozinha.
- Percentual da rota visível a partir do posto 6, e quantas células de cobertura
  (`%`, colunas) existem a até 2 m da rota.
- Se a cozinha pode ser vista antes de entrar (sim/não, e de onde).

**Técnico:**
- `scripts/testar-capitulo1.sh` inteiro.
- O teste novo de amarração cena × grade (§4.2).
- `testar-percurso.sh` nos modos `rota`, `--real` e `--furtivo`. **O modo `rota`
  desliga a percepção dos cultistas e tira a colisão deles**
  (`capitulo1_percurso_test.gd::step`): prova o mapa e o fluxo, **não** a
  furtividade. A furtividade só é avaliada jogando, e os modos `--real` e
  `--furtivo` são apenas observacionais.

**Desempenho:**
- `*-desempenho.tsv` nos mesmos ângulos.
- `medir-webgl.js` na build web, antes e depois.
- APK no celular do Felipe (FPS no F8), no mesmo lugar.

---

## 6. Riscos

| Risco | Onde morde | Mitigação |
|---|---|---|
| **Colisão visual × colisão de jogo** | Parede nova sobre a antiga e duas colisões sobrepostas (seção 7.3). | A estrutura nova **substitui** a malha da peça no mesmo código que a posiciona. A colisão continua só a da grade, e o glb não traz colisão própria. Um teste novo procura corpos duplicados. |
| **IA atravessando móveis** | `caminho.gd` só lê `BoxShape3D` (T2). | Só colisão em caixa nos objetos; teste de amarração; rotas A* comparadas antes e depois. |
| **Portas e vãos** | Batente com volume pode estreitar o vão livre de 1,56 m (`KIT.VAO_PORTA`). | O batente fica do lado de fora do vão livre. O teste de mapa já mede o vão; conferir a passagem da cápsula. |
| **Pontos da história deslocados** | Itens com linha de visão (o jogo exige ver o item do peito de Miguel), empanado, armário, lousa. | `mobilia._pontos_a_evitar()` vira uma lista usada também pela cena do setor; o teste de objetivos roda inteiro. |
| **Desempenho** | Mais polígonos e materiais justo onde o navegador já sofre. | Mesclagem por setor + visibilidade por vizinhança **antes** de entrar arte; atlas; orçamento do §4.3; medição na web e no APK. |
| **Compatibilidade** | APIs de 4.7 citadas nas skills; LightmapGI no Compatibility e na web não verificado; oclusão por CPU (`OccluderInstance3D`) não verificada na web. | Tarefa de verificação antes de depender dessas peças; manter o caminho atual (luzes omni sem sombra + cor assada) como garantido. |
| **Testes que não medem a experiência** | O modo `rota` desliga os inimigos; passar não prova furtividade, medo nem beleza. | Declarado em toda entrega; métricas de espaço (§5.6) + avaliação do Felipe jogando. |
| **Continuidade do capítulo** | Mexer no refeitório muda as rotas do posto 5/6, da batida de metal, das luzes de rota e das placas de saída. | Mudança só no retângulo do trecho (colunas 74–100, linhas 13–41), atrás de uma chave que volta ao visual antigo; percurso inteiro rodado a cada etapa. |
| **Divergência de estilo** | Kenney + Blender + Tripo convivendo. | Bíblia de estilo curta (paleta das fotos, densidade de textura, regras de chanfro) antes do primeiro modelo; os Kenney saem do trecho. |
| **Escopo crescer** | "Já que mexi no refeitório, arrumo o pátio". | Fora do retângulo do trecho nada muda até a aprovação (seção 13, Etapa G). |

---

## 7. Decisões que preciso do Felipe

1. **Colunas na borda do pátio/jardim** (item 2 do §5.2): voltam ou não?
2. **Passa-prato na cozinha**: existe na escola real? Se não, aceita uma janela alta
   gradeada no lugar?
3. **Mexer no palco e nas mesas na grade** (itens 3 e 4 do §5.2): ok fazer em planta
   para avaliar?
4. **Fotos da lista do §5.4**: quais dá para conseguir?
5. **Modelos prontos que você já tem** (móveis): lista, para eu não modelar o que já existe.

---

## 8. Sequência recomendada (pequena, verificável, reversível)

Tudo numa branch nova a partir desta (ex.: `feat/cenario-trecho1`), com uma chave
`VISUAL_TRECHO1` que volta ao visual atual. Cada tarefa termina com capturas e testes,
e para.

| # | Tarefa | Entrega | Critério de pronto |
|---|---|---|---|
| T0 | Diagnóstico e capturas "antes" | **este documento** | aprovado pelo Felipe |
| T1 | Linha de base de desempenho | medição WebGL (`medir-webgl.js`) nos 16 ângulos | números no documento |
| T2 | Verificações técnicas | glb com UV próprio no Compatibility; mesclagem por ambiente em vez de 16 m (só no trecho); LightmapGI e oclusão no 4.5.1/web (sim/não) | relatório curto; mesclagem com desenhos medidos antes e depois; nenhum visual muda |
| T3 | Proposta de level design em cinza | `terreo.txt` na branch: faixa de colunas, palco, mesas, passa-prato (se aprovado) + planta antes/depois + métricas do §5.6 | Felipe aprova a planta; testes de mapa, nível e percurso passam |
| T4 | Bíblia de estilo curta | paleta tirada das fotos, densidade de textura, regras de modelagem, 1 prancha | Felipe aprova |
| T5 | Kit de estrutura (modelos 1–5, 12, 13) | glb + prancha do Blender por peça; integrados só no trecho | QA do Blender; capturas antes/depois; testes; desenhos ≤ orçamento |
| T6 | Composição do refeitório (modelos 6–9) + teste de amarração cena × grade | `setores/refeitorio.tscn` | capturas; teste novo passa; A* igual ao da T3 |
| T7 | Sala de materiais composta (modelo 11) | cena do setor | capturas do primeiro quadro do jogo |
| T8 | Luz: primeiro clara e legível, depois a noite | luminárias como objetos; poças de luz; sombra pintada; o luar revisto | capturas clara/noite; legibilidade descrita por ângulo |
| T9 | Revisão integrada do trecho | pranchas, autocrítica (seção 13, Etapa E), percurso nos 3 modos, web, APK | **Felipe joga e aprova**; só então se fala em expandir |

A ordem segue a prioridade da seção 16: espaço (T3) antes da arte (T5–T7), e arte
antes da luz noturna (T8). T1 e T2 vêm antes porque a arte nova sem a mesclagem por
setor pioraria o desempenho na web.

**Parei aqui.** Nada além deste documento, das capturas e do script de captura foi
alterado. Aguardo a aprovação e as respostas do §7.
