# Acabamento do refeitório — etapa 2, parte 1 (13/11/2026)

**Aguardando avaliação do Felipe.** Nada daqui está aprovado. Esta entrega é só
o refeitório; a arte da cozinha (segunda metade da etapa 2) não foi começada.

## Capturas

`pares/` tem 58 imagens **antes | depois** do Godot, mesmos ângulos de sempre,
`clara-*` e `noite-*`. O "antes" aqui é o fim da etapa 1 (luz assada já
aplicada), para a diferença mostrar só o acabamento.

Comece por `clara-05`, `clara-06`, `clara-07` (cores e teto), `noite-05`,
`noite-07`, `noite-09` (como fica no jogo) e `clara-04` / `noite-04` (primeira
imagem ao sair da salinha).

## O que mudou e por quê

O contexto apontava quatro fraquezas. O que fiz em cada uma:

| Fraqueza | O que fiz | Base |
|---|---|---|
| Verde em tudo | Quatro valores distintos: parede verde clara, teto caiado, mesas turquesa, cadeiras verde-escuras. A ferragem de mesas, cadeiras e carrinho deixou de ser verde: virou grafite. | Fotos `auditorio-1.jpg` e `auditorio-4.jpg` (parede verde-limão, mesas turquesa) |
| Textura manchada nos pilares | **Não mexi.** Os pilares mudaram só de cor (seguem a parede). | — |
| Teto liso | Laje caiada com manchas de infiltração, nervuras nos dois sentidos (a cada 3 m), 4 ventiladores de teto parados. | **Suposição:** não há foto do teto por dentro |
| Primeira imagem ao sair da salinha | Laterais do palco ganharam azulejo, rodapé e borda (antes era concreto cru). Com a luz da etapa 1, o salão aparece à esquerda. **O problema de fundo continua**: ver autocrítica. | — |

Outras mudanças:
- As luminárias do modelo agora saem das letras `L` da grade (4), em vez de
  uma lista fixa de 2 no script.
- A luz do trecho foi reassada sobre o modelo novo.

Tudo foi feito em `godot-3d/tools/blender/refeitorio.py` (fonte reprodutível).
O editável está em `arte/cenarios/refeitorio-20261113/` (`.blend` fora de
`godot-3d/`).

## Decisões suas que eu toquei

Você tinha confirmado **"pintura verde, mesas verdes, cadeiras verdes"**. Para
quebrar o "verde em tudo" eu:
- mantive parede e cadeiras verdes (em tons diferentes);
- levei o **tampo das mesas para turquesa**, como na foto de 2024. Isso se
  afasta do "mesas verdes" que você disse. Se a mesa tem de ser verde mesmo, é
  uma linha no script (`'tampo'`) e reassar;
- tirei o verde da ferragem dos móveis. Não tenho foto das mesas de perto.

## Verificação

- **QA de malha** (`blender-asset-qa`, perfil `game`) nas peças novas: achou
  pás de ventilador soltas, faces sobrepostas e uma peça com normal invertida;
  corrigi. Resta 1 aviso que considero falso (rodapé lateral do palco dado como
  "solto": ele encosta no palco, que não entrou na conferência). Os kits
  antigos não mudaram de geometria e não foram reconferidos.
- **Blender 4.0** (o do apt), não o 4.5 do relatório original. O script rodou
  sem adaptação, mas a geometria dos chanfros pode diferir em detalhe.
- `refeitorio_grade_test`: 24/24 (móveis e colunas seguem amarrados à grade).
- Suíte do capítulo: as 35 suítes sem nenhuma verificação falhada, rodadas uma vez sobre o modelo novo. Depois disso retirei os eletrodutos, reassei e mudei onde o módulo de luz guarda os shaders; dessas mudanças finais só repeti `luz_assada_test` (10/10), `refeitorio_grade_test` (24/24), `capitulo1_audio_test` e `capitulo1_test` (3 vezes cada). O script da suíte devolveu erro por causa de `ERROR: resources still in use at exit` em duas suítes: é um som de passo ainda tocando ao sair, **já existia** (4 de 8 execuções na branch base) e não vem desta entrega.
- Percurso (modo rota): 22 passed, 0 failed (rodado antes dos ajustes finais descritos acima).

**O que isso não prova:** que ficou bonito ou parecido com a escola (só as
capturas e você dizem); furtividade (o modo rota desliga a percepção); celular,
navegador e Mac (não testei).

## Desempenho (noite, média dos 19 ângulos)

| | Fim da etapa 1 | Com o acabamento |
|---|---:|---:|
| Desenhos por quadro | 344 | 351 (+2%) |
| Triângulos por quadro | 158.930 | 168.780 (+6%) |

Ficou um pouco mais pesado (teto em malha, nervuras, ventiladores, materiais
novos). Mesma ressalva da etapa 1: medidor interno do Godot, sem placa de
vídeo; a medição que vale é a da build web, que não refiz.

## Autocrítica

- **Primeira imagem ao sair da salinha continua fraca** (`clara-04`,
  `noite-04`). A porta abre de frente para a lateral do palco, a ~5 m, e a
  folha da porta aberta tampa metade do quadro. Dei acabamento à lateral, mas
  o que resolve é de level design (mexer no palco ou no lado em que a porta
  abre), e isso mexe na grade e em pontos da história: é decisão sua.
- **De dia o verde da parede fica saturado, com cara de brinquedo** (`clara-05`).
  Baixei um pouco e ainda acho forte. À noite, que é como se joga, funciona.
- **Linhas serrilhadas nas quinas das nervuras do teto** à noite (`noite-07`):
  aresta fina na resolução baixa do jogo. Os eletrodutos tinham o mesmo
  defeito, pior, e eu os retirei.
- **Ventiladores quase não se leem** de longe e são suposição minha.
- **Pilares:** a "textura manchada" que você apontou não foi tratada.
- As manchas do teto são discretas demais para contar história; o teto ganhou
  estrutura, não ganhou sujeira convincente.
- Mesas turquesa ao lado de cadeiras verde-escuras: contraste funciona, mas a
  combinação é escolha minha a partir de uma foto de celular.
- A salinha e a mancha da cozinha, pendentes da etapa 1, seguem iguais.
