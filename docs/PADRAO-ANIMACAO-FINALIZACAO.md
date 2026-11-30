# Padrão: finalização "puxa pela perna"

Perseguidor agarra o tornozelo direito de Miguel em fuga; ele cai, tenta se
segurar no chão e é arrastado para trás. 166 quadros a 30 fps (5,50 s); o jogo
corta para o preto em 5,45 s. Pegada no quadro 14.

## Arquivos

| Arquivo | Função |
|---|---|
| `tools/blender/finalizacao_puxa.py` | gera os dois clipes juntos, na mesma origem |
| `tools/blender/anatomia_pernas.py` | joelho como dobradiça, limites e pele das pernas |
| `godot-3d/capitulo1/finalizacao.gd` | posiciona, toca, enquadra e testa o espaço |
| `godot-3d/tests/capitulo1_finalizacao_test.gd` | regras medidas no jogo |

Refazer: `finalizacao_puxa.py -- <miguel.blend> <perseguidor.blend> <saida>`,
depois `-- exportar <saida/cena.blend> miguel|perseguidor <saida.glb>` e
`tools/importar_clipe_blender.gd -- <glb> F_MiguelPuxado|F_PerseguidorPuxa
--quadril-do-modelo miguel|cultista_perseguidor --salvar`.
`--quadril-do-modelo` é obrigatório: a biblioteca guarda o quadril dividido
pelo `motion_scale` do esqueleto.

## Regras

"Blender" = medida quadro a quadro na geração; os scripts de medição ficaram na
área de trabalho da sessão e não estão no repositório. "Teste" = coberta pelo
teste versionado. "Olho" = conferida nos quadros desenhados.

| # | Regra | Como |
|---|---|---|
| 1 | Os dois atores no mesmo ponto, giro e quadro inicial | Teste |
| 2 | Um corpo não entra no outro 2,5 cm ou mais (fora a região da pegada, raio de 24–26 cm) | Blender |
| 3 | Nenhuma malha passa mais de 3,5 cm abaixo do piso | Blender |
| 4 | Palma a até 12 cm do tornozelo desde o quadro 14; no jogo, punho a 7–16 cm | Blender + teste |
| 5 | Joelho só dobra para um lado (0–150°); torção, quadril e tornozelo dentro dos limites de `anatomia_pernas.LIMITES` | Blender |
| 6 | No jogo, nenhum joelho passa de 150° | Teste |
| 7 | Pele das pernas: estica até 2×, esmaga até 3× (percentis 99/1) | Blender |
| 8 | O joelho de trás da criatura não fica abaixo do tornozelo na passada (1 quadro tolerado, 1 cm) | Blender + olho |
| 9 | Pés apoiados da criatura não deslizam; as pernas não se cruzam | Blender |
| 10 | Sem volta à locomoção antes do corte; dedos voltam ao normal depois | Teste |
| 11 | Sem parede, degrau ou vão na faixa de 1,4 × 5 m; senão usa a punhalada | Teste |

Os limites da regra 5 foram definidos nesta tarefa, não vêm de referência
externa. Cotovelos e pulsos não têm regra própria no teste.

## Saltos entre quadros

A criatura gira no máximo 21° por quadro. Miguel passa de 35° em seis casos:
nos quadros 2, 10 e 13 (ainda na corrida, com valores próximos dos máximos do
`Sprint_ombro` original) e nos braços no quadro 20 (até 46°), quando ele leva
as mãos ao chão.

## No jogo

**Vem desligada.** Para usar, troque `LIGADA` para `true` em
`capitulo1/finalizacao.gd`. Ligada, vale só quando quem pega é o perseguidor. A faca provisória (barra na mão direita) fica escondida
só durante a cena.
