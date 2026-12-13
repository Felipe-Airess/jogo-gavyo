# Prompts do Tripo — golpes do combate de lado

O Felipe gera no Tripo e baixa; o Claude importa. Ninguém pede senha.

## Antes de gerar
- Personagem: o **Miguel**. Se o Tripo pedir envio: `arte/modelos-definitivos/miguel/tripo_convert_7013f2e5-c3e7-474e-a164-50e686b7a383.fbx`
  (ou o próprio Miguel, se ainda estiver na sua biblioteca do Tripo).
- Rig humanoide; se houver escolha de esqueleto, **Mixamo**. Ligar ossos das mãos/dedos, se houver.
- Exportar em **FBX com esqueleto e animação** (não GLB). No lugar (sem sair andando).
- Salvar com o nome da tabela em `godot-3d/lateral/tripo/`.

## Fase 1 — teste (gerar só estes 3 primeiro)
| Arquivo | Prompt (inglês) | Duração |
|---|---|---|
| `soco_direto.fbx` | A fighter in a boxing stance, fists clenched, throws one fast straight right punch at chin height with hip rotation and full arm extension, then snaps back to the stance. Stays in place. | 1 s |
| `levar_soco.fbx` | A fighter in a boxing stance gets punched hard in the face: head snaps back, upper body bends backward, takes one small step back, then recovers to the stance. | 1 s |
| `parado_luta.fbx` | A fighter in a relaxed boxing stance, fists clenched near the chin, bouncing lightly on the feet. Seamless loop, stays in place. | 2 s |

## Fase 2 — só se a fase 1 ficar boa
| Arquivo | Prompt (inglês) | Duração |
|---|---|---|
| `jab.fbx` | Boxing stance, one very fast left jab at face height, fist clenched, quick return to stance. In place. | 1 s |
| `gancho.fbx` | Boxing stance, powerful right hook punch with full torso twist, follow through, return to stance. In place. | 1 s |
| `chute.fbx` | Fighting stance, strong front push kick to the stomach with the right leg, then back to stance. In place. | 1 s |
| `bloqueio.fbx` | Fighting stance, raises both forearms tight in front of the face and holds the guard, flinching slightly. In place. | 1 s |
| `esquiva.fbx` | Boxing stance, quick lean back and slip to avoid a punch, then returns to stance. In place. | 1 s |
| `agarrar.fbx` | Fighter lunges half a step and grabs the opponent's collar with both hands and holds. In place. | 1 s |
| `joelhada.fbx` | Holding an opponent's collar with both hands, drives the right knee up hard into the stomach, then returns. In place. | 1 s |
| `arremessar.fbx` | Holding an opponent with both hands, twists the hips and throws the opponent forward to the ground. In place. | 1.5 s |
| `nocaute.fbx` | A fighter is knocked out by a punch: head snaps back, knees buckle, falls backwards flat on the floor and stays down. | 2 s |
| `soco_cultista.fbx` | A hooded attacker winds up slowly, pulling the right arm far back, pauses, then throws a heavy straight punch forward. In place. | 2 s |
