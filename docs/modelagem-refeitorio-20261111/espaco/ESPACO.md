# Etapa 1 — espaço em cinza

Base: `21d4ee27c7413e0ec015cb2b70d0a0cc02bdde81`, branch `feat/sala-esportes-modelada-20261111`. Nova branch: `feat/refeitorio-modelado`. Este commit antecede a arte Blender.

## Correção de referência feita por Felipe durante a execução

A foto `refeitorio-colunas.jpg` é antiga. Felipe informou que a pintura amarela hoje é verde e que as pilhas de cadeiras brancas não existem mais. Pediu duas fileiras de mesas verdes, com espaçamento próximo ao cenário anterior, e confirmou cadeiras verdes soltas, semelhantes a cadeiras escolares brasileiras. Essa informação prevalece sobre a proposta antiga de mesas assimétricas/pilha de cadeiras. A foto continua útil para pilares, revestimento, beiral e proporções arquitetônicas.

## Alterações de espaço

- Duas fileiras de quatro mesas: colunas 80–83 e 87–90, linhas 21–22, 24–25, 27–28 e 30–31. Passo de 3 m entre os grupos, como antes. A profundidade de cada grupo passa de 1 para 2 m para comportar cadeiras soltas; os centros avançam 0,5 m para sul. Mantém-se o corredor central de 3 m entre fileiras. Não foi inventada uma nova distribuição contra a correção do Felipe.
- Pilares na borda do pátio (coluna 77, linhas 16/19/22/25/28/31/34) e a leste (92, linhas 19/22/25/28/31/34). O intervalo é 3 m; as células 93–94 formam a faixa junto às portas.
- Palco recuado para colunas 80–89, linhas 15–17, com recorte de 5×1 m atrás para preservar a porta e o acesso à biblioteca. O primeiro teste identificou que fechar esse recorte bloquearia a biblioteca; isso foi corrigido antes do commit.
- Escadinha **traseira**, conforme correção posterior de Felipe: código, cinco degraus e rampa `BoxShape3D` originais, nas colunas 80–84 e linha 15. Não há escada frontal. A rampa está em (29,5;0,65;-20,5), como na versão anterior. A implantação frontal do primeiro commit foi retirada num commit espacial de correção, também anterior à arte.
- Sofá acompanha o palco: de (33,5; 1,4; -19) para (32; 1,4; -19,5). `school.palco_topo`, `mobilia._palco` e a interação continuam ligados. `nivel.gd::PALCO_SOFA` registra a nova âncora; o teste confere a posição. Seus `%` (84–85,16) têm suporte estrutural do palco, sem outro bloco duplicado.
- Carrinho estacionado em (81,33), sobre `%`, ao lado do acesso de observação. Sem pilha de cadeiras.
- Passa-prato `P` na parede norte da cozinha, colunas 83–86, linha 35: peitoril sólido de 1 m e vão até 2,3 m. Símbolo registrado no parser, kit, desenho da planta, montagem e colisão. O interior da cozinha não mudou.

## Métricas físicas, medidas no Godot 4.5.1

| Métrica | Antes | Espaço em cinza |
|---|---:|---:|
| Menor rota A* (m) | 22.99 | 22.99 |
| Linha de visão potencial em pé (%) | 91.30 | 82.60 |
| Linha de visão potencial agachado (%) | 83.87 | 68.64 |
| Percepção real inicial do posto 6, em pé (%) | 38.04 | 38.04 |
| Percepção real inicial do posto 6, agachado (%) | 38.04 | 38.04 |
| Células de cobertura a até 2 m da menor rota | 3.00 | 9.00 |

Há três famílias demonstradas por caminhos A*: borda do pátio, corredor entre fileiras e faixa leste. Os trechos do spawn/portas são comuns; não se afirma haver três caminhos totalmente disjuntos. Os comprimentos de cada família estão nos JSONs. A menor rota pode manter o mesmo comprimento: o ganho pretendido é na leitura do salão e nas alternativas, não em alongar artificialmente o caminho.

A linha de visão potencial considera somente os raios geométricos; os percentuais de percepção real chamam `game.enemy_sees()` com o cultista no posto 6, nas duas posturas. Isso inclui alcance e orientação inicial reais e não simula sua patrulha. O cone desenhado usa alcance de 10,5 m e produto escalar > 0,4, conforme o código atual.

Antes não havia um ponto de observação com linha livre simultânea para o cultista e o pendente. Com o `P`, há observação a partir da célula (80,34), conferida por raios reais. As portas continuam funcionais e a cápsula percorre a menor rota sem atravessar móveis.

## Preservação e validação

Marcadores e coordenadas preservados: porta da cozinha (88–89,35), estoque (95,31–32), posto 6 (88,32), armário (84,34), `refeitorio` (90,23), `batida_metal` (84,25), empanado (80,21), objeto (86,31), L (86,23)/(78,31), mesa do cultista (91,37) e painel (87–89 × 36–38). Nenhuma célula fora de 74–94 × 13–35 foi alterada. A mudança do sofá/escada foi descrita acima e testada.

O teste novo confere cada `%`/`C` com seu grupo e corpo físico, ausência de marcadores órfãos, forma e camada dos colisores, passo dos pilares, passagem da cápsula, observação pelo `P` e limite de escopo. Suítes de mapa (18), nível (14) e amarração (21) passaram. A suíte completa e os percursos serão executados após a arte.

`planta-antes.png` e `planta-cinza.png` vieram de `tools/exportar_planta.gd` + `scripts/desenhar-planta.py`. A prancha recortada usa os mesmos dados físicos e acrescenta a rota e o cone. A aprovação visual/espacial continua sendo do Felipe. Arte em commits posteriores, sem merge ou push na principal.

## Referência ausente

`docs/ROTEIRO-CAPITULO1.md` não existe nesta base. Foram consultados o storyboard fornecido, `abertura.gd` e `cozinha.gd`; história, câmera e cenas não foram alteradas.
