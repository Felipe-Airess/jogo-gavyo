# Iluminação do trecho 1 — etapa 1 (13/11/2026)

Trecho: salinha de materiais → refeitório → cozinha. **Aguardando avaliação do
Felipe.** Nada daqui está aprovado. Tudo é reversível (ver "Como desligar").

## Capturas

`pares/` tem 58 imagens **antes | depois**, do próprio Godot, nos mesmos
ângulos dos dois scripts de captura (`capturar_trecho1.gd`, 19 ângulos, e
`capturar_cozinha.gd`, 10 ângulos), em `noite-*` (como no jogo, com filtro) e
`clara-*` (sem filtro, ambiente alto). O "antes" é a `feat/cozinha-level-design`
sem nenhuma mudança.

Comece por: `noite-05`, `noite-07`, `noite-09`, `noite-10`, `noite-14`
(refeitório), `noite-01` e `noite-03` (salinha), `noite-12` e
`noite-08-jogo-ilha` (cozinha).

## O que eu achei (medido, não suposto)

1. **O refeitório tinha só 2 luminárias** para 18 × 21 m (as letras `L` do
   mapa). O azul chapado de lá não era só "luz sumindo": faltava fonte de luz.
   O documento de contexto atribuía tudo ao limite de luzes.
2. **`light_cull_mask` funciona no Compatibility 4.5.1.** O comentário do
   código dizia que o renderizador ignorava. Testei numa cena mínima: a máscara
   é respeitada, e luz mascarada **não ocupa** as 8 vagas por objeto (mas ocupa
   as 32 por quadro). Isso é o que permite o resto.
3. `AO` em shader e os atributos `CUSTOM0/1` **não** funcionaram no
   Compatibility (testado). Por isso a luz assada vai em `UV2` e a oclusão no
   alfa da cor do vértice.
4. `docs/DESEMPENHO.md` não tem a "seção de 12/11" citada no contexto (55
   lâmpadas, 615 desenhos). Não achei esses números em nenhuma das duas
   branches; medi de novo (abaixo).

## O que mudou e por quê

- **Luz assada por vértice** nas três salas (`capitulo1/mapa/luz_assada.gd`,
  gerada por `tools/luz_assada/assar.gd`). Paredes, piso, teto e móveis fixos
  recebem pronto: lâmpadas fixas com sombra macia, luar entrando pelo lado
  aberto do pátio, céu pelas aberturas, uma rebatida de luz e oclusão de canto.
- Essas superfícies ficam numa camada que as lâmpadas assadas ignoram. As
  mesmas lâmpadas **continuam** iluminando Miguel, cultistas e objetos soltos, e
  continuam valendo para a percepção (ser visto na luz).
- **Sem preto:** a luz ambiente do jogo continua somando em tudo (com o brilho
  do menu). A oclusão escurece cantos no máximo até 45% do ambiente.
- **2 luminárias novas no refeitório** (`L` em `terreo.txt`): saída da salinha
  (93,20) e frente da porta da cozinha (88,32). Com as 2 que existiam, formam o
  caminho salinha → cozinha. O modelo da luminária é copiado da que já existe.
- **Lâmpadas do trecho compostas** (tabela `AJUSTES` em `luz_assada.gd`):
  energia e alcance por lâmpada, em vez do valor único do mapa.
- Lanterna, pendente da cozinha, luz fria da câmara e lâmpadas que piscam
  continuam dinâmicas e somam por cima do assado.
- Apagão e sustos: se as lâmpadas de uma sala apagam, a luz assada dessa sala
  apaga junto (proporcional ao que está aceso). De dia (abertura), o luar
  assado desliga.

**Desvio do caminho sugerido no contexto:** ele sugeria assar no Blender
(Cycles). Assei dentro do Godot, com script próprio. Motivo: metade da
geometria do trecho nasce em tempo de execução a partir da grade (kit,
recortes, mobília); levar isso ao Blender e trazer de volta exigiria exportar e
manter a correspondência de vértices, que foi onde a tentativa com `LightmapGI`
complicou. O custo da escolha: é luz por vértice (resolução de 0,5 m no piso e
nas paredes, 1 m no teto) com uma rebatida só. Cycles daria sombra mais fina e
mais rebatidas.

## Como desligar / comparar

- `-- --sem-luz-assada` na linha de comando: o jogo usa a luz dinâmica antiga
  (as 2 luminárias novas e os ajustes de energia continuam).
- Apagar `capitulo1/assets/luz_assada/trecho1.scn` tem o mesmo efeito.
- Se o mapa ou os modelos do trecho mudarem, o jogo detecta, avisa no log e
  volta sozinho para a luz antiga até alguém reassar:
  `"$GODOT" --headless --path godot-3d --script res://tools/luz_assada/assar.gd -- --luz-assada-fonte`
  (~2 min).

## Desempenho (medidor do Godot, noite, mesmos 19 ângulos)

| Média dos 19 ângulos | Antes | Depois |
|---|---:|---:|
| Desenhos por quadro | 330 | 344 (+4%) |
| Triângulos por quadro | 124.823 | 158.930 (+27%) |

Por ângulo: `desempenho-antes-noite.tsv` e `desempenho-depois-noite.tsv`.

Leitura honesta: **não ficou mais leve nesses contadores.** Os desenhos
subiram um pouco (a cozinha, que era parte de blocos de 16 m, agora tem malhas
próprias, e há 2 luminárias a mais) e os triângulos subiram porque a luz por
vértice precisa de malha subdividida. O que deve ter melhorado é o custo por
pixel (as superfícies do trecho deixaram de calcular até 8 lâmpadas cada), mas
**isso eu não medi**: aqui o Godot roda por software (llvmpipe), sem placa de
vídeo, e FPS medido assim não vale. O medidor interno também já enganou antes
(`docs/DESEMPENHO.md`): a medição que vale é a da build web, que não refiz.

O arquivo assado tem 1,8 MB e carrega junto com o capítulo.

## Testes

- `bash scripts/testar-capitulo1.sh`: 35 suítes; todas passaram na versão final das regras de lâmpada (a `capitulo1_correcoes_test` foi repetida 3 vezes, 22/22 nas três). A suíte inteira foi rodada uma vez, antes dos dois últimos ajustes de assado, que só mudam o arquivo de luz.
- Novo `tests/luz_assada_test.gd` (10 verificações, incluído na suíte): arquivo
  casa com o mapa, nada desenhado duas vezes, lâmpadas mascaradas, lanterna
  ainda ilumina o assado, Miguel sob lâmpada conta como iluminado, apagão apaga
  o assado.
- `bash scripts/testar-percurso.sh` (modo rota): 22 passed, 0 failed, 0 mortes.

**O que os testes não provam:**
- não medem se a luz está bonita, legível ou assustadora: isso é só pelas
  capturas e jogando;
- o percurso em modo `rota` **desliga a percepção dos cultistas**: não prova
  furtividade;
- nada foi testado em celular, navegador (web) ou Mac. O shader novo usa
  uniforms globais e `UV2`; deve funcionar em WebGL2, mas **não verifiquei**.

## Mudança de jogo que vem junto (precisa da sua decisão)

As lâmpadas do refeitório ficaram mais fortes e são 4 em vez de 2. Como a
percepção usa as mesmas lâmpadas, **Miguel fica mais exposto no salão** do que
antes (antes ele era quase todo escuro). É coerente com "luz = risco", e as
faixas entre as poças continuam escuras, mas muda o equilíbrio da furtividade
ali e eu não joguei para sentir. Se preferir separar as coisas, dá para manter
o visual e baixar só o peso dessas lâmpadas na percepção.

## Autocrítica (o que ainda está fraco)

- **Salinha ficou mais escura que o "antes"** (`noite-01`, `noite-03`). Ganhou
  sombra e volume, mas perdeu a claridade quente que tinha, e essa sala já
  estava boa. Corrigi uma causa (a carcaça da luminária sombreava a própria
  luz) e ainda assim não voltou ao nível anterior. Se preferir a de antes, é
  subir a energia dela em `AJUSTES` e reassar, ou tirar a salinha das zonas.
- **Poças no piso ainda discretas.** O teto perto das luminárias acende mais
  que o chão. Piso e mesas do refeitório são escuros (verde e granilite): parte
  disso só se resolve na etapa 2 (cores com contraste).
- **Luar tímido.** Entra pelos ~5 m do lado do pátio, mas não vira o elemento
  forte de composição que poderia ser. A direção da lua foi escolha minha.
- **Sombra das mesas é borrada** (malha de 0,5 m). Não há sombra nítida.
- **Cozinha: mancha clara estourada na parede atrás do cultista** (`noite-12`).
  NÃO consegui resolver nesta etapa. É a luz fria dinâmica da ilha somada ao
  assado; antes ela provavelmente nem era desenhada naquela parede (limite de 8
  luzes). Fora isso a cozinha ganhou sombra e teto morno, mas segue dominada
  pelo azul do ambiente.
- **Personagens não recebem o luar nem a rebatida** assados: fora das poças
  ficam só com a luz ambiente. Miguel lê bem pela camiseta branca; cultista de
  manto preto em área escura some mais.
- **Vistas aéreas noturnas** continuam quase ilegíveis (névoa); servem pouco.
- Apagão parcial numa sala escurece a sala inteira por igual, não lâmpada por
  lâmpada.
- O resto da escola continua com a luz antiga e com o limite de 32 luzes por
  quadro.
