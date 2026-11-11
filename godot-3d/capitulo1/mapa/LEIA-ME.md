# Mapa do capítulo 1 em grade de texto

Estado: **arte em andamento** (Felipe aprovou em 09/11/2026: low poly retrô,
pela rota principal). Cores no `kit.gd`; revestimento das paredes por ambiente
em `revestimento.gd` (aula: azulejo até meia parede; cozinha/banheiros: azulejo
inteiro; corredores: verde com barrado; demais salas: reboco branco; fachadas).

## Arquivos

| Arquivo | O que é |
|---|---|
| `terreo.txt` | Térreo. 1 caractere = 1 metro. Coluna = x (oeste→leste), linha = z (norte→sul). |
| `superior.txt` | Andar de cima, mesma grade, 3,4 m acima. |
| `grade.gd` | Lê o texto e responde perguntas (salas, portas, escada). |
| `kit.gd` | Kit modular cinza: peças de 2 m (e meias de 1 m para completar). |
| `kit_blockout.meshlib` | O kit salvo como MeshLibrary (abrir no editor). Regerar: `godot --headless --path godot-3d --script res://tools/gerar_kit.gd`. |
| `escola_grade.gd` | Monta a escola: GridMap (pisos, estrutura, telhados), colisão, portas, escada, armários, pontos da história. |

A legenda completa está no topo de cada `.txt`. Resumo:

```
#  parede        -  mureta       D  porta (sempre DD)   W  janela gradeada
P  passa-prato: peitoril sólido até 1,0 m; vão entre 1,0 e 2,3 m; verga acima
O  vão com verga G  portão       C  coluna              T  árvore
%  bloco baixo   L  lâmpada      =  relevo no chão (8 cm)   < > ^ v  escada (seta = sobe)
.  azulejo coberto  ;  cimento coberto  ,  céu aberto  :  quadra  _  palco
@  acorda   $  bolsa   *  ritual   +  checkpoint 2   &  armário   1–7  comuns   8  perseguidor condicional
```

Letras listadas na legenda (`sala x Nome`, `area X Nome`) dão nome ao ambiente
em que estão.

## Refeitório — espaço de 11/11/2026

Alterações limitadas às colunas 74–94 e linhas 13–35. `P` é parede na
delimitação de ambientes e na leitura de eixos; sua colisão bloqueia o pé,
mas deixa ver pelo vão. O kit possui módulos de 1 e 2 m desse perfil.

`refeitorio_layout.gd` agrupa os marcadores da grade: duas fileiras de quatro
mesas com cadeiras escolares verdes soltas e um carrinho sobre `%`, pilares
sobre `C` a cada 3 m. Felipe corrigiu a foto histórica: pintura alta verde,
sem as pilhas de cadeiras brancas. Cada grupo de mesa/cadeiras ocupa 4×2 m,
com passo de 3 m entre grupos, próximo ao espaçamento anterior. Há também
escadinha traseira e suporte do sofá. A escadinha estrutural mantém o código,
os cinco degraus e a rampa BoxShape3D originais (80–84,15), conforme correção
de Felipe; não há escada frontal. Os `%` do sofá continuam sobre o palco a
1,4 m, com a colisão do sofá original. O palco é estrutura, não outro móvel
de chão. Testes conferem cada grupo contra o texto e os corpos físicos.

## Como mudar o mapa

1. Edite o `.txt` (fonte monoespaçada). Mover uma parede é trocar caracteres.
2. Rode os testes e a planta:

```bash
export GODOT=/caminho/para/Godot_v4.5.1   # no Mac: o binário dentro do .app
bash scripts/testar-capitulo1.sh
"$GODOT" --headless --path godot-3d --script res://tools/exportar_planta.gd -- /tmp/planta.json
python3 scripts/desenhar-planta.py /tmp/planta.json /tmp/planta.png
# Linux sem tela: prefixe com xvfb-run -a
"$GODOT" --path godot-3d --script res://tools/capturar_vistas.gd -- /tmp/vistas v
```

O teste `tests/capitulo1_mapa_test.gd` acusa porta ímpar, letra repetida,
buraco no perímetro, sala sem acesso, parede sem colisão. Avisos de montagem
aparecem na planta em vermelho.

Pontos de roteiro e de teste que não são marcas do texto (entrada da escada,
patamar, sustos, itens, ferramentas) ficam em `capitulo1/nivel.gd`, também em
células (coluna, linha).

## Como a montagem funciona

- **Paredes finas** (0,2 m) no eixo da célula, ligadas aos vizinhos: reta de
  2 m, reta de 1 m, canto, T, cruz, ponta. A sala é medida de eixo a eixo de
  parede.
- **Pisos e telhados** em placas de 2×2 m; 1×1 m só onde a placa não cabe.
- Três GridMaps (pisos, estrutura, telhados): o GridMap guarda uma peça por
  célula, e uma parede apagaria a placa de piso que começa na mesma célula.
- **Colisão** gerada da mesma grade, em caixas mescladas (~345). A IA monta as
  rotas a partir dessas caixas. O kit salvo também tem colisão por peça, para uso
  no editor.
- **Escada**: rampa física contínua sob 20 degraus do kit, da seta mais baixa
  à mais alta, encostada nas paredes laterais.
- **Portas**: folha articulada da revisão 2, abre para dentro da sala com
  nome; placa com o nome por fora.


## Postos da Etapa 1 (02/11/2026)

As marcas `1` a `7` criam sete patrulheiros comuns. A marca `8` apenas guarda
onde o perseguidor aparecerá; não cria personagem no início. O gatilho existente
continua exigindo alerta espalhado e vídeo gravado. Os participantes visuais do
ritual foram preservados; não são novos patrulheiros.

| Marca | Célula (coluna, linha) | Papel | Caminho ao armário mais próximo |
| --- | --- | --- | --- |
| 1 | (38, 41) | Primeiro cultista, corredor sul | 4,62 m |
| 2 | (39, 25) | Corredor aberto | 3,50 m |
| 3 | (45, 9) | Laboratório de química | 7,33 m |
| 4 | (44, 22) | Corredor junto aos laboratórios | 5,50 m |
| 5 | (72, 34) | Borda do pátio/refeitório | 5,21 m |
| 6 | (70, 41) | Corredor em frente à Coordenação (saiu do refeitório em 11/11: via a porta da cozinha e travava a cena) | armário em (72,43) |
| 7 | (31, 17) | Sala opcional de Contabilidade oeste | 5,33 m |
| 8 | (46, 14) | Aparição condicional do perseguidor | 2,62 m |

Distâncias medidas pelo A* físico com portas abertas. O teste de nível também
reserva um disco de 1 m em cada um dos oito postos e exige passagem pelas duas
rotas independentes, da abertura até o pátio de química e na fuga ao portão.
Nenhuma parede, porta, cobertura ou decoração foi acrescentada nesta rodada.
