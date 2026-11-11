# GAVIÃO — depósito de materiais esportivos

Entrega visual integrada em 11/11/2026. Branch local `feat/sala-esportes-modelada-20261111`, baseada em `526a8300a7f9bb1786d0391d7830648bf9c113ac` da branch solicitada. Sem merge e sem publicação remota.

## Resultado e limite de aceitação

Sala autoral em Blender 4.5.15 LTS, importada e capturada no Godot 4.5.1 oficial, Compatibility / OpenGL 3.3, Intel UHD Graphics 620. Foram reconstruídos revestimento interno, piso, teto, encontros, rodapés, porta articulada, instalação aparente e luminária. Duas estantes, banco, bolas, cones, rede dobrada, caixas, coletes e bambolês compõem as bordas; o centro e os acessos ficam livres. Materiais próprios, sem assets de jogos de referência.

**109 verificações aprovadas**: depósito 26, mapa 18, nível 14, ventilação 12, medo 16 e abertura 23. A aprovação integral de todas as interações permanece pendente pela auditoria do armário, descrita abaixo; não se declara o capítulo inteiro validado.

## Medidas lidas no código

| Elemento | Valor confirmado |
|---|---|
| Região `o` na grade | colunas 96–99; linhas 15–18; retângulo 4×4 células |
| Escala | 1 célula = 1 m; 1 unidade Blender = 1 m |
| Eixos das paredes | x=42,5 / 47,5; z=-21,5 / -16,5 |
| Interior entre faces estruturais | 4,8 × 4,8 m; acabamento novo de 2 cm reduz ligeiramente o vão |
| Parede / andar | 0,20 m / 3,40 m |
| Face inferior do teto existente | y=3,25 m |
| Spawn `@` | célula (97,17), mundo (44,5;0;-18,5) |
| Origem dos GLBs estáticos | mundo (45;0;-19) |
| Porta oeste | células (95,16) e (95,17); centro (42,5;0;-19) |
| Vão / altura da porta | 1,56 m / 2,30 m; colisão da folha 1,46 × 2,30 × 0,07 m |
| Armário de esconderijo | corpo em (46,85;0;-20,5), normal para oeste |
| Grade do atalho existente | (45;0,45;-17,12), leva ao estoque da cozinha |
| Caixa do susto existente | (46,5;0,25;-20,5); tampa e evento preservados |

Fontes: `capitulo1/mapa/terreo.txt`, `grade.gd`, `escola_grade.gd`, `kit.gd`, `mobilia.gd`, `nivel.gd`, `game.gd`, `ventilacao.gd`, `medo.gd` e `prototipo/door.gd`. A linha vazia após `---` é contada pelo parser. Não se confundiu o retângulo de células com o vão entre paredes.

## Integração e colisões

A fonte da planta continua intacta. Um recorte de triângulos remove apenas a apresentação antiga do interior, inclusive placas de piso 2×2 que cruzam o limite. Revestimento e geração automática de móveis são omitidos exclusivamente para este depósito. Faces externas compartilhadas com o refeitório e outras salas continuam na malha original.

O `.blend` contém a base estrutural de 20 cm numa coleção de referência editável. O GLB de arquitetura contém o acabamento interno; a base estrutural original e seus colisores continuam no jogo. Não se exportaram colisões dos GLBs. Foram adicionadas três caixas físicas, somente para duas estantes e o banco. A folha nova segue o pivô, a animação de abertura e a colisão originais. O armário e a grade existentes foram preservados; a gola modelada conecta a grade à parede sem deslocar seu ponto de interação.

Nenhuma alteração de câmera principal, personagens, animações, IA, história, cutscenes, refeitório ou cozinha. Nenhum sistema de gameplay novo. A luz de revisão é temporária no script de captura; não muda a iluminação global do capítulo. O ponto de luz existente do depósito acompanha a luminária nova.

## Arquivos e reprodução

- `blender/`: arquivo editável com texturas empacotadas, script bpy, manifesto e auditoria.
- `glb/`: arquitetura, mobiliário e folha da porta em arquivos separados.
- `referencias/armario_original/`: modelos originais usados somente na revisão Blender.
- `integracao-godot/`: arquivos novos e alterados, com caminhos relativos a `godot-3d/`.
- `capturas/`: cinco renders Blender, antes/depois reais do Godot, dia e noite.
- `testes/`: saídas dos testes e auditorias, inclusive as reprovações anteriores.
- `COMPARACAO.html`: comparação lado a lado usando as imagens originais, sem retoque.
- `integracao.patch`: commit aplicável por `git am` sobre a base indicada.

Modelar novamente, dentro da raiz do pacote:

```text
blender -b --python blender/deposito_esportes.py -- --out reconstruido --locker-source referencias/armario_original --render
```

No repositório, usar `godot-3d/tools/blender/deposito_esportes.py`, passando a pasta `godot-3d/capitulo1/assets/modelos` em `--locker-source`. As peças de autoria mantêm escala unitária; a folha usa pivô na dobradiça. Estáticos preservam peças individuais nos GLBs e são agrupados por material apenas no runtime.

```text
godot --headless --path godot-3d --script res://tests/deposito_esportes_test.gd -- --qa-inspect
godot --path godot-3d --position -12000,-12000 --script res://tools/revisar_deposito.gd -- --qa-inspect --out=C:/caminho/absoluto/capturas
```

`--deposito-antes` desliga a camada nova para comparar na mesma revisão. As capturas abrem fora da tela, sem foco, conforme solicitado. No ambiente restrito desta execução, `APPDATA` foi redirecionado para uma pasta de teste; nenhum save pessoal foi usado.

## Revisão visual

Os cinco enquadramentos Blender foram inspecionados: geral, olho no spawn voltado à saída, porta para dentro, diagonal e superior sem teto. Corrigidos contraventamento na frente da estante, cones chegando à prateleira, banco diante da ventilação, enquadramento diagonal dentro de um móvel e corte excessivo na planta. A versão final foi verificada novamente no Godot em luz clara e na iluminação noturna original.

## Geometria exportada

| GLB | Triângulos | Materiais |
|---|---:|---:|
| deposito_arquitetura.glb | 2408 | 10 |
| deposito_mobiliario.glb | 13286 | 14 |
| deposito_porta.glb | 920 | 4 |

## Medição de renderização

Mesmo motor, GPU e pontos de vista. Câmeras de revisão com mundo congelado, 60 quadros amostrados após aquecimento. Estes contadores não certificam FPS durante gameplay nem desempenho em celular. Não se compararam tempos como ganho de performance porque outros processos também estavam ativos.

| Vista | Desenhos antes | Desenhos depois | Primitivas antes | Primitivas depois |
|---|---:|---:|---:|---:|
| clara-01-geral | 40 | 58 | 5832 | 21419 |
| clara-02-porta-para-fundo | 89 | 107 | 25805 | 36450 |
| clara-03-fundo-para-porta | 529 | 547 | 178599 | 194186 |
| clara-04-spawn-jogo | 578 | 594 | 207875 | 222778 |
| noite-01-geral | 40 | 58 | 5832 | 21419 |
| noite-02-spawn-jogo | 578 | 594 | 207875 | 222778 |

O agrupamento inclui a porta móvel. O restante da escola ainda é desenhado por blocos grandes: a otimização global permanece fora deste escopo.

## Pendências e evidência negativa

1. **Entrada animada no armário:** a auditoria adicional não conseguiu concluir a interação, tanto com o cenário original quanto com a sala nova. O ponto exato `entry` também é ocupado pela colisão da caixa roteirizada original. A aproximação lateral é livre e passa no teste de movimento/navegação, mas isso não prova que o gesto de esconder esteja funcional. O armário, a caixa, suas posições, colisões e scripts foram preservados. A causa completa da recusa do gesto não foi corrigida nesta entrega visual; não se atribui o problema apenas à colisão sem investigação adicional.
2. A caixa de susto continua com seu visual original e a relação espacial original com o armário; não foi substituída nem reposicionada. Esse canto merece revisão própria. Não se afirma ausência absoluta de sobreposição preexistente.
3. Sem teste em celular físico, WebGL ou capítulo completo. A validação aqui usa o executável Windows Compatibility e a GPU identificada acima. A suíte de abertura também cobre o comportamento existente da cozinha, mas não modifica essa sala.

Para repetir a reprovação adicional:

```text
godot --headless --path godot-3d --script res://tests/deposito_esportes_test.gd -- --qa-inspect --auditar-armario
```

Acrescentar `--deposito-antes` compara o mesmo diagnóstico na apresentação antiga. Os logs de diagnóstico anteriores contêm também asserts da integração nova que naturalmente falham no modo antigo; observar especificamente a linha final referente à entrada no armário. Eles não são contabilizados nas 109 verificações aprovadas.
