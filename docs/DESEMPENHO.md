# Desempenho — investigação de 05/11/2026 (Claude)

Felipe relatou travamento no navegador, pior olhando o pátio de química.

## Como foi medido

A build web rodou no Chromium daqui (Playwright, SwiftShader) com os comandos
WebGL contados por quadro (`scripts/medir-webgl.js`). Foi feito um teste
desligando uma coisa por vez.

| Teste (sala inicial) | Desenhos/quadro | Comandos WebGL/quadro |
|---|---:|---:|
| Normal (antes) | 1.624 | 30.029 |
| Sem luzes | 1.624 | 28.591 |
| Sem personagens | 1.504 | 27.902 |
| Sem objetos soltos | 1.108 | 24.659 |
| Sem GridMap | 598 | 7.241 |
| **Depois das correções** | **404** | **4.886** |

O medidor interno do Godot mostrava só ~376 desenhos e escondia o problema.

## Causas e correções

1. **GridMap** (paredes, pisos, telhados): desenhava cada tipo de peça em
   cada octante, ~1000 desenhos e 23 mil comandos por quadro, mesmo dentro de
   uma sala. Agora `escola_grade.gd::_mesclar_visual()` junta as peças em 187
   malhas (blocos de 16 m × material). Os GridMaps ficam com os dados,
   invisíveis. A colisão não muda.
2. **Objetos soltos** (~350): eram desenhados mesmo longe, escondidos pela
   neblina. `limitar_alcance()` corta a 30 m.
3. **Esferas com detalhe padrão** (10 chamas de vela no ritual, 39 maçanetas):
   ~4 mil triângulos cada. Agora usam 6×3 e 8×4 segmentos.
4. **Personagens**: versões leves de ~7 mil triângulos (`<id>_leve.fbx`).
5. **F8** mostra FPS, desenhos e triângulos na tela.

## Descartado (medido)

- Scripts: ~2 ms por quadro no nativo.
- Erros repetidos no log: nenhum.
- Sombras: todas desligadas.
- As 46 luzes: quase sem efeito.
- Neblina.
- Filtro retrô: o 3D é desenhado em 300×200 e o shader é leve.
- Áudio: 15 players, 2 tocando.
- Física: 0,2 ms.
- Compilação de shader: sem picos repetidos.

# Investigação de 12/11/2026 (Claude): desenhos × luzes no trecho salinha → refeitório

Branch `perf/ocultacao-setores` (a partir de `feat/refeitorio-modelado-v2`).
**Nenhuma mudança de código foi mantida**: as duas tentativas abaixo foram
medidas e descartadas. Contador interno do Godot (Linux, xvfb, GPU por
software): serve para comparar, não é FPS de celular nem de navegador.

## De onde vêm os ~640 objetos

Vista 04 (da porta da salinha olhando o refeitório): 643 objetos, 275 mil
primitivas. Sem o `visual_mesclado` (paredes, pisos, revestimento e móveis
mesclados em blocos de 16 m × material): 213. Ou seja, ~430 vêm dos blocos
mesclados; o resto são objetos soltos (31 placas Label3D, portas, lâmpadas,
armários, itens) e os lotes do refeitório e da salinha.

## Tentativa 1 — ocultação por setor da grade: descartada

Cada triângulo mesclado foi atribuído ao setor (região da grade) de onde é
visto, e só os setores perto de Miguel e da câmera eram desenhados.

| Variante | Objetos na vista 04 | Setores visíveis |
|---|---:|---:|
| Sem setores (hoje) | 643 | — |
| Setores, profundidade 1 | 744 | 2 de 32 |
| Setores, profundidade 2 | 1.564 | 31 de 32 |

O refeitório + pátio forma **um setor só** (é aberto), está sempre à vista e
encosta em quase tudo. Separar por setor só multiplicou as malhas. Montagem:
2,4–2,9 s a mais no carregamento (desktop). Não serve para este mapa.

## Tentativa 2 — blocos de 32 m em vez de 16 m: descartada (por ora)

Soma de 9 vistas do trecho e de corredores:

| Bloco | Soma de objetos | Pior vista | Primitivas | Malhas mescladas |
|---|---:|---:|---:|---:|
| 16 m (hoje) | 3.816 | 643 | 1,46 mi | 477 |
| 32 m | 2.750 (−28%) | 417 (−35%) | 1,56 mi (+7%) | 228 |
| 48 m | 2.387 (−37%) | 346 (−46%) | 1,64 mi (+12%) | 148 |

Testes passaram com 32 m (capítulo 34/34, refeitório 24/24, salinha 32/32,
percurso rota 22/22), e a geometria é idêntica. **Mas a iluminação mudou**: na
vista 04 a lâmpada da salinha deixou de iluminar a parede; na 07 uma luminária
do refeitório passou a iluminar (35% e 3% dos pixels diferentes).

## Achado principal: o limite de luzes do Compatibility

- `rendering/limits/opengl/max_renderable_lights` = 32 por quadro;
  `max_lights_per_object` = 8 por objeto.
- O capítulo tem **71 OmniLights, 55 acesas** à noite.
- Malhas internas alcançadas por mais de 8 luzes: **19 de 280** com blocos de
  16 m; **33 de 167** com 32 m. A pior (lotes do refeitório) recebe 18.
- Quando passa do limite, o Godot descarta luzes conforme o que está à vista:
  lâmpadas "somem" de paredes ao mudar a câmera. Isso ajuda a explicar a noite
  chapada (diagnóstico I1) e torna arriscado mesclar em blocos maiores.

## Recomendação

O caminho que resolve desenhos **e** noite ao mesmo tempo é a etapa de luz
(T8 do diagnóstico): assar a luz das lâmpadas fixas no cenário (cor de vértice
ou textura, no Blender ou no Godot) e deixar poucas luzes dinâmicas (pendente da
cozinha, lâmpadas que falham, lanterna). Sem dezenas de luzes por malha, blocos
maiores (32–48 m) e atlas de material passam a ser seguros. Antes disso, medir a
linha de base real na web (`scripts/medir-webgl.js`) e no celular do Felipe (F8).
