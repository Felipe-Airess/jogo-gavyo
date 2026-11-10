# Prompts do Uthana — dança, morte com punhal, flash, faca e mancar

Para Felipe gerar no Uthana (mesmo jeito das 12 de 09/11: texto → movimento,
exportar FBX, nomear como abaixo e colocar em
`godot-3d/capitulo1/assets/animacoes/uthana/`). Depois, no Claude:
"chegaram as animações novas" (o retarget e a integração são automáticos
pelo `tools/adicionar_uthana.gd`).

Decisões de Felipe: dança curta a cada empanado (pulável); morte = golpe de
punhal ritual explícito, depois Miguel sendo levado para o ritual + GAME OVER.

| Arquivo | Quem | Prompt (inglês, como o Uthana entende melhor) | Duração |
|---|---|---|---|
| `13_danca_empanado.fbx` | Miguel | A happy teenage boy does a short silly victory dance in place: bounces on his knees, swings his arms side to side, spins once and ends with a goofy pose pointing up. Playful, cartoonish, energetic. | 4 s |
| `14_morte_punhal.fbx` | Miguel | A teenage boy is grabbed from the front and stabbed in the stomach with a dagger: he gasps, hunches over clutching his belly, staggers back two steps and collapses to his knees, then falls on his side. | 4 s |
| `15_cultista_punhal.fbx` | Cultista | A tall hooded cultist grabs someone by the shoulder with the left hand and thrusts a dagger forward into their stomach with the right hand, holds it, then pulls it out slowly. Ritualistic, deliberate. | 4 s |
| `16_arrastado.fbx` | Miguel | An unconscious body being dragged on the floor by the arms, limp, head hanging, legs sliding behind. | 4 s (ciclo) |
| `17_cultista_arrasta.fbx` | Cultista | A hooded cultist walks backwards slowly, bent over, dragging a heavy body by both wrists. | 4 s (ciclo) |
| `18_flash_cobre_rosto.fbx` | Cultista | A hooded cultist is blinded by a bright flash: he flinches, raises both arms to cover his face, staggers back one step, then lowers his arms and looks forward again. | 4 s |
| `19_faca_costas.fbx` | Miguel | A teenage boy sneaks up behind someone, grabs their shoulder with his left hand and stabs them in the back with a knife in his right hand, then steps back. | 4 s |
| `20_faca_soltar.fbx` | Miguel | A teenage boy held in a grab stabs the attacker's arm with a knife, twists free and pushes away, stumbling backwards. | 4 s |
| `21_mancar.fbx` | Miguel | A teenage boy walks while limping, favoring his right leg, slightly hunched and holding his side. | 4 s (ciclo) |

Dicas (iguais às de antes): personagem parado no lugar (sem andar pela cena,
exceto 16/17, que podem ser "in place"), câmera de lado no preview para
conferir as mãos, e exportar com o esqueleto padrão.

Até chegarem: a dança usa o clipe "Dance" da biblioteca [PROVISÓRIO]; a morte
continua com U_Morte + tela preta.
