# GAVIÃO — refeitório e palco

Entrega local em 11/11/2026, branch `feat/refeitorio-modelado`, baseada em `21d4ee27c7413e0ec015cb2b70d0a0cc02bdde81` de `feat/sala-esportes-modelada-20261111`. Sem merge ou push. Pronta para revisão do Felipe; desempenho e furtividade integral continuam pendentes.

## Resultado e decisões atuais

Arquitetura e mobiliário autorais no Blender 4.5.15 LTS, importados no Godot 4.5.1 oficial, Compatibility / OpenGL 3.3, Intel UHD Graphics 620. As capturas reais estão em `capturas/`; renders Blender são apenas revisão de modelagem.

As correções do Felipe prevalecem sobre a foto e o pedido inicial: verde substitui o amarelo, duas fileiras de mesas verdes no ritmo anterior, cadeiras escolares brasileiras verdes soltas, sem bancos fixos ou pilhas de cadeiras brancas. A escadinha fica **atrás** do palco. Na última revisão, os tampos ficaram mais largos e as cadeiras dos dois lados foram viradas para dentro.

## Espaço antes da arte

Os commits `4c91ed7` (espaço em cinza) e `1cf06bc` (restaura escada traseira) precedem a arte. `espaco/ESPACO.md` preserva a decisão e suas métricas históricas; a tabela abaixo acrescenta o resultado final, sem sobrescrever o cinza original.

- Área autorizada: c74–94 × r13–35. Cada célula mede 1 m; origem da escola (-53;0;-36).
- Mesas em c80–83 e c87–90, r21–22 / 24–25 / 27–28 / 30–31. O passo longitudinal permanece 3 m; corredor central com 3 m entre os grupos; aproximadamente 1 m entre as faixas de cadeiras de grupos consecutivos.
- Pilares c77, r16/19/22/25/28/31/34; segunda linha c92, r19/22/25/28/31/34. Passo de 3 m. Faixa leste c93–94 mantém acesso às portas.
- Palco c80–89 × r15–17, com recorte traseiro c80–84,r15 preservando biblioteca e escada. Sua frente termina em c90, deixando mais de 5 m até o eixo x95,5 da porta da salinha. A vista 04 conserva a ombreira e a lateral do palco; a diagonal fica mais clara depois de atravessar a porta, na vista 05.
- Sofá: âncora de (33,5;1,4;-19) para (32;1,4;-19,5), registrada em `nivel.gd::PALCO_SOFA`. Escadinha e rampa originais em c80–84,r15; rampa mundo (29,5;0,65;-20,5). Interação original preservada.
- Carrinho em (81,33); passa-prato P em c83–86,r35, na parede norte da cozinha.
- Preservados porta da cozinha c88–89,r35; estoque c95,r31–32; posto 6 (88,32); armário (84,34); referências `refeitorio` e `batida_metal`; empanado (80,21), objeto (86,31), marcas L e painel da cantina. Interior, mesa do cultista (mundo 38,5;0;1,5), IA e história da cozinha mantidos.

## Medidas da modelagem

| Elemento | Medida / solução |
|---|---|
| Tampo | **3,80 × 1,00 m**, borda 3,84 × 1,04 m; comprimento preservado |
| Altura das mesas | 0,78 m; colisor e suporte do empanado acompanham a altura |
| Cadeiras | 45 instâncias verdes, soltas, faltas de lugares e pequenas rotações; todas olhando para a mesa |
| Pilar | 0,40 × 0,40 m; capitel 0,43 m; altura 3,40 m; azulejo branco até cerca de 1,40 m |
| Viga/beiral | módulos de 3 m; calha, borda e refletores sem novas luzes omni |
| Laje | face inferior em 3,25 m, espessura 0,10 m; vigas e nervuras alinhadas no salão |
| Passa-prato | 4 m; peitoril físico 1 m; verga física 2,30 m; balcão 4,10 × 0,52 m; grade parcialmente recolhida |
| Palco | topo 1,40 m; cinco degraus traseiros, rampados pela física original |
| Carrinho | cerca de 0,78 × 0,66 m; puxador aproximadamente 1,03 m |
| GLBs compostos | origem mundo (21;0;-23), 1 unidade Blender = 1 m |

O ajuste final de altura da caixa das mesas, de 0,90 para 0,78 m, elimina o bloqueio invisível acima dos tampos e mantém o empanado na mesma célula, apoiado na nova superfície. A grade continua determinando a implantação e os volumes; `refeitorio_layout.gd` registra a altura. Isso reduz a cobertura geométrica agachada em relação ao cinza histórico, e aparece nas medições.

## Rotas e observação

| Métrica | Antes | Cinza histórico | Final |
|---|---:|---:|---:|
| Menor rota A* (m) | 22.99 | 22.99 | 22.99 |
| Visão potencial em pé (%) | 91.30 | 82.60 | 82.60 |
| Visão potencial agachado (%) | 83.87 | 68.64 | 82.60 |
| Percepção real inicial em pé (%) | 38.04 | 38.04 | 38.04 |
| Percepção real inicial agachado (%) | 38.04 | 38.04 | 38.04 |
| Células de cobertura até 2 m | 3.00 | 9.00 | 9.00 |

Três famílias de caminhos A* foram medidas via borda do pátio, entre as fileiras e faixa leste. Compartilham spawn e portas: **não são três caminhos totalmente disjuntos**, nem três rotas comprovadamente seguras. O menor trajeto permanece 22,99 m. Os caminhos completos e comprimentos de cada família estão nos JSONs.

A visão potencial usa raios de geometria a 1,50 / 0,65 m. A percepção real inicial chama `enemy_sees()` e inclui alcance e direção inicial do posto 6; não simula uma patrulha completa. A percepção real não melhorou com esta composição. O bolsão perto do posto 6 é sujeira/oclusão visual por vértices: não altera artificialmente a detecção da IA.

O ponto (80,34) dá raios livres para cultista e pendente antes da porta. A vista adicional 16 mostra ambos no jogo, com o armário original parcialmente ocupando o enquadramento. A vista 14 é menos eficaz e foi mantida como evidência negativa; nenhum dos 16 ângulos originais foi apagado.

## Integração e autoria

`refeitorio_visual.gd` subtrai a apresentação antiga por recorte de triângulos e agrupa a nova por material: **6 malhas / 6 materiais estáticos** no setor. O sofá usa o kit autoral pelo mesmo `mobilia._palco`, com cor preta e colisor existentes. A união do recorte do refeitório com o recorte da salinha conserva a entrega anterior.

`MapaGrade` mantém seus dados; somente seus volumes visuais de %/C/_ no setor são omitidos. As colisões continuam `StaticBody3D` + `BoxShape3D`, camada 1, derivadas da grade. Os GLBs não exportam corpos. Caixas de mesas são conservadoras: ocupam o retângulo de 4×2 células do conjunto, sem permitir passar por entre pés/cadeira e tampo. Sofá e escada usam suas receitas estruturais documentadas. Nenhum colisor de triângulos foi acrescentado.

Apenas as faces voltadas ao salão e a parede norte da cozinha recebem a nova apresentação. O recorte vertical preserva o piso do andar superior. As duas marcas L e os parâmetros das luzes existentes são mantidos; seus corpos visuais foram substituídos. Os refletores de borda emitem no material, sem criar Omnis. AO/sujeira são cores de vértice; texturas próprias de 256² estão empacotadas no `.blend`.

O editável fica em `arte/cenarios/refeitorio-20261111/`, **fora de godot-3d**. Arquitetura, mobiliário e sofá de revisão são separados. Os GLBs unitários mantêm pivôs/peças para edição; o batching acontece somente no runtime. O GLB do sofá de revisão não é sobreposto na cena: ela usa `kit_sofa.glb` pelo mobiliário original.

## Geometria e QA Blender

| GLB | Triângulos únicos no recurso | Triângulos com instâncias | Materiais |
|---|---:|---:|---:|
| kit_cadeira.glb | 484 | 484 | 3 |
| kit_carrinho.glb | 812 | 812 | 2 |
| kit_coluna.glb | 220 | 220 | 3 |
| kit_luminaria.glb | 264 | 264 | 3 |
| kit_mesacadeiras.glb | 392 | 392 | 2 |
| kit_passaprato.glb | 772 | 772 | 3 |
| kit_sofa.glb | 484 | 484 | 2 |
| kit_vigabeiral.glb | 756 | 756 | 4 |
| refeitorio_arquitetura.glb | 16002 | 19450 | 5 |
| refeitorio_mobiliario.glb | 5780 | 25728 | 3 |
| refeitorio_sofa_revisao.glb | 484 | 484 | 2 |

A diferença entre recursos e instâncias é relevante: cadeiras e pilares reaproveitam malhas, mas cada exemplar é desenhado. Não se usou a contagem de recursos únicos para subestimar o custo renderizado.

Os oito kits passaram no perfil `game` do `blender-asset-qa`: zero erros, com revisão random por objeto e wireframe. Foram corrigidos assento degenerado, contatos do carrinho, puxadores flutuantes e tampas coplanares da calha. Warnings aceitos explicitamente: UVs repetidos/fora de 0–1 para materiais de repetição (não são UVs de lightmap), n-gons planos triangulados na exportação, e extremidades abertas intencionais nos módulos de viga/calha encaixados. Não há bake de imagem que dependa de UVs exclusivos. O JSON completo acompanha os editáveis. O wrapper trata a diferença da API de render do Blender 4.5 sem alterar a skill do repositório.

## Capturas e comparação da referência

`COMPARACAO-clara.html` e `COMPARACAO-noite.html` mostram PNGs originais lado a lado; `pranchas/` contém as folhas equivalentes. Há 19 vistas no depois por modo: 16 originais e 3 extras. Antes tem 18 por modo, pois a vista 16 foi acrescentada depois. As linhas repetidas de 14/15 no TSV inicial foram deduplicadas apenas na tabela, mantendo o TSV bruto.

A vista 08 e `pranchas/referencia-vista08.png` permitem comparar a foto: pilares revestidos, frente aberta, viga/beiral e carrinho foram interpretados. A arquitetura segue as dimensões da grade e o andar superior existente; não é uma reconstrução fotogramétrica. A foto tem amarelo e cadeiras brancas antigos: o verde e as cadeiras escolares seguem a informação atual do Felipe.

O claro desliga névoa/filtro para leitura técnica; a noite conserva o tratamento do jogo e fica sensivelmente mais escura. A textura e o desgaste são mais legíveis nas vistas próximas. As imagens não certificam legibilidade em tela de celular. Todos os processos gráficos foram ocultos/fora da tela, conforme solicitado.

## Desempenho medido

Contadores reais `VISIBLE` do SubViewport: desenhos, objetos e primitivas. Mesmos pontos de vista, 24 quadros de aquecimento por captura. Não é benchmark de FPS ou frame time; outros processos estavam ativos. Orçamento pedido: ≤250 objetos, ≤150.000 primitivas e ≤8 Omnis alcançando a vista.

**O orçamento não foi atingido em várias vistas.** A pior vista clara 04 registra 607 objetos e 270.085 primitivas; antes eram 613 e 232.309. O setor adiciona geometria e o batching reduz pouco os objetos globais porque a escola continua desenhando blocos de 16 m sem ocultação por sala.

\* Omni é uma contagem conservadora das esferas de alcance de luzes visíveis/ativas que cruzam o frustum, não um contador de luzes realmente aplicadas pelo driver a cada malha. Paredes não subtraem a esfera. Portanto ela sinaliza excesso potencial e **não certifica** cumprimento do teto de oito; varia entre 8 e 46 no modo claro, sem novos Omnis desta entrega.

Solução proposta para uma fase própria: visibilidade por setores/portais (salinha → refeitório → cozinha/pátio), dividir lotes por setor, limitar alcance/ativação das luzes por setor e LOD dos conjuntos de mesas/cadeiras. Medir novamente os mesmos ângulos, inclusive os que enxergam múltiplos setores. Não se ocultaram salas arbitrariamente para fazer os números passarem nesta entrega.

### Clara

| Vista | Desenhos A→D | Objetos A→D | Primitivas A→D | Omni A→D | Excede no depois |
|---|---:|---:|---:|---:|---|
| 00a-aerea-planta | 232 → 224 | 232 → 224 | 66196 → 62038 | 31 → 31 | omni* |
| 00b-aerea-sudoeste | 231 → 223 | 231 → 223 | 71523 → 67365 | 28 → 28 | omni* |
| 00c-aerea-noroeste | 294 → 281 | 294 → 281 | 85020 → 80970 | 30 → 30 | objetos, omni* |
| 01-sala-fundo-para-porta | 539 → 535 | 539 → 535 | 193680 → 231750 | 35 → 35 | objetos, primitivas, omni* |
| 02-sala-porta-para-fundo | 90 → 90 | 90 → 90 | 31259 → 27658 | 9 → 9 | omni* |
| 03-jogo-acorda | 540 → 536 | 540 → 536 | 200809 → 238859 | 36 → 36 | objetos, primitivas, omni* |
| 04-porta-sala-para-refeitorio | 613 → 607 | 613 → 607 | 232309 → 270085 | 46 → 46 | objetos, primitivas, omni* |
| 05-refeitorio-entrada-para-cozinha | 392 → 391 | 392 → 391 | 118149 → 157509 | 32 → 32 | objetos, primitivas, omni* |
| 06-refeitorio-para-palco | 160 → 156 | 160 → 156 | 53626 → 91692 | 11 → 11 | omni* |
| 07-refeitorio-para-patio | 554 → 550 | 554 → 550 | 211831 → 249315 | 40 → 40 | objetos, primitivas, omni* |
| 08-patio-para-refeitorio | 290 → 286 | 290 → 286 | 82158 → 119996 | 23 → 23 | objetos, omni* |
| 09-jogo-refeitorio | 295 → 298 | 295 → 298 | 112542 → 152310 | 27 → 27 | objetos, primitivas, omni* |
| 10-chegada-porta-cozinha | 240 → 242 | 240 → 242 | 80726 → 121680 | 19 → 19 | omni* |
| 11-jogo-porta-cozinha | 239 → 238 | 239 → 238 | 87429 → 125075 | 17 → 17 | omni* |
| 12-cozinha-porta-para-leste | 80 → 82 | 80 → 82 | 35031 → 73799 | 11 → 11 | omni* |
| 13-cozinha-porta-para-oeste | 559 → 561 | 559 → 561 | 179578 → 220266 | 37 → 37 | objetos, primitivas, omni* |
| 14-passa-prato-observacao | 170 → 175 | 170 → 175 | 61108 → 102508 | 18 → 18 | omni* |
| 15-frente-palco | 105 → 100 | 105 → 100 | 31202 → 69159 | 8 → 8 | nenhum |
| 16-passa-prato-cultista | — → 175 | — → 175 | — → 96968 | — → 18 | omni* |

### Noite

| Vista | Desenhos A→D | Objetos A→D | Primitivas A→D | Omni A→D | Excede no depois |
|---|---:|---:|---:|---:|---|
| 00a-aerea-planta | 232 → 224 | 232 → 224 | 66196 → 62038 | 31 → 31 | omni* |
| 00b-aerea-sudoeste | 231 → 223 | 231 → 223 | 71523 → 67365 | 28 → 28 | omni* |
| 00c-aerea-noroeste | 294 → 281 | 294 → 281 | 85020 → 80970 | 30 → 30 | objetos, omni* |
| 01-sala-fundo-para-porta | 539 → 535 | 539 → 535 | 193680 → 231750 | 35 → 35 | objetos, primitivas, omni* |
| 02-sala-porta-para-fundo | 90 → 90 | 90 → 90 | 31259 → 27658 | 9 → 9 | omni* |
| 03-jogo-acorda | 541 → 536 | 541 → 536 | 200877 → 238859 | 36 → 36 | objetos, primitivas, omni* |
| 04-porta-sala-para-refeitorio | 612 → 606 | 612 → 606 | 232297 → 270073 | 46 → 46 | objetos, primitivas, omni* |
| 05-refeitorio-entrada-para-cozinha | 392 → 391 | 392 → 391 | 118149 → 157509 | 32 → 32 | objetos, primitivas, omni* |
| 06-refeitorio-para-palco | 160 → 156 | 160 → 156 | 53626 → 91692 | 11 → 11 | omni* |
| 07-refeitorio-para-patio | 554 → 550 | 554 → 550 | 211831 → 249315 | 40 → 40 | objetos, primitivas, omni* |
| 08-patio-para-refeitorio | 290 → 286 | 290 → 286 | 82158 → 119996 | 23 → 23 | objetos, omni* |
| 09-jogo-refeitorio | 295 → 298 | 295 → 298 | 112542 → 152310 | 27 → 27 | objetos, primitivas, omni* |
| 10-chegada-porta-cozinha | 240 → 242 | 240 → 242 | 80726 → 121680 | 19 → 19 | omni* |
| 11-jogo-porta-cozinha | 239 → 238 | 239 → 238 | 87429 → 125075 | 17 → 17 | omni* |
| 12-cozinha-porta-para-leste | 80 → 82 | 80 → 82 | 35031 → 73799 | 11 → 11 | omni* |
| 13-cozinha-porta-para-oeste | 559 → 561 | 559 → 561 | 179578 → 220266 | 37 → 37 | objetos, primitivas, omni* |
| 14-passa-prato-observacao | 170 → 175 | 170 → 175 | 61108 → 102508 | 18 → 18 | omni* |
| 15-frente-palco | 105 → 100 | 105 → 100 | 31202 → 69159 | 8 → 8 | nenhum |
| 16-passa-prato-cultista | — → 175 | — → 175 | — → 96968 | — → 18 | omni* |

## Testes e evidência negativa

O **script inteiro** `scripts/testar-capitulo1.sh` foi executado na revisão final: 34 suítes, 742 verificações aprovadas e 2 reprovadas. O processo retorna falha; **não se declara o capítulo integralmente aprovado**.

| Suíte | Passou | Falhou |
|---|---:|---:|
| CAPITULO1_PATIO | 16 | 0 |
| CAPITULO1_FLUXO_CHAVES | 37 | 0 |
| CAPITULO1_FLUXO | 33 | 0 |
| CAPITULO1_ABERTURA | 23 | 0 |
| CAPITULO1_PERCEPCAO | 10 | 0 |
| CAPITULO1_VENTILACAO | 12 | 0 |
| CAPITULO1_BIBLIOTECA | 7 | 1 |
| CAPITULO1_LABORATORIO | 11 | 0 |
| CAPITULO1_FUGA | 8 | 0 |
| CAPITULO1_MEDO | 16 | 0 |
| CAPITULO1_CELULAR | 10 | 0 |
| CAPITULO1_CORRECOES | 21 | 1 |
| CAPITULO1_PARKOUR | 17 | 0 |
| CAPITULO1_TOQUE | 11 | 0 |
| CAPITULO1_OBSERVACAO | 14 | 0 |
| CAPITULO1_IA | 6 | 0 |
| CAPITULO1_ZONA_RITUAL | 4 | 0 |
| CAPITULO1_CAMERA | 7 | 0 |
| CAPITULO1_EMPANADOS | 15 | 0 |
| CAPITULO1_SOFA | 8 | 0 |
| CAPITULO1_CONQUISTAS | 13 | 0 |
| CAPITULO1_MODELOS | 80 | 0 |
| CAPITULO1_OBJETIVOS | 48 | 0 |
| CAPITULO1_PASSEIO | 9 | 0 |
| CAPITULO1_PRESSAO | 18 | 0 |
| CAPITULO1_AUDIO | 30 | 0 |
| CAPITULO1_CACA | 34 | 0 |
| CAPITULO1_ESCAPE | 39 | 0 |
| CAPITULO1_MORTE | 13 | 0 |
| CAPITULO1_MOVIMENTO | 33 | 0 |
| CAPITULO1_ANIMACAO | 70 | 0 |
| CAPITULO1_TEST | 37 | 0 |
| CAPITULO1_MAPA | 18 | 0 |
| CAPITULO1_NIVEL | 14 | 0 |

- Amarração nova `refeitorio_grade_test`: **24 passou, 0 falhou**, incluindo AABBs dos GLBs sobre todos os %/C, caixas na camada 1, ausência de corpos importados, preservação do escopo, P e passagem física até a cozinha.
- Regressão da salinha `deposito_esportes_test`: **26 passou, 0 falhou**.
- `testar-percurso.sh` (rota): **22 passou, 0 falhou**, chegada ao fim, 459,6 s simulados e zero mortes. Percepção e bloqueio dos cultistas comuns desligados; não prova furtividade.
- `testar-percurso.sh --real`: **3 passou, 16 falhou**, 64,5 s simulados, uma morte na aproximação da porta da cozinha, ainda no refeitório (mundo 36,65;0;-1,66) e progressão subsequente não concluída. É observacional e retorna zero por definição, mesmo com falhas; o exit code não foi tratado como aprovação.
- Biblioteca: falha na distração por livro. O teste também resultou **7 passou, 1 falhou** numa extração intacta do commit-base `21d4ee2`, com cache e dados de usuário separados; não é uma correção de IA incluída nesta entrega.
- Cantarola: falha já indicada como instável no pedido. Além da suíte, foram feitas **três repetições**, todas com **21 passou, 1 falhou**, na mesma verificação. Não foi omitida nem alterada a regra para passar.

No Windows, a primeira execução do harness foi invalidada por decodificação cp1252. Ela foi encerrada e o script foi executado novamente com `PYTHONUTF8=1`, sem mudar testes. Os logs finais têm nomes exclusivos. O Git Bash precisou rodar fora da restrição de objetos nomeados; Godot permaneceu oculto/headless e os dados pessoais ficaram isolados por APPDATA.

## Pendências e autocrítica

1. Desempenho acima do orçamento em vistas do trecho. Os seis lotes do setor ainda submetem geometria de toda a área visível do lote; instanciamento reduz armazenamento, não o total de triângulos. Celular, exportação web e FPS no navegador **não foram testados**.
2. Furtividade integral não validada: percurso real morreu na aproximação da cozinha; a menor rota ainda tem 38,04% de exposição à percepção inicial medida. O passa-prato oferece antecipação visual, mas isso não certifica um percurso seguro.
3. O ritmo das duas fileiras é repetitivo por escolha explícita do Felipe. Faltas, pequenas rotações, remendos e carrinho dão uso, mas mesas e pilares compartilham a mesma silhueta/textura. Falta variedade mais específica da escola sem prejudicar a orientação.
4. Há emendas ainda legíveis na cobertura e no encontro com a construção adjacente; a laje do salão foi alinhada, mas as outras coberturas permanecem. No claro, as faixas superiores verdes e juntas de piso ficam marcadas; o acabamento pode receber revisão localizada. A saída da salinha ainda enquadra uma ombreira e a lateral do palco antes da diagonal ampla.
5. O armário original bloqueia parte do enquadramento do passa-prato e mantém visual antigo; não foi reposicionado. A pendência anterior da interação animada do armário da salinha continua registrada no relatório daquela entrega; não foi resolvida por esta modelagem.
6. `docs/ROTEIRO-CAPITULO1.md` não existe na base. Foram consultados storyboard, `abertura.gd` e `cozinha.gd`; não se inventaram cenas ou mudanças de roteiro.

## Reprodução e reversibilidade

Na raiz do repositório:

```text
blender -b --python godot-3d/tools/blender/refeitorio.py -- --planta docs/modelagem-refeitorio-20261111/espaco/planta-cinza.json --out arte/cenarios/refeitorio-reconstruido --render
godot --headless --path godot-3d --script res://tests/refeitorio_grade_test.gd -- --qa-inspect
GODOT=/caminho/para/godot bash scripts/testar-capitulo1.sh
GODOT=/caminho/para/godot bash scripts/testar-percurso.sh
GODOT=/caminho/para/godot bash scripts/testar-percurso.sh --real
```

No Windows, use Python real em `python3` no PATH do Bash e UTF-8 no ambiente. Para capturas, execute o script existente `docs/diagnostico-cenario-20261111/capturar_trecho1.gd` com pasta absoluta e `clara` ou `noite`. `--refeitorio-sem-arte` desliga somente a nova apresentação, não restaura a planta antiga. A planta anterior é o commit-base e o snapshot em `espaco/terreo-antes.txt`.

O pacote inclui patches por commit, editável, scripts, GLBs, evidências e hashes. Os dois commits espaciais podem ser revistos sem misturar a arte. Rejeitar a implantação exige reancorar os grupos da arte na grade aprovada; o `.blend` e os kits permanecem editáveis. A entrega para por aqui, aguardando a revisão do Felipe.
